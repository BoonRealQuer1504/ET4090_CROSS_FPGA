// P5.3: deterministic key generation; RNG supplied by caller.
module cross_keygen (
    input wire clk, rst_n, start,
    input wire [4:0] profile,
    input wire [7:0] in_data,
    input wire in_valid,
    output wire in_ready,
    output wire [7:0] out_data,
    output wire out_valid,
    input wire out_ready,
    output wire out_is_pk,
    output wire [7:0] out_index,
    output wire out_last,
    output wire busy,
    output reg done, error
);

localparam IDLE=0, SEED=1, RAW_START=2, RAW_RUN=3, RAW_WAIT=4,
 MAT_START=5, MAT_RUN=6, MAT_V_START=7, E_START=8, E_RUN=9,
 E_WAIT=10, CALC_START=11, CALC_RUN=12, PACK_WAIT=13,
 KEY_OUT=14, ABORT=15;

reg [3:0] state;
reg [4:0] active_profile;
reg soft_reset;

wire dp_rst_n=rst_n && !soft_reset;

wire cfg_valid, cfg_pg;
wire [7:0] cfg_n,cfg_k,cfg_m;
wire [14:0] cfg_v,cfg_w;

cross_vector_profile u_dims(
 .profile(active_profile),
 .valid(cfg_valid),
 .pg(cfg_pg),
 .n(cfg_n),
 .k(cfg_k),
 .m(cfg_m),
 .v_words(cfg_v),
 .w_words(cfg_w)
);

wire [7:0] seed_len,syn_len;
wire [15:0] dsc_sk,v_budget,w_budget,e_budget;

cross_keygen_profile u_meta(
 .profile(active_profile),
 .seed_len(seed_len),
 .syn_len(syn_len),
 .dsc_sk(dsc_sk),
 .v_budget(v_budget),
 .w_budget(w_budget),
 .e_budget(e_budget)
);

reg [7:0] sk_mem[0:63];
reg [7:0] derived[0:127];
reg [7:0] syn_mem[0:88];

reg [7:0] seed_idx, msg_idx, derived_idx, e_idx, out_pos;
reg mat_phase, mat_loaded, mat_done_seen;
reg [2:0] calc_cmd;
reg [7:0] feed_idx, calc_out_count;
reg rd_pending, buf_valid;

reg [15:0] pack_buf;
reg [4:0] pack_bits;
reg [7:0] pack_idx;

wire [7:0] both_seeds = seed_len << 1;
wire [7:0] out_total = both_seeds + syn_len;
wire [6:0] syn_addr=out_pos[6:0]-both_seeds[6:0];

wire [7:0] e_len = cfg_pg ? cfg_m : cfg_n;
wire [7:0] calc_in_len=calc_cmd==3 ? cfg_m : cfg_n;

wire matrix_active=
    state==MAT_START ||
    state==MAT_RUN ||
    state==MAT_V_START;

assign busy=state!=IDLE;
assign in_ready=state==SEED;
assign out_valid=state==KEY_OUT;

assign out_is_pk=out_pos>=seed_len;
assign out_index=out_is_pk ? out_pos-seed_len : out_pos;
assign out_last=out_valid && out_pos==out_total-1'b1;

assign out_data=
    out_pos<seed_len ? sk_mem[out_pos[5:0]] :
    out_pos<both_seeds ? derived[out_pos[6:0]] :
    syn_mem[syn_addr];

// ============================================================
// Shared SHAKE client
// ============================================================

wire raw_start=state==RAW_START;

wire raw_in_ready,raw_out_valid;
wire raw_done,raw_error,raw_busy;
wire [7:0] raw_out_data;

wire raw_in_valid=state==RAW_RUN && msg_idx<seed_len;
wire [7:0] raw_in_data=sk_mem[msg_idx[5:0]];
wire raw_out_ready=state==RAW_RUN;

wire [1:0] request_owner=
    (state==RAW_START ||
     state==RAW_RUN ||
     state==RAW_WAIT) ? 2'd3 : 2'd0;

wire locked;
wire [3:0] accepted_start,rejected_start;
wire [1:0] resource_owner;

// ============================================================
// Sample Unit client
// ============================================================

wire sample_start=state==MAT_START || state==E_START;

wire sample_in_ready,sample_valid,sample_segment;
wire sample_done,sample_error,sample_busy;

wire [8:0] sample_data;

wire [1:0] fp=cfg_pg ? 2'd2 : 2'd1;
wire [1:0] fz=cfg_pg ? 2'd1 : 2'd0;

wire [1:0] sample_field0=
    matrix_active && !cfg_pg ? fp : fz;

wire [1:0] sample_field1=fp;

wire [15:0] sample_count0=
    matrix_active ?
      (cfg_pg ? {1'b0,cfg_w}:{1'b0,cfg_v}) :
      {8'd0,e_len};

wire [15:0] sample_count1=
    matrix_active && cfg_pg ?
      {1'b0,cfg_v}:16'd0;

wire [15:0] sample_budget0=
    matrix_active ?
      (cfg_pg ? w_budget:v_budget) :
      e_budget;

wire [15:0] sample_budget1=
    matrix_active && cfg_pg ? v_budget:16'd0;

wire [15:0] sample_dsc=
    dsc_sk+(matrix_active ? 16'd1:16'd2);

wire sample_in_valid=
    (matrix_active || state==E_RUN) &&
    msg_idx<seed_len;

wire [7:0] derived_addr=
    matrix_active ? seed_len+msg_idx:msg_idx;

wire [7:0] sample_in_data=
    derived[derived_addr[6:0]];

// ============================================================
// Vector Engine client
// ============================================================

wire vec_start=
    state==MAT_START ||
    state==MAT_V_START ||
    state==CALC_START;

wire [2:0] vec_cmd=
    matrix_active ?
      (cfg_pg && !mat_phase ? 3'd1:3'd0) :
      calc_cmd;

wire vec_in_ready,vec_out_valid;
wire vec_done,vec_error,vec_busy;
wire vec_v_loaded,vec_w_loaded;

wire [8:0] vec_out_data,buf_q;
wire [7:0] vec_out_index;

wire mat_match=
    state==MAT_RUN &&
    !mat_loaded &&
    sample_segment==mat_phase;

wire vec_in_valid=
    matrix_active ?
      (mat_match && sample_valid) :
      state==CALC_RUN && buf_valid;

wire [8:0] vec_in_a=
    matrix_active ? sample_data:buf_q;

wire sample_ready=
    state==E_RUN ? 1'b1 :
    mat_match && vec_in_ready;

wire vec_out_ready=
    state==CALC_RUN &&
    (calc_cmd!=2 || pack_bits<8);

// ============================================================
// Reusable vector scratch RAM
// ============================================================

wire buf_read=
    state==CALC_RUN &&
    !buf_valid &&
    !rd_pending &&
    feed_idx<calc_in_len;

wire e_write=
    state==E_RUN &&
    sample_valid &&
    sample_ready &&
    !sample_segment;

wire calc_write=
    state==CALC_RUN &&
    vec_out_valid &&
    vec_out_ready &&
    calc_cmd!=2;

cross_sdp_ram #(
 .DATA_WIDTH(9),
 .ADDR_WIDTH(8),
 .DEPTH(251)
) u_scratch(
 .clk(clk),
 .wr_en(dp_rst_n && (e_write || calc_write)),
 .wr_addr(e_write ? e_idx:vec_out_index),
 .wr_data(e_write ? sample_data:vec_out_data),
 .rd_en(buf_read),
 .rd_addr(feed_idx),
 .rd_data(buf_q)
);

// ============================================================
// Key generation state machine
// ============================================================

always @(posedge clk or negedge rst_n) begin
 if (!rst_n) begin
    state<=IDLE;
    active_profile<=0;
    soft_reset<=0;
    done<=0;
    error<=0;

    seed_idx<=0;
    msg_idx<=0;
    derived_idx<=0;
    e_idx<=0;
    out_pos<=0;

    mat_phase<=0;
    mat_loaded<=0;
    mat_done_seen<=0;

    calc_cmd<=0;
    feed_idx<=0;
    calc_out_count<=0;
    rd_pending<=0;
    buf_valid<=0;

    pack_buf<=0;
    pack_bits<=0;
    pack_idx<=0;

 end else begin
    done<=0;
    error<=0;

    // Cancel both clients on failure, including partial matrix load.
    if (state!=IDLE && state!=ABORT &&
        (raw_error ||
         sample_error ||
         vec_error ||
         |rejected_start ||
         (state==MAT_RUN &&
          cfg_pg &&
          !mat_phase &&
          sample_segment &&
          !vec_done))) begin

        soft_reset<=1;
        state<=ABORT;

    end else case(state)

    IDLE: if (start) begin
        if (profile>17) begin
            done<=1;
            error<=1;
        end else begin
            active_profile<=profile;
            seed_idx<=0;
            state<=SEED;
        end
    end

    SEED: if (in_valid) begin
        sk_mem[seed_idx[5:0]]<=in_data;

        if (seed_idx==seed_len-1'b1) begin
            msg_idx<=0;
            derived_idx<=0;
            state<=RAW_START;
        end else begin
            seed_idx<=seed_idx+1'b1;
        end
    end

    RAW_START: state<=RAW_RUN;

    RAW_RUN: begin
        if (raw_in_valid && raw_in_ready)
            msg_idx<=msg_idx+1'b1;

        if (raw_out_valid) begin
            derived[derived_idx[6:0]]<=raw_out_data;
            derived_idx<=derived_idx+1'b1;
        end

        if (raw_done)
            state<=RAW_WAIT;
    end

    RAW_WAIT: if (!locked) begin
        if (derived_idx!=both_seeds ||
            msg_idx!=seed_len) begin
            soft_reset<=1;
            state<=ABORT;
        end else begin
            msg_idx<=0;
            mat_phase<=0;
            mat_loaded<=0;
            mat_done_seen<=0;
            state<=MAT_START;
        end
    end

    MAT_START: state<=MAT_RUN;

    MAT_V_START: state<=MAT_RUN;

    MAT_RUN: begin
        if (sample_in_valid && sample_in_ready)
            msg_idx<=msg_idx+1'b1;

        if (sample_done)
            mat_done_seen<=1;

        if (vec_done) begin
            if (cfg_pg && !mat_phase) begin
                mat_phase<=1;
                state<=MAT_V_START;
            end else begin
                mat_loaded<=1;
            end
        end

        if (mat_loaded && mat_done_seen && !locked) begin
            msg_idx<=0;
            e_idx<=0;
            state<=E_START;
        end
    end

    E_START: state<=E_RUN;

    E_RUN: begin
        if (sample_in_valid && sample_in_ready)
            msg_idx<=msg_idx+1'b1;

        if (e_write)
            e_idx<=e_idx+1'b1;

        if (sample_done)
            state<=E_WAIT;
    end

    E_WAIT: if (!locked) begin
        if (e_idx!=e_len) begin
            soft_reset<=1;
            state<=ABORT;
        end else begin
            calc_cmd<=cfg_pg ? 3'd3:3'd4;
            state<=CALC_START;
        end
    end

    CALC_START: begin
        feed_idx<=0;
        calc_out_count<=0;
        rd_pending<=0;
        buf_valid<=0;

        pack_buf<=0;
        pack_bits<=0;
        pack_idx<=0;

        state<=CALC_RUN;
    end

    CALC_RUN: begin
        rd_pending<=buf_read;

        if (rd_pending)
            buf_valid<=1;

        if (vec_in_valid && vec_in_ready) begin
            buf_valid<=0;
            feed_idx<=feed_idx+1'b1;
        end

        if (pack_bits>=8) begin
            syn_mem[pack_idx[6:0]]<=pack_buf[7:0];
            pack_idx<=pack_idx+1'b1;
            pack_buf<=pack_buf>>8;
            pack_bits<=pack_bits-8;
        end

        if (vec_out_valid && vec_out_ready) begin
            calc_out_count<=calc_out_count+1'b1;

            if (calc_cmd==2) begin
                pack_buf<=pack_buf |
                    ({7'd0,vec_out_data}<<pack_bits);

                pack_bits<=pack_bits+
                    (cfg_pg ? 5'd9:5'd7);
            end
        end

        if (vec_done) begin
            if (feed_idx!=calc_in_len ||
                calc_out_count!=
                    (calc_cmd==2 ? cfg_n-cfg_k:cfg_n))
            begin
                soft_reset<=1;
                state<=ABORT;

            end else if (calc_cmd==2) begin
                state<=PACK_WAIT;

            end else begin
                calc_cmd<=calc_cmd==3 ? 3'd4:3'd2;
                state<=CALC_START;
            end
        end
    end

    PACK_WAIT: begin
        if (pack_bits!=0) begin
            syn_mem[pack_idx[6:0]]<=pack_buf[7:0];

            pack_idx<=pack_idx+1'b1;
            pack_buf<=pack_buf>>8;

            pack_bits<=pack_bits>=8 ?
                pack_bits-8:0;

        end else if (pack_idx!=syn_len) begin
            soft_reset<=1;
            state<=ABORT;

        end else begin
            out_pos<=0;
            state<=KEY_OUT;
        end
    end

    KEY_OUT: if (out_ready) begin
        if (out_last) begin
            done<=1;
            state<=IDLE;
        end else begin
            out_pos<=out_pos+1'b1;
        end
    end

    ABORT: begin
        soft_reset<=0;
        done<=1;
        error<=1;
        state<=IDLE;
    end

    default: begin
        soft_reset<=1;
        state<=ABORT;
    end

    endcase
 end
end

cross_system_datapath u_datapath (
    .clk(clk),
    .rst_n(dp_rst_n),
    .request_owner(request_owner),
    .resource_owner(resource_owner),
    .locked(locked),
    .accepted_start(accepted_start),
    .rejected_start(rejected_start),
    .sample_start(sample_start),
    .sample_mode_shake256((seed_len!=32)),
    .sample_msg_len({8'd0,seed_len}),
    .sample_dsc(sample_dsc),
    .sample_field0(sample_field0),
    .sample_nonzero0(1'd0),
    .sample_count0(sample_count0),
    .sample_budget0(sample_budget0),
    .sample_field1(sample_field1),
    .sample_nonzero1(1'd0),
    .sample_count1(sample_count1),
    .sample_budget1(sample_budget1),
    .sample_tail_len(16'd0),
    .sample_in_data(sample_in_data),
    .sample_in_valid(sample_in_valid),
    .sample_in_ready(sample_in_ready),
    .sample_data(sample_data),
    .sample_valid(sample_valid),
    .sample_ready(sample_ready),
    .sample_segment(sample_segment),
    .sample_tail_data(),
    .sample_tail_valid(),
    .sample_tail_ready(1'd0),
    .sample_busy(sample_busy),
    .sample_done(sample_done),
    .sample_error(sample_error),
    .challenge_start(1'd0),
    .challenge_mode_shake256(1'd0),
    .challenge_msg_len(16'd0),
    .challenge_length_t(10'd0),
    .challenge_weight_w(10'd0),
    .challenge_byte_budget(16'd0),
    .challenge_in_data(8'd0),
    .challenge_in_valid(1'd0),
    .challenge_in_ready(),
    .challenge_out_bit(),
    .challenge_out_index(),
    .challenge_out_valid(),
    .challenge_out_ready(1'd0),
    .challenge_busy(),
    .challenge_done(),
    .challenge_error(),
    .tree_request_owner(2'd0),
    .tree_resource_owner(),
    .tree_locked(),
    .seed_start(1'd0),
    .seed_profile(5'd0),
    .seed_in_data(8'd0),
    .seed_in_valid(1'd0),
    .seed_in_ready(),
    .seed_out_data(),
    .seed_out_leaf(),
    .seed_out_word(),
    .seed_out_valid(),
    .seed_out_ready(1'd0),
    .seed_busy(),
    .seed_done(),
    .seed_error(),
    .merkle_start(1'd0),
    .merkle_profile(5'd0),
    .merkle_in_data(32'd0),
    .merkle_in_valid(1'd0),
    .merkle_in_ready(),
    .merkle_out_data(),
    .merkle_out_word(),
    .merkle_out_valid(),
    .merkle_out_ready(1'd0),
    .merkle_busy(),
    .merkle_done(),
    .merkle_error(),
    .disclosure_start(1'd0),
    .disclosure_op(2'd0),
    .disclosure_profile(5'd0),
    .disclosure_salt(512'd0),
    .disclosure_payload_words(16'd0),
    .disclosure_challenge_bit(1'd0),
    .disclosure_challenge_valid(1'd0),
    .disclosure_challenge_ready(),
    .disclosure_in_data(32'd0),
    .disclosure_in_valid(1'd0),
    .disclosure_in_ready(),
    .disclosure_out_data(),
    .disclosure_out_valid(),
    .disclosure_out_ready(1'd0),
    .disclosure_out_node(),
    .disclosure_out_word(),
    .disclosure_busy(),
    .disclosure_done(),
    .disclosure_error(),
    .disclosure_published_count(),
    .raw_start(raw_start),
    .raw_mode_shake256((seed_len!=32)),
    .raw_msg_len({8'd0,seed_len}),
    .raw_out_len({8'd0,both_seeds}),
    .raw_dsc(dsc_sk),
    .raw_in_data(raw_in_data),
    .raw_in_valid(raw_in_valid),
    .raw_in_ready(raw_in_ready),
    .raw_out_data(raw_out_data),
    .raw_out_valid(raw_out_valid),
    .raw_out_ready(raw_out_ready),
    .raw_busy(raw_busy),
    .raw_done(raw_done),
    .raw_error(raw_error),
    .vec_start(vec_start),
    .vec_cmd(vec_cmd),
    .vec_profile(active_profile),
    .vec_field_sel(2'd0),
    .vec_length(8'd0),
    .vec_in_a(vec_in_a),
    .vec_in_b(9'd0),
    .vec_in_valid(vec_in_valid),
    .vec_in_ready(vec_in_ready),
    .vec_out_data(vec_out_data),
    .vec_out_index(vec_out_index),
    .vec_out_valid(vec_out_valid),
    .vec_out_ready(vec_out_ready),
    .vec_busy(vec_busy),
    .vec_done(vec_done),
    .vec_error(vec_error),
    .vec_v_loaded(vec_v_loaded),
    .vec_w_loaded(vec_w_loaded)
);
endmodule
