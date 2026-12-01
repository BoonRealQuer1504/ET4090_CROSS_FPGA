module cross_tree_disclosure_ctrl (
    input wire clk,
    input wire rst_n,
    input wire start,
    input wire [1:0] op,
    input wire [4:0] profile,
    input wire [511:0] salt,
    input wire [15:0] payload_words,

    input wire challenge_bit,
    input wire challenge_valid,
    output wire challenge_ready,

    input wire [31:0] in_data,
    input wire in_valid,
    output wire in_ready,

    output wire [31:0] out_data,
    output wire out_valid,
    input wire out_ready,
    output wire [10:0] out_node,
    output wire [3:0] out_word,

    output wire busy,
    output reg done,
    output reg error,
    output reg [10:0] published_count,

    // Shared tree memory
    output wire mem_wr_valid,
    input wire mem_wr_ready,
    output wire mem_wr_bank,
    output wire [10:0] mem_wr_node,
    output wire [3:0] mem_wr_word,
    output wire [31:0] mem_wr_data,
    input wire mem_wr_error,

    output wire mem_rd_valid,
    input wire mem_rd_ready,
    output wire mem_rd_bank,
    output wire [10:0] mem_rd_node,
    output wire [3:0] mem_rd_word,

    input wire mem_rsp_valid,
    output wire mem_rsp_ready,
    input wire [31:0] mem_rsp_data,
    input wire mem_rsp_error,

    // Shared SHAKE
    output wire shake_start,
    output wire shake_mode,
    output wire [15:0] shake_msg_len,
    output wire [15:0] shake_out_len,
    output wire [15:0] shake_dsc,

    output wire [7:0] shake_in_data,
    output wire shake_in_valid,
    input wire shake_in_ready,

    input wire [7:0] shake_out_data,
    input wire shake_out_valid,
    output wire shake_out_ready,

    input wire shake_busy,
    input wire shake_done,
    input wire shake_error
);

    localparam IDLE       = 5'd0;
    localparam CONFIG     = 5'd1;
    localparam CHALLENGE   = 5'd2;
    localparam CHECK_W    = 5'd3;
    localparam FLAG_REQ   = 5'd4;
    localparam FLAG_USE   = 5'd5;
    localparam ADVANCE    = 5'd6;
    localparam X_IN       = 5'd7;
    localparam X_READ     = 5'd8;
    localparam X_RSP      = 5'd9;
    localparam X_OUT      = 5'd10;
    localparam X_DONE     = 5'd11;
    localparam PAD        = 5'd12;
    localparam H_START    = 5'd13;
    localparam H_READ     = 5'd14;
    localparam H_RSP      = 5'd15;
    localparam H_ABSORB   = 5'd16;
    localparam H_SALT     = 5'd17;
    localparam H_SQUEEZE  = 5'd18;
    localparam H_WRITE    = 5'd19;
    localparam H_WAIT     = 5'd20;

    localparam P_AND         = 3'd0;
    localparam P_SEED_LIST   = 3'd1;
    localparam P_SEED_EXPAND = 3'd2;
    localparam P_HASH_LIST   = 3'd3;
    localparam P_FAST_LIST   = 3'd4;
    localparam P_SEED_OUT    = 3'd5;
    localparam P_FAST_HASH   = 3'd6;
    localparam P_ROOT_OUT    = 3'd7;

    reg [4:0] state;
    reg [2:0] phase;
    reg [1:0] op_reg;
    reg [4:0] profile_reg;
    reg [511:0] salt_reg;
    reg [15:0] declared_words;

    reg fast_reg;
    reg [10:0] t_reg, nodes_reg;
    reg [10:0] weight_target, weight_count;
    reg [10:0] slots_reg;
    reg [10:0] scan_node;

    reg [5:0] seed_bytes;
    reg [6:0] node_bytes;
    reg [4:0] node_words;

    reg [15:0] target_words, payload_used;
    reg pad_bad;

    wire cfg_valid, cfg_fast;
    wire [10:0] cfg_t, cfg_nodes;
    wire [10:0] cfg_weight, cfg_slots;
    wire [5:0] cfg_seed_bytes;
    wire [15:0] cfg_seed_payload;
    wire [15:0] cfg_hash_payload;

    wire [10:0] leaf_addr, father_addr;
    wire [10:0] first_child;
    wire has_child;
    wire [10:0] fast_parent, fast_child;
    wire [15:0] fast_msg_len;

    cross_disclosure_layout u_layout (
        .profile(profile_reg),
        .node_index(scan_node),
        .round_index(scan_node),

        .cfg_valid(cfg_valid),
        .cfg_fast(cfg_fast),
        .cfg_t(cfg_t),
        .cfg_nodes(cfg_nodes),
        .cfg_weight(cfg_weight),
        .cfg_slots(cfg_slots),
        .cfg_seed_bytes(cfg_seed_bytes),
        .cfg_seed_payload(cfg_seed_payload),
        .cfg_hash_payload(cfg_hash_payload),

        .leaf_addr(leaf_addr),
        .father_addr(father_addr),
        .first_child(first_child),
        .has_child(has_child),

        .fast_parent(fast_parent),
        .fast_child(fast_child),
        .fast_msg_len(fast_msg_len)
    );

    // 1-bit flags: synchronous reads, no RAM reset
    reg flags [0:1662];
    reg flag_left, flag_right;

    wire round_phase =
        (phase == P_FAST_LIST) || (phase == P_SEED_OUT);

    wire pair_phase =
        (phase == P_AND) || (phase == P_HASH_LIST);

    wire flag_we =
        ((state == CHALLENGE) && challenge_valid)
        || ((state == FLAG_USE) && pair_phase);

    wire [10:0] flag_wr_addr =
        (state == CHALLENGE) ? leaf_addr : father_addr;

    wire flag_wr_data =
        (state == CHALLENGE)
        ? ((op_reg[1] && !fast_reg)
           ? !challenge_bit : challenge_bit)
        : ((phase == P_AND)
           ? (flag_left && flag_right)
           : (flag_left || flag_right));

    wire [10:0] flag_addr_a =
        round_phase ? leaf_addr : scan_node;

    wire [10:0] flag_addr_b =
        pair_phase ? (scan_node+11'd1) : father_addr;

    always @(posedge clk) begin
        if (rst_n && flag_we)
            flags[flag_wr_addr] <= flag_wr_data;

        if (state == FLAG_REQ) begin
            flag_left <= flags[flag_addr_a];
            flag_right <= flags[flag_addr_b];
        end
    end

    // Stream/RAM transfers
    reg [10:0] xfer_node;
    reg [3:0] xfer_word;
    reg xfer_list;
    reg [31:0] xfer_data;

    // Hash transaction registers
    reg [10:0] hash_source, hash_dest;
    reg [15:0] hash_msg, hash_out;
    reg [15:0] hash_read_len, hash_salt_len;
    reg [15:0] hash_dsc;

    reg [10:0] hash_rd_node, hash_wr_node;
    reg [3:0] hash_rd_word, hash_wr_word;
    reg [15:0] bytes_left, salt_left;
    reg [5:0] hash_words_left;

    reg [1:0] byte_in, byte_out;
    reg [31:0] in_shift, out_shift;
    reg [511:0] salt_shift;
    reg hash_done_seen;

    assign busy = (state != IDLE);
    assign challenge_ready = (state == CHALLENGE);

    assign in_ready =
        ((state == X_IN) && mem_wr_ready)
        || ((state == PAD) && op_reg[0]
            && payload_used < target_words);

    assign out_valid =
        (state == X_OUT)
        || ((state == PAD) && !op_reg[0]
            && payload_used < target_words);

    assign out_data =
        (state == PAD) ? 32'd0 : xfer_data;

    assign out_node =
        (state == PAD) ? 11'h7ff : xfer_node;

    assign out_word = xfer_word;

    // op[1] = 0: seed bank, op[1] = 1: hash bank
    assign mem_wr_bank = op_reg[1];
    assign mem_rd_bank = op_reg[1];

    assign mem_wr_valid =
        ((state == X_IN) && in_valid)
        || (state == H_WRITE);

    assign mem_wr_node =
        (state == H_WRITE) ? hash_wr_node : xfer_node;

    assign mem_wr_word =
        (state == H_WRITE) ? hash_wr_word : xfer_word;

    assign mem_wr_data =
        (state == H_WRITE) ? out_shift : in_data;

    assign mem_rd_valid =
        (state == X_READ) || (state == H_READ);

    assign mem_rd_node =
        (state == H_READ) ? hash_rd_node : xfer_node;

    assign mem_rd_word =
        (state == H_READ) ? hash_rd_word : xfer_word;

    assign mem_rsp_ready =
        (state == X_RSP) || (state == H_RSP);

    assign shake_start =
        (state == H_START) && !shake_busy;

    assign shake_mode = (seed_bytes != 6'd16);
    assign shake_msg_len = hash_msg;
    assign shake_out_len = hash_out;
    assign shake_dsc = hash_dsc;

    assign shake_in_valid =
        (state == H_ABSORB) || (state == H_SALT);

    assign shake_in_data =
        (state == H_SALT) ? salt_shift[7:0]
                          : in_shift[7:0];

    assign shake_out_ready = (state == H_SQUEEZE);

    task finish_bad;
        begin
            error <= 1;
            done <= 1;
            state <= IDLE;
        end
    endtask

    task finish_good;
        begin
            done <= 1;
            state <= IDLE;
        end
    endtask

    task transfer_node;
        input [10:0] node;
        input result_only;
        begin
            if (!result_only &&
                published_count >= slots_reg) begin
                finish_bad;
            end else begin
                xfer_node <= node;
                xfer_word <= 0;
                xfer_list <= !result_only;

                if (!result_only && op_reg[0])
                    state <= X_IN;
                else
                    state <= X_READ;
            end
        end
    endtask

    task launch_hash;
        input [10:0] src, dst;
        input [15:0] msg_len, out_len;
        input [15:0] rd_len, slen, dsc;
        begin
            hash_source <= src;
            hash_dest <= dst;
            hash_msg <= msg_len;
            hash_out <= out_len;
            hash_read_len <= rd_len;
            hash_salt_len <= slen;
            hash_dsc <= dsc;
            state <= H_START;
        end
    endtask

    task launch_pair_hash;
        begin
            launch_hash(
                scan_node, father_addr,
                2*node_bytes, node_bytes,
                2*node_bytes, 0, 16'h8000
            );
        end
    endtask

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            phase <= P_AND;
            op_reg <= 0;
            profile_reg <= 0;
            salt_reg <= 0;
            declared_words <= 0;

            fast_reg <= 0;
            t_reg <= 0;
            nodes_reg <= 0;
            weight_target <= 0;
            weight_count <= 0;
            slots_reg <= 0;
            scan_node <= 0;

            seed_bytes <= 0;
            node_bytes <= 0;
            node_words <= 0;

            target_words <= 0;
            payload_used <= 0;
            pad_bad <= 0;
            published_count <= 0;

            xfer_node <= 0;
            xfer_word <= 0;
            xfer_list <= 0;
            xfer_data <= 0;

            hash_source <= 0;
            hash_dest <= 0;
            hash_msg <= 0;
            hash_out <= 0;
            hash_read_len <= 0;
            hash_salt_len <= 0;
            hash_dsc <= 0;

            hash_rd_node <= 0;
            hash_wr_node <= 0;
            hash_rd_word <= 0;
            hash_wr_word <= 0;
            bytes_left <= 0;
            salt_left <= 0;
            hash_words_left <= 0;

            byte_in <= 0;
            byte_out <= 0;
            in_shift <= 0;
            out_shift <= 0;
            salt_shift <= 0;
            hash_done_seen <= 0;

            done <= 0;
            error <= 0;

        end else begin
            done <= 0;

            if (shake_done)
                hash_done_seen <= 1;

            if (busy &&
                (mem_wr_error ||
                 (mem_rsp_valid && mem_rsp_error) ||
                 ((state >= H_READ) && shake_error))) begin

                finish_bad;

            end else begin
                case (state)

                IDLE: begin
                    if (start) begin
                        op_reg <= op;
                        profile_reg <= profile;
                        salt_reg <= salt;
                        declared_words <= payload_words;

                        scan_node <= 0;
                        weight_count <= 0;
                        published_count <= 0;
                        payload_used <= 0;
                        pad_bad <= 0;
                        error <= 0;

                        state <= CONFIG;
                    end
                end

                CONFIG: begin
                    if (!cfg_valid ||
                        cfg_nodes > 1663 ||
                        cfg_slots == 0 ||
                        cfg_weight == 0 ||
                        cfg_weight >= cfg_t) begin

                        finish_bad;

                    end else if (
                        declared_words !=
                        (op_reg[0]
                         ? (op_reg[1] ? cfg_hash_payload
                                      : cfg_seed_payload)
                         : 16'd0)) begin

                        finish_bad;

                    end else begin
                        fast_reg <= cfg_fast;
                        t_reg <= cfg_t;
                        nodes_reg <= cfg_nodes;
                        weight_target <= cfg_weight;
                        slots_reg <= cfg_slots;

                        seed_bytes <= cfg_seed_bytes;

                        node_bytes <= op_reg[1]
                            ? {cfg_seed_bytes,1'b0}
                            : {1'b0,cfg_seed_bytes};

                        node_words <= op_reg[1]
                            ? cfg_seed_bytes >> 1
                            : cfg_seed_bytes >> 2;

                        target_words <= op_reg[1]
                            ? cfg_hash_payload
                            : cfg_seed_payload;

                        state <= CHALLENGE;
                    end
                end

                CHALLENGE: begin
                    if (challenge_valid) begin
                        if (challenge_bit)
                            weight_count <= weight_count+1'b1;

                        if (scan_node == t_reg-1'b1)
                            state <= CHECK_W;
                        else
                            scan_node <= scan_node+1'b1;
                    end
                end

                CHECK_W: begin
                    if (weight_count != weight_target) begin

                        finish_bad;

                    end else begin
                        if (fast_reg) begin
                            phase <= P_FAST_LIST;
                            scan_node <= 0;
                        end else begin
                            phase <= op_reg[1]
                                   ? P_HASH_LIST : P_AND;
                            scan_node <= nodes_reg-11'd2;
                        end

                        state <= FLAG_REQ;
                    end
                end

                FLAG_REQ:
                    state <= FLAG_USE;

                FLAG_USE: begin
                    case (phase)

                    P_AND:
                        state <= ADVANCE;

                    P_SEED_LIST: begin
                        if (flag_left && !flag_right)
                            transfer_node(scan_node, 0);
                        else
                            state <= ADVANCE;
                    end

                    P_SEED_EXPAND: begin
                        if (flag_left && has_child) begin
                            launch_hash(
                                scan_node, first_child,
                                3*node_bytes, 2*node_bytes,
                                node_bytes, 2*node_bytes,
                                {5'd0,scan_node}
                            );
                        end else
                            state <= ADVANCE;
                    end

                    P_HASH_LIST: begin
                        if (!flag_left && !flag_right) begin
                            state <= ADVANCE;
                        end else if (flag_left != flag_right) begin
                            transfer_node(
                                flag_left
                                ? scan_node+11'd1
                                : scan_node, 0
                            );
                        end else if (op_reg[0]) begin
                            launch_pair_hash;
                        end else
                            state <= ADVANCE;
                    end

                    P_FAST_LIST: begin
                        if (flag_left)
                            transfer_node(leaf_addr, 0);
                        else
                            state <= ADVANCE;
                    end

                    P_SEED_OUT: begin
                        if (flag_left)
                            transfer_node(leaf_addr, 1);
                        else
                            state <= ADVANCE;
                    end

                    P_FAST_HASH: begin
                        launch_hash(
                            fast_child, fast_parent,
                            fast_msg_len, node_bytes,
                            fast_msg_len, 0, 16'h8000
                        );
                    end

                    P_ROOT_OUT:
                        transfer_node(11'd0, 1);

                    default:
                        finish_bad;

                    endcase
                end

                ADVANCE: begin
                    case (phase)

                    P_AND: begin
                        if (scan_node == 1) begin
                            phase <= P_SEED_LIST;
                            scan_node <= 1;
                        end else
                            scan_node <= scan_node-11'd2;

                        state <= FLAG_REQ;
                    end

                    P_HASH_LIST: begin
                        if (scan_node == 1)
                            state <= PAD;
                        else begin
                            scan_node <= scan_node-11'd2;
                            state <= FLAG_REQ;
                        end
                    end

                    P_SEED_LIST: begin
                        if (scan_node == nodes_reg-1'b1)
                            state <= PAD;
                        else begin
                            scan_node <= scan_node+1'b1;
                            state <= FLAG_REQ;
                        end
                    end

                    P_SEED_EXPAND: begin
                        if (scan_node == nodes_reg-1'b1) begin
                            phase <= P_SEED_OUT;
                            scan_node <= 0;
                        end else
                            scan_node <= scan_node+1'b1;

                        state <= FLAG_REQ;
                    end

                    P_FAST_LIST: begin
                        if (scan_node == t_reg-1'b1)
                            state <= PAD;
                        else begin
                            scan_node <= scan_node+1'b1;
                            state <= FLAG_REQ;
                        end
                    end

                    P_SEED_OUT: begin
                        if (scan_node == t_reg-1'b1)
                            finish_good;
                        else begin
                            scan_node <= scan_node+1'b1;
                            state <= FLAG_REQ;
                        end
                    end

                    P_FAST_HASH: begin
                        if (scan_node == 4) begin
                            phase <= P_ROOT_OUT;
                            scan_node <= 0;
                        end else
                            scan_node <= scan_node+1'b1;

                        state <= FLAG_REQ;
                    end

                    P_ROOT_OUT:
                        finish_good;

                    default:
                        finish_bad;

                    endcase
                end

                X_IN: begin
                    if (in_valid && in_ready) begin
                        payload_used <= payload_used+1'b1;

                        if (xfer_word == node_words-1'b1)
                            state <= X_DONE;
                        else
                            xfer_word <= xfer_word+1'b1;
                    end
                end

                X_READ: begin
                    if (mem_rd_ready)
                        state <= X_RSP;
                end

                X_RSP: begin
                    if (mem_rsp_valid) begin
                        xfer_data <= mem_rsp_data;
                        state <= X_OUT;
                    end
                end

                X_OUT: begin
                    if (out_ready) begin
                        if (xfer_list)
                            payload_used <= payload_used+1'b1;

                        if (xfer_word == node_words-1'b1)
                            state <= X_DONE;
                        else begin
                            xfer_word <= xfer_word+1'b1;
                            state <= X_READ;
                        end
                    end
                end

                X_DONE: begin
                    if (xfer_list)
                        published_count <= published_count+1'b1;

                    if (phase == P_HASH_LIST && op_reg[0])
                        launch_pair_hash;
                    else
                        state <= ADVANCE;
                end

                PAD: begin
                    if (payload_used == target_words) begin

                        if (pad_bad)
                            finish_bad;
                        else if (!op_reg[0])
                            finish_good;
                        else begin
                            scan_node <= 0;

                            if (!op_reg[1]) begin
                                if (fast_reg)
                                    phase <= P_SEED_OUT;
                                else begin
                                    phase <= P_SEED_EXPAND;
                                    scan_node <= 1;
                                end
                            end else begin
                                phase <= fast_reg
                                         ? P_FAST_HASH
                                         : P_ROOT_OUT;
                            end

                            state <= FLAG_REQ;
                        end

                    end else if (
                        (op_reg[0] && in_valid && in_ready)
                        || (!op_reg[0] && out_valid && out_ready)
                    ) begin

                        payload_used <= payload_used+1'b1;

                        if (op_reg[0] && in_data != 0)
                            pad_bad <= 1;
                    end
                end

                H_START: begin
                    if (shake_start) begin
                        hash_rd_node <= hash_source;
                        hash_wr_node <= hash_dest;
                        hash_rd_word <= 0;
                        hash_wr_word <= 0;

                        bytes_left <= hash_read_len;
                        salt_left <= hash_salt_len;
                        salt_shift <= salt_reg;

                        hash_words_left <= hash_out >> 2;

                        byte_in <= 0;
                        byte_out <= 0;
                        out_shift <= 0;
                        hash_done_seen <= 0;

                        state <= H_READ;
                    end
                end

                H_READ: begin
                    if (mem_rd_ready)
                        state <= H_RSP;
                end

                H_RSP: begin
                    if (mem_rsp_valid) begin
                        in_shift <= mem_rsp_data;
                        byte_in <= 0;
                        state <= H_ABSORB;
                    end
                end

                H_ABSORB: begin
                    if (shake_in_ready) begin
                        in_shift <= in_shift >> 8;
                        bytes_left <= bytes_left-1'b1;

                        if (bytes_left == 1) begin
                            state <= (salt_left != 0)
                                     ? H_SALT : H_SQUEEZE;
                        end else if (byte_in == 3) begin

                            if (hash_rd_word ==
                                node_words-1'b1) begin
                                hash_rd_word <= 0;
                                hash_rd_node <= hash_rd_node+1'b1;
                            end else
                                hash_rd_word <= hash_rd_word+1'b1;

                            state <= H_READ;

                        end else
                            byte_in <= byte_in+1'b1;
                    end
                end

                H_SALT: begin
                    if (shake_in_ready) begin
                        salt_shift <= salt_shift >> 8;
                        salt_left <= salt_left-1'b1;

                        if (salt_left == 1)
                            state <= H_SQUEEZE;
                    end
                end

                H_SQUEEZE: begin
                    if (shake_out_valid) begin
                        out_shift <= {
                            shake_out_data,
                            out_shift[31:8]
                        };

                        if (byte_out == 3) begin
                            byte_out <= 0;
                            state <= H_WRITE;
                        end else
                            byte_out <= byte_out+1'b1;
                    end
                end

                H_WRITE: begin
                    if (mem_wr_ready) begin
                        hash_words_left <= hash_words_left-1'b1;

                        if (hash_words_left == 1) begin
                            state <= H_WAIT;
                        end else begin
                            if (hash_wr_word ==
                                node_words-1'b1) begin
                                hash_wr_word <= 0;
                                hash_wr_node <= hash_wr_node+1'b1;
                            end else
                                hash_wr_word <= hash_wr_word+1'b1;

                            state <= H_SQUEEZE;
                        end
                    end
                end

                H_WAIT: begin
                    if (hash_done_seen || shake_done)
                        state <= ADVANCE;
                end

                default:
                    finish_bad;

                endcase
            end
        end
    end
endmodule
