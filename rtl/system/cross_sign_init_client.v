// P5.4.2 evaluation controller: one shared computation datapath.
module cross_sign_init_client(
    input wire clk,rst_n,start,
    input wire [4:0] profile,

    input wire [7:0] in_data,
    input wire in_valid,
    output wire in_ready,

    output reg [31:0] out_data,
    output reg [2:0] out_kind,
    output reg [15:0] out_index,
    output reg out_valid,
    input wire out_ready,

    output wire busy,
    output reg done,error
,
output wire  bus_rst_n,
output wire [1:0] bus_request_owner,
input wire [1:0] bus_resource_owner,
input wire  bus_locked,
input wire [3:0] bus_accepted_start,
input wire [3:0] bus_rejected_start,
output wire  bus_sample_start,
output wire  bus_sample_mode_shake256,
output wire [15:0] bus_sample_msg_len,
output wire [15:0] bus_sample_dsc,
output wire [1:0] bus_sample_field0,
output wire  bus_sample_nonzero0,
output wire [15:0] bus_sample_count0,
output wire [15:0] bus_sample_budget0,
output wire [1:0] bus_sample_field1,
output wire  bus_sample_nonzero1,
output wire [15:0] bus_sample_count1,
output wire [15:0] bus_sample_budget1,
output wire [15:0] bus_sample_tail_len,
output wire [7:0] bus_sample_in_data,
output wire  bus_sample_in_valid,
input wire  bus_sample_in_ready,
input wire [8:0] bus_sample_data,
input wire  bus_sample_valid,
output wire  bus_sample_ready,
input wire  bus_sample_segment,
output wire  bus_sample_tail_ready,
input wire  bus_sample_busy,
input wire  bus_sample_done,
input wire  bus_sample_error,
output wire  bus_challenge_start,
output wire  bus_challenge_mode_shake256,
output wire [15:0] bus_challenge_msg_len,
output wire [9:0] bus_challenge_length_t,
output wire [9:0] bus_challenge_weight_w,
output wire [15:0] bus_challenge_byte_budget,
output wire [7:0] bus_challenge_in_data,
output wire  bus_challenge_in_valid,
output wire  bus_challenge_out_ready,
output wire [1:0] bus_tree_request_owner,
input wire  bus_tree_locked,
output wire  bus_seed_start,
output wire [4:0] bus_seed_profile,
output wire [7:0] bus_seed_in_data,
output wire  bus_seed_in_valid,
input wire  bus_seed_in_ready,
input wire [31:0] bus_seed_out_data,
input wire [9:0] bus_seed_out_leaf,
input wire [3:0] bus_seed_out_word,
input wire  bus_seed_out_valid,
output wire  bus_seed_out_ready,
input wire  bus_seed_busy,
input wire  bus_seed_done,
input wire  bus_seed_error,
output wire  bus_merkle_start,
output wire [4:0] bus_merkle_profile,
output wire [31:0] bus_merkle_in_data,
output wire  bus_merkle_in_valid,
output wire  bus_merkle_out_ready,
output wire  bus_disclosure_start,
output wire [1:0] bus_disclosure_op,
output wire [4:0] bus_disclosure_profile,
output wire [511:0] bus_disclosure_salt,
output wire [15:0] bus_disclosure_payload_words,
output wire  bus_disclosure_challenge_bit,
output wire  bus_disclosure_challenge_valid,
output wire [31:0] bus_disclosure_in_data,
output wire  bus_disclosure_in_valid,
output wire  bus_disclosure_out_ready,
output wire  bus_raw_start,
output wire  bus_raw_mode_shake256,
output wire [15:0] bus_raw_msg_len,
output wire [15:0] bus_raw_out_len,
output wire [15:0] bus_raw_dsc,
output wire [7:0] bus_raw_in_data,
output wire  bus_raw_in_valid,
input wire  bus_raw_in_ready,
input wire [7:0] bus_raw_out_data,
input wire  bus_raw_out_valid,
output wire  bus_raw_out_ready,
input wire  bus_raw_busy,
input wire  bus_raw_done,
input wire  bus_raw_error,
output wire  bus_vec_start,
output wire [2:0] bus_vec_cmd,
output wire [4:0] bus_vec_profile,
output wire [1:0] bus_vec_field_sel,
output wire [7:0] bus_vec_length,
output wire [8:0] bus_vec_in_a,
output wire [8:0] bus_vec_in_b,
output wire  bus_vec_in_valid,
input wire  bus_vec_in_ready,
input wire [8:0] bus_vec_out_data,
input wire [7:0] bus_vec_out_index,
input wire  bus_vec_out_valid,
output wire  bus_vec_out_ready,
input wire  bus_vec_busy,
input wire  bus_vec_done,
input wire  bus_vec_error,
input wire  bus_vec_v_loaded,
input wire  bus_vec_w_loaded);

localparam IDLE=0,LOAD=1,RAW_START=2,RAW_RUN=3,RAW_WAIT=4,
 MAT_START=5,MAT_RUN=6,MAT_V_START=7,E_START=8,E_RUN=9,
 E_WAIT=10,EXP_START=11,EXP_RUN=12,SEED_START=13,
 SEED_RUN=14,SEED_WAIT=15,ABORT=16;

reg [4:0] state,active_profile;
reg soft_reset;

wire dp_rst_n=rst_n && !soft_reset;

wire cfg_valid,cfg_pg;
wire [7:0] cfg_n,cfg_k,cfg_m,seed_len;
wire [14:0] cfg_v,cfg_w;
wire [15:0] dsc_sk,v_budget,w_budget,e_budget;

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

cross_keygen_profile u_meta(
    .profile(active_profile),
    .seed_len(seed_len),
    .syn_len(),
    .dsc_sk(dsc_sk),
    .v_budget(v_budget),
    .w_budget(w_budget),
    .e_budget(e_budget)
);

reg [7:0] input_mem[0:159],derived[0:127];

reg [7:0] input_idx,msg_idx,derived_idx,e_idx;
reg [7:0] feed_idx,exp_count;

reg [15:0] mat_idx,leaf_idx;

reg mat_phase,mat_loaded,mat_done_seen;
reg rd_pending,buf_valid;

wire [7:0] both_seeds=seed_len<<1;
wire [7:0] rng_len=seed_len+(seed_len>>1);
wire [7:0] total_input=seed_len+rng_len;
wire [7:0] e_len=cfg_pg ? cfg_m:cfg_n;

wire matrix_active=state==MAT_START ||
                   state==MAT_RUN ||
                   state==MAT_V_START;

wire tree_active=state==SEED_START ||
                 state==SEED_RUN ||
                 state==SEED_WAIT;

assign busy=state!=IDLE;
assign in_ready=state==LOAD;

// ==================== RAW SHAKE ====================

wire raw_start=state==RAW_START;

wire raw_in_valid=state==RAW_RUN &&
                  msg_idx<seed_len;

wire [7:0] raw_in_data=input_mem[msg_idx];

wire raw_in_ready,raw_out_valid;
wire raw_busy,raw_done,raw_error;

wire [7:0] raw_out_data;

wire raw_out_ready=state==RAW_RUN && out_ready;

wire [1:0] request_owner=tree_active ? 2'd2:
    (state==RAW_START ||
     state==RAW_RUN ||
     state==RAW_WAIT) ? 2'd3:2'd0;

wire [1:0] resource_owner;

wire locked;

wire [3:0] accepted_start,rejected_start;

// ==================== SAMPLE UNIT ====================

wire sample_start=state==MAT_START ||
                  state==E_START;

wire sample_in_valid=(matrix_active ||
                      state==E_RUN) &&
                      msg_idx<seed_len;

wire [7:0] derived_addr=matrix_active ?
                        seed_len+msg_idx:msg_idx;

wire [7:0] sample_in_data=
    derived[derived_addr[6:0]];

wire [1:0] fp=cfg_pg ? 2'd2:2'd1;
wire [1:0] fz=cfg_pg ? 2'd1:2'd0;

wire [1:0] sample_field0=
    matrix_active && !cfg_pg ? fp:fz;

wire [1:0] sample_field1=fp;

wire [15:0] sample_count0=matrix_active ?
    (cfg_pg ? {1'b0,cfg_w}:{1'b0,cfg_v}):
    {8'd0,e_len};

wire [15:0] sample_count1=
    matrix_active && cfg_pg ?
    {1'b0,cfg_v}:16'd0;

wire [15:0] sample_budget0=matrix_active ?
    (cfg_pg ? w_budget:v_budget):e_budget;

wire [15:0] sample_budget1=
    matrix_active && cfg_pg ? v_budget:16'd0;

wire [15:0] sample_dsc=
    dsc_sk+(matrix_active ? 16'd1:16'd2);

wire sample_in_ready,sample_valid;
wire sample_segment,sample_busy;
wire sample_done,sample_error;

wire [8:0] sample_data;

// ==================== VECTOR ENGINE ====================

wire vec_start=state==MAT_START ||
               state==MAT_V_START ||
               state==EXP_START;

wire [2:0] vec_cmd=matrix_active ?
    (cfg_pg && !mat_phase ? 3'd1:3'd0):3'd3;

wire vec_in_ready,vec_out_valid,vec_busy;
wire vec_done,vec_error,vec_v_loaded,vec_w_loaded;

wire [8:0] vec_out_data,buf_q;
wire [7:0] vec_out_index;

wire mat_match=state==MAT_RUN &&
               !mat_loaded &&
               sample_segment==mat_phase;

wire vec_in_valid=matrix_active ?
    (mat_match && sample_valid && out_ready):
    state==EXP_RUN && buf_valid;

wire [8:0] vec_in_a=matrix_active ?
                    sample_data:buf_q;

wire sample_ready=state==E_RUN ? out_ready:
    mat_match && vec_in_ready && out_ready;

wire vec_out_ready=state==EXP_RUN && out_ready;

wire e_write=state==E_RUN &&
             sample_valid &&
             sample_ready &&
             !sample_segment;

wire buf_read=state==EXP_RUN &&
              !rd_pending &&
              !buf_valid &&
              feed_idx<cfg_m;

cross_sdp_ram #(
    .DATA_WIDTH(9),
    .ADDR_WIDTH(8),
    .DEPTH(251)
) u_secret(
    .clk(clk),
    .wr_en(dp_rst_n && e_write),
    .wr_addr(e_idx),
    .wr_data(sample_data),
    .rd_en(buf_read),
    .rd_addr(feed_idx),
    .rd_data(buf_q)
);

// ==================== SEED TREE ====================

wire seed_start=state==SEED_START;

wire seed_in_valid=state==SEED_RUN &&
                   msg_idx<rng_len;

wire [7:0] seed_in_data=
    input_mem[seed_len+msg_idx];

wire seed_in_ready,seed_out_valid,seed_busy;
wire seed_done,seed_error,tree_locked;

wire [31:0] seed_out_data;
wire [9:0] seed_out_leaf;
wire [3:0] seed_out_word;

wire seed_out_ready=state==SEED_RUN && out_ready;

// ==================== OUTPUT MULTIPLEXER ====================

always @* begin

    out_valid=0;
    out_data=0;
    out_kind=0;
    out_index=0;

    case(state)

    RAW_RUN: begin
        out_valid=raw_out_valid;
        out_data={24'd0,raw_out_data};
        out_index={8'd0,derived_idx};
    end

    MAT_RUN: begin
        out_valid=mat_match && sample_valid && vec_in_ready;
        out_kind=cfg_pg && !mat_phase ? 3'd1:3'd2;
        out_data={23'd0,sample_data};
        out_index=mat_idx;
    end

    E_RUN: begin
        out_valid=sample_valid && !sample_segment;
        out_kind=3;
        out_data={23'd0,sample_data};
        out_index={8'd0,e_idx};
    end

    EXP_RUN: begin
        out_valid=vec_out_valid;
        out_kind=4;
        out_data={23'd0,vec_out_data};
        out_index={8'd0,vec_out_index};
    end

    SEED_RUN: begin
        out_valid=seed_out_valid;
        out_kind=5;
        out_data=seed_out_data;
        out_index=leaf_idx;
    end

    default: begin end

    endcase

end

// ==================== MAIN CONTROLLER ====================

always @(posedge clk or negedge rst_n) begin

    if(!rst_n) begin

        state<=IDLE;
        active_profile<=0;
        soft_reset<=0;
        done<=0;
        error<=0;

        input_idx<=0;
        msg_idx<=0;
        derived_idx<=0;
        e_idx<=0;

        feed_idx<=0;
        exp_count<=0;
        mat_idx<=0;
        leaf_idx<=0;

        mat_phase<=0;
        mat_loaded<=0;
        mat_done_seen<=0;

        rd_pending<=0;
        buf_valid<=0;

    end else begin

        done<=0;
        error<=0;

        if(state!=IDLE && state!=ABORT &&
           (raw_error ||
            sample_error ||
            vec_error ||
            seed_error ||
            |rejected_start ||
            (state==MAT_RUN &&
             cfg_pg && !mat_phase &&
             sample_segment && !vec_done))) begin

            soft_reset<=1;
            state<=ABORT;

        end else case(state)

        IDLE: if(start) begin

            if(profile>17) begin
                done<=1;
                error<=1;
            end else begin
                active_profile<=profile;
                input_idx<=0;
                state<=LOAD;
            end

        end

        LOAD: if(in_valid) begin

            input_mem[input_idx]<=in_data;

            if(input_idx==total_input-1'b1) begin
                msg_idx<=0;
                derived_idx<=0;
                state<=RAW_START;
            end else begin
                input_idx<=input_idx+1'b1;
            end

        end

        RAW_START: state<=RAW_RUN;

        RAW_RUN: begin

            if(raw_in_valid && raw_in_ready)
                msg_idx<=msg_idx+1'b1;

            if(raw_out_valid && raw_out_ready) begin
                derived[derived_idx[6:0]]<=raw_out_data;
                derived_idx<=derived_idx+1'b1;
            end

            if(raw_done)
                state<=RAW_WAIT;

        end

        RAW_WAIT: if(!locked) begin

            if(derived_idx!=both_seeds || msg_idx!=seed_len) begin
                soft_reset<=1;
                state<=ABORT;
            end else begin
                msg_idx<=0;
                mat_idx<=0;
                mat_phase<=0;
                mat_loaded<=0;
                mat_done_seen<=0;
                state<=MAT_START;
            end

        end

        MAT_START: state<=MAT_RUN;

        MAT_V_START: state<=MAT_RUN;

        MAT_RUN: begin

            if(sample_in_valid && sample_in_ready)
                msg_idx<=msg_idx+1'b1;

            if(out_valid && out_ready)
                mat_idx<=mat_idx+1'b1;

            if(sample_done)
                mat_done_seen<=1;

            if(vec_done) begin

                if(mat_idx!=(cfg_pg && !mat_phase ?
                             cfg_w:cfg_v)) begin
                    soft_reset<=1;
                    state<=ABORT;

                end else if(cfg_pg && !mat_phase) begin
                    mat_phase<=1;
                    mat_idx<=0;
                    state<=MAT_V_START;

                end else begin
                    mat_loaded<=1;
                end

            end

            if(mat_loaded && mat_done_seen && !locked) begin
                msg_idx<=0;
                e_idx<=0;
                state<=E_START;
            end

        end

        E_START: state<=E_RUN;

        E_RUN: begin

            if(sample_in_valid && sample_in_ready)
                msg_idx<=msg_idx+1'b1;

            if(e_write)
                e_idx<=e_idx+1'b1;

            if(sample_done)
                state<=E_WAIT;

        end

        E_WAIT: if(!locked) begin

            if(e_idx!=e_len) begin
                soft_reset<=1;
                state<=ABORT;

            end else if(cfg_pg) begin
                state<=EXP_START;

            end else begin
                msg_idx<=0;
                leaf_idx<=0;
                state<=SEED_START;
            end

        end

        EXP_START: begin

            feed_idx<=0;
            exp_count<=0;
            rd_pending<=0;
            buf_valid<=0;
            state<=EXP_RUN;

        end

        EXP_RUN: begin

            rd_pending<=buf_read;

            if(rd_pending)
                buf_valid<=1;

            if(vec_in_valid && vec_in_ready) begin
                buf_valid<=0;
                feed_idx<=feed_idx+1'b1;
            end

            if(vec_out_valid && vec_out_ready)
                exp_count<=exp_count+1'b1;

            if(vec_done) begin

                if(feed_idx!=cfg_m || exp_count!=cfg_n) begin
                    soft_reset<=1;
                    state<=ABORT;
                end else begin
                    msg_idx<=0;
                    leaf_idx<=0;
                    state<=SEED_START;
                end

            end

        end

        SEED_START: state<=SEED_RUN;

        SEED_RUN: begin

            if(seed_in_valid && seed_in_ready)
                msg_idx<=msg_idx+1'b1;

            if(seed_out_valid && seed_out_ready)
                leaf_idx<=leaf_idx+1'b1;

            if(seed_done)
                state<=SEED_WAIT;

        end

        SEED_WAIT: if(!locked && !tree_locked) begin

            if(msg_idx!=rng_len) begin
                soft_reset<=1;
                state<=ABORT;
            end else begin
                done<=1;
                state<=IDLE;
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


assign bus_rst_n=dp_rst_n;
assign bus_request_owner=request_owner;
assign resource_owner=bus_resource_owner;
assign locked=bus_locked;
assign accepted_start=bus_accepted_start;
assign rejected_start=bus_rejected_start;
assign bus_sample_start=sample_start;
assign bus_sample_mode_shake256=(seed_len!=32);
assign bus_sample_msg_len={8'd0,seed_len};
assign bus_sample_dsc=sample_dsc;
assign bus_sample_field0=sample_field0;
assign bus_sample_nonzero0=1'd0;
assign bus_sample_count0=sample_count0;
assign bus_sample_budget0=sample_budget0;
assign bus_sample_field1=sample_field1;
assign bus_sample_nonzero1=1'd0;
assign bus_sample_count1=sample_count1;
assign bus_sample_budget1=sample_budget1;
assign bus_sample_tail_len=16'd0;
assign bus_sample_in_data=sample_in_data;
assign bus_sample_in_valid=sample_in_valid;
assign sample_in_ready=bus_sample_in_ready;
assign sample_data=bus_sample_data;
assign sample_valid=bus_sample_valid;
assign bus_sample_ready=sample_ready;
assign sample_segment=bus_sample_segment;
assign bus_sample_tail_ready=1'd0;
assign sample_busy=bus_sample_busy;
assign sample_done=bus_sample_done;
assign sample_error=bus_sample_error;
assign bus_challenge_start=1'd0;
assign bus_challenge_mode_shake256=1'd0;
assign bus_challenge_msg_len=16'd0;
assign bus_challenge_length_t=10'd0;
assign bus_challenge_weight_w=10'd0;
assign bus_challenge_byte_budget=16'd0;
assign bus_challenge_in_data=8'd0;
assign bus_challenge_in_valid=1'd0;
assign bus_challenge_out_ready=1'd0;
assign bus_tree_request_owner=2'd0;
assign tree_locked=bus_tree_locked;
assign bus_seed_start=seed_start;
assign bus_seed_profile=active_profile;
assign bus_seed_in_data=seed_in_data;
assign bus_seed_in_valid=seed_in_valid;
assign seed_in_ready=bus_seed_in_ready;
assign seed_out_data=bus_seed_out_data;
assign seed_out_leaf=bus_seed_out_leaf;
assign seed_out_word=bus_seed_out_word;
assign seed_out_valid=bus_seed_out_valid;
assign bus_seed_out_ready=seed_out_ready;
assign seed_busy=bus_seed_busy;
assign seed_done=bus_seed_done;
assign seed_error=bus_seed_error;
assign bus_merkle_start=1'd0;
assign bus_merkle_profile=5'd0;
assign bus_merkle_in_data=32'd0;
assign bus_merkle_in_valid=1'd0;
assign bus_merkle_out_ready=1'd0;
assign bus_disclosure_start=1'd0;
assign bus_disclosure_op=2'd0;
assign bus_disclosure_profile=5'd0;
assign bus_disclosure_salt=512'd0;
assign bus_disclosure_payload_words=16'd0;
assign bus_disclosure_challenge_bit=1'd0;
assign bus_disclosure_challenge_valid=1'd0;
assign bus_disclosure_in_data=32'd0;
assign bus_disclosure_in_valid=1'd0;
assign bus_disclosure_out_ready=1'd0;
assign bus_raw_start=raw_start;
assign bus_raw_mode_shake256=(seed_len!=32);
assign bus_raw_msg_len={8'd0,seed_len};
assign bus_raw_out_len={8'd0,both_seeds};
assign bus_raw_dsc=dsc_sk;
assign bus_raw_in_data=raw_in_data;
assign bus_raw_in_valid=raw_in_valid;
assign raw_in_ready=bus_raw_in_ready;
assign raw_out_data=bus_raw_out_data;
assign raw_out_valid=bus_raw_out_valid;
assign bus_raw_out_ready=raw_out_ready;
assign raw_busy=bus_raw_busy;
assign raw_done=bus_raw_done;
assign raw_error=bus_raw_error;
assign bus_vec_start=vec_start;
assign bus_vec_cmd=vec_cmd;
assign bus_vec_profile=active_profile;
assign bus_vec_field_sel=2'd0;
assign bus_vec_length=8'd0;
assign bus_vec_in_a=vec_in_a;
assign bus_vec_in_b=9'd0;
assign bus_vec_in_valid=vec_in_valid;
assign vec_in_ready=bus_vec_in_ready;
assign vec_out_data=bus_vec_out_data;
assign vec_out_index=bus_vec_out_index;
assign vec_out_valid=bus_vec_out_valid;
assign bus_vec_out_ready=vec_out_ready;
assign vec_busy=bus_vec_busy;
assign vec_done=bus_vec_done;
assign vec_error=bus_vec_error;
assign vec_v_loaded=bus_vec_v_loaded;
assign vec_w_loaded=bus_vec_w_loaded;
endmodule
