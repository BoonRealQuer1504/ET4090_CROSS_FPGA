module cross_p56_verify(
 input wire clk,rst_n,start,
 input wire [4:0] profile,
 input wire [15:0] pk_len,message_len,
 input wire [16:0] signature_len,
 input wire [7:0] in_data,
 input wire in_valid,in_last,
 output wire in_ready,
 output wire busy,
 output reg done,error,verified,

 output reg mem_valid,
 input wire mem_ready,
 output reg [18:0] mem_addr,
 output reg [31:0] mem_wdata,
 output reg [3:0] mem_wstrb,
 input wire mem_rvalid,
 output wire mem_rready,
 input wire [31:0] mem_rdata
,
output wire  x_rst_n,
output wire  x_start,
output wire  x_mode_shake256,
output wire [17:0] x_msg_len,
output wire [15:0] x_out_len,
output wire [15:0] x_dsc,
output wire [7:0] x_in_data,
output wire  x_in_valid,
input wire  x_in_ready,
input wire [7:0] x_out_data,
input wire  x_out_valid,
output wire  x_out_ready,
input wire  x_busy,
input wire  x_done,
input wire  x_error
,
output wire  m_rst_n,
output wire  m_wr_valid,
input wire  m_wr_ready,
output wire  m_wr_bank,
output wire [10:0] m_wr_node,
output wire [3:0] m_wr_word,
output wire [31:0] m_wr_data,
input wire  m_wr_error,
output wire  m_rd_valid,
input wire  m_rd_ready,
output wire  m_rd_bank,
output wire [10:0] m_rd_node,
output wire [3:0] m_rd_word,
input wire  m_rsp_valid,
output wire  m_rsp_ready,
input wire [31:0] m_rsp_data,
input wire  m_rsp_error
,
output wire  v_rst_n,
output wire  v_start,
output wire [2:0] v_cmd,
output wire [4:0] v_profile,
output wire [1:0] v_field_sel,
output wire [7:0] v_length,
output wire [8:0] v_in_a,
output wire [8:0] v_in_b,
output wire  v_in_valid,
input wire  v_in_ready,
input wire [8:0] v_out_data,
input wire [7:0] v_out_index,
input wire  v_out_valid,
output wire  v_out_ready,
input wire  v_busy,
input wire  v_done,
input wire  v_error,
input wire  v_v_loaded,
input wire  v_w_loaded
);

localparam IDLE=0,FRONT=1,PKEXP=2,HCTX=3,OCTX=4,SEED=5,
 SELECT=6,OPEN=7,HIDDEN=8,MERKLE=9,DIGEST=10,ABORT=11;

// Logical scratch memory: fixed, disjoint address regions.
localparam [18:0]
 A_PK=0,
 A_SYN=128,
 A_SALT=256,
 A_DC=320,
 A_D2=384,
 A_PATH=448,
 A_PROOF=8640,
 A_RC1=25024,
 A_RY=36000,
 A_RV=71000,
 A_D1=87000,
 A_ALPHA=87100,
 A_MASK=88000,
 A_V=89000,
 A_W=105000,
 A_SEED=108000,
 A_Y=135000,
 A_C1=344000,
 A_C0=398000,
 A_ROOT=409000;

reg [3:0] stage;
reg [4:0] pid;
reg [15:0] pklen,mlen;
reg [16:0] siglen;

wire core_rst_n=rst_n && stage!=ABORT;

wire [9:0] t,w;
wire [7:0] b,pb,L,n,sb;
wire [3:0] vw;
wire [15:0] path_len,proof_len,dsc_sk,v_budget,w_budget;
wire [14:0] v_words,w_words;
wire pg,cfg_valid;

cross_sign_pack_profile p0(
 .profile(pid),.t(t),.w(w),.b(b),.pb(pb),
 .L(L),.vw(vw),.path_len(path_len),
 .proof_len(proof_len),.sig_len()
);

cross_vector_profile p1(
 .profile(pid),.valid(cfg_valid),.pg(pg),
 .n(n),.k(),.m(),
 .v_words(v_words),.w_words(w_words)
);

cross_keygen_profile p2(
 .profile(pid),.seed_len(),.syn_len(sb),
 .dsc_sk(dsc_sk),.v_budget(v_budget),
 .w_budget(w_budget),.e_budget()
);

wire [15:0] vp=({8'd0,L}*{12'd0,vw}+16'd7)>>3;
wire [17:0] nr={8'd0,t}-{8'd0,w};
wire [17:0] total_y={8'd0,t}*{10'd0,n};
wire [17:0] total_c={8'd0,t}*{10'd0,b};
wire [17:0] total_hidden=nr*{10'd0,b};
wire [17:0] total_seed=({8'd0,w}*{10'd0,b})>>3;

reg launch,feed_done,done_seen,feed_valid,waiting_read;
reg [2:0] seg;
reg [17:0] pos,seg_len;
reg [18:0] rd_addr;
reg rd_byte;
reg [1:0] rd_lane,hold_lane;
reg hold_byte;
reg [31:0] feed_data;

reg [9:0] rid,closed,opened;
reg [8:0] alpha;
reg mask;

reg [17:0] seed_off,y_off,c_off,ry_off,rv_off,rc_off;
reg [17:0] wr_v,wr_w,wr_seed,wr_root,wr_y,wr_c1,wr_c0;
reg [17:0] cap_c,cap_y,cap_v;

wire run=!launch && stage!=IDLE && stage!=ABORT;
wire can_queue=!mem_valid&&!waiting_read;

assign busy=stage!=IDLE;
assign mem_rready=waiting_read;

// Frontend interfaces.
wire front_ir,fv,fo;
wire [7:0] fd;
wire [3:0] fk;
wire [15:0] fi,foi;
wire [8:0] fod;
wire [1:0] fok;
wire front_done,front_error;

// Public key expansion interfaces.
wire pk_ir,pk_ov,pk_seg,pk_done,pk_error;
wire [8:0] pk_od;

// Hidden round interfaces.
wire h_ir,h_ov,h_done,h_error,h_context;
wire [1:0] h_kind;
wire [7:0] h_idx;
wire [8:0] h_data;

// Disclosed round interfaces.
wire o_ir,o_ov,o_done,o_error,o_context,o_kind;
wire [7:0] o_idx;
wire [8:0] o_data;

// Seed and Merkle interfaces.
wire s_ir,s_ov,s_done,s_error;
wire m_ir,m_ov,m_done,m_error;
wire [31:0] s_data,m_data;

// Final digest decision.
wire d_ir,d_done,d_error,d_verified,d_mc,d_md;

wire front_fr=run && stage==FRONT && (fk==2 || can_queue);
wire front_or=run && stage==FRONT && (fok==0 || can_queue);
wire iv=run && feed_valid && !feed_done;

wire pk_or=run && stage==PKEXP && can_queue;
wire h_or=run && stage==HIDDEN && can_queue;
wire o_or=run && stage==OPEN && can_queue;
wire s_or=run && stage==SEED && can_queue;
wire m_or=run && stage==MERKLE && can_queue;

assign in_ready=run && stage==FRONT && front_ir;

wire shared_x_rst_n;
wire fr_x_rst_n;
wire sd_x_rst_n;
wire mk_x_rst_n;
wire op_x_rst_n;
wire hi_x_rst_n;
wire digest_abort;
assign shared_x_rst_n=(stage==DIGEST) ? (core_rst_n && !digest_abort) : (stage==FRONT) ? fr_x_rst_n : (stage==SEED) ? sd_x_rst_n : (stage==MERKLE) ? mk_x_rst_n : (stage==OCTX || stage==OPEN) ? op_x_rst_n : (stage==HCTX || stage==HIDDEN) ? hi_x_rst_n : core_rst_n;
wire shared_x_start;
wire fr_x_start;
wire sd_x_start;
wire mk_x_start;
wire op_x_start;
wire hi_x_start;
wire pk_x_start;
wire dg_x_start;
assign shared_x_start=(stage==FRONT) ? fr_x_start : (stage==SEED) ? sd_x_start : (stage==MERKLE) ? mk_x_start : (stage==OCTX || stage==OPEN) ? op_x_start : (stage==HCTX || stage==HIDDEN) ? hi_x_start : (stage==PKEXP) ? pk_x_start : (stage==DIGEST) ? dg_x_start : 1'd0;
wire shared_x_mode_shake256;
wire fr_x_mode_shake256;
wire sd_x_mode_shake256;
wire mk_x_mode_shake256;
wire op_x_mode_shake256;
wire hi_x_mode_shake256;
wire pk_x_mode_shake256;
wire dg_x_mode_shake256;
assign shared_x_mode_shake256=(stage==FRONT) ? fr_x_mode_shake256 : (stage==SEED) ? sd_x_mode_shake256 : (stage==MERKLE) ? mk_x_mode_shake256 : (stage==OCTX || stage==OPEN) ? op_x_mode_shake256 : (stage==HCTX || stage==HIDDEN) ? hi_x_mode_shake256 : (stage==PKEXP) ? pk_x_mode_shake256 : (stage==DIGEST) ? dg_x_mode_shake256 : 1'd0;
wire [17:0] shared_x_msg_len;
wire [17:0] fr_x_msg_len;
wire [17:0] sd_x_msg_len;
wire [17:0] mk_x_msg_len;
wire [17:0] op_x_msg_len;
wire [17:0] hi_x_msg_len;
wire [15:0] pk_x_msg_len;
wire [17:0] dg_x_msg_len;
assign shared_x_msg_len=(stage==FRONT) ? fr_x_msg_len : (stage==SEED) ? sd_x_msg_len : (stage==MERKLE) ? mk_x_msg_len : (stage==OCTX || stage==OPEN) ? op_x_msg_len : (stage==HCTX || stage==HIDDEN) ? hi_x_msg_len : (stage==PKEXP) ? pk_x_msg_len : (stage==DIGEST) ? dg_x_msg_len : 18'd0;
wire [15:0] shared_x_out_len;
wire [15:0] fr_x_out_len;
wire [15:0] sd_x_out_len;
wire [15:0] mk_x_out_len;
wire [15:0] op_x_out_len;
wire [15:0] hi_x_out_len;
wire [15:0] pk_x_out_len;
wire [15:0] dg_x_out_len;
assign shared_x_out_len=(stage==FRONT) ? fr_x_out_len : (stage==SEED) ? sd_x_out_len : (stage==MERKLE) ? mk_x_out_len : (stage==OCTX || stage==OPEN) ? op_x_out_len : (stage==HCTX || stage==HIDDEN) ? hi_x_out_len : (stage==PKEXP) ? pk_x_out_len : (stage==DIGEST) ? dg_x_out_len : 16'd0;
wire [15:0] shared_x_dsc;
wire [15:0] fr_x_dsc;
wire [15:0] sd_x_dsc;
wire [15:0] mk_x_dsc;
wire [15:0] op_x_dsc;
wire [15:0] hi_x_dsc;
wire [15:0] pk_x_dsc;
wire [15:0] dg_x_dsc;
assign shared_x_dsc=(stage==FRONT) ? fr_x_dsc : (stage==SEED) ? sd_x_dsc : (stage==MERKLE) ? mk_x_dsc : (stage==OCTX || stage==OPEN) ? op_x_dsc : (stage==HCTX || stage==HIDDEN) ? hi_x_dsc : (stage==PKEXP) ? pk_x_dsc : (stage==DIGEST) ? dg_x_dsc : 16'd0;
wire [7:0] shared_x_in_data;
wire [7:0] fr_x_in_data;
wire [7:0] sd_x_in_data;
wire [7:0] mk_x_in_data;
wire [7:0] op_x_in_data;
wire [7:0] hi_x_in_data;
wire [7:0] pk_x_in_data;
wire [7:0] dg_x_in_data;
assign shared_x_in_data=(stage==FRONT) ? fr_x_in_data : (stage==SEED) ? sd_x_in_data : (stage==MERKLE) ? mk_x_in_data : (stage==OCTX || stage==OPEN) ? op_x_in_data : (stage==HCTX || stage==HIDDEN) ? hi_x_in_data : (stage==PKEXP) ? pk_x_in_data : (stage==DIGEST) ? dg_x_in_data : 8'd0;
wire shared_x_in_valid;
wire fr_x_in_valid;
wire sd_x_in_valid;
wire mk_x_in_valid;
wire op_x_in_valid;
wire hi_x_in_valid;
wire pk_x_in_valid;
wire dg_x_in_valid;
assign shared_x_in_valid=(stage==FRONT) ? fr_x_in_valid : (stage==SEED) ? sd_x_in_valid : (stage==MERKLE) ? mk_x_in_valid : (stage==OCTX || stage==OPEN) ? op_x_in_valid : (stage==HCTX || stage==HIDDEN) ? hi_x_in_valid : (stage==PKEXP) ? pk_x_in_valid : (stage==DIGEST) ? dg_x_in_valid : 1'd0;
wire shared_x_out_ready;
wire fr_x_out_ready;
wire sd_x_out_ready;
wire mk_x_out_ready;
wire op_x_out_ready;
wire hi_x_out_ready;
wire pk_x_out_ready;
wire dg_x_out_ready;
assign shared_x_out_ready=(stage==FRONT) ? fr_x_out_ready : (stage==SEED) ? sd_x_out_ready : (stage==MERKLE) ? mk_x_out_ready : (stage==OCTX || stage==OPEN) ? op_x_out_ready : (stage==HCTX || stage==HIDDEN) ? hi_x_out_ready : (stage==PKEXP) ? pk_x_out_ready : (stage==DIGEST) ? dg_x_out_ready : 1'd0;
wire shared_x_in_ready;
wire [7:0] shared_x_out_data;
wire shared_x_out_valid;
wire shared_x_busy;
wire shared_x_done;
wire shared_x_error;
wire shared_m_rst_n;
wire sd_m_rst_n;
wire mk_m_rst_n;
assign shared_m_rst_n=(stage==SEED) ? sd_m_rst_n : (stage==MERKLE) ? mk_m_rst_n : core_rst_n;
wire shared_m_wr_valid;
wire sd_m_wr_valid;
wire mk_m_wr_valid;
assign shared_m_wr_valid=(stage==SEED) ? sd_m_wr_valid : (stage==MERKLE) ? mk_m_wr_valid : 1'd0;
wire shared_m_wr_bank;
wire sd_m_wr_bank;
wire mk_m_wr_bank;
assign shared_m_wr_bank=(stage==SEED) ? sd_m_wr_bank : (stage==MERKLE) ? mk_m_wr_bank : 1'd0;
wire [10:0] shared_m_wr_node;
wire [10:0] sd_m_wr_node;
wire [10:0] mk_m_wr_node;
assign shared_m_wr_node=(stage==SEED) ? sd_m_wr_node : (stage==MERKLE) ? mk_m_wr_node : 11'd0;
wire [3:0] shared_m_wr_word;
wire [3:0] sd_m_wr_word;
wire [3:0] mk_m_wr_word;
assign shared_m_wr_word=(stage==SEED) ? sd_m_wr_word : (stage==MERKLE) ? mk_m_wr_word : 4'd0;
wire [31:0] shared_m_wr_data;
wire [31:0] sd_m_wr_data;
wire [31:0] mk_m_wr_data;
assign shared_m_wr_data=(stage==SEED) ? sd_m_wr_data : (stage==MERKLE) ? mk_m_wr_data : 32'd0;
wire shared_m_rd_valid;
wire sd_m_rd_valid;
wire mk_m_rd_valid;
assign shared_m_rd_valid=(stage==SEED) ? sd_m_rd_valid : (stage==MERKLE) ? mk_m_rd_valid : 1'd0;
wire shared_m_rd_bank;
wire sd_m_rd_bank;
wire mk_m_rd_bank;
assign shared_m_rd_bank=(stage==SEED) ? sd_m_rd_bank : (stage==MERKLE) ? mk_m_rd_bank : 1'd0;
wire [10:0] shared_m_rd_node;
wire [10:0] sd_m_rd_node;
wire [10:0] mk_m_rd_node;
assign shared_m_rd_node=(stage==SEED) ? sd_m_rd_node : (stage==MERKLE) ? mk_m_rd_node : 11'd0;
wire [3:0] shared_m_rd_word;
wire [3:0] sd_m_rd_word;
wire [3:0] mk_m_rd_word;
assign shared_m_rd_word=(stage==SEED) ? sd_m_rd_word : (stage==MERKLE) ? mk_m_rd_word : 4'd0;
wire shared_m_rsp_ready;
wire sd_m_rsp_ready;
wire mk_m_rsp_ready;
assign shared_m_rsp_ready=(stage==SEED) ? sd_m_rsp_ready : (stage==MERKLE) ? mk_m_rsp_ready : 1'd0;
wire shared_m_wr_ready;
wire shared_m_wr_error;
wire shared_m_rd_ready;
wire shared_m_rsp_valid;
wire [31:0] shared_m_rsp_data;
wire shared_m_rsp_error;
wire shared_v_rst_n;
wire op_v_rst_n;
wire hi_v_rst_n;
assign shared_v_rst_n=(stage==OCTX || stage==OPEN) ? op_v_rst_n : (stage==HCTX || stage==HIDDEN) ? hi_v_rst_n : core_rst_n;
wire shared_v_start;
wire op_v_start;
wire hi_v_start;
assign shared_v_start=(stage==OCTX || stage==OPEN) ? op_v_start : (stage==HCTX || stage==HIDDEN) ? hi_v_start : 1'd0;
wire [2:0] shared_v_cmd;
wire [2:0] op_v_cmd;
wire [2:0] hi_v_cmd;
assign shared_v_cmd=(stage==OCTX || stage==OPEN) ? op_v_cmd : (stage==HCTX || stage==HIDDEN) ? hi_v_cmd : 3'd0;
wire [4:0] shared_v_profile;
wire [4:0] op_v_profile;
wire [4:0] hi_v_profile;
assign shared_v_profile=(stage==OCTX || stage==OPEN) ? op_v_profile : (stage==HCTX || stage==HIDDEN) ? hi_v_profile : 5'd0;
wire [1:0] shared_v_field_sel;
wire [1:0] op_v_field_sel;
wire [1:0] hi_v_field_sel;
assign shared_v_field_sel=(stage==OCTX || stage==OPEN) ? op_v_field_sel : (stage==HCTX || stage==HIDDEN) ? hi_v_field_sel : 2'd0;
wire [7:0] shared_v_length;
wire [7:0] op_v_length;
wire [7:0] hi_v_length;
assign shared_v_length=(stage==OCTX || stage==OPEN) ? op_v_length : (stage==HCTX || stage==HIDDEN) ? hi_v_length : 8'd0;
wire [8:0] shared_v_in_a;
wire [8:0] op_v_in_a;
wire [8:0] hi_v_in_a;
assign shared_v_in_a=(stage==OCTX || stage==OPEN) ? op_v_in_a : (stage==HCTX || stage==HIDDEN) ? hi_v_in_a : 9'd0;
wire [8:0] shared_v_in_b;
wire [8:0] op_v_in_b;
wire [8:0] hi_v_in_b;
assign shared_v_in_b=(stage==OCTX || stage==OPEN) ? op_v_in_b : (stage==HCTX || stage==HIDDEN) ? hi_v_in_b : 9'd0;
wire shared_v_in_valid;
wire op_v_in_valid;
wire hi_v_in_valid;
assign shared_v_in_valid=(stage==OCTX || stage==OPEN) ? op_v_in_valid : (stage==HCTX || stage==HIDDEN) ? hi_v_in_valid : 1'd0;
wire shared_v_out_ready;
wire op_v_out_ready;
wire hi_v_out_ready;
assign shared_v_out_ready=(stage==OCTX || stage==OPEN) ? op_v_out_ready : (stage==HCTX || stage==HIDDEN) ? hi_v_out_ready : 1'd0;
wire shared_v_in_ready;
wire [8:0] shared_v_out_data;
wire [7:0] shared_v_out_index;
wire shared_v_out_valid;
wire shared_v_busy;
wire shared_v_done;
wire shared_v_error;
wire shared_v_v_loaded;
wire shared_v_w_loaded;
cross_verify_frontend_full_client u_fr(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==FRONT),
 .profile(pid),
 .pk_len(pklen),
 .message_len(mlen),
 .signature_len(siglen),
 .in_data(in_data),
 .in_valid(run && stage==FRONT && in_valid),
 .in_last(in_last),
 .in_ready(front_ir),
 .field_data(fd),
 .field_kind(fk),
 .field_index(fi),
 .field_response(),
 .field_valid(fv),
 .field_last(),
 .field_ready(front_fr),
 .out_data(fod),
 .out_kind(fok),
 .out_index(foi),
 .out_valid(fo),
 .out_ready(front_or),
 .busy(),
 .done(front_done),
 .error(front_error),
 .bus_x_rst_n(fr_x_rst_n),
 .bus_x_start(fr_x_start),
 .bus_x_mode_shake256(fr_x_mode_shake256),
 .bus_x_msg_len(fr_x_msg_len),
 .bus_x_out_len(fr_x_out_len),
 .bus_x_dsc(fr_x_dsc),
 .bus_x_in_data(fr_x_in_data),
 .bus_x_in_valid(fr_x_in_valid),
 .bus_x_out_ready(fr_x_out_ready),
 .bus_x_in_ready(((stage==FRONT) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==FRONT) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==FRONT) ? shared_x_out_valid : 1'd0)),
 .bus_x_busy(((stage==FRONT) ? shared_x_busy : 1'd0)),
 .bus_x_done(((stage==FRONT) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==FRONT) ? shared_x_error : 1'd0))
);

cross_verify_seed_rebuild_full_client u_sd(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==SEED),
 .profile(pid),
 .payload_words(path_len>>2),
 .in_data(feed_data),
 .in_valid(iv && stage==SEED),
 .in_ready(s_ir),
 .out_data(s_data),
 .out_node(),
 .out_word(),
 .out_valid(s_ov),
 .out_ready(s_or),
 .published_count(),
 .busy(),
 .done(s_done),
 .error(s_error),
 .bus_x_rst_n(sd_x_rst_n),
 .bus_x_start(sd_x_start),
 .bus_x_mode_shake256(sd_x_mode_shake256),
 .bus_x_msg_len(sd_x_msg_len),
 .bus_x_out_len(sd_x_out_len),
 .bus_x_dsc(sd_x_dsc),
 .bus_x_in_data(sd_x_in_data),
 .bus_x_in_valid(sd_x_in_valid),
 .bus_x_out_ready(sd_x_out_ready),
 .bus_x_in_ready(((stage==SEED) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==SEED) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==SEED) ? shared_x_out_valid : 1'd0)),
 .bus_x_busy(((stage==SEED) ? shared_x_busy : 1'd0)),
 .bus_x_done(((stage==SEED) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==SEED) ? shared_x_error : 1'd0)),
 .bus_m_rst_n(sd_m_rst_n),
 .bus_m_wr_valid(sd_m_wr_valid),
 .bus_m_wr_bank(sd_m_wr_bank),
 .bus_m_wr_node(sd_m_wr_node),
 .bus_m_wr_word(sd_m_wr_word),
 .bus_m_wr_data(sd_m_wr_data),
 .bus_m_rd_valid(sd_m_rd_valid),
 .bus_m_rd_bank(sd_m_rd_bank),
 .bus_m_rd_node(sd_m_rd_node),
 .bus_m_rd_word(sd_m_rd_word),
 .bus_m_rsp_ready(sd_m_rsp_ready),
 .bus_m_wr_ready(((stage==SEED) ? shared_m_wr_ready : 1'd0)),
 .bus_m_wr_error(((stage==SEED) ? shared_m_wr_error : 1'd0)),
 .bus_m_rd_ready(((stage==SEED) ? shared_m_rd_ready : 1'd0)),
 .bus_m_rsp_valid(((stage==SEED) ? shared_m_rsp_valid : 1'd0)),
 .bus_m_rsp_data(((stage==SEED) ? shared_m_rsp_data : 32'd0)),
 .bus_m_rsp_error(((stage==SEED) ? shared_m_rsp_error : 1'd0))
);

cross_verify_merkle_full_client u_mk(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==MERKLE),
 .profile(pid),
 .payload_words(proof_len>>2),
 .in_data(feed_data),
 .in_valid(iv && stage==MERKLE),
 .in_ready(m_ir),
 .out_data(m_data),
 .out_node(),
 .out_word(),
 .out_valid(m_ov),
 .out_ready(m_or),
 .published_count(),
 .busy(),
 .done(m_done),
 .error(m_error),
 .bus_x_rst_n(mk_x_rst_n),
 .bus_x_start(mk_x_start),
 .bus_x_mode_shake256(mk_x_mode_shake256),
 .bus_x_msg_len(mk_x_msg_len),
 .bus_x_out_len(mk_x_out_len),
 .bus_x_dsc(mk_x_dsc),
 .bus_x_in_data(mk_x_in_data),
 .bus_x_in_valid(mk_x_in_valid),
 .bus_x_out_ready(mk_x_out_ready),
 .bus_x_in_ready(((stage==MERKLE) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==MERKLE) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==MERKLE) ? shared_x_out_valid : 1'd0)),
 .bus_x_busy(((stage==MERKLE) ? shared_x_busy : 1'd0)),
 .bus_x_done(((stage==MERKLE) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==MERKLE) ? shared_x_error : 1'd0)),
 .bus_m_rst_n(mk_m_rst_n),
 .bus_m_wr_valid(mk_m_wr_valid),
 .bus_m_wr_bank(mk_m_wr_bank),
 .bus_m_wr_node(mk_m_wr_node),
 .bus_m_wr_word(mk_m_wr_word),
 .bus_m_wr_data(mk_m_wr_data),
 .bus_m_rd_valid(mk_m_rd_valid),
 .bus_m_rd_bank(mk_m_rd_bank),
 .bus_m_rd_node(mk_m_rd_node),
 .bus_m_rd_word(mk_m_rd_word),
 .bus_m_rsp_ready(mk_m_rsp_ready),
 .bus_m_wr_ready(((stage==MERKLE) ? shared_m_wr_ready : 1'd0)),
 .bus_m_wr_error(((stage==MERKLE) ? shared_m_wr_error : 1'd0)),
 .bus_m_rd_ready(((stage==MERKLE) ? shared_m_rd_ready : 1'd0)),
 .bus_m_rsp_valid(((stage==MERKLE) ? shared_m_rsp_valid : 1'd0)),
 .bus_m_rsp_data(((stage==MERKLE) ? shared_m_rsp_data : 32'd0)),
 .bus_m_rsp_error(((stage==MERKLE) ? shared_m_rsp_error : 1'd0))
);

cross_verify_round_open_full_client u_op(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && (stage==OCTX || stage==OPEN)),
 .profile(pid),
 .load_context(stage==OCTX),
 .round_index(rid),
 .alpha(alpha),
 .in_data(feed_data[8:0]),
 .in_valid(iv && (stage==OCTX || stage==OPEN)),
 .in_ready(o_ir),
 .out_kind(o_kind),
 .out_index(o_idx),
 .out_data(o_data),
 .out_valid(o_ov),
 .out_ready(o_or),
 .busy(),
 .done(o_done),
 .error(o_error),
 .context_valid(o_context),
 .bus_x_rst_n(op_x_rst_n),
 .bus_x_start(op_x_start),
 .bus_x_mode_shake256(op_x_mode_shake256),
 .bus_x_msg_len(op_x_msg_len),
 .bus_x_out_len(op_x_out_len),
 .bus_x_dsc(op_x_dsc),
 .bus_x_in_data(op_x_in_data),
 .bus_x_in_valid(op_x_in_valid),
 .bus_x_out_ready(op_x_out_ready),
 .bus_x_in_ready(((stage==OCTX || stage==OPEN) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==OCTX || stage==OPEN) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==OCTX || stage==OPEN) ? shared_x_out_valid : 1'd0)),
 .bus_x_busy(((stage==OCTX || stage==OPEN) ? shared_x_busy : 1'd0)),
 .bus_x_done(((stage==OCTX || stage==OPEN) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==OCTX || stage==OPEN) ? shared_x_error : 1'd0)),
 .bus_v_rst_n(op_v_rst_n),
 .bus_v_start(op_v_start),
 .bus_v_cmd(op_v_cmd),
 .bus_v_profile(op_v_profile),
 .bus_v_field_sel(op_v_field_sel),
 .bus_v_length(op_v_length),
 .bus_v_in_a(op_v_in_a),
 .bus_v_in_b(op_v_in_b),
 .bus_v_in_valid(op_v_in_valid),
 .bus_v_out_ready(op_v_out_ready),
 .bus_v_in_ready(((stage==OCTX || stage==OPEN) ? shared_v_in_ready : 1'd0)),
 .bus_v_out_data(((stage==OCTX || stage==OPEN) ? shared_v_out_data : 9'd0)),
 .bus_v_out_index(((stage==OCTX || stage==OPEN) ? shared_v_out_index : 8'd0)),
 .bus_v_out_valid(((stage==OCTX || stage==OPEN) ? shared_v_out_valid : 1'd0)),
 .bus_v_done(((stage==OCTX || stage==OPEN) ? shared_v_done : 1'd0)),
 .bus_v_error(((stage==OCTX || stage==OPEN) ? shared_v_error : 1'd0)),
 .bus_v_w_loaded(((stage==OCTX || stage==OPEN) ? shared_v_w_loaded : 1'd0))
);

cross_verify_round_hidden_full_client u_hi(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && (stage==HCTX || stage==HIDDEN)),
 .profile(pid),
 .load_context(stage==HCTX),
 .round_index(rid),
 .alpha(alpha),
 .in_data(feed_data[8:0]),
 .in_valid(iv && (stage==HCTX || stage==HIDDEN)),
 .in_ready(h_ir),
 .out_kind(h_kind),
 .out_index(h_idx),
 .out_data(h_data),
 .out_valid(h_ov),
 .out_ready(h_or),
 .busy(),
 .done(h_done),
 .error(h_error),
 .context_valid(h_context),
 .bus_x_rst_n(hi_x_rst_n),
 .bus_x_start(hi_x_start),
 .bus_x_mode_shake256(hi_x_mode_shake256),
 .bus_x_msg_len(hi_x_msg_len),
 .bus_x_out_len(hi_x_out_len),
 .bus_x_dsc(hi_x_dsc),
 .bus_x_in_data(hi_x_in_data),
 .bus_x_in_valid(hi_x_in_valid),
 .bus_x_out_ready(hi_x_out_ready),
 .bus_x_in_ready(((stage==HCTX || stage==HIDDEN) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==HCTX || stage==HIDDEN) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==HCTX || stage==HIDDEN) ? shared_x_out_valid : 1'd0)),
 .bus_x_done(((stage==HCTX || stage==HIDDEN) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==HCTX || stage==HIDDEN) ? shared_x_error : 1'd0)),
 .bus_v_rst_n(hi_v_rst_n),
 .bus_v_start(hi_v_start),
 .bus_v_cmd(hi_v_cmd),
 .bus_v_profile(hi_v_profile),
 .bus_v_field_sel(hi_v_field_sel),
 .bus_v_length(hi_v_length),
 .bus_v_in_a(hi_v_in_a),
 .bus_v_in_b(hi_v_in_b),
 .bus_v_in_valid(hi_v_in_valid),
 .bus_v_out_ready(hi_v_out_ready),
 .bus_v_in_ready(((stage==HCTX || stage==HIDDEN) ? shared_v_in_ready : 1'd0)),
 .bus_v_out_data(((stage==HCTX || stage==HIDDEN) ? shared_v_out_data : 9'd0)),
 .bus_v_out_index(((stage==HCTX || stage==HIDDEN) ? shared_v_out_index : 8'd0)),
 .bus_v_out_valid(((stage==HCTX || stage==HIDDEN) ? shared_v_out_valid : 1'd0)),
 .bus_v_done(((stage==HCTX || stage==HIDDEN) ? shared_v_done : 1'd0)),
 .bus_v_error(((stage==HCTX || stage==HIDDEN) ? shared_v_error : 1'd0)),
 .bus_v_v_loaded(((stage==HCTX || stage==HIDDEN) ? shared_v_v_loaded : 1'd0)),
 .bus_v_w_loaded(((stage==HCTX || stage==HIDDEN) ? shared_v_w_loaded : 1'd0))
);

cross_sample_unit_v22_client u_pk(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==PKEXP),
 .mode_shake256(b!=32),
 .msg_len({8'd0,b}),
 .dsc(dsc_sk+16'd1),
 .field0(2'd1),
 .nonzero0(1'b0),
 .count0(pg?{1'b0,w_words}:{1'b0,v_words}),
 .budget0(pg?w_budget:v_budget),
 .field1(2'd2),
 .nonzero1(1'b0),
 .count1(pg?{1'b0,v_words}:16'd0),
 .budget1(pg?v_budget:16'd0),
 .tail_len(16'd0),
 .in_data(feed_data[7:0]),
 .in_valid(iv && stage==PKEXP),
 .in_ready(pk_ir),
 .sample_data(pk_od),
 .sample_valid(pk_ov),
 .sample_ready(pk_or),
 .sample_segment(pk_seg),
 .tail_data(),
 .tail_valid(),
 .tail_ready(1'b1),
 .busy(),
 .done(pk_done),
 .error(pk_error),
 .xof_start(pk_x_start),
 .xof_mode_shake256(pk_x_mode_shake256),
 .xof_msg_len(pk_x_msg_len),
 .xof_out_len(pk_x_out_len),
 .xof_dsc(pk_x_dsc),
 .xof_in_data(pk_x_in_data),
 .xof_in_valid(pk_x_in_valid),
 .xof_out_ready(pk_x_out_ready),
 .xof_in_ready(((stage==PKEXP) ? shared_x_in_ready : 1'd0)),
 .xof_out_data(((stage==PKEXP) ? shared_x_out_data : 8'd0)),
 .xof_out_valid(((stage==PKEXP) ? shared_x_out_valid : 1'd0)),
 .xof_busy(((stage==PKEXP) ? shared_x_busy : 1'd0)),
 .xof_done(((stage==PKEXP) ? shared_x_done : 1'd0)),
 .xof_error(((stage==PKEXP) ? shared_x_error : 1'd0))
);

cross_verify_digest_client u_dg(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==DIGEST),
 .profile(pid),
 .checks_ok(1'b1),
 .in_data(feed_data[15:0]),
 .in_valid(iv && stage==DIGEST),
 .in_ready(d_ir),
 .out_kind(),
 .out_index(),
 .out_data(),
 .out_valid(),
 .out_ready(1'b1),
 .busy(),
 .done(d_done),
 .error(d_error),
 .verified(d_verified),
 .match_cmt(d_mc),
 .match_chall2(d_md),
 .xof_abort(digest_abort),
 .xof_start(dg_x_start),
 .xof_mode_shake256(dg_x_mode_shake256),
 .xof_msg_len(dg_x_msg_len),
 .xof_out_len(dg_x_out_len),
 .xof_dsc(dg_x_dsc),
 .xof_in_data(dg_x_in_data),
 .xof_in_valid(dg_x_in_valid),
 .xof_out_ready(dg_x_out_ready),
 .xof_in_ready(((stage==DIGEST) ? shared_x_in_ready : 1'd0)),
 .xof_out_data(((stage==DIGEST) ? shared_x_out_data : 8'd0)),
 .xof_out_valid(((stage==DIGEST) ? shared_x_out_valid : 1'd0)),
 .xof_busy(((stage==DIGEST) ? shared_x_busy : 1'd0)),
 .xof_done(((stage==DIGEST) ? shared_x_done : 1'd0)),
 .xof_error(((stage==DIGEST) ? shared_x_error : 1'd0))
);





wire [1:0] af,ao;
wire [8:0] aa,ab,ar;
wire av;





wire selected_ir=
 stage==PKEXP?pk_ir:
 (stage==HCTX||stage==HIDDEN)?h_ir:
 (stage==OCTX||stage==OPEN)?o_ir:
 stage==SEED?s_ir:
 stage==SELECT?1'b1:
 stage==MERKLE?m_ir:
 stage==DIGEST?d_ir:1'b0;

wire selected_done=
 stage==FRONT?front_done:
 stage==PKEXP?pk_done:
 (stage==HCTX||stage==HIDDEN)?h_done:
 (stage==OCTX||stage==OPEN)?o_done:
 stage==SEED?s_done:
 stage==SELECT?1'b1:
 stage==MERKLE?m_done:
 stage==DIGEST?d_done:1'b0;

wire selected_error=
 stage==FRONT?front_error:
 stage==PKEXP?pk_error:
 (stage==HCTX||stage==HIDDEN)?h_error:
 (stage==OCTX||stage==OPEN)?o_error:
 stage==SEED?s_error:
 stage==MERKLE?m_error:
 stage==DIGEST?d_error:1'b0;

// Read scheduler.
reg [2:0] last_seg;
reg [18:0] base;
reg packed_input;

always @* begin
 seg_len=0;
 base=0;
 packed_input=0;
 rd_byte=0;
 last_seg=0;

 case(stage)
 PKEXP:begin
  base=A_PK;
  seg_len=b;
 end

 HCTX:begin
  last_seg=2;
  case(seg)
   0:begin base=A_V;seg_len=v_words;end
   1:begin base=A_W;seg_len=w_words;end
   2:begin base=A_SYN;seg_len=sb;end
  endcase
 end

 OCTX:begin
  base=A_W;
  seg_len=w_words;
 end

 SEED:begin
  last_seg=2;
  case(seg)
   0:begin base=A_SALT;seg_len=b>>2;end
   1:begin base=A_MASK;seg_len=t;end
   2:begin base=A_PATH;seg_len=path_len>>2;end
  endcase
 end

 SELECT:begin
  last_seg=1;
  seg_len=1;
  base=(seg==0?A_MASK:A_ALPHA)+rid;
 end

 OPEN:begin
  last_seg=1;
  rd_byte=1;
  packed_input=1;
  if(seg==0)begin
   base=A_SEED+seed_off;
   seg_len=b>>1;
  end else begin
   base=A_SALT;
   seg_len=b;
  end
 end

 HIDDEN:begin
  last_seg=3;
  case(seg)
   0:begin
    base=A_SALT;
    seg_len=b;
    rd_byte=1;
    packed_input=1;
   end
   1:begin base=A_RY+ry_off;seg_len=pb;end
   2:begin base=A_RV+rv_off;seg_len=vp;end
   3:begin base=A_RC1+rc_off;seg_len=b;end
  endcase
 end

 MERKLE:begin
  last_seg=2;
  case(seg)
   0:begin base=A_MASK;seg_len=t;end
   1:begin base=A_C0;seg_len=total_hidden>>2;end
   2:begin base=A_PROOF;seg_len=proof_len>>2;end
  endcase
 end

 DIGEST:begin
  last_seg=5;
  case(seg)
   0:begin base=A_DC;seg_len=b;end
   1:begin base=A_D2;seg_len=b;end
   2:begin
    base=A_ROOT;
    seg_len=b;
    rd_byte=1;
    packed_input=1;
   end
   3:begin base=A_D1;seg_len=b;end
   4:begin base=A_C1;seg_len=total_c;end
   5:begin base=A_Y;seg_len=total_y;end
  endcase
 end
 endcase

 rd_addr=base+(packed_input?(pos>>2):pos);
 rd_lane=pos[1:0];
end

// Write scheduler.
reg wr;
reg [18:0] wa;
reg [31:0] wd;
reg [3:0] ws;
reg [1:0] lane;
reg [17:0] c0_byte;

always @* begin
 wr=0;
 wa=0;
 wd=0;
 ws=4'hf;
 lane=0;
 c0_byte=0;

 if(run)case(stage)

 FRONT:begin
  if(fv&&front_fr&&fk!=2)begin
   wr=1;
   wd={24'd0,fd};

   case(fk)
    0:wa=A_PK+fi;
    1:wa=A_SYN+fi;

    3,6,7:begin
     wa=(fk==3?A_SALT:fk==6?A_PATH:A_PROOF)+(fi>>2);
     lane=fi[1:0];
     ws=4'b0001<<lane;
     wd={4{fd}};
    end

    4:wa=A_DC+fi;
    5:wa=A_D2+fi;
    8:wa=A_RC1+cap_c;
    9:wa=A_RY+cap_y;
    10:wa=A_RV+cap_v;
    default:wr=0;
   endcase
  end else if(fo&&front_or&&fok!=0)begin
   wr=1;
   wd={23'd0,fod};
   wa=(fok==1?A_D1:fok==2?A_ALPHA:A_MASK)+foi;
  end
 end

 PKEXP:if(pk_ov&&pk_or)begin
  wr=1;
  wa=(pg&&!pk_seg)?A_W+wr_w:A_V+wr_v;
  wd={23'd0,pk_od};
 end

 SEED:if(s_ov&&s_or)begin
  wr=1;
  wa=A_SEED+wr_seed;
  wd=s_data;
 end

 OPEN:if(o_ov&&o_or)begin
  wr=1;
  wa=(o_kind?A_C1+c_off:A_Y+y_off)+o_idx;
  wd={23'd0,o_data};
 end

 HIDDEN:if(h_ov&&h_or)begin
  wr=1;
  wd={23'd0,h_data};
  case(h_kind)
   0:wa=A_Y+y_off+h_idx;
   1:wa=A_C1+c_off+h_idx;
   2:begin
    c0_byte=rc_off+h_idx;
    wa=A_C0+(c0_byte>>2);
    lane=c0_byte[1:0];
    wd={4{h_data[7:0]}};
    ws=4'b0001<<lane;
   end
   default:wr=0;
  endcase
 end

 MERKLE:if(m_ov&&m_or)begin
  wr=1;
  wa=A_ROOT+wr_root;
  wd=m_data;
 end
 endcase
end

task enter;
 input [3:0] next_stage;
 begin
  stage<=next_stage;
  launch<=1;
  seg<=0;
  pos<=0;
  feed_done<=(next_stage==FRONT);
  done_seen<=0;
  feed_valid<=0;
 end
endtask

// Global controller.
always @(posedge clk or negedge rst_n)begin
 if(!rst_n)begin
  stage<=IDLE;
  pid<=0;
  pklen<=0;
  mlen<=0;
  siglen<=0;

  done<=0;
  error<=0;
  verified<=0;

  mem_valid<=0;
  mem_addr<=0;
  mem_wdata<=0;
  mem_wstrb<=0;
  waiting_read<=0;
  hold_byte<=0;
  hold_lane<=0;
  feed_data<=0;

  launch<=0;
  feed_done<=0;
  done_seen<=0;
  feed_valid<=0;
  pos<=0;
  seg<=0;

  rid<=0;
  opened<=0;
  closed<=0;
  alpha<=0;
  mask<=0;

  seed_off<=0;
  y_off<=0;
  c_off<=0;
  ry_off<=0;
  rv_off<=0;
  rc_off<=0;

  wr_v<=0;
  wr_w<=0;
  wr_seed<=0;
  wr_root<=0;
  wr_y<=0;
  wr_c1<=0;
  wr_c0<=0;

  cap_c<=0;
  cap_y<=0;
  cap_v<=0;

 end else begin
  done<=0;

  if(mem_valid&&mem_ready)begin
   mem_valid<=0;
   if(mem_wstrb==0)waiting_read<=1;
  end

  if(mem_rvalid&&waiting_read)begin
   waiting_read<=0;

   if(stage!=ABORT)begin
    feed_data<=hold_byte?
      {24'd0,mem_rdata[8*hold_lane+:8]}:mem_rdata;
    feed_valid<=1;
   end
  end

  if(stage==IDLE)begin
   if(start)begin
    pid<=profile;
    pklen<=pk_len;
    mlen<=message_len;
    siglen<=signature_len;

    error<=0;
    verified<=0;

    rid<=0;
    opened<=0;
    closed<=0;
    alpha<=0;
    mask<=0;

    seed_off<=0;
    y_off<=0;
    c_off<=0;
    ry_off<=0;
    rv_off<=0;
    rc_off<=0;

    wr_v<=0;
    wr_w<=0;
    wr_seed<=0;
    wr_root<=0;
    wr_y<=0;
    wr_c1<=0;
    wr_c0<=0;

    cap_c<=0;
    cap_y<=0;
    cap_v<=0;

    enter(FRONT);
   end

  end else if(stage==ABORT)begin
   feed_valid<=0;

   if(can_queue)begin
    done<=1;
    error<=1;
    verified<=0;
    stage<=IDLE;
   end

  end else if(launch)launch<=0;

  else if(selected_error)begin
   stage<=ABORT;
   feed_valid<=0;

  end else begin
   if(selected_done)done_seen<=1;

   if(wr&&can_queue)begin
    mem_valid<=1;
    mem_addr<=wa;
    mem_wdata<=wd;
    mem_wstrb<=ws;

    case(stage)
     FRONT:if(fv&&front_fr)case(fk)
      8:cap_c<=cap_c+1'b1;
      9:cap_y<=cap_y+1'b1;
      10:cap_v<=cap_v+1'b1;
     endcase

     PKEXP:if(pg&&!pk_seg)
       wr_w<=wr_w+1'b1;
     else
       wr_v<=wr_v+1'b1;

     SEED:wr_seed<=wr_seed+1'b1;

     OPEN:if(o_kind)
       wr_c1<=wr_c1+1'b1;
     else
       wr_y<=wr_y+1'b1;

     HIDDEN:case(h_kind)
      0:wr_y<=wr_y+1'b1;
      1:wr_c1<=wr_c1+1'b1;
      2:wr_c0<=wr_c0+1'b1;
     endcase

     MERKLE:wr_root<=wr_root+1'b1;
    endcase

   end else if(stage!=FRONT&&!feed_done&&
               !feed_valid&&can_queue&&pos<seg_len)begin

    mem_valid<=1;
    mem_addr<=rd_addr;
    mem_wstrb<=0;
    mem_wdata<=0;
    hold_byte<=rd_byte;
    hold_lane<=rd_lane;
   end

   if(iv&&selected_ir)begin
    feed_valid<=0;
    pos<=pos+1'b1;

    if(stage==SELECT)begin
     if(seg==0)mask<=feed_data[0];
     else alpha<=feed_data[8:0];
    end
   end

   if(!feed_done&&!feed_valid&&pos==seg_len&&can_queue)begin
    if(seg==last_seg)feed_done<=1;
    else begin
     seg<=seg+1'b1;
     pos<=0;
    end
   end

   if((done_seen||selected_done)&&feed_done&&can_queue&&!wr)begin
    case(stage)

    FRONT:if(cap_c!=total_hidden||
             cap_y!=nr*pb||
             cap_v!=nr*vp)
      stage<=ABORT;
    else enter(PKEXP);

    PKEXP:if(wr_v!=v_words||wr_w!=w_words)
      stage<=ABORT;
    else enter(HCTX);

    HCTX:if(!h_context)
      stage<=ABORT;
    else if(pg)enter(OCTX);
    else enter(SEED);

    OCTX:if(!o_context)
      stage<=ABORT;
    else enter(SEED);

    SEED:if(wr_seed!=total_seed)
      stage<=ABORT;
    else enter(SELECT);

    SELECT:if(mask)
      enter(OPEN);
    else enter(HIDDEN);

    OPEN,HIDDEN:begin
     if(stage==OPEN)begin
      opened<=opened+1'b1;
      seed_off<=seed_off+(b>>3);
     end else begin
      closed<=closed+1'b1;
      ry_off<=ry_off+pb;
      rv_off<=rv_off+vp;
      rc_off<=rc_off+b;
     end

     y_off<=y_off+n;
     c_off<=c_off+b;

     if(rid==t-1'b1)begin
      if(wr_y!=total_y||
         wr_c1!=total_c||
         wr_c0!=total_hidden||
         opened+(stage==OPEN?10'd1:10'd0)!=w||
         closed+(stage==HIDDEN?10'd1:10'd0)!=nr)
        stage<=ABORT;
      else enter(MERKLE);

     end else begin
      rid<=rid+1'b1;
      enter(SELECT);
     end
    end

    MERKLE:if(wr_root!=(b>>2))
      stage<=ABORT;
    else enter(DIGEST);

    DIGEST:begin
     done<=1;
     verified<=d_verified&&d_mc&&d_md;
     error<=0;
     stage<=IDLE;
    end

    default:stage<=ABORT;
    endcase
   end
  end
 end
end
assign x_rst_n=shared_x_rst_n;
assign x_start=shared_x_start;
assign x_mode_shake256=shared_x_mode_shake256;
assign x_msg_len=shared_x_msg_len;
assign x_out_len=shared_x_out_len;
assign x_dsc=shared_x_dsc;
assign x_in_data=shared_x_in_data;
assign x_in_valid=shared_x_in_valid;
assign shared_x_in_ready=x_in_ready;
assign shared_x_out_data=x_out_data;
assign shared_x_out_valid=x_out_valid;
assign x_out_ready=shared_x_out_ready;
assign shared_x_busy=x_busy;
assign shared_x_done=x_done;
assign shared_x_error=x_error;
assign m_rst_n=shared_m_rst_n;
assign m_wr_valid=shared_m_wr_valid;
assign shared_m_wr_ready=m_wr_ready;
assign m_wr_bank=shared_m_wr_bank;
assign m_wr_node=shared_m_wr_node;
assign m_wr_word=shared_m_wr_word;
assign m_wr_data=shared_m_wr_data;
assign shared_m_wr_error=m_wr_error;
assign m_rd_valid=shared_m_rd_valid;
assign shared_m_rd_ready=m_rd_ready;
assign m_rd_bank=shared_m_rd_bank;
assign m_rd_node=shared_m_rd_node;
assign m_rd_word=shared_m_rd_word;
assign shared_m_rsp_valid=m_rsp_valid;
assign m_rsp_ready=shared_m_rsp_ready;
assign shared_m_rsp_data=m_rsp_data;
assign shared_m_rsp_error=m_rsp_error;
assign v_rst_n=shared_v_rst_n;
assign v_start=shared_v_start;
assign v_cmd=shared_v_cmd;
assign v_profile=shared_v_profile;
assign v_field_sel=shared_v_field_sel;
assign v_length=shared_v_length;
assign v_in_a=shared_v_in_a;
assign v_in_b=shared_v_in_b;
assign v_in_valid=shared_v_in_valid;
assign shared_v_in_ready=v_in_ready;
assign shared_v_out_data=v_out_data;
assign shared_v_out_index=v_out_index;
assign shared_v_out_valid=v_out_valid;
assign v_out_ready=shared_v_out_ready;
assign shared_v_busy=v_busy;
assign shared_v_done=v_done;
assign shared_v_error=v_error;
assign shared_v_v_loaded=v_v_loaded;
assign shared_v_w_loaded=v_w_loaded;
endmodule
