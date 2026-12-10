module cross_p56_sign(
    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire [15:0] message_len,
    input wire [7:0] in_data,
    input wire in_valid,
    output wire in_ready,
    output wire [7:0] out_data,
    output wire [2:0] out_kind,
    output wire [16:0] out_index,
    output wire out_valid,
    input wire out_ready,
    output wire busy,
    output reg done,error,

    output reg mem_valid,
    input wire mem_ready,
    output reg [18:0] mem_addr,
    output reg [31:0] mem_wdata,
    output reg [3:0] mem_wstrb,
    input wire mem_rvalid,
    output wire mem_rready,
    input wire [31:0] mem_rdata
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
,
output wire  c_active
);

localparam IDLE=0,CONFIG=1,LOAD=2,INIT=3,CTX=4,ROUND=5,
           CH1=6,CH2=7,DISC=8,PACK=9,ABORT=10;

// 505896 logical words = 2023584 bytes.
localparam [18:0]
 A_PAIR=0,A_Y=208832,A_C1=391872,A_C0=445120,
 A_SEED=458432,A_CTX=465088,A_MSG=481472,A_DISC=497856,
 A_HEAD=503880,A_DC=504040,A_D1=504104,A_D2=504168,
 A_ALPHA=504232,A_MASK=505064;

reg [3:0] stage;
reg [4:0] active_profile;
reg [15:0] active_message_len;

wire core_rst_n=rst_n && stage!=ABORT;

wire [1:0] owner=stage==CTX || stage==ROUND ? 2'd1:
                 stage==CH1 ? 2'd2:
                 stage==DISC ? 2'd3:2'd0;

wire [9:0] t,w;
wire [7:0] b,pb,L,n,m,k;
wire [3:0] vw;
wire [15:0] path_len,proof_len;
wire [16:0] sig_len;
wire pg,cfg_valid;
wire [14:0] v_words,w_words;

cross_sign_pack_profile u_p(
 active_profile,t,w,b,pb,L,vw,path_len,proof_len,sig_len
);

cross_vector_profile u_v(
 active_profile,cfg_valid,pg,n,k,m,v_words,w_words
);

wire [7:0] s=b>>1;
wire [8:0] header_len={1'b0,b}+{1'b0,b}+{1'b0,s};

wire [17:0] context_len=
    {3'd0,v_words}+{3'd0,w_words}
    +{10'd0,L}+(pg?{10'd0,n}:18'd0);

wire [17:0] cmt_bytes=t*b;
wire [17:0] seed_words=(t*s)>>2;
wire [17:0] packed_total=t*pb;
wire [17:0] disc_bytes={2'd0,path_len}+{2'd0,proof_len};
wire [17:0] load_len={9'd0,header_len}+{2'd0,active_message_len};

reg launch,done_seen,feed_done,feed_valid,waiting_read;
reg [17:0] load_pos,feed_pos,write_count;
reg [3:0] seg;
reg [9:0] round_id,feed_round;
reg [17:0] round_pair,round_cmt,round_seed,feed_pair,feed_y;
reg [31:0] feed_data;
reg [1:0] read_fmt,read_lane;

wire run=stage>=INIT && stage<=PACK && !launch;
wire can_queue=!mem_valid && !waiting_read;

assign mem_rready=waiting_read;
assign busy=stage!=IDLE;
assign in_ready=stage==LOAD && can_queue && load_pos<load_len;

// Controller interfaces.
wire init_start=launch && stage==INIT;
wire round_start=launch && (stage==CTX || stage==ROUND);
wire chall1_start=launch && stage==CH1;
wire chall2_start=launch && stage==CH2;
wire disclosure_start=launch && stage==DISC;
wire pack_start=launch && stage==PACK;

wire init_iv=run && stage==INIT && feed_valid;
wire round_iv=run && (stage==CTX || stage==ROUND) && feed_valid;
wire chall1_iv=run && stage==CH1 && feed_valid;
wire chall2_iv=run && stage==CH2 && feed_valid;
wire disclosure_iv=run && stage==DISC && feed_valid;
wire pack_iv=run && stage==PACK && feed_valid;

wire init_ir,round_ir,chall1_ir,chall2_ir,disclosure_ir,pack_ir;

wire init_done,round_done,chall1_done,chall2_done;
wire disclosure_done,pack_done;

wire init_error,round_error,chall1_error,chall2_error;
wire disclosure_error,pack_error;

wire init_ov,round_ov,chall1_ov,chall2_ov;
wire disclosure_ov,round_context;

wire [31:0] init_od,chall1_od,disclosure_od;
wire [8:0] round_od,chall2_od;
wire [2:0] init_ok,chall1_ok;
wire [3:0] round_ok;
wire [1:0] chall2_ok;
wire disclosure_ok;
wire [15:0] init_oi,round_oi,chall1_oi,disclosure_oi;
wire [17:0] chall2_oi;

wire init_or=stage==INIT && (init_ok==0 || can_queue);

wire round_store=(round_ok==(pg?4'd2:4'd0))
                 || round_ok==1
                 || round_ok==(pg?4'd3:4'd4)
                 || round_ok==9 || round_ok==10;

wire round_or=(stage==CTX || stage==ROUND)
              && (!round_store || can_queue);

wire chall1_store=chall1_ok==2 || chall1_ok==4 || chall1_ok==5;

wire chall1_or=stage==CH1 && (!chall1_store || can_queue);
wire chall2_or=stage==CH2 && (chall2_ok==0 || can_queue);
wire disclosure_or=stage==DISC && can_queue;

wire pack_ov;
wire [7:0] pack_od;
wire [2:0] pack_ok;
wire [16:0] pack_oi;

assign out_valid=stage==PACK && pack_ov;
assign out_data=pack_od;
assign out_kind=pack_ok;
assign out_index=pack_oi;

wire  init_dp_rst_n;
wire  round_dp_rst_n;
wire  chall1_dp_rst_n;
wire  disclosure_dp_rst_n;
wire shared_rst_n;
assign shared_rst_n=(owner==2'd0) ? init_dp_rst_n : (owner==2'd1) ? round_dp_rst_n : (owner==2'd2) ? chall1_dp_rst_n : (owner==2'd3) ? disclosure_dp_rst_n : core_rst_n;
wire [1:0] dp_request_owner;
wire [1:0] init_dp_request_owner;
wire [1:0] round_dp_request_owner;
wire [1:0] chall1_dp_request_owner;
wire [1:0] disclosure_dp_request_owner;
assign dp_request_owner=(owner==2'd0) ? init_dp_request_owner : (owner==2'd1) ? round_dp_request_owner : (owner==2'd2) ? chall1_dp_request_owner : (owner==2'd3) ? disclosure_dp_request_owner : 0;
wire [1:0] dp_resource_owner;
wire  dp_locked;
wire [3:0] dp_accepted_start;
wire [3:0] dp_rejected_start;
wire  dp_sample_start;
wire  init_dp_sample_start;
wire  round_dp_sample_start;
wire  chall1_dp_sample_start;
assign dp_sample_start=(owner==2'd0) ? init_dp_sample_start : (owner==2'd1) ? round_dp_sample_start : (owner==2'd2) ? chall1_dp_sample_start : 0;
wire  dp_sample_mode_shake256;
wire  init_dp_sample_mode_shake256;
wire  round_dp_sample_mode_shake256;
wire  chall1_dp_sample_mode_shake256;
assign dp_sample_mode_shake256=(owner==2'd0) ? init_dp_sample_mode_shake256 : (owner==2'd1) ? round_dp_sample_mode_shake256 : (owner==2'd2) ? chall1_dp_sample_mode_shake256 : 0;
wire [15:0] dp_sample_msg_len;
wire [15:0] init_dp_sample_msg_len;
wire [15:0] round_dp_sample_msg_len;
wire [15:0] chall1_dp_sample_msg_len;
assign dp_sample_msg_len=(owner==2'd0) ? init_dp_sample_msg_len : (owner==2'd1) ? round_dp_sample_msg_len : (owner==2'd2) ? chall1_dp_sample_msg_len : 0;
wire [15:0] dp_sample_dsc;
wire [15:0] init_dp_sample_dsc;
wire [15:0] round_dp_sample_dsc;
wire [15:0] chall1_dp_sample_dsc;
assign dp_sample_dsc=(owner==2'd0) ? init_dp_sample_dsc : (owner==2'd1) ? round_dp_sample_dsc : (owner==2'd2) ? chall1_dp_sample_dsc : 0;
wire [1:0] dp_sample_field0;
wire [1:0] init_dp_sample_field0;
wire [1:0] round_dp_sample_field0;
wire [1:0] chall1_dp_sample_field0;
assign dp_sample_field0=(owner==2'd0) ? init_dp_sample_field0 : (owner==2'd1) ? round_dp_sample_field0 : (owner==2'd2) ? chall1_dp_sample_field0 : 0;
wire  dp_sample_nonzero0;
wire  init_dp_sample_nonzero0;
wire  round_dp_sample_nonzero0;
wire  chall1_dp_sample_nonzero0;
assign dp_sample_nonzero0=(owner==2'd0) ? init_dp_sample_nonzero0 : (owner==2'd1) ? round_dp_sample_nonzero0 : (owner==2'd2) ? chall1_dp_sample_nonzero0 : 0;
wire [15:0] dp_sample_count0;
wire [15:0] init_dp_sample_count0;
wire [15:0] round_dp_sample_count0;
wire [15:0] chall1_dp_sample_count0;
assign dp_sample_count0=(owner==2'd0) ? init_dp_sample_count0 : (owner==2'd1) ? round_dp_sample_count0 : (owner==2'd2) ? chall1_dp_sample_count0 : 0;
wire [15:0] dp_sample_budget0;
wire [15:0] init_dp_sample_budget0;
wire [15:0] round_dp_sample_budget0;
wire [15:0] chall1_dp_sample_budget0;
assign dp_sample_budget0=(owner==2'd0) ? init_dp_sample_budget0 : (owner==2'd1) ? round_dp_sample_budget0 : (owner==2'd2) ? chall1_dp_sample_budget0 : 0;
wire [1:0] dp_sample_field1;
wire [1:0] init_dp_sample_field1;
wire [1:0] round_dp_sample_field1;
wire [1:0] chall1_dp_sample_field1;
assign dp_sample_field1=(owner==2'd0) ? init_dp_sample_field1 : (owner==2'd1) ? round_dp_sample_field1 : (owner==2'd2) ? chall1_dp_sample_field1 : 0;
wire  dp_sample_nonzero1;
wire  init_dp_sample_nonzero1;
wire  round_dp_sample_nonzero1;
wire  chall1_dp_sample_nonzero1;
assign dp_sample_nonzero1=(owner==2'd0) ? init_dp_sample_nonzero1 : (owner==2'd1) ? round_dp_sample_nonzero1 : (owner==2'd2) ? chall1_dp_sample_nonzero1 : 0;
wire [15:0] dp_sample_count1;
wire [15:0] init_dp_sample_count1;
wire [15:0] round_dp_sample_count1;
wire [15:0] chall1_dp_sample_count1;
assign dp_sample_count1=(owner==2'd0) ? init_dp_sample_count1 : (owner==2'd1) ? round_dp_sample_count1 : (owner==2'd2) ? chall1_dp_sample_count1 : 0;
wire [15:0] dp_sample_budget1;
wire [15:0] init_dp_sample_budget1;
wire [15:0] round_dp_sample_budget1;
wire [15:0] chall1_dp_sample_budget1;
assign dp_sample_budget1=(owner==2'd0) ? init_dp_sample_budget1 : (owner==2'd1) ? round_dp_sample_budget1 : (owner==2'd2) ? chall1_dp_sample_budget1 : 0;
wire [15:0] dp_sample_tail_len;
wire [15:0] init_dp_sample_tail_len;
wire [15:0] round_dp_sample_tail_len;
wire [15:0] chall1_dp_sample_tail_len;
assign dp_sample_tail_len=(owner==2'd0) ? init_dp_sample_tail_len : (owner==2'd1) ? round_dp_sample_tail_len : (owner==2'd2) ? chall1_dp_sample_tail_len : 0;
wire [7:0] dp_sample_in_data;
wire [7:0] init_dp_sample_in_data;
wire [7:0] round_dp_sample_in_data;
wire [7:0] chall1_dp_sample_in_data;
assign dp_sample_in_data=(owner==2'd0) ? init_dp_sample_in_data : (owner==2'd1) ? round_dp_sample_in_data : (owner==2'd2) ? chall1_dp_sample_in_data : 0;
wire  dp_sample_in_valid;
wire  init_dp_sample_in_valid;
wire  round_dp_sample_in_valid;
wire  chall1_dp_sample_in_valid;
assign dp_sample_in_valid=(owner==2'd0) ? init_dp_sample_in_valid : (owner==2'd1) ? round_dp_sample_in_valid : (owner==2'd2) ? chall1_dp_sample_in_valid : 0;
wire  dp_sample_in_ready;
wire [8:0] dp_sample_data;
wire  dp_sample_valid;
wire  dp_sample_ready;
wire  init_dp_sample_ready;
wire  round_dp_sample_ready;
wire  chall1_dp_sample_ready;
assign dp_sample_ready=(owner==2'd0) ? init_dp_sample_ready : (owner==2'd1) ? round_dp_sample_ready : (owner==2'd2) ? chall1_dp_sample_ready : 0;
wire  dp_sample_segment;
wire [7:0] dp_sample_tail_data;
wire  dp_sample_tail_valid;
wire  dp_sample_tail_ready;
wire  init_dp_sample_tail_ready;
wire  round_dp_sample_tail_ready;
wire  chall1_dp_sample_tail_ready;
assign dp_sample_tail_ready=(owner==2'd0) ? init_dp_sample_tail_ready : (owner==2'd1) ? round_dp_sample_tail_ready : (owner==2'd2) ? chall1_dp_sample_tail_ready : 0;
wire  dp_sample_busy;
wire  dp_sample_done;
wire  dp_sample_error;
wire  dp_challenge_start;
wire  init_dp_challenge_start;
wire  round_dp_challenge_start;
wire  chall1_dp_challenge_start;
assign dp_challenge_start=(owner==2'd0) ? init_dp_challenge_start : (owner==2'd1) ? round_dp_challenge_start : (owner==2'd2) ? chall1_dp_challenge_start : 0;
wire  dp_challenge_mode_shake256;
wire  init_dp_challenge_mode_shake256;
wire  round_dp_challenge_mode_shake256;
wire  chall1_dp_challenge_mode_shake256;
assign dp_challenge_mode_shake256=(owner==2'd0) ? init_dp_challenge_mode_shake256 : (owner==2'd1) ? round_dp_challenge_mode_shake256 : (owner==2'd2) ? chall1_dp_challenge_mode_shake256 : 0;
wire [15:0] dp_challenge_msg_len;
wire [15:0] init_dp_challenge_msg_len;
wire [15:0] round_dp_challenge_msg_len;
wire [15:0] chall1_dp_challenge_msg_len;
assign dp_challenge_msg_len=(owner==2'd0) ? init_dp_challenge_msg_len : (owner==2'd1) ? round_dp_challenge_msg_len : (owner==2'd2) ? chall1_dp_challenge_msg_len : 0;
wire [9:0] dp_challenge_length_t;
wire [9:0] init_dp_challenge_length_t;
wire [9:0] round_dp_challenge_length_t;
wire [9:0] chall1_dp_challenge_length_t;
assign dp_challenge_length_t=(owner==2'd0) ? init_dp_challenge_length_t : (owner==2'd1) ? round_dp_challenge_length_t : (owner==2'd2) ? chall1_dp_challenge_length_t : 0;
wire [9:0] dp_challenge_weight_w;
wire [9:0] init_dp_challenge_weight_w;
wire [9:0] round_dp_challenge_weight_w;
wire [9:0] chall1_dp_challenge_weight_w;
assign dp_challenge_weight_w=(owner==2'd0) ? init_dp_challenge_weight_w : (owner==2'd1) ? round_dp_challenge_weight_w : (owner==2'd2) ? chall1_dp_challenge_weight_w : 0;
wire [15:0] dp_challenge_byte_budget;
wire [15:0] init_dp_challenge_byte_budget;
wire [15:0] round_dp_challenge_byte_budget;
wire [15:0] chall1_dp_challenge_byte_budget;
assign dp_challenge_byte_budget=(owner==2'd0) ? init_dp_challenge_byte_budget : (owner==2'd1) ? round_dp_challenge_byte_budget : (owner==2'd2) ? chall1_dp_challenge_byte_budget : 0;
wire [7:0] dp_challenge_in_data;
wire [7:0] init_dp_challenge_in_data;
wire [7:0] round_dp_challenge_in_data;
wire [7:0] chall1_dp_challenge_in_data;
assign dp_challenge_in_data=(owner==2'd0) ? init_dp_challenge_in_data : (owner==2'd1) ? round_dp_challenge_in_data : (owner==2'd2) ? chall1_dp_challenge_in_data : 0;
wire  dp_challenge_in_valid;
wire  init_dp_challenge_in_valid;
wire  round_dp_challenge_in_valid;
wire  chall1_dp_challenge_in_valid;
assign dp_challenge_in_valid=(owner==2'd0) ? init_dp_challenge_in_valid : (owner==2'd1) ? round_dp_challenge_in_valid : (owner==2'd2) ? chall1_dp_challenge_in_valid : 0;
wire  dp_challenge_in_ready;
wire  dp_challenge_out_bit;
wire [9:0] dp_challenge_out_index;
wire  dp_challenge_out_valid;
wire  dp_challenge_out_ready;
wire  init_dp_challenge_out_ready;
wire  round_dp_challenge_out_ready;
wire  chall1_dp_challenge_out_ready;
assign dp_challenge_out_ready=(owner==2'd0) ? init_dp_challenge_out_ready : (owner==2'd1) ? round_dp_challenge_out_ready : (owner==2'd2) ? chall1_dp_challenge_out_ready : 0;
wire  dp_challenge_busy;
wire  dp_challenge_done;
wire  dp_challenge_error;
wire [1:0] dp_tree_request_owner;
wire [1:0] init_dp_tree_request_owner;
wire [1:0] round_dp_tree_request_owner;
wire [1:0] chall1_dp_tree_request_owner;
wire [1:0] disclosure_dp_tree_request_owner;
assign dp_tree_request_owner=(owner==2'd0) ? init_dp_tree_request_owner : (owner==2'd1) ? round_dp_tree_request_owner : (owner==2'd2) ? chall1_dp_tree_request_owner : (owner==2'd3) ? disclosure_dp_tree_request_owner : 0;
wire [1:0] dp_tree_resource_owner;
wire  dp_tree_locked;
wire  dp_seed_start;
wire  init_dp_seed_start;
wire  round_dp_seed_start;
wire  chall1_dp_seed_start;
wire  disclosure_dp_seed_start;
assign dp_seed_start=(owner==2'd0) ? init_dp_seed_start : (owner==2'd1) ? round_dp_seed_start : (owner==2'd2) ? chall1_dp_seed_start : (owner==2'd3) ? disclosure_dp_seed_start : 0;
wire [4:0] dp_seed_profile;
wire [4:0] init_dp_seed_profile;
wire [4:0] round_dp_seed_profile;
wire [4:0] chall1_dp_seed_profile;
wire [4:0] disclosure_dp_seed_profile;
assign dp_seed_profile=(owner==2'd0) ? init_dp_seed_profile : (owner==2'd1) ? round_dp_seed_profile : (owner==2'd2) ? chall1_dp_seed_profile : (owner==2'd3) ? disclosure_dp_seed_profile : 0;
wire [7:0] dp_seed_in_data;
wire [7:0] init_dp_seed_in_data;
wire [7:0] round_dp_seed_in_data;
wire [7:0] chall1_dp_seed_in_data;
wire [7:0] disclosure_dp_seed_in_data;
assign dp_seed_in_data=(owner==2'd0) ? init_dp_seed_in_data : (owner==2'd1) ? round_dp_seed_in_data : (owner==2'd2) ? chall1_dp_seed_in_data : (owner==2'd3) ? disclosure_dp_seed_in_data : 0;
wire  dp_seed_in_valid;
wire  init_dp_seed_in_valid;
wire  round_dp_seed_in_valid;
wire  chall1_dp_seed_in_valid;
wire  disclosure_dp_seed_in_valid;
assign dp_seed_in_valid=(owner==2'd0) ? init_dp_seed_in_valid : (owner==2'd1) ? round_dp_seed_in_valid : (owner==2'd2) ? chall1_dp_seed_in_valid : (owner==2'd3) ? disclosure_dp_seed_in_valid : 0;
wire  dp_seed_in_ready;
wire [31:0] dp_seed_out_data;
wire [9:0] dp_seed_out_leaf;
wire [3:0] dp_seed_out_word;
wire  dp_seed_out_valid;
wire  dp_seed_out_ready;
wire  init_dp_seed_out_ready;
wire  round_dp_seed_out_ready;
wire  chall1_dp_seed_out_ready;
wire  disclosure_dp_seed_out_ready;
assign dp_seed_out_ready=(owner==2'd0) ? init_dp_seed_out_ready : (owner==2'd1) ? round_dp_seed_out_ready : (owner==2'd2) ? chall1_dp_seed_out_ready : (owner==2'd3) ? disclosure_dp_seed_out_ready : 0;
wire  dp_seed_busy;
wire  dp_seed_done;
wire  dp_seed_error;
wire  dp_merkle_start;
wire  init_dp_merkle_start;
wire  round_dp_merkle_start;
wire  chall1_dp_merkle_start;
wire  disclosure_dp_merkle_start;
assign dp_merkle_start=(owner==2'd0) ? init_dp_merkle_start : (owner==2'd1) ? round_dp_merkle_start : (owner==2'd2) ? chall1_dp_merkle_start : (owner==2'd3) ? disclosure_dp_merkle_start : 0;
wire [4:0] dp_merkle_profile;
wire [4:0] init_dp_merkle_profile;
wire [4:0] round_dp_merkle_profile;
wire [4:0] chall1_dp_merkle_profile;
wire [4:0] disclosure_dp_merkle_profile;
assign dp_merkle_profile=(owner==2'd0) ? init_dp_merkle_profile : (owner==2'd1) ? round_dp_merkle_profile : (owner==2'd2) ? chall1_dp_merkle_profile : (owner==2'd3) ? disclosure_dp_merkle_profile : 0;
wire [31:0] dp_merkle_in_data;
wire [31:0] init_dp_merkle_in_data;
wire [31:0] round_dp_merkle_in_data;
wire [31:0] chall1_dp_merkle_in_data;
wire [31:0] disclosure_dp_merkle_in_data;
assign dp_merkle_in_data=(owner==2'd0) ? init_dp_merkle_in_data : (owner==2'd1) ? round_dp_merkle_in_data : (owner==2'd2) ? chall1_dp_merkle_in_data : (owner==2'd3) ? disclosure_dp_merkle_in_data : 0;
wire  dp_merkle_in_valid;
wire  init_dp_merkle_in_valid;
wire  round_dp_merkle_in_valid;
wire  chall1_dp_merkle_in_valid;
wire  disclosure_dp_merkle_in_valid;
assign dp_merkle_in_valid=(owner==2'd0) ? init_dp_merkle_in_valid : (owner==2'd1) ? round_dp_merkle_in_valid : (owner==2'd2) ? chall1_dp_merkle_in_valid : (owner==2'd3) ? disclosure_dp_merkle_in_valid : 0;
wire  dp_merkle_in_ready;
wire [31:0] dp_merkle_out_data;
wire [3:0] dp_merkle_out_word;
wire  dp_merkle_out_valid;
wire  dp_merkle_out_ready;
wire  init_dp_merkle_out_ready;
wire  round_dp_merkle_out_ready;
wire  chall1_dp_merkle_out_ready;
wire  disclosure_dp_merkle_out_ready;
assign dp_merkle_out_ready=(owner==2'd0) ? init_dp_merkle_out_ready : (owner==2'd1) ? round_dp_merkle_out_ready : (owner==2'd2) ? chall1_dp_merkle_out_ready : (owner==2'd3) ? disclosure_dp_merkle_out_ready : 0;
wire  dp_merkle_busy;
wire  dp_merkle_done;
wire  dp_merkle_error;
wire  dp_disclosure_start;
wire  init_dp_disclosure_start;
wire  round_dp_disclosure_start;
wire  chall1_dp_disclosure_start;
wire  disclosure_dp_disclosure_start;
assign dp_disclosure_start=(owner==2'd0) ? init_dp_disclosure_start : (owner==2'd1) ? round_dp_disclosure_start : (owner==2'd2) ? chall1_dp_disclosure_start : (owner==2'd3) ? disclosure_dp_disclosure_start : 0;
wire [1:0] dp_disclosure_op;
wire [1:0] init_dp_disclosure_op;
wire [1:0] round_dp_disclosure_op;
wire [1:0] chall1_dp_disclosure_op;
wire [1:0] disclosure_dp_disclosure_op;
assign dp_disclosure_op=(owner==2'd0) ? init_dp_disclosure_op : (owner==2'd1) ? round_dp_disclosure_op : (owner==2'd2) ? chall1_dp_disclosure_op : (owner==2'd3) ? disclosure_dp_disclosure_op : 0;
wire [4:0] dp_disclosure_profile;
wire [4:0] init_dp_disclosure_profile;
wire [4:0] round_dp_disclosure_profile;
wire [4:0] chall1_dp_disclosure_profile;
wire [4:0] disclosure_dp_disclosure_profile;
assign dp_disclosure_profile=(owner==2'd0) ? init_dp_disclosure_profile : (owner==2'd1) ? round_dp_disclosure_profile : (owner==2'd2) ? chall1_dp_disclosure_profile : (owner==2'd3) ? disclosure_dp_disclosure_profile : 0;
wire [511:0] dp_disclosure_salt;
wire [511:0] init_dp_disclosure_salt;
wire [511:0] round_dp_disclosure_salt;
wire [511:0] chall1_dp_disclosure_salt;
wire [511:0] disclosure_dp_disclosure_salt;
assign dp_disclosure_salt=(owner==2'd0) ? init_dp_disclosure_salt : (owner==2'd1) ? round_dp_disclosure_salt : (owner==2'd2) ? chall1_dp_disclosure_salt : (owner==2'd3) ? disclosure_dp_disclosure_salt : 0;
wire [15:0] dp_disclosure_payload_words;
wire [15:0] init_dp_disclosure_payload_words;
wire [15:0] round_dp_disclosure_payload_words;
wire [15:0] chall1_dp_disclosure_payload_words;
wire [15:0] disclosure_dp_disclosure_payload_words;
assign dp_disclosure_payload_words=(owner==2'd0) ? init_dp_disclosure_payload_words : (owner==2'd1) ? round_dp_disclosure_payload_words : (owner==2'd2) ? chall1_dp_disclosure_payload_words : (owner==2'd3) ? disclosure_dp_disclosure_payload_words : 0;
wire  dp_disclosure_challenge_bit;
wire  init_dp_disclosure_challenge_bit;
wire  round_dp_disclosure_challenge_bit;
wire  chall1_dp_disclosure_challenge_bit;
wire  disclosure_dp_disclosure_challenge_bit;
assign dp_disclosure_challenge_bit=(owner==2'd0) ? init_dp_disclosure_challenge_bit : (owner==2'd1) ? round_dp_disclosure_challenge_bit : (owner==2'd2) ? chall1_dp_disclosure_challenge_bit : (owner==2'd3) ? disclosure_dp_disclosure_challenge_bit : 0;
wire  dp_disclosure_challenge_valid;
wire  init_dp_disclosure_challenge_valid;
wire  round_dp_disclosure_challenge_valid;
wire  chall1_dp_disclosure_challenge_valid;
wire  disclosure_dp_disclosure_challenge_valid;
assign dp_disclosure_challenge_valid=(owner==2'd0) ? init_dp_disclosure_challenge_valid : (owner==2'd1) ? round_dp_disclosure_challenge_valid : (owner==2'd2) ? chall1_dp_disclosure_challenge_valid : (owner==2'd3) ? disclosure_dp_disclosure_challenge_valid : 0;
wire  dp_disclosure_challenge_ready;
wire [31:0] dp_disclosure_in_data;
wire [31:0] init_dp_disclosure_in_data;
wire [31:0] round_dp_disclosure_in_data;
wire [31:0] chall1_dp_disclosure_in_data;
wire [31:0] disclosure_dp_disclosure_in_data;
assign dp_disclosure_in_data=(owner==2'd0) ? init_dp_disclosure_in_data : (owner==2'd1) ? round_dp_disclosure_in_data : (owner==2'd2) ? chall1_dp_disclosure_in_data : (owner==2'd3) ? disclosure_dp_disclosure_in_data : 0;
wire  dp_disclosure_in_valid;
wire  init_dp_disclosure_in_valid;
wire  round_dp_disclosure_in_valid;
wire  chall1_dp_disclosure_in_valid;
wire  disclosure_dp_disclosure_in_valid;
assign dp_disclosure_in_valid=(owner==2'd0) ? init_dp_disclosure_in_valid : (owner==2'd1) ? round_dp_disclosure_in_valid : (owner==2'd2) ? chall1_dp_disclosure_in_valid : (owner==2'd3) ? disclosure_dp_disclosure_in_valid : 0;
wire  dp_disclosure_in_ready;
wire [31:0] dp_disclosure_out_data;
wire  dp_disclosure_out_valid;
wire  dp_disclosure_out_ready;
wire  init_dp_disclosure_out_ready;
wire  round_dp_disclosure_out_ready;
wire  chall1_dp_disclosure_out_ready;
wire  disclosure_dp_disclosure_out_ready;
assign dp_disclosure_out_ready=(owner==2'd0) ? init_dp_disclosure_out_ready : (owner==2'd1) ? round_dp_disclosure_out_ready : (owner==2'd2) ? chall1_dp_disclosure_out_ready : (owner==2'd3) ? disclosure_dp_disclosure_out_ready : 0;
wire [10:0] dp_disclosure_out_node;
wire [3:0] dp_disclosure_out_word;
wire  dp_disclosure_busy;
wire  dp_disclosure_done;
wire  dp_disclosure_error;
wire [10:0] dp_disclosure_published_count;
wire  dp_raw_start;
wire  init_dp_raw_start;
wire  round_dp_raw_start;
wire  chall1_dp_raw_start;
assign dp_raw_start=(owner==2'd0) ? init_dp_raw_start : (owner==2'd1) ? round_dp_raw_start : (owner==2'd2) ? chall1_dp_raw_start : 0;
wire  dp_raw_mode_shake256;
wire  init_dp_raw_mode_shake256;
wire  round_dp_raw_mode_shake256;
wire  chall1_dp_raw_mode_shake256;
assign dp_raw_mode_shake256=(owner==2'd0) ? init_dp_raw_mode_shake256 : (owner==2'd1) ? round_dp_raw_mode_shake256 : (owner==2'd2) ? chall1_dp_raw_mode_shake256 : 0;
wire [15:0] dp_raw_msg_len;
wire [15:0] init_dp_raw_msg_len;
wire [15:0] round_dp_raw_msg_len;
wire [15:0] chall1_dp_raw_msg_len;
assign dp_raw_msg_len=(owner==2'd0) ? init_dp_raw_msg_len : (owner==2'd1) ? round_dp_raw_msg_len : (owner==2'd2) ? chall1_dp_raw_msg_len : 0;
wire [15:0] dp_raw_out_len;
wire [15:0] init_dp_raw_out_len;
wire [15:0] round_dp_raw_out_len;
wire [15:0] chall1_dp_raw_out_len;
assign dp_raw_out_len=(owner==2'd0) ? init_dp_raw_out_len : (owner==2'd1) ? round_dp_raw_out_len : (owner==2'd2) ? chall1_dp_raw_out_len : 0;
wire [15:0] dp_raw_dsc;
wire [15:0] init_dp_raw_dsc;
wire [15:0] round_dp_raw_dsc;
wire [15:0] chall1_dp_raw_dsc;
assign dp_raw_dsc=(owner==2'd0) ? init_dp_raw_dsc : (owner==2'd1) ? round_dp_raw_dsc : (owner==2'd2) ? chall1_dp_raw_dsc : 0;
wire [7:0] dp_raw_in_data;
wire [7:0] init_dp_raw_in_data;
wire [7:0] round_dp_raw_in_data;
wire [7:0] chall1_dp_raw_in_data;
assign dp_raw_in_data=(owner==2'd0) ? init_dp_raw_in_data : (owner==2'd1) ? round_dp_raw_in_data : (owner==2'd2) ? chall1_dp_raw_in_data : 0;
wire  dp_raw_in_valid;
wire  init_dp_raw_in_valid;
wire  round_dp_raw_in_valid;
wire  chall1_dp_raw_in_valid;
assign dp_raw_in_valid=(owner==2'd0) ? init_dp_raw_in_valid : (owner==2'd1) ? round_dp_raw_in_valid : (owner==2'd2) ? chall1_dp_raw_in_valid : 0;
wire  dp_raw_in_ready;
wire [7:0] dp_raw_out_data;
wire  dp_raw_out_valid;
wire  dp_raw_out_ready;
wire  init_dp_raw_out_ready;
wire  round_dp_raw_out_ready;
wire  chall1_dp_raw_out_ready;
assign dp_raw_out_ready=(owner==2'd0) ? init_dp_raw_out_ready : (owner==2'd1) ? round_dp_raw_out_ready : (owner==2'd2) ? chall1_dp_raw_out_ready : 0;
wire  dp_raw_busy;
wire  dp_raw_done;
wire  dp_raw_error;
wire  dp_vec_start;
wire  init_dp_vec_start;
wire  round_dp_vec_start;
wire  chall1_dp_vec_start;
assign dp_vec_start=(owner==2'd0) ? init_dp_vec_start : (owner==2'd1) ? round_dp_vec_start : (owner==2'd2) ? chall1_dp_vec_start : 0;
wire [2:0] dp_vec_cmd;
wire [2:0] init_dp_vec_cmd;
wire [2:0] round_dp_vec_cmd;
wire [2:0] chall1_dp_vec_cmd;
assign dp_vec_cmd=(owner==2'd0) ? init_dp_vec_cmd : (owner==2'd1) ? round_dp_vec_cmd : (owner==2'd2) ? chall1_dp_vec_cmd : 0;
wire [4:0] dp_vec_profile;
wire [4:0] init_dp_vec_profile;
wire [4:0] round_dp_vec_profile;
wire [4:0] chall1_dp_vec_profile;
assign dp_vec_profile=(owner==2'd0) ? init_dp_vec_profile : (owner==2'd1) ? round_dp_vec_profile : (owner==2'd2) ? chall1_dp_vec_profile : 0;
wire [1:0] dp_vec_field_sel;
wire [1:0] init_dp_vec_field_sel;
wire [1:0] round_dp_vec_field_sel;
wire [1:0] chall1_dp_vec_field_sel;
assign dp_vec_field_sel=(owner==2'd0) ? init_dp_vec_field_sel : (owner==2'd1) ? round_dp_vec_field_sel : (owner==2'd2) ? chall1_dp_vec_field_sel : 0;
wire [7:0] dp_vec_length;
wire [7:0] init_dp_vec_length;
wire [7:0] round_dp_vec_length;
wire [7:0] chall1_dp_vec_length;
assign dp_vec_length=(owner==2'd0) ? init_dp_vec_length : (owner==2'd1) ? round_dp_vec_length : (owner==2'd2) ? chall1_dp_vec_length : 0;
wire [8:0] dp_vec_in_a;
wire [8:0] init_dp_vec_in_a;
wire [8:0] round_dp_vec_in_a;
wire [8:0] chall1_dp_vec_in_a;
assign dp_vec_in_a=(owner==2'd0) ? init_dp_vec_in_a : (owner==2'd1) ? round_dp_vec_in_a : (owner==2'd2) ? chall1_dp_vec_in_a : 0;
wire [8:0] dp_vec_in_b;
wire [8:0] init_dp_vec_in_b;
wire [8:0] round_dp_vec_in_b;
wire [8:0] chall1_dp_vec_in_b;
assign dp_vec_in_b=(owner==2'd0) ? init_dp_vec_in_b : (owner==2'd1) ? round_dp_vec_in_b : (owner==2'd2) ? chall1_dp_vec_in_b : 0;
wire  dp_vec_in_valid;
wire  init_dp_vec_in_valid;
wire  round_dp_vec_in_valid;
wire  chall1_dp_vec_in_valid;
assign dp_vec_in_valid=(owner==2'd0) ? init_dp_vec_in_valid : (owner==2'd1) ? round_dp_vec_in_valid : (owner==2'd2) ? chall1_dp_vec_in_valid : 0;
wire  dp_vec_in_ready;
wire [8:0] dp_vec_out_data;
wire [7:0] dp_vec_out_index;
wire  dp_vec_out_valid;
wire  dp_vec_out_ready;
wire  init_dp_vec_out_ready;
wire  round_dp_vec_out_ready;
wire  chall1_dp_vec_out_ready;
assign dp_vec_out_ready=(owner==2'd0) ? init_dp_vec_out_ready : (owner==2'd1) ? round_dp_vec_out_ready : (owner==2'd2) ? chall1_dp_vec_out_ready : 0;
wire  dp_vec_busy;
wire  dp_vec_done;
wire  dp_vec_error;
wire  dp_vec_v_loaded;
wire  dp_vec_w_loaded;
cross_sign_init_client u_init(
.clk(clk),
.rst_n(core_rst_n),
.start(init_start),
.profile(active_profile),
.in_data(feed_data[7:0]),
.in_valid(init_iv),
.in_ready(init_ir),
.out_data(init_od),
.out_kind(init_ok),
.out_index(init_oi),
.out_valid(init_ov),
.out_ready(init_or),
.busy(),
.done(init_done),
.error(init_error),
.bus_rst_n(init_dp_rst_n),
.bus_request_owner(init_dp_request_owner),
.bus_resource_owner(dp_resource_owner),
.bus_locked(dp_locked),
.bus_accepted_start(dp_accepted_start),
.bus_rejected_start(dp_rejected_start),
.bus_sample_start(init_dp_sample_start),
.bus_sample_mode_shake256(init_dp_sample_mode_shake256),
.bus_sample_msg_len(init_dp_sample_msg_len),
.bus_sample_dsc(init_dp_sample_dsc),
.bus_sample_field0(init_dp_sample_field0),
.bus_sample_nonzero0(init_dp_sample_nonzero0),
.bus_sample_count0(init_dp_sample_count0),
.bus_sample_budget0(init_dp_sample_budget0),
.bus_sample_field1(init_dp_sample_field1),
.bus_sample_nonzero1(init_dp_sample_nonzero1),
.bus_sample_count1(init_dp_sample_count1),
.bus_sample_budget1(init_dp_sample_budget1),
.bus_sample_tail_len(init_dp_sample_tail_len),
.bus_sample_in_data(init_dp_sample_in_data),
.bus_sample_in_valid(init_dp_sample_in_valid),
.bus_sample_in_ready(dp_sample_in_ready),
.bus_sample_data(dp_sample_data),
.bus_sample_valid(dp_sample_valid),
.bus_sample_ready(init_dp_sample_ready),
.bus_sample_segment(dp_sample_segment),
.bus_sample_tail_ready(init_dp_sample_tail_ready),
.bus_sample_busy(dp_sample_busy),
.bus_sample_done(dp_sample_done),
.bus_sample_error(dp_sample_error),
.bus_challenge_start(init_dp_challenge_start),
.bus_challenge_mode_shake256(init_dp_challenge_mode_shake256),
.bus_challenge_msg_len(init_dp_challenge_msg_len),
.bus_challenge_length_t(init_dp_challenge_length_t),
.bus_challenge_weight_w(init_dp_challenge_weight_w),
.bus_challenge_byte_budget(init_dp_challenge_byte_budget),
.bus_challenge_in_data(init_dp_challenge_in_data),
.bus_challenge_in_valid(init_dp_challenge_in_valid),
.bus_challenge_out_ready(init_dp_challenge_out_ready),
.bus_tree_request_owner(init_dp_tree_request_owner),
.bus_tree_locked(dp_tree_locked),
.bus_seed_start(init_dp_seed_start),
.bus_seed_profile(init_dp_seed_profile),
.bus_seed_in_data(init_dp_seed_in_data),
.bus_seed_in_valid(init_dp_seed_in_valid),
.bus_seed_in_ready(dp_seed_in_ready),
.bus_seed_out_data(dp_seed_out_data),
.bus_seed_out_leaf(dp_seed_out_leaf),
.bus_seed_out_word(dp_seed_out_word),
.bus_seed_out_valid(dp_seed_out_valid),
.bus_seed_out_ready(init_dp_seed_out_ready),
.bus_seed_busy(dp_seed_busy),
.bus_seed_done(dp_seed_done),
.bus_seed_error(dp_seed_error),
.bus_merkle_start(init_dp_merkle_start),
.bus_merkle_profile(init_dp_merkle_profile),
.bus_merkle_in_data(init_dp_merkle_in_data),
.bus_merkle_in_valid(init_dp_merkle_in_valid),
.bus_merkle_out_ready(init_dp_merkle_out_ready),
.bus_disclosure_start(init_dp_disclosure_start),
.bus_disclosure_op(init_dp_disclosure_op),
.bus_disclosure_profile(init_dp_disclosure_profile),
.bus_disclosure_salt(init_dp_disclosure_salt),
.bus_disclosure_payload_words(init_dp_disclosure_payload_words),
.bus_disclosure_challenge_bit(init_dp_disclosure_challenge_bit),
.bus_disclosure_challenge_valid(init_dp_disclosure_challenge_valid),
.bus_disclosure_in_data(init_dp_disclosure_in_data),
.bus_disclosure_in_valid(init_dp_disclosure_in_valid),
.bus_disclosure_out_ready(init_dp_disclosure_out_ready),
.bus_raw_start(init_dp_raw_start),
.bus_raw_mode_shake256(init_dp_raw_mode_shake256),
.bus_raw_msg_len(init_dp_raw_msg_len),
.bus_raw_out_len(init_dp_raw_out_len),
.bus_raw_dsc(init_dp_raw_dsc),
.bus_raw_in_data(init_dp_raw_in_data),
.bus_raw_in_valid(init_dp_raw_in_valid),
.bus_raw_in_ready(dp_raw_in_ready),
.bus_raw_out_data(dp_raw_out_data),
.bus_raw_out_valid(dp_raw_out_valid),
.bus_raw_out_ready(init_dp_raw_out_ready),
.bus_raw_busy(dp_raw_busy),
.bus_raw_done(dp_raw_done),
.bus_raw_error(dp_raw_error),
.bus_vec_start(init_dp_vec_start),
.bus_vec_cmd(init_dp_vec_cmd),
.bus_vec_profile(init_dp_vec_profile),
.bus_vec_field_sel(init_dp_vec_field_sel),
.bus_vec_length(init_dp_vec_length),
.bus_vec_in_a(init_dp_vec_in_a),
.bus_vec_in_b(init_dp_vec_in_b),
.bus_vec_in_valid(init_dp_vec_in_valid),
.bus_vec_in_ready(dp_vec_in_ready),
.bus_vec_out_data(dp_vec_out_data),
.bus_vec_out_index(dp_vec_out_index),
.bus_vec_out_valid(dp_vec_out_valid),
.bus_vec_out_ready(init_dp_vec_out_ready),
.bus_vec_busy(dp_vec_busy),
.bus_vec_done(dp_vec_done),
.bus_vec_error(dp_vec_error),
.bus_vec_v_loaded(dp_vec_v_loaded),
.bus_vec_w_loaded(dp_vec_w_loaded)
);
cross_sign_round_client u_round(
.clk(clk),
.rst_n(core_rst_n),
.start(round_start),
.profile(active_profile),
.in_data(feed_data[8:0]),
.in_valid(round_iv),
.in_ready(round_ir),
.out_data(round_od),
.out_kind(round_ok),
.out_index(round_oi),
.out_valid(round_ov),
.out_ready(round_or),
.busy(),
.done(round_done),
.error(round_error),
.load_context(stage==CTX),
.round_index(round_id),
.context_valid(round_context),
.bus_rst_n(round_dp_rst_n),
.bus_request_owner(round_dp_request_owner),
.bus_resource_owner(dp_resource_owner),
.bus_locked(dp_locked),
.bus_accepted_start(dp_accepted_start),
.bus_rejected_start(dp_rejected_start),
.bus_sample_start(round_dp_sample_start),
.bus_sample_mode_shake256(round_dp_sample_mode_shake256),
.bus_sample_msg_len(round_dp_sample_msg_len),
.bus_sample_dsc(round_dp_sample_dsc),
.bus_sample_field0(round_dp_sample_field0),
.bus_sample_nonzero0(round_dp_sample_nonzero0),
.bus_sample_count0(round_dp_sample_count0),
.bus_sample_budget0(round_dp_sample_budget0),
.bus_sample_field1(round_dp_sample_field1),
.bus_sample_nonzero1(round_dp_sample_nonzero1),
.bus_sample_count1(round_dp_sample_count1),
.bus_sample_budget1(round_dp_sample_budget1),
.bus_sample_tail_len(round_dp_sample_tail_len),
.bus_sample_in_data(round_dp_sample_in_data),
.bus_sample_in_valid(round_dp_sample_in_valid),
.bus_sample_in_ready(dp_sample_in_ready),
.bus_sample_data(dp_sample_data),
.bus_sample_valid(dp_sample_valid),
.bus_sample_ready(round_dp_sample_ready),
.bus_sample_segment(dp_sample_segment),
.bus_sample_tail_ready(round_dp_sample_tail_ready),
.bus_sample_busy(dp_sample_busy),
.bus_sample_done(dp_sample_done),
.bus_sample_error(dp_sample_error),
.bus_challenge_start(round_dp_challenge_start),
.bus_challenge_mode_shake256(round_dp_challenge_mode_shake256),
.bus_challenge_msg_len(round_dp_challenge_msg_len),
.bus_challenge_length_t(round_dp_challenge_length_t),
.bus_challenge_weight_w(round_dp_challenge_weight_w),
.bus_challenge_byte_budget(round_dp_challenge_byte_budget),
.bus_challenge_in_data(round_dp_challenge_in_data),
.bus_challenge_in_valid(round_dp_challenge_in_valid),
.bus_challenge_out_ready(round_dp_challenge_out_ready),
.bus_tree_request_owner(round_dp_tree_request_owner),
.bus_seed_start(round_dp_seed_start),
.bus_seed_profile(round_dp_seed_profile),
.bus_seed_in_data(round_dp_seed_in_data),
.bus_seed_in_valid(round_dp_seed_in_valid),
.bus_seed_out_ready(round_dp_seed_out_ready),
.bus_merkle_start(round_dp_merkle_start),
.bus_merkle_profile(round_dp_merkle_profile),
.bus_merkle_in_data(round_dp_merkle_in_data),
.bus_merkle_in_valid(round_dp_merkle_in_valid),
.bus_merkle_out_ready(round_dp_merkle_out_ready),
.bus_disclosure_start(round_dp_disclosure_start),
.bus_disclosure_op(round_dp_disclosure_op),
.bus_disclosure_profile(round_dp_disclosure_profile),
.bus_disclosure_salt(round_dp_disclosure_salt),
.bus_disclosure_payload_words(round_dp_disclosure_payload_words),
.bus_disclosure_challenge_bit(round_dp_disclosure_challenge_bit),
.bus_disclosure_challenge_valid(round_dp_disclosure_challenge_valid),
.bus_disclosure_in_data(round_dp_disclosure_in_data),
.bus_disclosure_in_valid(round_dp_disclosure_in_valid),
.bus_disclosure_out_ready(round_dp_disclosure_out_ready),
.bus_raw_start(round_dp_raw_start),
.bus_raw_mode_shake256(round_dp_raw_mode_shake256),
.bus_raw_msg_len(round_dp_raw_msg_len),
.bus_raw_out_len(round_dp_raw_out_len),
.bus_raw_dsc(round_dp_raw_dsc),
.bus_raw_in_data(round_dp_raw_in_data),
.bus_raw_in_valid(round_dp_raw_in_valid),
.bus_raw_in_ready(dp_raw_in_ready),
.bus_raw_out_data(dp_raw_out_data),
.bus_raw_out_valid(dp_raw_out_valid),
.bus_raw_out_ready(round_dp_raw_out_ready),
.bus_raw_busy(dp_raw_busy),
.bus_raw_done(dp_raw_done),
.bus_raw_error(dp_raw_error),
.bus_vec_start(round_dp_vec_start),
.bus_vec_cmd(round_dp_vec_cmd),
.bus_vec_profile(round_dp_vec_profile),
.bus_vec_field_sel(round_dp_vec_field_sel),
.bus_vec_length(round_dp_vec_length),
.bus_vec_in_a(round_dp_vec_in_a),
.bus_vec_in_b(round_dp_vec_in_b),
.bus_vec_in_valid(round_dp_vec_in_valid),
.bus_vec_in_ready(dp_vec_in_ready),
.bus_vec_out_data(dp_vec_out_data),
.bus_vec_out_index(dp_vec_out_index),
.bus_vec_out_valid(dp_vec_out_valid),
.bus_vec_out_ready(round_dp_vec_out_ready),
.bus_vec_busy(dp_vec_busy),
.bus_vec_done(dp_vec_done),
.bus_vec_error(dp_vec_error),
.bus_vec_v_loaded(dp_vec_v_loaded),
.bus_vec_w_loaded(dp_vec_w_loaded)
);
cross_sign_chall1_client u_chall1(
.clk(clk),
.rst_n(core_rst_n),
.start(chall1_start),
.profile(active_profile),
.in_data(feed_data),
.in_valid(chall1_iv),
.in_ready(chall1_ir),
.out_data(chall1_od),
.out_kind(chall1_ok),
.out_index(chall1_oi),
.out_valid(chall1_ov),
.out_ready(chall1_or),
.busy(),
.done(chall1_done),
.error(chall1_error),
.message_len(active_message_len),
.bus_rst_n(chall1_dp_rst_n),
.bus_request_owner(chall1_dp_request_owner),
.bus_resource_owner(dp_resource_owner),
.bus_locked(dp_locked),
.bus_accepted_start(dp_accepted_start),
.bus_rejected_start(dp_rejected_start),
.bus_sample_start(chall1_dp_sample_start),
.bus_sample_mode_shake256(chall1_dp_sample_mode_shake256),
.bus_sample_msg_len(chall1_dp_sample_msg_len),
.bus_sample_dsc(chall1_dp_sample_dsc),
.bus_sample_field0(chall1_dp_sample_field0),
.bus_sample_nonzero0(chall1_dp_sample_nonzero0),
.bus_sample_count0(chall1_dp_sample_count0),
.bus_sample_budget0(chall1_dp_sample_budget0),
.bus_sample_field1(chall1_dp_sample_field1),
.bus_sample_nonzero1(chall1_dp_sample_nonzero1),
.bus_sample_count1(chall1_dp_sample_count1),
.bus_sample_budget1(chall1_dp_sample_budget1),
.bus_sample_tail_len(chall1_dp_sample_tail_len),
.bus_sample_in_data(chall1_dp_sample_in_data),
.bus_sample_in_valid(chall1_dp_sample_in_valid),
.bus_sample_in_ready(dp_sample_in_ready),
.bus_sample_data(dp_sample_data),
.bus_sample_valid(dp_sample_valid),
.bus_sample_ready(chall1_dp_sample_ready),
.bus_sample_segment(dp_sample_segment),
.bus_sample_tail_ready(chall1_dp_sample_tail_ready),
.bus_sample_busy(dp_sample_busy),
.bus_sample_done(dp_sample_done),
.bus_sample_error(dp_sample_error),
.bus_challenge_start(chall1_dp_challenge_start),
.bus_challenge_mode_shake256(chall1_dp_challenge_mode_shake256),
.bus_challenge_msg_len(chall1_dp_challenge_msg_len),
.bus_challenge_length_t(chall1_dp_challenge_length_t),
.bus_challenge_weight_w(chall1_dp_challenge_weight_w),
.bus_challenge_byte_budget(chall1_dp_challenge_byte_budget),
.bus_challenge_in_data(chall1_dp_challenge_in_data),
.bus_challenge_in_valid(chall1_dp_challenge_in_valid),
.bus_challenge_out_ready(chall1_dp_challenge_out_ready),
.bus_tree_request_owner(chall1_dp_tree_request_owner),
.bus_tree_resource_owner(dp_tree_resource_owner),
.bus_tree_locked(dp_tree_locked),
.bus_seed_start(chall1_dp_seed_start),
.bus_seed_profile(chall1_dp_seed_profile),
.bus_seed_in_data(chall1_dp_seed_in_data),
.bus_seed_in_valid(chall1_dp_seed_in_valid),
.bus_seed_out_ready(chall1_dp_seed_out_ready),
.bus_merkle_start(chall1_dp_merkle_start),
.bus_merkle_profile(chall1_dp_merkle_profile),
.bus_merkle_in_data(chall1_dp_merkle_in_data),
.bus_merkle_in_valid(chall1_dp_merkle_in_valid),
.bus_merkle_in_ready(dp_merkle_in_ready),
.bus_merkle_out_data(dp_merkle_out_data),
.bus_merkle_out_word(dp_merkle_out_word),
.bus_merkle_out_valid(dp_merkle_out_valid),
.bus_merkle_out_ready(chall1_dp_merkle_out_ready),
.bus_merkle_busy(dp_merkle_busy),
.bus_merkle_done(dp_merkle_done),
.bus_merkle_error(dp_merkle_error),
.bus_disclosure_start(chall1_dp_disclosure_start),
.bus_disclosure_op(chall1_dp_disclosure_op),
.bus_disclosure_profile(chall1_dp_disclosure_profile),
.bus_disclosure_salt(chall1_dp_disclosure_salt),
.bus_disclosure_payload_words(chall1_dp_disclosure_payload_words),
.bus_disclosure_challenge_bit(chall1_dp_disclosure_challenge_bit),
.bus_disclosure_challenge_valid(chall1_dp_disclosure_challenge_valid),
.bus_disclosure_in_data(chall1_dp_disclosure_in_data),
.bus_disclosure_in_valid(chall1_dp_disclosure_in_valid),
.bus_disclosure_out_ready(chall1_dp_disclosure_out_ready),
.bus_raw_start(chall1_dp_raw_start),
.bus_raw_mode_shake256(chall1_dp_raw_mode_shake256),
.bus_raw_msg_len(chall1_dp_raw_msg_len),
.bus_raw_out_len(chall1_dp_raw_out_len),
.bus_raw_dsc(chall1_dp_raw_dsc),
.bus_raw_in_data(chall1_dp_raw_in_data),
.bus_raw_in_valid(chall1_dp_raw_in_valid),
.bus_raw_in_ready(dp_raw_in_ready),
.bus_raw_out_data(dp_raw_out_data),
.bus_raw_out_valid(dp_raw_out_valid),
.bus_raw_out_ready(chall1_dp_raw_out_ready),
.bus_raw_busy(dp_raw_busy),
.bus_raw_done(dp_raw_done),
.bus_raw_error(dp_raw_error),
.bus_vec_start(chall1_dp_vec_start),
.bus_vec_cmd(chall1_dp_vec_cmd),
.bus_vec_profile(chall1_dp_vec_profile),
.bus_vec_field_sel(chall1_dp_vec_field_sel),
.bus_vec_length(chall1_dp_vec_length),
.bus_vec_in_a(chall1_dp_vec_in_a),
.bus_vec_in_b(chall1_dp_vec_in_b),
.bus_vec_in_valid(chall1_dp_vec_in_valid),
.bus_vec_out_ready(chall1_dp_vec_out_ready)
);
cross_sign_disclosure_client u_disclosure(
.clk(clk),
.rst_n(core_rst_n),
.start(disclosure_start),
.profile(active_profile),
.in_data(feed_data),
.in_valid(disclosure_iv),
.in_ready(disclosure_ir),
.out_data(disclosure_od),
.out_kind(disclosure_ok),
.out_index(disclosure_oi),
.out_valid(disclosure_ov),
.out_ready(disclosure_or),
.busy(),
.done(disclosure_done),
.error(disclosure_error),
.bus_rst_n(disclosure_dp_rst_n),
.bus_request_owner(disclosure_dp_request_owner),
.bus_locked(dp_locked),
.bus_tree_request_owner(disclosure_dp_tree_request_owner),
.bus_tree_resource_owner(dp_tree_resource_owner),
.bus_seed_start(disclosure_dp_seed_start),
.bus_seed_profile(disclosure_dp_seed_profile),
.bus_seed_in_data(disclosure_dp_seed_in_data),
.bus_seed_in_valid(disclosure_dp_seed_in_valid),
.bus_seed_in_ready(dp_seed_in_ready),
.bus_seed_out_data(dp_seed_out_data),
.bus_seed_out_leaf(dp_seed_out_leaf),
.bus_seed_out_word(dp_seed_out_word),
.bus_seed_out_valid(dp_seed_out_valid),
.bus_seed_out_ready(disclosure_dp_seed_out_ready),
.bus_seed_busy(dp_seed_busy),
.bus_seed_done(dp_seed_done),
.bus_seed_error(dp_seed_error),
.bus_merkle_start(disclosure_dp_merkle_start),
.bus_merkle_profile(disclosure_dp_merkle_profile),
.bus_merkle_in_data(disclosure_dp_merkle_in_data),
.bus_merkle_in_valid(disclosure_dp_merkle_in_valid),
.bus_merkle_in_ready(dp_merkle_in_ready),
.bus_merkle_out_data(dp_merkle_out_data),
.bus_merkle_out_word(dp_merkle_out_word),
.bus_merkle_out_valid(dp_merkle_out_valid),
.bus_merkle_out_ready(disclosure_dp_merkle_out_ready),
.bus_merkle_busy(dp_merkle_busy),
.bus_merkle_done(dp_merkle_done),
.bus_merkle_error(dp_merkle_error),
.bus_disclosure_start(disclosure_dp_disclosure_start),
.bus_disclosure_op(disclosure_dp_disclosure_op),
.bus_disclosure_profile(disclosure_dp_disclosure_profile),
.bus_disclosure_salt(disclosure_dp_disclosure_salt),
.bus_disclosure_payload_words(disclosure_dp_disclosure_payload_words),
.bus_disclosure_challenge_bit(disclosure_dp_disclosure_challenge_bit),
.bus_disclosure_challenge_valid(disclosure_dp_disclosure_challenge_valid),
.bus_disclosure_challenge_ready(dp_disclosure_challenge_ready),
.bus_disclosure_in_data(disclosure_dp_disclosure_in_data),
.bus_disclosure_in_valid(disclosure_dp_disclosure_in_valid),
.bus_disclosure_out_data(dp_disclosure_out_data),
.bus_disclosure_out_valid(dp_disclosure_out_valid),
.bus_disclosure_out_ready(disclosure_dp_disclosure_out_ready),
.bus_disclosure_out_node(dp_disclosure_out_node),
.bus_disclosure_out_word(dp_disclosure_out_word),
.bus_disclosure_busy(dp_disclosure_busy),
.bus_disclosure_done(dp_disclosure_done),
.bus_disclosure_error(dp_disclosure_error),
.bus_disclosure_published_count(dp_disclosure_published_count)
);



cross_p56_chall2 u_chall2(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(chall2_start),
 .profile(active_profile),
 .in_data(feed_data[15:0]),
 .in_valid(chall2_iv),
 .in_ready(chall2_ir),
 .out_kind(chall2_ok),
 .out_index(chall2_oi),
 .out_data(chall2_od),
 .out_valid(chall2_ov),
 .out_ready(chall2_or),
 .busy(),
 .done(chall2_done),
 .error(chall2_error),
 .c_rst_n(c_rst_n),
 .c_start(c_start),
 .c_mode_shake256(c_mode_shake256),
 .c_msg_len(c_msg_len),
 .c_out_len(c_out_len),
 .c_dsc(c_dsc),
 .c_in_data(c_in_data),
 .c_in_valid(c_in_valid),
 .c_in_ready(c_in_ready),
 .c_out_data(c_out_data),
 .c_out_valid(c_out_valid),
 .c_out_ready(c_out_ready),
 .c_busy(c_busy),
 .c_done(c_done),
 .c_error(c_error)
);


cross_sign_pack u_pack(
 .clk(clk),.rst_n(core_rst_n),
 .start(pack_start),.profile(active_profile),
 .in_data(feed_data[7:0]),
 .in_valid(pack_iv),.in_ready(pack_ir),
 .out_kind(pack_ok),.out_index(pack_oi),
 .out_data(pack_od),.out_valid(pack_ov),
 .out_ready(out_ready && stage==PACK),.busy(),
 .done(pack_done),.error(pack_error)
);

wire selected_ir=stage==INIT ? init_ir:
 (stage==CTX || stage==ROUND) ? round_ir:
 stage==CH1 ? chall1_ir:
 stage==CH2 ? chall2_ir:
 stage==DISC ? disclosure_ir:
 stage==PACK ? pack_ir:1'b0;

wire selected_done=stage==INIT ? init_done:
 (stage==CTX || stage==ROUND) ? round_done:
 stage==CH1 ? chall1_done:
 stage==CH2 ? chall2_done:
 stage==DISC ? disclosure_done:
 stage==PACK ? pack_done:1'b0;

wire selected_error=stage==INIT ? init_error:
 (stage==CTX || stage==ROUND) ? round_error:
 stage==CH1 ? chall1_error:
 stage==CH2 ? chall2_error:
 stage==DISC ? disclosure_error:
 stage==PACK ? pack_error:1'b0;

// fmt: 0 = word, 1 = byte, 2 = coefficient pair
reg [18:0] rd_addr;
reg [1:0] rd_fmt,rd_lane;
reg [17:0] seg_len,rel;

always @* begin
 rd_addr=0;rd_fmt=1;rd_lane=0;seg_len=0;rel=0;

 case(stage)
 INIT: begin
    rd_addr=A_HEAD+feed_pos;
    seg_len=header_len;
 end

 CTX: begin
    rd_addr=A_CTX+feed_pos;
    rd_fmt=0;
    seg_len=context_len;
 end

 ROUND: begin
    seg_len={10'd0,b}+{10'd0,s};

    if(feed_pos<s) begin
        rd_addr=A_SEED+round_seed+(feed_pos>>2);
        rd_lane=feed_pos[1:0];
    end else
        rd_addr=A_HEAD+b+feed_pos;
 end

 CH1: case(seg)
    0: begin
        rd_addr=A_C0+feed_pos;
        rd_fmt=0;seg_len=cmt_bytes>>2;
    end
    1: begin
        rd_addr=A_C1+feed_pos;
        seg_len=cmt_bytes;
    end
    2: begin
        rd_addr=A_MSG+(feed_pos>>2);
        rd_lane=feed_pos[1:0];
        seg_len=active_message_len;
    end
    3: begin
        rd_addr=A_HEAD+b+s+feed_pos;
        seg_len=b;
    end
    default: begin end
 endcase

 CH2: case(seg)
    0: begin
        rd_addr=A_ALPHA+feed_round;
        rd_fmt=0;seg_len=1;
    end
    1: begin
        rd_addr=A_PAIR+feed_pair+feed_pos;
        rd_fmt=2;seg_len=n;
    end
    2: begin
        rd_addr=A_D1+feed_pos;seg_len=b;
    end
    default: begin end
 endcase

 DISC: case(seg)
    0: begin
        rd_addr=A_MASK+feed_pos;seg_len=t;
    end
    1: begin
        rd_addr=A_HEAD+b+feed_pos;seg_len=b+s;
    end
    2: begin
        rd_addr=A_C0+feed_pos;
        rd_fmt=0;seg_len=cmt_bytes>>2;
    end
    default: begin end
 endcase

 PACK: case(seg)
    0: begin rd_addr=A_MASK+feed_pos;seg_len=t;end
    1: begin rd_addr=A_HEAD+b+s+feed_pos;seg_len=b;end
    2: begin rd_addr=A_DC+feed_pos;seg_len=b;end
    3: begin rd_addr=A_D2+feed_pos;seg_len=b;end
    4: begin
        rd_addr=A_DISC+(feed_pos>>2);
        rd_lane=feed_pos[1:0];seg_len=disc_bytes;
    end
    5: begin rd_addr=A_C1+feed_pos;seg_len=cmt_bytes;end
    6: begin rd_addr=A_Y+feed_y+feed_pos;seg_len=pb;end
    7: begin
        rd_addr=A_PAIR+feed_pair+feed_pos;
        rd_lane=3;seg_len=L;
    end
    default: begin end
 endcase

 default: begin end
 endcase
end

// Scratch writes with byte enables.
reg wr_fire;
reg [18:0] wr_addr;
reg [31:0] wr_data;
reg [3:0] wr_strb;
reg [17:0] wr_rel;
reg [17:0] expected_writes;

always @* begin
 wr_fire=0;wr_addr=0;wr_data=0;wr_strb=4'hf;
 wr_rel=0;expected_writes=0;

 case(stage)

 LOAD: begin
    wr_fire=in_valid && in_ready;

    if(load_pos<header_len) begin
        wr_addr=A_HEAD+load_pos;
        wr_data={24'd0,in_data};
        wr_strb=1;
    end else begin
        wr_rel=load_pos-header_len;
        wr_addr=A_MSG+(wr_rel>>2);
        wr_strb=4'b0001<<wr_rel[1:0];
        wr_data={4{in_data}};
    end
 end

 INIT: begin
    expected_writes=context_len+seed_words;
    wr_fire=init_ov && init_or && init_ok!=0;
    wr_addr=init_ok==5 ? A_SEED+init_oi:A_CTX+write_count;
    wr_data=init_od;
 end

 ROUND: begin
    expected_writes={10'd0,n}+{10'd0,n}
                    +{10'd0,L}+({10'd0,b}<<1);

    wr_fire=round_ov && round_or && round_store;
    wr_addr=A_PAIR+round_pair+round_oi;

    if(round_ok==(pg?4'd2:4'd0)) begin
        wr_strb=1;
        wr_data={23'd0,round_od};
    end else if(round_ok==1) begin
        wr_strb=6;
        wr_data={15'd0,round_od,8'd0};
    end else if(round_ok==(pg?4'd3:4'd4)) begin
        wr_strb=8;
        wr_data={round_od[7:0],24'd0};
    end else if(round_ok==9) begin
        wr_rel=round_cmt+round_oi;
        wr_addr=A_C0+(wr_rel>>2);
        wr_strb=4'b0001<<wr_rel[1:0];
        wr_data={4{round_od[7:0]}};
    end else begin
        wr_addr=A_C1+round_cmt+round_oi;
        wr_data={23'd0,round_od};
    end
 end

 CH1: begin
    expected_writes=({10'd0,b}<<1)+t;
    wr_fire=chall1_ov && chall1_or && chall1_store;
    wr_addr=(chall1_ok==2?A_DC:chall1_ok==4?A_D1:A_ALPHA)
            +chall1_oi;
    wr_data=chall1_od;
 end

 CH2: begin
    expected_writes=packed_total+b+t;
    wr_fire=chall2_ov && chall2_or && chall2_ok!=0;
    wr_addr=(chall2_ok==1?A_Y:chall2_ok==2?A_D2:A_MASK)
            +chall2_oi;
    wr_data={23'd0,chall2_od};
 end

 DISC: begin
    expected_writes=disc_bytes>>2;
    wr_fire=disclosure_ov && disclosure_or;
    wr_addr=A_DISC+(disclosure_ok?(path_len>>2):0)
            +disclosure_oi;
    wr_data=disclosure_od;
 end

 default: begin end
 endcase
end

wire take_feed=run && feed_valid && selected_ir;

wire rd_issue=run && !done_seen && !feed_done
              && !feed_valid && can_queue
              && selected_ir && !wr_fire && seg_len!=0;

wire [7:0] response_byte=mem_rdata >> {read_lane,3'b000};

task next_stage(input [3:0] ns);
begin
 stage<=ns;launch<=1;done_seen<=0;
 feed_done<=0;feed_pos<=0;seg<=0;feed_round<=0;
 feed_pair<=0;feed_y<=0;write_count<=0;
end
endtask

always @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin
    stage<=IDLE;
    active_profile<=0;active_message_len<=0;
    done<=0;error<=0;launch<=0;
    done_seen<=0;feed_done<=0;feed_valid<=0;
    waiting_read<=0;feed_data<=0;
    read_fmt<=0;read_lane<=0;
    mem_valid<=0;mem_addr<=0;
    mem_wdata<=0;mem_wstrb<=0;
    load_pos<=0;feed_pos<=0;write_count<=0;seg<=0;
    round_id<=0;round_pair<=0;round_cmt<=0;round_seed<=0;
    feed_round<=0;feed_pair<=0;feed_y<=0;

 end else begin
    done<=0;error<=0;launch<=0;

    if(mem_valid && mem_ready) begin
        mem_valid<=0;
        if(mem_wstrb==0)
            waiting_read<=1;
    end

    if(waiting_read && mem_rvalid) begin
        waiting_read<=0;

        if(stage!=ABORT) begin
            feed_valid<=1;

            case(read_fmt)
            1: feed_data<={24'd0,response_byte};
            2: feed_data<={16'd0,mem_rdata[16:8],mem_rdata[6:0]};
            default: feed_data<=mem_rdata;
            endcase
        end
    end

    if(wr_fire && stage!=ABORT) begin
        mem_valid<=1;
        mem_addr<=wr_addr;
        mem_wdata<=wr_data;
        mem_wstrb<=wr_strb;

        if(stage!=LOAD)
            write_count<=write_count+1'b1;

    end else if(rd_issue) begin
        mem_valid<=1;
        mem_addr<=rd_addr;
        mem_wdata<=0;
        mem_wstrb<=0;
        read_fmt<=rd_fmt;
        read_lane<=rd_lane;
    end

    if(take_feed) begin
        feed_valid<=0;

        if(feed_pos==seg_len-1'b1) begin
            feed_pos<=0;

            case(stage)
            CH1:
                if(seg==3)
                    feed_done<=1;
                else if(seg==1 && active_message_len==0)
                    seg<=3;
                else seg<=seg+1'b1;

            DISC:
                if(seg==2) feed_done<=1;
                else seg<=seg+1'b1;

            CH2:
                if(seg==0) seg<=1;
                else if(seg==2) feed_done<=1;
                else if(feed_round==t-1'b1) seg<=2;
                else begin
                    seg<=0;
                    feed_round<=feed_round+1'b1;
                    feed_pair<=feed_pair+n;
                end

            PACK:
                if(seg<7) seg<=seg+1'b1;
                else if(feed_round==t-1'b1) feed_done<=1;
                else begin
                    seg<=6;
                    feed_round<=feed_round+1'b1;
                    feed_pair<=feed_pair+n;
                    feed_y<=feed_y+pb;
                end

            default: feed_done<=1;
            endcase
        end else feed_pos<=feed_pos+1'b1;
    end

    if(run && selected_done)
        done_seen<=1;

    if(run && selected_error)
        stage<=ABORT;
    else case(stage)

    IDLE: if(start) begin
        active_profile<=profile;
        active_message_len<=message_len;
        load_pos<=0;
        stage<=CONFIG;
    end

    CONFIG:
        if(!cfg_valid || active_message_len>65533)
            stage<=ABORT;
        else stage<=LOAD;

    LOAD: begin
        if(wr_fire)
            load_pos<=load_pos+1'b1;

        if(load_pos==load_len && can_queue)
            next_stage(INIT);
    end

    INIT,CTX,ROUND,CH1,CH2,DISC,PACK:
      if(done_seen && can_queue && !feed_valid) begin

        if(!feed_done || write_count!=expected_writes)
            stage<=ABORT;
        else case(stage)

        INIT: next_stage(CTX);

        CTX:
            if(!round_context) stage<=ABORT;
            else begin
                round_id<=0;
                round_pair<=0;
                round_seed<=0;
                round_cmt<=0;
                next_stage(ROUND);
            end

        ROUND:
            if(round_id==t-1'b1)
                next_stage(CH1);
            else begin
                round_id<=round_id+1'b1;
                round_pair<=round_pair+n;
                round_cmt<=round_cmt+b;
                round_seed<=round_seed+(s>>2);
                next_stage(ROUND);
            end

        CH1: next_stage(CH2);
        CH2: next_stage(DISC);
        DISC: next_stage(PACK);

        PACK: begin
            done<=1;
            stage<=IDLE;
        end

        default: stage<=ABORT;
        endcase
    end

    ABORT: begin
        feed_valid<=0;
        if(can_queue) begin
            stage<=IDLE;
            done<=1;
            error<=1;
        end
    end

    default: stage<=ABORT;
    endcase
 end
end
assign d_rst_n=shared_rst_n;
assign d_request_owner=dp_request_owner;
assign dp_resource_owner=d_resource_owner;
assign dp_locked=d_locked;
assign dp_accepted_start=d_accepted_start;
assign dp_rejected_start=d_rejected_start;
assign d_sample_start=dp_sample_start;
assign d_sample_mode_shake256=dp_sample_mode_shake256;
assign d_sample_msg_len=dp_sample_msg_len;
assign d_sample_dsc=dp_sample_dsc;
assign d_sample_field0=dp_sample_field0;
assign d_sample_nonzero0=dp_sample_nonzero0;
assign d_sample_count0=dp_sample_count0;
assign d_sample_budget0=dp_sample_budget0;
assign d_sample_field1=dp_sample_field1;
assign d_sample_nonzero1=dp_sample_nonzero1;
assign d_sample_count1=dp_sample_count1;
assign d_sample_budget1=dp_sample_budget1;
assign d_sample_tail_len=dp_sample_tail_len;
assign d_sample_in_data=dp_sample_in_data;
assign d_sample_in_valid=dp_sample_in_valid;
assign dp_sample_in_ready=d_sample_in_ready;
assign dp_sample_data=d_sample_data;
assign dp_sample_valid=d_sample_valid;
assign d_sample_ready=dp_sample_ready;
assign dp_sample_segment=d_sample_segment;
assign dp_sample_tail_data=d_sample_tail_data;
assign dp_sample_tail_valid=d_sample_tail_valid;
assign d_sample_tail_ready=dp_sample_tail_ready;
assign dp_sample_busy=d_sample_busy;
assign dp_sample_done=d_sample_done;
assign dp_sample_error=d_sample_error;
assign d_challenge_start=dp_challenge_start;
assign d_challenge_mode_shake256=dp_challenge_mode_shake256;
assign d_challenge_msg_len=dp_challenge_msg_len;
assign d_challenge_length_t=dp_challenge_length_t;
assign d_challenge_weight_w=dp_challenge_weight_w;
assign d_challenge_byte_budget=dp_challenge_byte_budget;
assign d_challenge_in_data=dp_challenge_in_data;
assign d_challenge_in_valid=dp_challenge_in_valid;
assign dp_challenge_in_ready=d_challenge_in_ready;
assign dp_challenge_out_bit=d_challenge_out_bit;
assign dp_challenge_out_index=d_challenge_out_index;
assign dp_challenge_out_valid=d_challenge_out_valid;
assign d_challenge_out_ready=dp_challenge_out_ready;
assign dp_challenge_busy=d_challenge_busy;
assign dp_challenge_done=d_challenge_done;
assign dp_challenge_error=d_challenge_error;
assign d_tree_request_owner=dp_tree_request_owner;
assign dp_tree_resource_owner=d_tree_resource_owner;
assign dp_tree_locked=d_tree_locked;
assign d_seed_start=dp_seed_start;
assign d_seed_profile=dp_seed_profile;
assign d_seed_in_data=dp_seed_in_data;
assign d_seed_in_valid=dp_seed_in_valid;
assign dp_seed_in_ready=d_seed_in_ready;
assign dp_seed_out_data=d_seed_out_data;
assign dp_seed_out_leaf=d_seed_out_leaf;
assign dp_seed_out_word=d_seed_out_word;
assign dp_seed_out_valid=d_seed_out_valid;
assign d_seed_out_ready=dp_seed_out_ready;
assign dp_seed_busy=d_seed_busy;
assign dp_seed_done=d_seed_done;
assign dp_seed_error=d_seed_error;
assign d_merkle_start=dp_merkle_start;
assign d_merkle_profile=dp_merkle_profile;
assign d_merkle_in_data=dp_merkle_in_data;
assign d_merkle_in_valid=dp_merkle_in_valid;
assign dp_merkle_in_ready=d_merkle_in_ready;
assign dp_merkle_out_data=d_merkle_out_data;
assign dp_merkle_out_word=d_merkle_out_word;
assign dp_merkle_out_valid=d_merkle_out_valid;
assign d_merkle_out_ready=dp_merkle_out_ready;
assign dp_merkle_busy=d_merkle_busy;
assign dp_merkle_done=d_merkle_done;
assign dp_merkle_error=d_merkle_error;
assign d_disclosure_start=dp_disclosure_start;
assign d_disclosure_op=dp_disclosure_op;
assign d_disclosure_profile=dp_disclosure_profile;
assign d_disclosure_salt=dp_disclosure_salt;
assign d_disclosure_payload_words=dp_disclosure_payload_words;
assign d_disclosure_challenge_bit=dp_disclosure_challenge_bit;
assign d_disclosure_challenge_valid=dp_disclosure_challenge_valid;
assign dp_disclosure_challenge_ready=d_disclosure_challenge_ready;
assign d_disclosure_in_data=dp_disclosure_in_data;
assign d_disclosure_in_valid=dp_disclosure_in_valid;
assign dp_disclosure_in_ready=d_disclosure_in_ready;
assign dp_disclosure_out_data=d_disclosure_out_data;
assign dp_disclosure_out_valid=d_disclosure_out_valid;
assign d_disclosure_out_ready=dp_disclosure_out_ready;
assign dp_disclosure_out_node=d_disclosure_out_node;
assign dp_disclosure_out_word=d_disclosure_out_word;
assign dp_disclosure_busy=d_disclosure_busy;
assign dp_disclosure_done=d_disclosure_done;
assign dp_disclosure_error=d_disclosure_error;
assign dp_disclosure_published_count=d_disclosure_published_count;
assign d_raw_start=dp_raw_start;
assign d_raw_mode_shake256=dp_raw_mode_shake256;
assign d_raw_msg_len=dp_raw_msg_len;
assign d_raw_out_len=dp_raw_out_len;
assign d_raw_dsc=dp_raw_dsc;
assign d_raw_in_data=dp_raw_in_data;
assign d_raw_in_valid=dp_raw_in_valid;
assign dp_raw_in_ready=d_raw_in_ready;
assign dp_raw_out_data=d_raw_out_data;
assign dp_raw_out_valid=d_raw_out_valid;
assign d_raw_out_ready=dp_raw_out_ready;
assign dp_raw_busy=d_raw_busy;
assign dp_raw_done=d_raw_done;
assign dp_raw_error=d_raw_error;
assign d_vec_start=dp_vec_start;
assign d_vec_cmd=dp_vec_cmd;
assign d_vec_profile=dp_vec_profile;
assign d_vec_field_sel=dp_vec_field_sel;
assign d_vec_length=dp_vec_length;
assign d_vec_in_a=dp_vec_in_a;
assign d_vec_in_b=dp_vec_in_b;
assign d_vec_in_valid=dp_vec_in_valid;
assign dp_vec_in_ready=d_vec_in_ready;
assign dp_vec_out_data=d_vec_out_data;
assign dp_vec_out_index=d_vec_out_index;
assign dp_vec_out_valid=d_vec_out_valid;
assign d_vec_out_ready=dp_vec_out_ready;
assign dp_vec_busy=d_vec_busy;
assign dp_vec_done=d_vec_done;
assign dp_vec_error=d_vec_error;
assign dp_vec_v_loaded=d_vec_v_loaded;
assign dp_vec_w_loaded=d_vec_w_loaded;
assign c_active=stage==CH2;
endmodule
