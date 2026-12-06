module cross_vector_engine (
    input wire clk, rst_n,
    input wire start,
    input wire [2:0] cmd,
    input wire [4:0] profile,
    input wire [1:0] field_sel,
    input wire [7:0] length,
    input wire [8:0] in_a, in_b,
    input wire in_valid,
    output wire in_ready,

    output reg [8:0] out_data,
    output reg [7:0] out_index,
    output wire out_valid,
    input wire out_ready,

    output wire busy,
    output reg done, error,
    output reg v_loaded, w_loaded,

    output wire [1:0] arith_field, arith_op,
    output wire [8:0] arith_a, arith_b,
    input wire [8:0] arith_result,
    input wire arith_valid
);

localparam LOAD_V=0, LOAD_W=1, SYNDROME=2, EXPAND=3,
           EXP=4, ADD=5, SUB=6, MUL=7;

localparam IDLE=0, FEED=1, RD=2,
           MUL_REQ=3, MUL_WAIT=4, MUL_GET=5,
           ADD_REQ=6, ADD_WAIT=7, ADD_GET=8,
           TAIL_RD=9,
           VEC_REQ=11, VEC_WAIT=12, VEC_GET=13,
           OUT=14, COPY_RD=15, COPY_GET=16;

reg [4:0] state;
reg [2:0] op;
reg [1:0] field_reg;
reg [4:0] v_profile, w_profile;
reg [7:0] n_reg, rows, cols, len_reg, row_idx, col_idx;
reg [14:0] mat_addr, mat_count;
reg [7:0] idx;

reg [8:0] acc, product, a_reg, b_reg;
reg tail_add;

wire cfg_valid, cfg_pg;
wire [7:0] cfg_n, cfg_k, cfg_m;
wire [14:0] cfg_v_words, cfg_w_words;

cross_vector_profile u_cfg (
    .profile(profile),
    .valid(cfg_valid),
    .pg(cfg_pg),
    .n(cfg_n),
    .k(cfg_k),
    .m(cfg_m),
    .v_words(cfg_v_words),
    .w_words(cfg_w_words)
);

wire [8:0] modulus = field_reg==0 ? 9'd7 :
                     field_reg==1 ? 9'd127 : 9'd509;

wire operands_ok = (in_a < modulus) &&
                   ((op < ADD) || (in_b < modulus));

wire feed = in_valid && in_ready;

assign busy = state != IDLE;
assign in_ready = state == FEED;
assign out_valid = state == OUT;

wire [8:0] exp_value;

cross_exp_lut u_exp (
    .pg(field_reg==1),
    .exponent(in_a[6:0]),
    .value(exp_value)
);

// Row-major matrix storage.
// V: address 0.
// W: address 15150.

wire [8:0] mat_data, x_data;

wire [14:0] mat_base =
    op==EXPAND ? 15'd15150 : 15'd0;

cross_sdp_ram #(
    .DATA_WIDTH(9),
    .ADDR_WIDTH(15),
    .DEPTH(17934)
) u_matrix (
    .clk(clk),

    .wr_en(rst_n && feed && operands_ok &&
           (op==LOAD_V || op==LOAD_W)),

    .wr_addr(mat_addr),
    .wr_data(in_a),

    .rd_en(state==RD),
    .rd_addr(mat_addr),
    .rd_data(mat_data)
);

wire [7:0] x_rd_addr =
    state==TAIL_RD ? rows+col_idx : row_idx;

cross_sdp_ram #(
    .DATA_WIDTH(9),
    .ADDR_WIDTH(8),
    .DEPTH(251)
) u_vector (
    .clk(clk),

    .wr_en(rst_n && feed && operands_ok &&
           (op==SYNDROME || op==EXPAND)),

    .wr_addr(idx),
    .wr_data(in_a),

    .rd_en(state==RD ||
           state==TAIL_RD ||
           state==COPY_RD),

    .rd_addr(x_rd_addr),
    .rd_data(x_data)
);

// Existing arithmetic pipeline.

assign arith_field = field_reg;

assign arith_op =
    state==MUL_REQ ? 2'd2 :
    state==VEC_REQ ?
        (op==ADD ? 2'd0 :
         op==SUB ? 2'd1 : 2'd2) :
    2'd0;

assign arith_a =
    state==MUL_REQ ? x_data :
    state==VEC_REQ ? a_reg : acc;

assign arith_b =
    state==MUL_REQ ? mat_data :
    state==VEC_REQ ? b_reg :
    tail_add ? x_data : product;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state<=IDLE;
        done<=0;
        error<=0;

        v_loaded<=0;
        w_loaded<=0;
        v_profile<=0;
        w_profile<=0;

        op<=0;
        field_reg<=0;
        n_reg<=0;
        rows<=0;
        cols<=0;
        len_reg<=0;
        idx<=0;
        row_idx<=0;
        col_idx<=0;

        mat_addr<=0;
        mat_count<=0;

        acc<=0;
        product<=0;
        a_reg<=0;
        b_reg<=0;
        tail_add<=0;

        out_data<=0;
        out_index<=0;
    end else begin

        done<=0;
        error<=0;

        case (state)

        IDLE: if (start) begin
            op<=cmd;
            idx<=0;
            out_index<=0;
            acc<=0;
            row_idx<=0;
            col_idx<=0;
            tail_add<=0;
            n_reg<=cfg_n;

            if (cmd>=ADD) begin
                if (field_sel==3 ||
                    length==0 ||
                    length>251) begin

                    done<=1;
                    error<=1;

                end else begin
                    len_reg<=length;
                    field_reg<=field_sel;
                    state<=FEED;
                end

            end else if (
                !cfg_valid ||

                ((cmd==LOAD_W || cmd==EXPAND)
                  && !cfg_pg) ||

                (cmd==SYNDROME &&
                 (!v_loaded || v_profile!=profile)) ||

                (cmd==EXPAND &&
                 (!w_loaded || w_profile!=profile))
            ) begin

                done<=1;
                error<=1;

            end else begin

                field_reg <=
                    (cmd==LOAD_V || cmd==SYNDROME) ?
                    (cfg_pg ? 2'd2 : 2'd1) :
                    (cfg_pg ? 2'd1 : 2'd0);

                if (cmd==LOAD_V || cmd==SYNDROME) begin
                    rows<=cfg_k;
                    cols<=cfg_n-cfg_k;
                    mat_count<=cfg_v_words;
                    mat_addr<=0;
                    len_reg<=cfg_n;

                end else if (cmd==LOAD_W ||
                             cmd==EXPAND) begin

                    rows<=cfg_m;
                    cols<=cfg_n-cfg_m;
                    mat_count<=cfg_w_words;
                    mat_addr<=15150;
                    len_reg<=cfg_m;

                end else begin
                    len_reg<=cfg_n;
                end

                if (cmd==LOAD_V) begin
                    v_loaded<=0;
                    v_profile<=profile;
                end

                if (cmd==LOAD_W) begin
                    w_loaded<=0;
                    w_profile<=profile;
                end

                state<=FEED;
            end
        end

        FEED: if (feed) begin

            if (!operands_ok) begin
                done<=1;
                error<=1;
                state<=IDLE;

            end else if (op==LOAD_V || op==LOAD_W) begin

                if (mat_count==1) begin

                    if (op==LOAD_V)
                        v_loaded<=1;
                    else
                        w_loaded<=1;

                    done<=1;
                    state<=IDLE;

                end else begin

                    mat_addr<=mat_addr+1'b1;
                    mat_count<=mat_count-1'b1;

                end

            end else if (op==SYNDROME || op==EXPAND) begin

                if (idx==len_reg-1'b1)
                    state<=RD;
                else
                    idx<=idx+1'b1;

            end else if (op==EXP) begin

                out_data<=exp_value;
                state<=OUT;

            end else begin

                a_reg<=in_a;
                b_reg<=in_b;
                state<=VEC_REQ;

            end
        end

        RD: state<=MUL_REQ;

        MUL_REQ: state<=MUL_WAIT;

        MUL_WAIT: state<=MUL_GET;

        MUL_GET: if (!arith_valid) begin

            done<=1;
            error<=1;
            state<=IDLE;

        end else begin

            product<=arith_result;
            tail_add<=0;
            state<=ADD_REQ;

        end

        ADD_REQ: state<=ADD_WAIT;

        ADD_WAIT: state<=ADD_GET;

        ADD_GET: if (!arith_valid) begin

            done<=1;
            error<=1;
            state<=IDLE;

        end else begin

            acc<=arith_result;

            if (tail_add) begin

                out_data<=arith_result;
                state<=OUT;

            end else if (row_idx==rows-1'b1) begin

                if (op==SYNDROME) begin

                    state<=TAIL_RD;

                end else begin

                    out_data<=arith_result;
                    state<=OUT;

                end

            end else begin

                row_idx<=row_idx+1'b1;
                mat_addr<=mat_addr+{7'd0,cols};
                state<=RD;

            end
        end

        TAIL_RD: begin
            tail_add<=1;
            state<=ADD_REQ;
        end

        VEC_REQ: state<=VEC_WAIT;

        VEC_WAIT: state<=VEC_GET;

        VEC_GET: if (!arith_valid) begin

            done<=1;
            error<=1;
            state<=IDLE;

        end else begin

            out_data<=arith_result;
            state<=OUT;

        end

        COPY_RD: state<=COPY_GET;

        COPY_GET: begin
            out_data<=x_data;
            state<=OUT;
        end

        OUT: if (out_ready) begin

            if (op==SYNDROME || op==EXPAND) begin

                if ((op==SYNDROME &&
                     out_index==cols-1'b1) ||

                    (op==EXPAND &&
                     out_index==n_reg-1'b1)) begin

                    done<=1;
                    state<=IDLE;

                end else begin

                    out_index<=out_index+1'b1;

                    if (out_index < cols-1'b1) begin

                        col_idx<=col_idx+1'b1;
                        row_idx<=0;
                        acc<=0;
                        tail_add<=0;

                        mat_addr<=
                            mat_base+{7'd0,col_idx}+15'd1;

                        state<=RD;

                    end else begin

                        if (out_index==cols-1'b1)
                            row_idx<=0;
                        else
                            row_idx<=row_idx+1'b1;

                        state<=COPY_RD;

                    end
                end

            end else if (out_index==len_reg-1'b1) begin

                done<=1;
                state<=IDLE;

            end else begin

                out_index<=out_index+1'b1;
                state<=FEED;

            end
        end

        default: begin
            done<=1;
            error<=1;
            state<=IDLE;
        end

        endcase
    end
end

endmodule
