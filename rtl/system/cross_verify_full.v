module cross_verify_full(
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

`include "cross_verify_full_shared.vh"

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
endmodule
