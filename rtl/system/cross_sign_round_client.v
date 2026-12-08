// P5.4.3. Context load then reusable single-round commitment engine.
module cross_sign_round_client(
 input wire clk,rst_n,start,load_context,
 input wire [4:0] profile,
 input wire [9:0] round_index,
 input wire [8:0] in_data,
 input wire in_valid,
 output wire in_ready,
 output reg [3:0] out_kind,
 output reg [15:0] out_index,
 output reg [8:0] out_data,
 output reg out_valid,
 input wire out_ready,
 output wire busy,
 output reg done,error,context_valid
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
output wire  bus_seed_start,
output wire [4:0] bus_seed_profile,
output wire [7:0] bus_seed_in_data,
output wire  bus_seed_in_valid,
output wire  bus_seed_out_ready,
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

localparam IDLE=0, CW_START=1,CW_RUN=2,CV_START=3,CV_RUN=4,
 CS_LOAD=5,R_LOAD=6,S_START=7,S_RUN=8,S_WAIT=9,
 V_START=10,V_RUN=11,P_READ=12,P_GET=13,P_DRAIN=14,
 H_START=15,H_RUN=16,H_WAIT=17,ABORT=18;

localparam EXPAND=0,SUB_G=1,SUB_N=2,EXP=3,MUL=4,SYN=5;

reg [4:0] state,active_profile;
reg [2:0] step;
reg [9:0] active_round;
reg soft_reset;

wire dp_rst_n=rst_n && !soft_reset;
wire cfg_valid,cfg_pg;

wire [7:0] n,k,m,b,syn_len;
wire [14:0] v_words,w_words;
wire [15:0] dsc_sk,e_budget;

cross_vector_profile u_dims(
 .profile(active_profile),.valid(cfg_valid),
 .pg(cfg_pg),.n(n),.k(k),.m(m),
 .v_words(v_words),.w_words(w_words)
);

cross_keygen_profile u_meta(
 .profile(active_profile),.seed_len(b),
 .syn_len(syn_len),.dsc_sk(dsc_sk),
 .v_budget(),.w_budget(),.e_budget(e_budget)
);

wire [15:0] u_budget,t;

cross_sign_round_profile u_round_meta(
 .profile(active_profile),
 .u_budget(u_budget),.rounds(t)
);

wire [7:0] short_n=cfg_pg ? m:n;
wire [7:0] seed_salt_len=b+(b>>1);

wire [15:0] round_dsc=
 ({6'd0,active_round}+((t<<1)-16'd1));

wire [1:0] fp=cfg_pg ? 2'd2:2'd1;
wire [1:0] fz=cfg_pg ? 2'd1:2'd0;
wire [8:0] z=cfg_pg ? 9'd127:9'd7;

reg [7:0] msg[0:95],packed_mem[0:191];

reg [7:0] msg_idx,raw_idx,secret_idx,feed_idx;
reg [7:0] pack_elem,pack_idx;

reg secret_full,hash_one,pack_second;
reg feed_pending,feed_valid;

reg [15:0] mat_count,sample_idx;
reg [15:0] pack_buf;
reg [4:0] pack_bits;

wire [8:0] qa,qb;

reg [3:0] bank_a,bank_b,bank_wr;
reg [7:0] wr_idx;
reg [8:0] wr_data;
reg wr_en;

// Shared sampling interface.

wire sample_start=state==S_START;

wire sample_in_valid=
 state==S_RUN && msg_idx<seed_salt_len;

wire [7:0] sample_in_data=msg[msg_idx];

wire sample_in_ready,sample_valid,sample_segment;
wire sample_busy,sample_done,sample_error;

wire [8:0] sample_data;

wire sample_ready=state==S_RUN && out_ready;

// Shared SHAKE interface.

wire raw_start=state==H_START;

wire [15:0] raw_msg_len=hash_one ?
 {8'd0,seed_salt_len}:({8'd0,pack_idx}+{8'd0,b});
wire raw_in_valid=
 state==H_RUN && msg_idx<raw_msg_len;

wire [7:0] raw_in_data=hash_one ? msg[msg_idx]:
 msg_idx<pack_idx ? packed_mem[msg_idx]:
 msg[(b>>1)+msg_idx-pack_idx];


wire raw_in_ready,raw_out_valid;
wire raw_busy,raw_done,raw_error;

wire [7:0] raw_out_data;

wire raw_out_ready=state==H_RUN && out_ready;

wire [1:0] request_owner=
 (state==H_START || state==H_RUN || state==H_WAIT)?
 2'd3:2'd0;

wire [1:0] resource_owner;
wire locked;

wire [3:0] accepted_start,rejected_start;

// Shared vector arithmetic interface.

wire context_matrix=
 state==CW_START || state==CW_RUN ||
 state==CV_START || state==CV_RUN;

wire vec_start=
 state==CW_START || state==CV_START ||
 state==V_START;

wire [2:0] vec_cmd=context_matrix ?
 ((state==CW_START || state==CW_RUN)?3'd1:3'd0):
 step==EXPAND ? 3'd3:
 (step==SUB_G || step==SUB_N)?3'd6:
 step==EXP ? 3'd4:
 step==MUL ? 3'd7:3'd2;

wire [1:0] vec_field_sel=
 step==MUL || step==SYN ? fp:fz;

wire [7:0] vec_length=step==SUB_G ? m:n;

wire [7:0] feed_len=
 (step==EXPAND || step==SUB_G)?m:n;

wire vec_in_ready,vec_out_valid,vec_busy;
wire vec_done,vec_error,vec_v_loaded,vec_w_loaded;

wire [8:0] vec_out_data;
wire [7:0] vec_out_index;

wire vec_in_valid=context_matrix ?
 in_valid && (state==CW_RUN || state==CV_RUN):
 state==V_RUN && feed_valid;

wire [8:0] vec_in_a=context_matrix ? in_data:qa;
wire [8:0] vec_in_b=qb;

wire vec_out_ready=state==V_RUN && out_ready;

// Scratch RAM and read scheduling.

wire feed_read=
 state==V_RUN && !feed_pending &&
 !feed_valid && feed_idx<feed_len;

wire [7:0] pack_len=pack_second ? short_n:(n-k);

wire [4:0] pack_width=pack_second ?
 (cfg_pg?5'd7:5'd3):(cfg_pg?5'd9:5'd7);

wire pack_emit=
 state==P_DRAIN &&
 (pack_bits>=8 || (pack_elem==pack_len && pack_bits!=0));

wire [7:0] rd_idx=
 state==P_READ ? pack_elem:feed_idx;

assign busy=state!=IDLE;

assign in_ready=
 (state==CW_RUN || state==CV_RUN)?vec_in_ready:
 state==CS_LOAD || state==R_LOAD;

// Select source vectors.

always @* begin
 bank_a=0;
 bank_b=0;

 case(step)
 EXPAND: bank_a=2;

 SUB_G: begin
    bank_a=0;
    bank_b=2;
 end

 SUB_N: begin
    bank_a=cfg_pg?4'd1:4'd0;
    bank_b=cfg_pg?4'd3:4'd2;
 end

 EXP: bank_a=6;

 MUL: begin
    bank_a=7;
    bank_b=4;
 end

 SYN: bank_a=7;

 default: bank_a=0;
 endcase

 if(state==P_READ)
    bank_a=pack_second?
     (cfg_pg?4'd5:4'd6):4'd8;
end

// Store accepted inputs or computed results.

always @* begin
 wr_en=0;
 bank_wr=0;
 wr_idx=0;
 wr_data=0;

 if(state==CS_LOAD && in_valid && in_ready && in_data<z) begin
    wr_en=1;
    bank_wr=secret_full?4'd1:4'd0;
    wr_idx=secret_idx;
    wr_data=in_data;

 end else if(state==S_RUN && sample_valid && sample_ready) begin
    wr_en=1;
    bank_wr=sample_segment?4'd4:4'd2;
    wr_idx=sample_idx[7:0];
    wr_data=sample_data;

 end else if(state==V_RUN && vec_out_valid && vec_out_ready) begin
    wr_en=1;
    wr_idx=vec_out_index;
    wr_data=vec_out_data;

    case(step)
    EXPAND: bank_wr=3;
    SUB_G: bank_wr=5;
    SUB_N: bank_wr=6;
    EXP,MUL: bank_wr=7;
    SYN: bank_wr=8;
    default: bank_wr=0;
    endcase
 end
end

// Two synchronized RAM copies provide two simultaneous read ports.

cross_sdp_ram #(
 .DATA_WIDTH(9),.ADDR_WIDTH(12),.DEPTH(2304)
) u_scratch_a(
 .clk(clk),
 .wr_en(dp_rst_n && wr_en),
 .wr_addr({bank_wr,wr_idx}),
 .wr_data(wr_data),
 .rd_en(feed_read || state==P_READ),
 .rd_addr({bank_a,rd_idx}),
 .rd_data(qa)
);

cross_sdp_ram #(
 .DATA_WIDTH(9),.ADDR_WIDTH(12),.DEPTH(2304)
) u_scratch_b(
 .clk(clk),
 .wr_en(dp_rst_n && wr_en),
 .wr_addr({bank_wr,wr_idx}),
 .wr_data(wr_data),
 .rd_en(feed_read),
 .rd_addr({bank_b,rd_idx}),
 .rd_data(qb)
);

// Evaluation output stream.

always @* begin
 out_valid=0;
 out_kind=0;
 out_index=0;
 out_data=0;

 if(state==S_RUN) begin
    out_valid=sample_valid;
    out_kind=sample_segment?4'd1:4'd0;
    out_index=sample_idx;
    out_data=sample_data;

 end else if(state==V_RUN) begin
    out_valid=vec_out_valid;
    out_kind={1'b0,step}+4'd2;
    out_index={8'd0,vec_out_index};
    out_data=vec_out_data;

 end else if(pack_emit) begin
    out_valid=1;
    out_kind=8;
    out_index={8'd0,pack_idx};
    out_data={1'b0,pack_buf[7:0]};

 end else if(state==H_RUN) begin
    out_valid=raw_out_valid;
    out_kind=hash_one?4'd10:4'd9;
    out_index={8'd0,raw_idx};
    out_data={1'b0,raw_out_data};
 end
end

// Main finite state machine.

always @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin
    state<=IDLE;
    active_profile<=0;
    active_round<=0;
    context_valid<=0;
    done<=0;
    error<=0;
    soft_reset<=0;
    step<=0;
    mat_count<=0;
    secret_idx<=0;
    secret_full<=0;
    msg_idx<=0;
    raw_idx<=0;
    hash_one<=0;
    feed_idx<=0;
    feed_pending<=0;
    feed_valid<=0;
    sample_idx<=0;
    pack_second<=0;
    pack_elem<=0;
    pack_idx<=0;
    pack_bits<=0;
    pack_buf<=0;

 end else begin
    done<=0;
    error<=0;
    soft_reset<=0;

    if(state!=IDLE && state!=ABORT &&
       (sample_error || raw_error || vec_error || |rejected_start)) begin

       context_valid<=0;
       soft_reset<=1;
       state<=ABORT;

    end else case(state)

    IDLE: if(start) begin
       if(profile>=18 || (!load_context &&
          (!context_valid || profile!=active_profile ||
           {6'd0,round_index}>=t))) begin

          done<=1;
          error<=1;

       end else if(load_context) begin
          active_profile<=profile;
          context_valid<=0;
          secret_idx<=0;
          secret_full<=0;
          state<=profile>=9?CW_START:CV_START;

       end else begin
          active_round<=round_index;
          msg_idx<=0;
          state<=R_LOAD;
       end
    end

    CW_START: begin
       mat_count<=0;
       state<=CW_RUN;
    end

    CV_START: begin
       mat_count<=0;
       state<=CV_RUN;
    end

    CW_RUN,CV_RUN: begin
       if(in_valid && in_ready)
          mat_count<=mat_count+1'b1;

       if(vec_done) begin
          if(state==CW_RUN)
             state<=CV_START;
          else begin
             secret_idx<=0;
             state<=CS_LOAD;
          end
       end
    end

    CS_LOAD: if(in_valid && in_ready) begin
       if(in_data>=z) begin
          context_valid<=0;
          soft_reset<=1;
          state<=ABORT;

       end else if(secret_idx==(secret_full?n:short_n)-1'b1) begin
          if(cfg_pg && !secret_full) begin
             secret_full<=1;
             secret_idx<=0;
          end else begin
             context_valid<=1;
             done<=1;
             state<=IDLE;
          end

       end else
          secret_idx<=secret_idx+1'b1;
    end

    R_LOAD: if(in_valid && in_ready) begin
       if(in_data[8]) begin
          context_valid<=0;
          soft_reset<=1;
          state<=ABORT;
       end else begin
          msg[msg_idx]<=in_data[7:0];

          if(msg_idx==seed_salt_len-1'b1)
             state<=S_START;
          else
             msg_idx<=msg_idx+1'b1;
       end
    end

    S_START: begin
       msg_idx<=0;
       sample_idx<=0;
       state<=S_RUN;
    end

    S_RUN: begin
       if(sample_in_valid && sample_in_ready)
          msg_idx<=msg_idx+1'b1;

       if(sample_valid && sample_ready) begin
          if(!sample_segment && sample_idx==short_n-1'b1)
             sample_idx<=0;
          else
             sample_idx<=sample_idx+1'b1;
       end

       if(sample_done)
          state<=S_WAIT;
    end

    S_WAIT: if(!locked) begin
       step<=cfg_pg?EXPAND:SUB_N;
       state<=V_START;
    end

    V_START: begin
       feed_idx<=0;
       feed_pending<=0;
       feed_valid<=0;
       state<=V_RUN;
    end

    V_RUN: begin
       if(feed_read)
          feed_pending<=1;

       if(feed_pending) begin
          feed_pending<=0;
          feed_valid<=1;
       end

       if(vec_in_valid && vec_in_ready) begin
          feed_valid<=0;
          feed_idx<=feed_idx+1'b1;
       end

       if(vec_done) begin
          if(step==SYN) begin
             pack_second<=0;
             pack_elem<=0;
             pack_idx<=0;
             pack_bits<=0;
             pack_buf<=0;
             state<=P_READ;
          end else begin
             step<=step+1'b1;
             state<=V_START;
          end
       end
    end

    P_READ: state<=P_GET;

    P_GET: begin
       pack_buf<=pack_buf | ({7'd0,qa}<<pack_bits);
       pack_bits<=pack_bits+pack_width;
       pack_elem<=pack_elem+1'b1;
       state<=P_DRAIN;
    end

    P_DRAIN: begin
       if(pack_emit) begin
          if(out_ready) begin
             packed_mem[pack_idx]<=pack_buf[7:0];
             pack_idx<=pack_idx+1'b1;
             pack_buf<=pack_buf>>8;
             pack_bits<=pack_bits>=8?pack_bits-8:0;
          end

       end else if(pack_elem==pack_len) begin
          if(!pack_second) begin
             pack_second<=1;
             pack_elem<=0;
             pack_buf<=0;
             state<=P_READ;
          end else begin
             hash_one<=0;
             state<=H_START;
          end

       end else state<=P_READ;
    end

    H_START: begin
       msg_idx<=0;
       raw_idx<=0;
       state<=H_RUN;
    end

    H_RUN: begin
       if(raw_in_valid && raw_in_ready)
          msg_idx<=msg_idx+1'b1;

       if(raw_out_valid && raw_out_ready)
          raw_idx<=raw_idx+1'b1;

       if(raw_done)
          state<=H_WAIT;
    end

    H_WAIT: if(!locked) begin
       if(!hash_one) begin
          hash_one<=1;
          state<=H_START;
       end else begin
          done<=1;
          state<=IDLE;
       end
    end

    ABORT: begin
       done<=1;
       error<=1;
       state<=IDLE;
    end

    default: begin
       context_valid<=0;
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
assign bus_sample_mode_shake256=(b!=32);
assign bus_sample_msg_len={8'd0,seed_salt_len};
assign bus_sample_dsc=round_dsc;
assign bus_sample_field0=fz;
assign bus_sample_nonzero0=1'd0;
assign bus_sample_count0={8'd0,short_n};
assign bus_sample_budget0=e_budget;
assign bus_sample_field1=fp;
assign bus_sample_nonzero1=1'd0;
assign bus_sample_count1={8'd0,n};
assign bus_sample_budget1=u_budget;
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
assign bus_seed_start=1'd0;
assign bus_seed_profile=5'd0;
assign bus_seed_in_data=8'd0;
assign bus_seed_in_valid=1'd0;
assign bus_seed_out_ready=1'd0;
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
assign bus_raw_mode_shake256=(b!=32);
assign bus_raw_msg_len=raw_msg_len;
assign bus_raw_out_len={8'd0,b};
assign bus_raw_dsc=(16'h8000+round_dsc);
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
assign bus_vec_field_sel=vec_field_sel;
assign bus_vec_length=vec_length;
assign bus_vec_in_a=vec_in_a;
assign bus_vec_in_b=vec_in_b;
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
