module cross_seed_tree_ctrl (
    input wire clk,
    input wire rst_n,

    input wire start,
    input wire [4:0] profile,

    input wire [7:0] in_data,
    input wire in_valid,
    output wire in_ready,

    output wire [31:0] out_data,
    output wire [9:0] out_leaf,
    output wire [3:0] out_word,
    output wire out_valid,
    input wire out_ready,

    output wire busy,
    output reg done,
    output reg error,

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

    localparam IDLE       = 4'd0;
    localparam LOAD_INPUT = 4'd1;
    localparam ROOT_WRITE = 4'd2;
    localparam JOB_FETCH  = 4'd3;
    localparam P_READ_REQ = 4'd4;
    localparam P_READ_RSP = 4'd5;
    localparam SHA_START  = 4'd6;
    localparam SHA_INPUT  = 4'd7;
    localparam SHA_OUTPUT = 4'd8;
    localparam CHILD_WR   = 4'd9;
    localparam SHA_WAIT   = 4'd10;
    localparam LEAF_GROUP = 4'd11;
    localparam L_READ_REQ = 4'd12;
    localparam L_READ_RSP = 4'd13;
    localparam LEAF_OUT   = 4'd14;
    localparam FAULT      = 4'd15;

    reg [3:0] state;
    reg [4:0] profile_reg;
    reg [5:0] seed_bytes;
    reg [9:0] rounds;

    reg [255:0] root_buf;
    reg [511:0] salt_buf;
    reg [255:0] parent_buf;

    reg [6:0] input_pos;
    reg [3:0] step;

    wire cfg_valid;
    wire [5:0] cfg_seed_bytes;
    wire [9:0] cfg_t;
    wire [10:0] cfg_nodes;

    wire job_valid;
    wire [10:0] job_parent;
    wire [10:0] job_parent_count;
    wire [10:0] job_child;
    wire [9:0] job_fanout;
    wire [15:0] job_output_len;

    wire leaf_valid;
    wire [10:0] leaf_base;
    wire [10:0] leaf_count;

    cross_seed_layout u_layout (
        .profile((state == IDLE) ? profile : profile_reg),
        .step(step),

        .cfg_valid(cfg_valid),
        .cfg_seed_bytes(cfg_seed_bytes),
        .cfg_t(cfg_t),
        .cfg_nodes(cfg_nodes),

        .job_valid(job_valid),
        .parent_base(job_parent),
        .parent_count(job_parent_count),
        .child_base(job_child),
        .fanout(job_fanout),
        .job_out_len(job_output_len),

        .leaf_valid(leaf_valid),
        .leaf_base(leaf_base),
        .leaf_count(leaf_count)
    );

    reg [10:0] parent_node;
    reg [10:0] child_node;
    reg [10:0] parents_left;

    reg [9:0] fanout_reg;
    reg [9:0] children_left;
    reg [15:0] output_len_reg;

    reg [10:0] leaf_node;
    reg [10:0] leaves_left;
    reg [9:0] round_index;

    reg [3:0] word_index;
    reg [1:0] pack_byte;

    reg [31:0] pack_word;
    reg [31:0] read_word;

    reg shake_done_seen;

    wire [3:0] last_word;
    wire [6:0] total_input_bytes;

    assign last_word = seed_bytes[5:2] - 4'd1;

    assign total_input_bytes =
        {1'b0, seed_bytes} +
        ({1'b0, seed_bytes} << 1);

    assign busy = (state != IDLE);

    assign in_ready =
        rst_n && (state == LOAD_INPUT);

    assign out_valid =
        rst_n && (state == LEAF_OUT);

    assign out_data = read_word;
    assign out_leaf = round_index;
    assign out_word = word_index;

    assign mem_wr_bank = 1'b0;
    assign mem_rd_bank = 1'b0;

    assign mem_wr_valid =
        rst_n &&
        ((state == ROOT_WRITE) || (state == CHILD_WR));

    assign mem_wr_node =
        (state == ROOT_WRITE) ? 11'd0 : child_node;

    assign mem_wr_word = word_index;

    assign mem_wr_data =
        (state == ROOT_WRITE)
        ? root_buf[32*word_index +: 32]
        : pack_word;

    assign mem_rd_valid =
        rst_n &&
        ((state == P_READ_REQ) || (state == L_READ_REQ));

    assign mem_rd_node =
        (state == P_READ_REQ) ? parent_node : leaf_node;

    assign mem_rd_word = word_index;

    assign mem_rsp_ready =
        rst_n &&
        ((state == P_READ_RSP) || (state == L_READ_RSP));

    assign shake_start =
        rst_n && (state == SHA_START) && !shake_busy;

    assign shake_mode = (seed_bytes != 6'd16);
    assign shake_msg_len = {9'd0, total_input_bytes};
    assign shake_out_len = output_len_reg;
    assign shake_dsc = {5'd0, parent_node};

    assign shake_in_valid =
        rst_n && (state == SHA_INPUT);

    assign shake_in_data =
        (input_pos < seed_bytes)
        ? parent_buf[8*input_pos +: 8]
        : salt_buf[8*(input_pos-seed_bytes) +: 8];

    assign shake_out_ready =
        rst_n && (state == SHA_OUTPUT);

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            state <= IDLE;
            done <= 0;
            error <= 0;

            profile_reg <= 0;
            seed_bytes <= 0;
            rounds <= 0;

            root_buf <= 0;
            salt_buf <= 0;
            parent_buf <= 0;

            input_pos <= 0;
            step <= 0;

            parent_node <= 0;
            child_node <= 0;
            parents_left <= 0;

            fanout_reg <= 0;
            children_left <= 0;
            output_len_reg <= 0;

            leaf_node <= 0;
            leaves_left <= 0;
            round_index <= 0;

            word_index <= 0;
            pack_byte <= 0;
            pack_word <= 0;
            read_word <= 0;

            shake_done_seen <= 0;

        end else begin

            done <= 0;

            if (shake_done)
                shake_done_seen <= 1;

            if ((state != IDLE) &&
                (state != FAULT) &&
                (mem_wr_error ||
                 (shake_error &&
                  ((state == SHA_INPUT) ||
                   (state == SHA_OUTPUT) ||
                   (state == CHILD_WR) ||
                   (state == SHA_WAIT))))) begin

                done <= 1;
                error <= 1;
                state <= FAULT;

            end else begin

                case (state)

                    IDLE: begin
                        if (start) begin
                            error <= 0;

                            if (cfg_valid) begin
                                profile_reg <= profile;
                                seed_bytes <= cfg_seed_bytes;
                                rounds <= cfg_t;

                                input_pos <= 0;
                                word_index <= 0;
                                round_index <= 0;
                                step <= 0;

                                shake_done_seen <= 0;
                                state <= LOAD_INPUT;
                            end else begin
                                done <= 1;
                                error <= 1;
                            end
                        end
                    end

                    LOAD_INPUT: begin
                        if (in_valid && in_ready) begin

                            if (input_pos < seed_bytes)
                                root_buf[8*input_pos +: 8]
                                    <= in_data;
                            else
                                salt_buf[
                                    8*(input_pos-seed_bytes)
                                    +: 8
                                ] <= in_data;

                            if (input_pos ==
                                total_input_bytes - 1) begin
                                word_index <= 0;
                                state <= ROOT_WRITE;
                            end else begin
                                input_pos <= input_pos + 1;
                            end
                        end
                    end

                    ROOT_WRITE: begin
                        if (mem_wr_valid && mem_wr_ready) begin
                            if (word_index == last_word) begin
                                word_index <= 0;
                                state <= JOB_FETCH;
                            end else begin
                                word_index <= word_index + 1;
                            end
                        end
                    end

                    JOB_FETCH: begin
                        if (job_valid) begin

                            parent_node <= job_parent;
                            child_node <= job_child;
                            parents_left <= job_parent_count;

                            fanout_reg <= job_fanout;
                            output_len_reg <= job_output_len;

                            word_index <= 0;
                            state <= P_READ_REQ;

                        end else begin

                            step <= 0;
                            round_index <= 0;
                            state <= LEAF_GROUP;

                        end
                    end

                    P_READ_REQ: begin
                        if (mem_rd_valid && mem_rd_ready)
                            state <= P_READ_RSP;
                    end

                    P_READ_RSP: begin
                        if (mem_rsp_valid && mem_rsp_ready) begin

                            if (mem_rsp_error) begin
                                done <= 1;
                                error <= 1;
                                state <= FAULT;
                            end else begin

                                parent_buf[
                                    32*word_index +: 32
                                ] <= mem_rsp_data;

                                if (word_index == last_word) begin
                                    word_index <= 0;
                                    state <= SHA_START;
                                end else begin
                                    word_index <= word_index + 1;
                                    state <= P_READ_REQ;
                                end
                            end
                        end
                    end

                    SHA_START: begin
                        if (!shake_busy) begin
                            input_pos <= 0;
                            word_index <= 0;
                            pack_byte <= 0;

                            children_left <= fanout_reg;

                            shake_done_seen <= 0;
                            state <= SHA_INPUT;
                        end
                    end

                    SHA_INPUT: begin
                        if (shake_in_valid && shake_in_ready) begin
                            if (input_pos ==
                                total_input_bytes - 1) begin
                                state <= SHA_OUTPUT;
                            end else begin
                                input_pos <= input_pos + 1;
                            end
                        end
                    end

                    SHA_OUTPUT: begin
                        if (shake_out_valid &&
                            shake_out_ready) begin

                            pack_word[8*pack_byte +: 8]
                                <= shake_out_data;

                            if (pack_byte == 3) begin
                                pack_byte <= 0;
                                state <= CHILD_WR;
                            end else begin
                                pack_byte <= pack_byte + 1;
                            end
                        end
                    end

                    CHILD_WR: begin
                        if (mem_wr_valid && mem_wr_ready) begin

                            if (word_index == last_word) begin

                                word_index <= 0;
                                child_node <= child_node + 1;
                                children_left <= children_left - 1;

                                if (children_left == 1)
                                    state <= SHA_WAIT;
                                else
                                    state <= SHA_OUTPUT;

                            end else begin

                                word_index <= word_index + 1;
                                state <= SHA_OUTPUT;

                            end
                        end
                    end

                    SHA_WAIT: begin
                        if ((shake_done_seen || shake_done) &&
                            !shake_busy) begin

                            if (parents_left == 1) begin

                                step <= step + 1;
                                state <= JOB_FETCH;

                            end else begin

                                parents_left <= parents_left - 1;
                                parent_node <= parent_node + 1;

                                word_index <= 0;
                                state <= P_READ_REQ;

                            end
                        end
                    end

                    LEAF_GROUP: begin

                        if (leaf_valid) begin

                            leaf_node <= leaf_base;
                            leaves_left <= leaf_count;

                            word_index <= 0;
                            state <= L_READ_REQ;

                        end else begin

                            done <= 1;

                            if (round_index != rounds) begin
                                error <= 1;
                                state <= FAULT;
                            end else begin
                                state <= IDLE;
                            end
                        end
                    end

                    L_READ_REQ: begin
                        if (mem_rd_valid && mem_rd_ready)
                            state <= L_READ_RSP;
                    end

                    L_READ_RSP: begin
                        if (mem_rsp_valid && mem_rsp_ready) begin

                            if (mem_rsp_error) begin

                                done <= 1;
                                error <= 1;
                                state <= FAULT;

                            end else begin

                                read_word <= mem_rsp_data;
                                state <= LEAF_OUT;

                            end
                        end
                    end

                    LEAF_OUT: begin
                        if (out_valid && out_ready) begin

                            if (word_index == last_word) begin

                                word_index <= 0;
                                round_index <= round_index + 1;

                                if (leaves_left == 1) begin

                                    step <= step + 1;
                                    state <= LEAF_GROUP;

                                end else begin

                                    leaves_left <= leaves_left - 1;
                                    leaf_node <= leaf_node + 1;
                                    state <= L_READ_REQ;

                                end
                            end else begin

                                word_index <= word_index + 1;
                                state <= L_READ_REQ;

                            end
                        end
                    end

                    FAULT: begin
                        state <= FAULT;
                    end

                    default: begin
                        done <= 1;
                        error <= 1;
                        state <= FAULT;
                    end

                endcase
            end
        end
    end

endmodule
