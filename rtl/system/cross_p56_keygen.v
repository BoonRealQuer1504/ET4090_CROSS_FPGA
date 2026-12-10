// P5.3: deterministic key generation; RNG supplied by caller.
module cross_p56_keygen (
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
,
output wire  d_rst_n,
output wire [1:0] d_request_owner,
input wire [1:0] d_resource_owner,
input wire  d_locked,
input wire [3:0] d_accepted_start,
input wire [3:0] d_rejected_start,
output wire  d_sample_start,
output wire  d_sample_mode_shake256,
output wire [15:0] d_sample_msg_len,
output wire [15:0] d_sample_dsc,
output wire [1:0] d_sample_field0,
output wire  d_sample_nonzero0,
output wire [15:0] d_sample_count0,
output wire [15:0] d_sample_budget0,
output wire [1:0] d_sample_field1,
output wire  d_sample_nonzero1,
output wire [15:0] d_sample_count1,
output wire [15:0] d_sample_budget1,
output wire [15:0] d_sample_tail_len,
output wire [7:0] d_sample_in_data,
output wire  d_sample_in_valid,
input wire  d_sample_in_ready,
input wire [8:0] d_sample_data,
input wire  d_sample_valid,
output wire  d_sample_ready,
input wire  d_sample_segment,
input wire [7:0] d_sample_tail_data,
input wire  d_sample_tail_valid,
output wire  d_sample_tail_ready,
input wire  d_sample_busy,
input wire  d_sample_done,
input wire  d_sample_error,
output wire  d_challenge_start,
output wire  d_challenge_mode_shake256,
output wire [15:0] d_challenge_msg_len,
output wire [9:0] d_challenge_length_t,
output wire [9:0] d_challenge_weight_w,
output wire [15:0] d_challenge_byte_budget,
output wire [7:0] d_challenge_in_data,
output wire  d_challenge_in_valid,
input wire  d_challenge_in_ready,
input wire  d_challenge_out_bit,
input wire [9:0] d_challenge_out_index,
input wire  d_challenge_out_valid,
output wire  d_challenge_out_ready,
input wire  d_challenge_busy,
input wire  d_challenge_done,
input wire  d_challenge_error,
output wire [1:0] d_tree_request_owner,
input wire [1:0] d_tree_resource_owner,
input wire  d_tree_locked,
output wire  d_seed_start,
output wire [4:0] d_seed_profile,
output wire [7:0] d_seed_in_data,
output wire  d_seed_in_valid,
input wire  d_seed_in_ready,
input wire [31:0] d_seed_out_data,
input wire [9:0] d_seed_out_leaf,
input wire [3:0] d_seed_out_word,
input wire  d_seed_out_valid,
output wire  d_seed_out_ready,
input wire  d_seed_busy,
input wire  d_seed_done,
input wire  d_seed_error,
output wire  d_merkle_start,
output wire [4:0] d_merkle_profile,
output wire [31:0] d_merkle_in_data,
output wire  d_merkle_in_valid,
input wire  d_merkle_in_ready,
input wire [31:0] d_merkle_out_data,
input wire [3:0] d_merkle_out_word,
input wire  d_merkle_out_valid,
output wire  d_merkle_out_ready,
input wire  d_merkle_busy,
input wire  d_merkle_done,
input wire  d_merkle_error,
output wire  d_disclosure_start,
output wire [1:0] d_disclosure_op,
output wire [4:0] d_disclosure_profile,
output wire [511:0] d_disclosure_salt,
output wire [15:0] d_disclosure_payload_words,
output wire  d_disclosure_challenge_bit,
output wire  d_disclosure_challenge_valid,
input wire  d_disclosure_challenge_ready,
output wire [31:0] d_disclosure_in_data,
output wire  d_disclosure_in_valid,
input wire  d_disclosure_in_ready,
input wire [31:0] d_disclosure_out_data,
input wire  d_disclosure_out_valid,
output wire  d_disclosure_out_ready,
input wire [10:0] d_disclosure_out_node,
input wire [3:0] d_disclosure_out_word,
input wire  d_disclosure_busy,
input wire  d_disclosure_done,
input wire  d_disclosure_error,
input wire [10:0] d_disclosure_published_count,
output wire  d_raw_start,
output wire  d_raw_mode_shake256,
output wire [15:0] d_raw_msg_len,
output wire [15:0] d_raw_out_len,
output wire [15:0] d_raw_dsc,
output wire [7:0] d_raw_in_data,
output wire  d_raw_in_valid,
input wire  d_raw_in_ready,
input wire [7:0] d_raw_out_data,
input wire  d_raw_out_valid,
output wire  d_raw_out_ready,
input wire  d_raw_busy,
input wire  d_raw_done,
input wire  d_raw_error,
output wire  d_vec_start,
output wire [2:0] d_vec_cmd,
output wire [4:0] d_vec_profile,
output wire [1:0] d_vec_field_sel,
output wire [7:0] d_vec_length,
output wire [8:0] d_vec_in_a,
output wire [8:0] d_vec_in_b,
output wire  d_vec_in_valid,
input wire  d_vec_in_ready,
input wire [8:0] d_vec_out_data,
input wire [7:0] d_vec_out_index,
input wire  d_vec_out_valid,
output wire  d_vec_out_ready,
input wire  d_vec_busy,
input wire  d_vec_done,
input wire  d_vec_error,
input wire  d_vec_v_loaded,
input wire  d_vec_w_loaded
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


assign d_rst_n=dp_rst_n;
assign d_request_owner=request_owner;
assign resource_owner=d_resource_owner;
assign locked=d_locked;
assign accepted_start=d_accepted_start;
assign rejected_start=d_rejected_start;
assign d_sample_start=sample_start;
assign d_sample_mode_shake256=(seed_len!=32);
assign d_sample_msg_len={8'd0,seed_len};
assign d_sample_dsc=sample_dsc;
assign d_sample_field0=sample_field0;
assign d_sample_nonzero0=1'd0;
assign d_sample_count0=sample_count0;
assign d_sample_budget0=sample_budget0;
assign d_sample_field1=sample_field1;
assign d_sample_nonzero1=1'd0;
assign d_sample_count1=sample_count1;
assign d_sample_budget1=sample_budget1;
assign d_sample_tail_len=16'd0;
assign d_sample_in_data=sample_in_data;
assign d_sample_in_valid=sample_in_valid;
assign sample_in_ready=d_sample_in_ready;
assign sample_data=d_sample_data;
assign sample_valid=d_sample_valid;
assign d_sample_ready=sample_ready;
assign sample_segment=d_sample_segment;
assign d_sample_tail_ready=1'd0;
assign sample_busy=d_sample_busy;
assign sample_done=d_sample_done;
assign sample_error=d_sample_error;
assign d_challenge_start=1'd0;
assign d_challenge_mode_shake256=1'd0;
assign d_challenge_msg_len=16'd0;
assign d_challenge_length_t=10'd0;
assign d_challenge_weight_w=10'd0;
assign d_challenge_byte_budget=16'd0;
assign d_challenge_in_data=8'd0;
assign d_challenge_in_valid=1'd0;
assign d_challenge_out_ready=1'd0;
assign d_tree_request_owner=2'd0;
assign d_seed_start=1'd0;
assign d_seed_profile=5'd0;
assign d_seed_in_data=8'd0;
assign d_seed_in_valid=1'd0;
assign d_seed_out_ready=1'd0;
assign d_merkle_start=1'd0;
assign d_merkle_profile=5'd0;
assign d_merkle_in_data=32'd0;
assign d_merkle_in_valid=1'd0;
assign d_merkle_out_ready=1'd0;
assign d_disclosure_start=1'd0;
assign d_disclosure_op=2'd0;
assign d_disclosure_profile=5'd0;
assign d_disclosure_salt=512'd0;
assign d_disclosure_payload_words=16'd0;
assign d_disclosure_challenge_bit=1'd0;
assign d_disclosure_challenge_valid=1'd0;
assign d_disclosure_in_data=32'd0;
assign d_disclosure_in_valid=1'd0;
assign d_disclosure_out_ready=1'd0;
assign d_raw_start=raw_start;
assign d_raw_mode_shake256=(seed_len!=32);
assign d_raw_msg_len={8'd0,seed_len};
assign d_raw_out_len={8'd0,both_seeds};
assign d_raw_dsc=dsc_sk;
assign d_raw_in_data=raw_in_data;
assign d_raw_in_valid=raw_in_valid;
assign raw_in_ready=d_raw_in_ready;
assign raw_out_data=d_raw_out_data;
assign raw_out_valid=d_raw_out_valid;
assign d_raw_out_ready=raw_out_ready;
assign raw_busy=d_raw_busy;
assign raw_done=d_raw_done;
assign raw_error=d_raw_error;
assign d_vec_start=vec_start;
assign d_vec_cmd=vec_cmd;
assign d_vec_profile=active_profile;
assign d_vec_field_sel=2'd0;
assign d_vec_length=8'd0;
assign d_vec_in_a=vec_in_a;
assign d_vec_in_b=9'd0;
assign d_vec_in_valid=vec_in_valid;
assign vec_in_ready=d_vec_in_ready;
assign vec_out_data=d_vec_out_data;
assign vec_out_index=d_vec_out_index;
assign vec_out_valid=d_vec_out_valid;
assign d_vec_out_ready=vec_out_ready;
assign vec_busy=d_vec_busy;
assign vec_done=d_vec_done;
assign vec_error=d_vec_error;
assign vec_v_loaded=d_vec_v_loaded;
assign vec_w_loaded=d_vec_w_loaded;
endmodule
