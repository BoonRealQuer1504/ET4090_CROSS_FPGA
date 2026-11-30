module cross_merkle_tree_ctrl (
    input wire clk,
    input wire rst_n,
    input wire start,
    input wire [4:0] profile,

    input wire [31:0] in_data,
    input wire in_valid,
    output wire in_ready,

    output reg [31:0] out_data,
    output reg [3:0] out_word,
    output wire out_valid,
    input wire out_ready,

    output wire busy,
    output reg done,
    output reg error,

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

    // Shared SHAKE + domain separation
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
    localparam CONFIG     = 4'd1;
    localparam LEAF_DESC  = 4'd2;
    localparam LEAF_WRITE = 4'd3;
    localparam JOB_DESC   = 4'd4;
    localparam HASH_START = 4'd5;
    localparam READ_REQ   = 4'd6;
    localparam READ_RSP   = 4'd7;
    localparam ABSORB     = 4'd8;
    localparam SQUEEZE    = 4'd9;
    localparam HASH_WRITE = 4'd10;
    localparam HASH_WAIT  = 4'd11;
    localparam ROOT_REQ   = 4'd12;
    localparam ROOT_RSP   = 4'd13;
    localparam ROOT_OUT   = 4'd14;

    reg [3:0] state;
    reg [4:0] profile_reg;
    reg [3:0] leaf_step, job_step;

    // Layout outputs
    wire cfg_valid;
    wire [9:0] cfg_t;
    wire [10:0] cfg_nodes;
    wire [6:0] cfg_digest_bytes;

    wire leaf_valid;
    wire [10:0] leaf_base, leaf_count;

    wire job_valid;
    wire [10:0] parent_base, parent_count;
    wire [10:0] child_base, fanout;
    wire descending;
    wire [15:0] job_msg_len;

    cross_merkle_layout u_layout (
        .profile(profile_reg),
        .leaf_step(leaf_step),
        .job_step(job_step),
        .cfg_valid(cfg_valid),
        .cfg_t(cfg_t),
        .cfg_nodes(cfg_nodes),
        .cfg_digest_bytes(cfg_digest_bytes),
        .leaf_valid(leaf_valid),
        .leaf_base(leaf_base),
        .leaf_count(leaf_count),
        .job_valid(job_valid),
        .parent_base(parent_base),
        .parent_count(parent_count),
        .child_base(child_base),
        .fanout(fanout),
        .descending(descending),
        .job_msg_len(job_msg_len)
    );

    reg [6:0] digest_len;
    reg [4:0] digest_words;
    reg [10:0] leaf_loaded;
    reg [10:0] leaf_node, leaves_left;
    reg [3:0] leaf_word;

    reg [10:0] parent_node, parents_left;
    reg [10:0] child_first, child_node;
    reg [10:0] fanout_reg;
    reg descending_reg;
    reg [15:0] msg_len_reg, bytes_left;

    reg [3:0] child_word, hash_word;
    reg [1:0] in_byte, out_byte;
    reg [31:0] in_shift, out_shift;
    reg hash_done_seen;

    assign busy = (state != IDLE);

    assign in_ready =
        (state == LEAF_WRITE) && mem_wr_ready;

    assign out_valid = (state == ROOT_OUT);

    // Hash-bank access only
    assign mem_wr_bank = 1'b1;
    assign mem_rd_bank = 1'b1;

    assign mem_wr_valid =
        ((state == LEAF_WRITE) && in_valid)
        || (state == HASH_WRITE);

    assign mem_wr_node =
        (state == LEAF_WRITE) ? leaf_node : parent_node;

    assign mem_wr_word =
        (state == LEAF_WRITE) ? leaf_word : hash_word;

    assign mem_wr_data =
        (state == LEAF_WRITE) ? in_data : out_shift;

    assign mem_rd_valid =
        (state == READ_REQ) || (state == ROOT_REQ);

    assign mem_rd_node =
        (state == ROOT_REQ) ? 11'd0 : child_node;

    assign mem_rd_word =
        (state == ROOT_REQ) ? out_word : child_word;

    assign mem_rsp_ready =
        (state == READ_RSP) || (state == ROOT_RSP);

    // CROSS Hash(M) = SHAKE(M || 00 80)
    assign shake_start =
        (state == HASH_START) && !shake_busy;

    assign shake_mode = (digest_len != 7'd32);
    assign shake_dsc = 16'h8000;
    assign shake_msg_len = msg_len_reg;
    assign shake_out_len = {9'd0, digest_len};

    assign shake_in_valid = (state == ABSORB);
    assign shake_in_data = in_shift[7:0];

    assign shake_out_ready = (state == SQUEEZE);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            profile_reg <= 0;
            leaf_step <= 0;
            job_step <= 0;
            digest_len <= 0;
            digest_words <= 0;

            leaf_loaded <= 0;
            leaf_node <= 0;
            leaves_left <= 0;
            leaf_word <= 0;

            parent_node <= 0;
            parents_left <= 0;
            child_first <= 0;
            child_node <= 0;
            fanout_reg <= 0;
            descending_reg <= 0;

            msg_len_reg <= 0;
            bytes_left <= 0;
            child_word <= 0;
            hash_word <= 0;
            in_byte <= 0;
            out_byte <= 0;
            in_shift <= 0;
            out_shift <= 0;
            hash_done_seen <= 0;

            out_data <= 0;
            out_word <= 0;
            done <= 0;
            error <= 0;
        end else begin
            done <= 0;

            if (shake_done)
                hash_done_seen <= 1;

            if (busy &&
                (mem_wr_error ||
                 (mem_rsp_valid && mem_rsp_error) ||
                 ((state >= READ_REQ) &&
                  (state <= HASH_WAIT) && shake_error))) begin
                state <= IDLE;
                error <= 1;
                done <= 1;
            end else begin
                case (state)

                    IDLE: begin
                        if (start) begin
                            profile_reg <= profile;
                            error <= 0;
                            leaf_step <= 0;
                            job_step <= 0;
                            leaf_loaded <= 0;
                            out_word <= 0;
                            state <= CONFIG;
                        end
                    end

                    CONFIG: begin
                        if (!cfg_valid ||
                            cfg_nodes > 1663 ||
                            cfg_t == 0 ||
                            (cfg_digest_bytes != 32 &&
                             cfg_digest_bytes != 48 &&
                             cfg_digest_bytes != 64)) begin
                            error <= 1;
                            done <= 1;
                            state <= IDLE;
                        end else begin
                            digest_len <= cfg_digest_bytes;
                            digest_words <=
                                cfg_digest_bytes >> 2;
                            state <= LEAF_DESC;
                        end
                    end

                    LEAF_DESC: begin
                        if (leaf_valid) begin
                            leaf_node <= leaf_base;
                            leaves_left <= leaf_count;
                            leaf_word <= 0;
                            state <= LEAF_WRITE;
                        end else if (leaf_loaded == cfg_t) begin
                            job_step <= 0;
                            state <= JOB_DESC;
                        end else begin
                            error <= 1;
                            done <= 1;
                            state <= IDLE;
                        end
                    end

                    LEAF_WRITE: begin
                        if (in_valid && in_ready) begin
                            if (leaf_word ==
                                digest_words - 1'b1) begin

                                leaf_loaded <= leaf_loaded + 1'b1;
                                leaf_word <= 0;

                                if (leaves_left == 1) begin
                                    leaf_step <= leaf_step + 1'b1;
                                    state <= LEAF_DESC;
                                end else begin
                                    leaves_left <= leaves_left - 1'b1;
                                    leaf_node <= leaf_node + 1'b1;
                                end
                            end else begin
                                leaf_word <= leaf_word + 1'b1;
                            end
                        end
                    end

                    JOB_DESC: begin
                        if (job_valid) begin
                            parent_node <= parent_base;
                            parents_left <= parent_count;
                            child_first <= child_base;
                            fanout_reg <= fanout;
                            descending_reg <= descending;
                            msg_len_reg <= job_msg_len;
                            state <= HASH_START;
                        end else begin
                            out_word <= 0;
                            state <= ROOT_REQ;
                        end
                    end

                    HASH_START: begin
                        if (shake_start) begin
                            child_node <= child_first;
                            child_word <= 0;
                            bytes_left <= msg_len_reg;
                            hash_word <= 0;
                            in_byte <= 0;
                            out_byte <= 0;
                            out_shift <= 0;
                            hash_done_seen <= 0;
                            state <= READ_REQ;
                        end
                    end

                    READ_REQ: begin
                        if (mem_rd_ready)
                            state <= READ_RSP;
                    end

                    READ_RSP: begin
                        if (mem_rsp_valid) begin
                            in_shift <= mem_rsp_data;
                            in_byte <= 0;
                            state <= ABSORB;
                        end
                    end

                    ABSORB: begin
                        if (shake_in_ready) begin
                            in_shift <= in_shift >> 8;
                            bytes_left <= bytes_left - 1'b1;

                            if (bytes_left == 1) begin
                                out_byte <= 0;
                                state <= SQUEEZE;
                            end else if (in_byte == 3) begin
                                if (child_word ==
                                    digest_words - 1'b1) begin
                                    child_word <= 0;
                                    child_node <= child_node + 1'b1;
                                end else begin
                                    child_word <= child_word + 1'b1;
                                end

                                state <= READ_REQ;
                            end else begin
                                in_byte <= in_byte + 1'b1;
                            end
                        end
                    end

                    SQUEEZE: begin
                        if (shake_out_valid) begin
                            out_shift <= {
                                shake_out_data,
                                out_shift[31:8]
                            };

                            if (out_byte == 3) begin
                                out_byte <= 0;
                                state <= HASH_WRITE;
                            end else begin
                                out_byte <= out_byte + 1'b1;
                            end
                        end
                    end

                    HASH_WRITE: begin
                        if (mem_wr_ready) begin
                            if (hash_word ==
                                digest_words - 1'b1) begin
                                state <= HASH_WAIT;
                            end else begin
                                hash_word <= hash_word + 1'b1;
                                state <= SQUEEZE;
                            end
                        end
                    end

                    HASH_WAIT: begin
                        if (hash_done_seen || shake_done) begin
                            if (parents_left == 1) begin
                                job_step <= job_step + 1'b1;
                                state <= JOB_DESC;
                            end else begin
                                parents_left <= parents_left - 1'b1;

                                if (descending_reg) begin
                                    parent_node <= parent_node - 1'b1;
                                    child_first <= child_first
                                                 - fanout_reg;
                                end else begin
                                    parent_node <= parent_node + 1'b1;
                                    child_first <= child_first
                                                 + fanout_reg;
                                end

                                state <= HASH_START;
                            end
                        end
                    end

                    ROOT_REQ: begin
                        if (mem_rd_ready)
                            state <= ROOT_RSP;
                    end

                    ROOT_RSP: begin
                        if (mem_rsp_valid) begin
                            out_data <= mem_rsp_data;
                            state <= ROOT_OUT;
                        end
                    end

                    ROOT_OUT: begin
                        if (out_ready) begin
                            if (out_word ==
                                digest_words - 1'b1) begin
                                done <= 1;
                                state <= IDLE;
                            end else begin
                                out_word <= out_word + 1'b1;
                                state <= ROOT_REQ;
                            end
                        end
                    end

                    default: begin
                        state <= IDLE;
                        error <= 1;
                        done <= 1;
                    end
                endcase
            end
        end
    end
endmodule
