// P5.5.4a: public-data reconstruction for a round with challenge_2=1.
// Load W once (RSDPG only), then process seed || salt for each disclosed round.
module cross_verify_round_open_full_client(
 input wire clk,rst_n,start,load_context,
 input wire [4:0] profile,
 input wire [9:0] round_index,
 input wire [8:0] alpha,in_data,
 input wire in_valid,
 output wire in_ready,
 output wire out_kind,
 output wire [7:0] out_index,
 output wire [8:0] out_data,
 output wire out_valid,
 input wire out_ready,
 output wire busy,
 output reg done,error,context_valid
,
output wire bus_x_rst_n,
output wire bus_x_start,
output wire bus_x_mode_shake256,
output wire [17:0] bus_x_msg_len,
output wire [15:0] bus_x_out_len,
output wire [15:0] bus_x_dsc,
output wire [7:0] bus_x_in_data,
output wire bus_x_in_valid,
output wire bus_x_out_ready,
input wire bus_x_in_ready,
input wire [7:0] bus_x_out_data,
input wire bus_x_out_valid,
input wire bus_x_busy,
input wire bus_x_done,
input wire bus_x_error,
output wire bus_v_rst_n,
output wire bus_v_start,
output wire [2:0] bus_v_cmd,
output wire [4:0] bus_v_profile,
output wire [1:0] bus_v_field_sel,
output wire [7:0] bus_v_length,
output wire [8:0] bus_v_in_a,
output wire [8:0] bus_v_in_b,
output wire bus_v_in_valid,
output wire bus_v_out_ready,
input wire bus_v_in_ready,
input wire [8:0] bus_v_out_data,
input wire [7:0] bus_v_out_index,
input wire bus_v_out_valid,
input wire bus_v_done,
input wire bus_v_error,
input wire bus_v_w_loaded);
localparam IDLE=0,W_START=1,W_LOAD=2,LOAD=3,S_START=4,S_RUN=5,
 E_START=6,E_READ=7,E_FEED=8,E_OUT=9,Y_READ=10,Y_MUL=11,Y_ADD=12,
 Y_REDUCE=13,Y_OUT=14,H_START=15,H_RUN=16,ABORT=17;
reg [4:0] state,active_profile,context_profile;
reg [9:0] rid;
reg [8:0] a;
reg soft_reset;
wire dp_rst_n=rst_n&&!soft_reset;
wire pg,cfg_valid;
wire [7:0] n,k,m,b;
wire [15:0] t,eb,ub;
cross_vector_profile u_dims(.profile(active_profile),.valid(cfg_valid),.pg(pg),
 .n(n),.k(k),.m(m),.v_words(),.w_words());
cross_keygen_profile u_key(.profile(active_profile),.seed_len(b),
 .syn_len(),.dsc_sk(),.v_budget(),.w_budget(),.e_budget(eb));
cross_sign_round_profile u_round(active_profile,t,ub);
wire [7:0] short_n=pg?m:n;
wire [7:0] msg_len=b+(b>>1);
wire [15:0] dsc=({6'd0,rid}+(t<<1)-16'd1);
wire [8:0] prime=pg?9'd509:9'd127;
wire launch_valid;
wire [15:0] launch_t;
wire launch_pg;
cross_vector_profile u_launch(.profile(profile),.valid(launch_valid),
 .pg(launch_pg),.n(),.k(),.m(),.v_words(),.w_words());
cross_sign_round_profile u_launch_t(.profile(profile),.rounds(launch_t),.u_budget());
reg [7:0] msg[0:95];
reg [7:0] msg_idx,ei,ui,idx,hash_idx;
wire s_start=state==S_START;
wire s_ir,s_valid,s_seg,s_done,s_error;
wire [8:0] s_data;
wire s_xstart,s_xmode,s_xiv,s_xor;
wire [15:0] s_xml,s_xol,s_xdsc;
wire [7:0] s_xid;
wire x_ir,x_valid,x_busy,x_done,x_error;
wire [7:0] x_data;
wire sample_phase=state==S_START||state==S_RUN;
cross_sample_unit_v22_client u_sample(
 .clk(clk),.rst_n(dp_rst_n),.start(s_start),.mode_shake256(b!=32),
 .msg_len({8'd0,msg_len}),.dsc(dsc),
 .field0(pg?2'd1:2'd0),.nonzero0(1'b0),.count0({8'd0,short_n}),.budget0(eb),
 .field1(pg?2'd2:2'd1),.nonzero1(1'b0),.count1({8'd0,n}),.budget1(ub),
 .tail_len(16'd0),.in_data(msg[msg_idx]),.in_valid(state==S_RUN&&msg_idx<msg_len),
 .in_ready(s_ir),.sample_data(s_data),.sample_valid(s_valid),
 .sample_ready(state==S_RUN),.sample_segment(s_seg),
 .tail_data(),.tail_valid(),.tail_ready(1'b0),.busy(),.done(s_done),.error(s_error),
 .xof_start(s_xstart),.xof_mode_shake256(s_xmode),.xof_msg_len(s_xml),
 .xof_out_len(s_xol),.xof_dsc(s_xdsc),.xof_in_data(s_xid),
 .xof_in_valid(s_xiv),.xof_in_ready(x_ir&&sample_phase),
 .xof_out_data(x_data),.xof_out_valid(x_valid&&sample_phase),
 .xof_out_ready(s_xor),.xof_busy(x_busy&&sample_phase),
 .xof_done(x_done&&sample_phase),.xof_error(x_error&&sample_phase));


wire v_start=state==W_START||state==E_START;
wire v_in_ready,v_out_valid,v_done,v_error,v_w_loaded;
wire [8:0] v_data;
wire [7:0] v_idx;
wire [1:0] af,ao;
wire [8:0] aa,ab,ar;
wire av;
wire [8:0] e_q,u_q;


cross_sdp_ram #(.DATA_WIDTH(9),.ADDR_WIDTH(8),.DEPTH(251)) u_e(
 .clk(clk),.wr_en((state==S_RUN&&s_valid&&!s_seg)||(state==E_OUT&&v_out_valid)),
 .wr_addr(state==E_OUT?v_idx:ei),.wr_data(state==E_OUT?v_data:s_data),
 .rd_en(state==E_READ||state==Y_READ),.rd_addr(idx),.rd_data(e_q));
cross_sdp_ram #(.DATA_WIDTH(9),.ADDR_WIDTH(8),.DEPTH(251)) u_u(
 .clk(clk),.wr_en(state==S_RUN&&s_valid&&s_seg),
 .wr_addr(ui),.wr_data(s_data),.rd_en(state==Y_READ),.rd_addr(idx),.rd_data(u_q));
wire [8:0] exp_val;
cross_exp_lut u_exp(.pg(pg),.exponent(e_q[6:0]),.value(exp_val));
reg [17:0] product,add_val;
reg [8:0] y;
wire [6:0] mod127;
wire [8:0] mod509;
cross_mod127 u_mod127(add_val[13:0],mod127);
cross_mod509 u_mod509(add_val,mod509);
assign busy=state!=IDLE;
assign in_ready=(state==W_LOAD&&v_in_ready)||state==LOAD;
assign out_valid=state==Y_OUT||(state==H_RUN&&x_valid);
assign out_kind=state==H_RUN;
assign out_index=state==H_RUN?hash_idx:idx;
assign out_data=state==H_RUN?{1'b0,x_data}:y;
always @(posedge clk or negedge rst_n) begin
 if(!rst_n)begin
  state<=IDLE;active_profile<=0;context_profile<=0;context_valid<=0;
  rid<=0;a<=0;soft_reset<=0;done<=0;error<=0;
  msg_idx<=0;ei<=0;ui<=0;idx<=0;hash_idx<=0;
  product<=0;add_val<=0;y<=0;
 end else begin
  done<=0;error<=0;soft_reset<=0;
  if(state!=IDLE&&state!=ABORT&&(s_error||v_error||x_error))begin
   state<=ABORT;soft_reset<=1;context_valid<=0;
  end else case(state)
   IDLE:if(start)begin
    if(!launch_valid ||
       (load_context&&!launch_pg) ||
       (!load_context&&(round_index>=launch_t || alpha==0 ||
          alpha>=(launch_pg?9'd509:9'd127) ||
          (launch_pg&&(!context_valid||context_profile!=profile)))))begin
      done<=1;error<=1;
    end else begin
      active_profile<=profile;rid<=round_index;a<=alpha;msg_idx<=0;
      if(load_context)begin context_valid<=0;state<=W_START;end
      else state<=LOAD;
    end
   end
   W_START:state<=W_LOAD;
   W_LOAD:if(v_done)begin
     if(!v_w_loaded)begin state<=ABORT;soft_reset<=1;context_valid<=0;end
     else begin context_valid<=1;context_profile<=active_profile;done<=1;state<=IDLE;end
   end
   LOAD:if(in_valid)begin
     if(in_data[8])begin state<=ABORT;soft_reset<=1;context_valid<=0;end
     else begin msg[msg_idx]<=in_data[7:0];msg_idx<=msg_idx+1'b1;
      if(msg_idx==msg_len-1'b1)state<=S_START;
     end
   end
   S_START:begin msg_idx<=0;ei<=0;ui<=0;state<=S_RUN;end
   S_RUN:begin
    if(s_ir&&msg_idx<msg_len)msg_idx<=msg_idx+1'b1;
    if(s_valid)begin if(s_seg)ui<=ui+1'b1;else ei<=ei+1'b1;end
    if(s_done)begin
     idx<=0;
     if(ei!=short_n||ui!=n)begin state<=ABORT;soft_reset<=1;context_valid<=0;end
     else state<=pg?E_START:Y_READ;
    end
   end
   E_START:state<=E_READ;
   E_READ:state<=E_FEED;
   E_FEED:if(v_in_ready)begin
     if(idx==m-1'b1)state<=E_OUT;
     else begin idx<=idx+1'b1;state<=E_READ;end
   end
   E_OUT:if(v_done)begin idx<=0;state<=Y_READ;end
   Y_READ:state<=Y_MUL;
   Y_MUL:begin product<=a*exp_val;state<=Y_ADD;end
   Y_ADD:begin add_val<=product+{9'd0,u_q};state<=Y_REDUCE;end
   Y_REDUCE:begin y<=pg?mod509:{2'b0,mod127};state<=Y_OUT;end
   Y_OUT:if(out_ready)begin
    if(idx==n-1'b1)begin msg_idx<=0;hash_idx<=0;state<=H_START;end
    else begin idx<=idx+1'b1;state<=Y_READ;end
   end
   H_START:state<=H_RUN;
   H_RUN:begin
    if(x_ir&&msg_idx<msg_len)msg_idx<=msg_idx+1'b1;
    if(x_valid&&out_ready)hash_idx<=hash_idx+1'b1;
    if(x_done)begin state<=IDLE;done<=1;end
   end
   ABORT:begin state<=IDLE;done<=1;error<=1;end
   default:begin state<=ABORT;soft_reset<=1;context_valid<=0;end
  endcase
 end
end

assign bus_x_rst_n=dp_rst_n;
assign bus_x_start=sample_phase?s_xstart:state==H_START;
assign bus_x_mode_shake256=sample_phase?s_xmode:(b!=32);
wire [15:0] compat_bus_x_msg_len = sample_phase?s_xml:{8'd0,msg_len};
assign bus_x_msg_len={2'b0,compat_bus_x_msg_len};
assign bus_x_out_len=sample_phase?s_xol:{8'd0,b};
assign bus_x_dsc=sample_phase?s_xdsc:(16'h8000+dsc);
assign bus_x_in_data=sample_phase?s_xid:msg[msg_idx];
assign bus_x_in_valid=sample_phase?s_xiv:(state==H_RUN&&msg_idx<msg_len);
assign bus_x_out_ready=sample_phase?s_xor:(state==H_RUN&&out_ready);
assign x_ir=bus_x_in_ready;
assign x_data=bus_x_out_data;
assign x_valid=bus_x_out_valid;
assign x_busy=bus_x_busy;
assign x_done=bus_x_done;
assign x_error=bus_x_error;
assign bus_v_rst_n=dp_rst_n;
assign bus_v_start=v_start;
assign bus_v_cmd=(state==W_START||state==W_LOAD)?3'd1:3'd3;
assign bus_v_profile=active_profile;
assign bus_v_field_sel=2'd1;
assign bus_v_length=short_n;
assign bus_v_in_a=state==W_LOAD?in_data:e_q;
assign bus_v_in_b=9'd0;
assign bus_v_in_valid=(state==W_LOAD&&in_valid)||state==E_FEED;
assign bus_v_out_ready=state==E_OUT;
assign v_in_ready=bus_v_in_ready;
assign v_data=bus_v_out_data;
assign v_idx=bus_v_out_index;
assign v_out_valid=bus_v_out_valid;
assign v_done=bus_v_done;
assign v_error=bus_v_error;
assign v_w_loaded=bus_v_w_loaded;
endmodule
