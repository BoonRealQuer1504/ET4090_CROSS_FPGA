module cross_p56_chall2 (
    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire [15:0] in_data,
    input wire in_valid,
    output wire in_ready,
    output reg [1:0] out_kind,
    output reg [17:0] out_index,
    output reg [8:0] out_data,
    output reg out_valid,
    input wire out_ready,
    output wire busy,
    output reg done,error
,
output wire  c_rst_n,
output wire  c_start,
output wire  c_mode_shake256,
output wire [17:0] c_msg_len,
output wire [15:0] c_out_len,
output wire [15:0] c_dsc,
output wire [7:0] c_in_data,
output wire  c_in_valid,
input wire  c_in_ready,
input wire [7:0] c_out_data,
input wire  c_out_valid,
output wire  c_out_ready,
input wire  c_busy,
input wire  c_done,
input wire  c_error
);

localparam IDLE=0,H_START=1,ALPHA=2,PAIR=3,
           MULT=4,ADD=5,REDUCE=6,Y_OUT=7,
           PACK=8,D1_FEED=9,H_OUT=10,
           C_START=11,C_RUN=12,ABORT=13;

reg [3:0] state;
reg [4:0] active_profile;

wire [9:0] t,w;
wire [7:0] n,b;
wire [15:0] budget;
wire [17:0] hash_len;

cross_sign_chall2_profile u_profile(
    active_profile,t,w,n,b,budget,hash_len
);

wire pg=active_profile>=9;
wire [8:0] p=pg?9'd509:9'd127;
wire [6:0] z=pg?7'd127:7'd7;
wire [4:0] pack_width=pg?5'd9:5'd7;

reg [9:0] round_id;
reg [7:0] elem,feed_idx,digest_idx;
reg [17:0] coeff_idx,packed_idx,hash_input_count;

reg [8:0] alpha,up,y_val;
reg [6:0] ep;
wire [8:0] exp_val;

cross_exp_lut u_exp(
    .pg(pg),
    .exponent(ep),
    .value(exp_val)
);

reg [17:0] product,add_val;
wire [6:0] mod127;
wire [8:0] mod509;

cross_mod127 u_mod127(
    .x(add_val[13:0]),
    .y(mod127)
);

cross_mod509 u_mod509(
    .x(add_val),
    .y(mod509)
);

reg [15:0] pack_buf;
reg [4:0] pack_bits;

wire pack_emit=
    (pack_bits>=8) ||
    ((elem==n)&&(pack_bits!=0));

reg [7:0] digest2[0:63];

reg abort_reset;
wire dp_rst_n=rst_n && !abort_reset;

wire c2_start=state==C_START;

wire c2_busy,c2_done,c2_error;
wire c2_in_ready,c2_valid,c2_bit;
wire [9:0] c2_index;

wire c2_xof_start,c2_xof_mode;
wire c2_xof_iv,c2_xof_or;
wire [15:0] c2_xof_ml,c2_xof_ol,c2_xof_dsc;
wire [7:0] c2_xof_id;

wire c_phase=state==C_START || state==C_RUN;

wire xof_start=state==H_START || c2_xof_start;
wire xof_mode=b!=32;

wire [17:0] xof_msg_len=
    c_phase?{2'b0,c2_xof_ml}:hash_len;

wire [15:0] xof_out_len=
    c_phase?c2_xof_ol:{8'b0,b};

wire [15:0] xof_dsc=
    c_phase?c2_xof_dsc:16'h8000;

wire [7:0] xof_in_data=
    c_phase?c2_xof_id:
    state==PACK?pack_buf[7:0]:in_data[7:0];

wire xof_in_valid=
    c_phase?c2_xof_iv:
    (state==PACK && pack_emit && out_ready) ||
    (state==D1_FEED && in_valid);

wire xof_in_ready,xof_out_valid;
wire xof_busy,xof_done,xof_error;
wire [7:0] xof_out_data;

wire xof_out_ready=
    c_phase?c2_xof_or:(state==H_OUT && out_ready);

// Shared long-message SHAKE engine.


// Reuse the existing fixed-weight sampling client.
cross_challenge2_unit_client u_c2(
    .clk(clk),
    .rst_n(dp_rst_n),
    .start(c2_start),
    .mode_shake256(b!=32),
    .msg_len({8'b0,b}),
    .length_t(t),
    .weight_w(w),
    .byte_budget(budget),

    .in_data(digest2[feed_idx[5:0]]),
    .in_valid(state==C_RUN && feed_idx<b),
    .in_ready(c2_in_ready),

    .out_bit(c2_bit),
    .out_index(c2_index),
    .out_valid(c2_valid),
    .out_ready(state==C_RUN && out_ready),

    .busy(c2_busy),
    .done(c2_done),
    .error(c2_error),

    .xof_start(c2_xof_start),
    .xof_mode_shake256(c2_xof_mode),
    .xof_msg_len(c2_xof_ml),
    .xof_out_len(c2_xof_ol),
    .xof_dsc(c2_xof_dsc),

    .xof_in_data(c2_xof_id),
    .xof_in_valid(c2_xof_iv),
    .xof_in_ready(xof_in_ready && c_phase),

    .xof_out_data(xof_out_data),
    .xof_out_valid(xof_out_valid && c_phase),
    .xof_out_ready(c2_xof_or),

    .xof_busy(xof_busy),
    .xof_done(xof_done && c_phase),
    .xof_error(xof_error && c_phase)
);

assign busy=state!=IDLE;

assign in_ready=
    state==ALPHA ||
    state==PAIR ||
    (state==D1_FEED && xof_in_ready);

always @* begin
    out_kind=0;
    out_index=0;
    out_data=0;
    out_valid=0;

    case(state)
        Y_OUT: begin
            out_kind=0;
            out_index=coeff_idx;
            out_data=y_val;
            out_valid=1;
        end

        PACK: begin
            out_kind=1;
            out_index=packed_idx;
            out_data={1'b0,pack_buf[7:0]};
            out_valid=pack_emit && xof_in_ready;
        end

        H_OUT: begin
            out_kind=2;
            out_index={10'd0,digest_idx};
            out_data={1'b0,xof_out_data};
            out_valid=xof_out_valid;
        end

        C_RUN: begin
            out_kind=3;
            out_index={8'd0,c2_index};
            out_data={8'd0,c2_bit};
            out_valid=c2_valid;
        end

        default: begin end
    endcase
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        state<=IDLE;
        active_profile<=0;
        done<=0;
        error<=0;
        abort_reset<=0;

        round_id<=0;
        elem<=0;
        feed_idx<=0;
        digest_idx<=0;

        coeff_idx<=0;
        packed_idx<=0;
        hash_input_count<=0;

        alpha<=0;
        up<=0;
        ep<=0;
        product<=0;
        add_val<=0;
        y_val<=0;

        pack_buf<=0;
        pack_bits<=0;
    end else begin
        done<=0;
        error<=0;
        abort_reset<=0;

        if(!c_phase && xof_in_valid && xof_in_ready)
            hash_input_count<=hash_input_count+1'b1;

        if(state!=IDLE && state!=ABORT &&
           (xof_error || c2_error)) begin

            state<=ABORT;
            abort_reset<=1;

        end else case(state)

        IDLE: if(start) begin
            if(profile>=18) begin
                done<=1;
                error<=1;
            end else begin
                active_profile<=profile;
                round_id<=0;
                elem<=0;
                coeff_idx<=0;
                packed_idx<=0;
                hash_input_count<=0;
                feed_idx<=0;
                digest_idx<=0;
                pack_buf<=0;
                pack_bits<=0;
                state<=H_START;
            end
        end

        H_START: state<=ALPHA;

        ALPHA: if(in_valid && in_ready) begin
            if(in_data==0 || in_data>={7'd0,p}) begin
                state<=ABORT;
                abort_reset<=1;
            end else begin
                alpha<=in_data[8:0];
                elem<=0;
                state<=PAIR;
            end
        end

        PAIR: if(in_valid && in_ready) begin
            if(in_data[15:7]>=p || in_data[6:0]>=z) begin
                state<=ABORT;
                abort_reset<=1;
            end else begin
                up<=in_data[15:7];
                ep<=in_data[6:0];
                state<=MULT;
            end
        end

        MULT: begin
            product<=alpha*exp_val;
            state<=ADD;
        end

        ADD: begin
            add_val<=product+{9'd0,up};
            state<=REDUCE;
        end

        REDUCE: begin
            y_val<=pg?mod509:{2'b0,mod127};
            state<=Y_OUT;
        end

        Y_OUT: if(out_ready) begin
            pack_buf<=pack_buf|
                      ({7'd0,y_val}<<pack_bits);

            pack_bits<=pack_bits+pack_width;
            elem<=elem+1'b1;
            coeff_idx<=coeff_idx+1'b1;
            state<=PACK;
        end

        PACK: begin
            if(pack_emit) begin
                if(out_valid && out_ready) begin
                    packed_idx<=packed_idx+1'b1;
                    pack_buf<=pack_buf>>8;
                    pack_bits<=pack_bits>=8?
                               pack_bits-8:0;
                end
            end else if(elem==n) begin
                pack_buf<=0;
                pack_bits<=0;

                if(round_id==t-1'b1) begin
                    feed_idx<=0;
                    state<=D1_FEED;
                end else begin
                    round_id<=round_id+1'b1;
                    state<=ALPHA;
                end
            end else begin
                state<=PAIR;
            end
        end

        D1_FEED: if(in_valid && in_ready) begin
            feed_idx<=feed_idx+1'b1;

            if(feed_idx==b-1'b1) begin
                digest_idx<=0;
                state<=H_OUT;
            end
        end

        H_OUT: begin
            if(out_valid && out_ready) begin
                digest2[digest_idx[5:0]]<=xof_out_data;
                digest_idx<=digest_idx+1'b1;
            end

            if(xof_done) begin
                feed_idx<=0;
                state<=C_START;
            end
        end

        C_START: state<=C_RUN;

        C_RUN: begin
            if(feed_idx<b && c2_in_ready)
                feed_idx<=feed_idx+1'b1;

            if(c2_done) begin
                done<=1;
                error<=c2_error;
                state<=IDLE;
            end
        end

        ABORT: begin
            done<=1;
            error<=1;
            state<=IDLE;
        end

        default: begin
            state<=ABORT;
            abort_reset<=1;
        end

        endcase
    end
end
assign c_rst_n=dp_rst_n;
assign c_start=xof_start;
assign c_mode_shake256=xof_mode;
assign c_msg_len=xof_msg_len;
assign c_out_len=xof_out_len;
assign c_dsc=xof_dsc;
assign c_in_data=xof_in_data;
assign c_in_valid=xof_in_valid;
assign xof_in_ready=c_in_ready;
assign xof_out_data=c_out_data;
assign xof_out_valid=c_out_valid;
assign c_out_ready=xof_out_ready;
assign xof_busy=c_busy;
assign xof_done=c_done;
assign xof_error=c_error;
endmodule
