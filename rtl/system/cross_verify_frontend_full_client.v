module cross_verify_frontend_full_client(
    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire [15:0] pk_len,message_len,
    input wire [16:0] signature_len,
    input wire [7:0] in_data,
    input wire in_valid,in_last,
    output wire in_ready,
    output wire [7:0] field_data,
    output wire [3:0] field_kind,
    output wire [15:0] field_index,
    output wire [9:0] field_response,
    output wire field_valid,field_last,
    input wire field_ready,
    output reg [8:0] out_data,
    output reg [1:0] out_kind,
    output reg [15:0] out_index,
    output reg out_valid,
    input wire out_ready,
    output wire busy,
    output reg done,error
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
input wire bus_x_error);
localparam IDLE=0,HMSG_START=1,HMSG_RUN=2,HMSG_EMIT=3,
           H1_START=4,H1_RUN=5,C1_START=6,C1_RUN=7,
           C2_START=8,C2_RUN=9,ABORT=10;
reg [3:0] state;
reg [4:0] pid;
reg [15:0] mlen;
wire [15:0] rounds,budget1,budget2;
wire [7:0] b;
wire [1:0] fs;
wire [9:0] t,w;
wire [7:0] b2;
cross_sign_chall1_profile p1(.profile(pid),.rounds(rounds),
 .budget(budget1),.cmt_bytes(),.digest_bytes(b),.field_sel(fs));
cross_sign_chall2_profile p2(.profile(pid),.t(t),.w(w),
 .n(),.b(b2),.budget(budget2),.hash_len());
wire [15:0] bb={8'd0,b};
wire mode=(b!=8'd32);
wire active=(state==HMSG_RUN);
wire c1_sel=(state==C1_START || state==C1_RUN);
wire c2_sel=(state==C2_START || state==C2_RUN);
wire local_rst_n=rst_n && (state!=ABORT);
assign busy=(state!=IDLE);

wire p_ready,p_valid,p_last,p_busy,p_done,p_error;
wire x_ready,x_valid,x_busy,x_done,x_error;
wire [7:0] x_data;
wire msg=(field_kind==4'd2);
wire pass_ready=active && field_ready && (!msg || x_ready);
assign in_ready=active && p_ready;
assign field_valid=active && p_valid && (!msg || x_ready);
assign field_last=p_last && field_valid;
cross_verify_parse parser(
 .clk(clk),.rst_n(local_rst_n),.start(state==IDLE && start),
 .profile(profile),.pk_len(pk_len),.message_len(message_len),
 .signature_len(signature_len),.in_data(in_data),
 .in_valid(active && in_valid),.in_last(in_last),.in_ready(p_ready),
 .out_data(field_data),.out_kind(field_kind),.out_index(field_index),
 .out_response(field_response),.out_valid(p_valid),.out_last(p_last),
 .out_ready(pass_ready),.busy(p_busy),.done(p_done),.error(p_error));

reg [7:0] salt[0:63],dc[0:63],d2[0:63],hm[0:63],d1[0:63];
reg [6:0] feed;
reg [1:0] part;
reg [15:0] emit_idx,msg_count;
reg [6:0] hcount;
reg [9:0] weight;
reg parsed,hashed;
wire [7:0] h1_input=(part==0)?hm[feed[5:0]]:
                    (part==1)?dc[feed[5:0]]:salt[feed[5:0]];

wire a_ready,a_valid,a_done,a_error;
wire [8:0] a_data;
wire c_ready,c_valid,c_done,c_error,c_bit;
wire [9:0] c_index;
wire a_xstart,a_xmode,a_xiv,a_xor;
wire [15:0] a_xmsg,a_xlen,a_xdsc;
wire [7:0] a_xid;
wire c_xstart,c_xmode,c_xiv,c_xor;
wire [15:0] c_xmsg,c_xlen,c_xdsc;
wire [7:0] c_xid;

cross_sample_unit_v22_client alpha(
 .clk(clk),.rst_n(local_rst_n),.start(state==C1_START),
 .mode_shake256(mode),.msg_len(bb),.dsc(rounds+(rounds<<1)-16'd1),
 .field0(fs),.nonzero0(1'b1),.count0(rounds),.budget0(budget1),
 .field1(2'd0),.nonzero1(1'b0),.count1(16'd0),.budget1(16'd0),
 .tail_len(16'd0),.in_data(d1[feed[5:0]]),
 .in_valid(state==C1_RUN && feed<b),.in_ready(a_ready),
 .sample_data(a_data),.sample_valid(a_valid),
 .sample_ready(state==C1_RUN && out_ready),.sample_segment(),
 .tail_data(),.tail_valid(),.tail_ready(1'b1),
 .busy(),.done(a_done),.error(a_error),
 .xof_start(a_xstart),.xof_mode_shake256(a_xmode),
 .xof_msg_len(a_xmsg),.xof_out_len(a_xlen),.xof_dsc(a_xdsc),
 .xof_in_data(a_xid),.xof_in_valid(a_xiv),
 .xof_in_ready(c1_sel && x_ready),.xof_out_data(x_data),
 .xof_out_valid(c1_sel && x_valid),.xof_out_ready(a_xor),
 .xof_busy(c1_sel && x_busy),.xof_done(c1_sel && x_done),
 .xof_error(c1_sel && x_error));

cross_challenge2_unit_client mask(
 .clk(clk),.rst_n(local_rst_n),.start(state==C2_START),
 .mode_shake256(mode),.msg_len(bb),.length_t(t),.weight_w(w),
 .byte_budget(budget2),.in_data(d2[feed[5:0]]),
 .in_valid(state==C2_RUN && feed<b),.in_ready(c_ready),
 .out_bit(c_bit),.out_index(c_index),.out_valid(c_valid),
 .out_ready(state==C2_RUN && out_ready),
 .busy(),.done(c_done),.error(c_error),
 .xof_start(c_xstart),.xof_mode_shake256(c_xmode),
 .xof_msg_len(c_xmsg),.xof_out_len(c_xlen),.xof_dsc(c_xdsc),
 .xof_in_data(c_xid),.xof_in_valid(c_xiv),
 .xof_in_ready(c2_sel && x_ready),.xof_out_data(x_data),
 .xof_out_valid(c2_sel && x_valid),.xof_out_ready(c_xor),
 .xof_busy(c2_sel && x_busy),.xof_done(c2_sel && x_done),
 .xof_error(c2_sel && x_error));



always @* begin
    out_data=0; out_kind=0; out_index=emit_idx; out_valid=0;
    case(state)
      HMSG_EMIT: begin out_data={1'b0,hm[emit_idx[5:0]]}; out_valid=1; end
      H1_RUN: begin out_kind=1; out_data={1'b0,x_data}; out_valid=x_valid; end
      C1_RUN: begin out_kind=2; out_data=a_data; out_valid=a_valid; end
      C2_RUN: begin out_kind=3; out_data={8'd0,c_bit};
                    out_index={6'd0,c_index}; out_valid=c_valid; end
      default: begin end
    endcase
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        state<=IDLE; pid<=0; mlen<=0; done<=0; error<=0;
        feed<=0; part<=0; emit_idx<=0; msg_count<=0;
        hcount<=0; weight<=0; parsed<=0; hashed<=0;
    end else begin
        done<=0; error<=0;
        if(state!=IDLE && state!=ABORT &&
           (p_error || x_error || a_error || c_error)) state<=ABORT;
        else case(state)
          IDLE: if(start) begin
              pid<=profile; mlen<=message_len; parsed<=0; hashed<=0;
              msg_count<=0; hcount<=0; emit_idx<=0; state<=HMSG_START;
          end
          HMSG_START: begin
              if(!p_busy || b==0 || b!=b2 || rounds!={6'd0,t}) state<=ABORT;
              else state<=HMSG_RUN;
          end
          HMSG_RUN: begin
              if(field_valid && field_ready) begin
                  case(field_kind)
                    2: msg_count<=msg_count+1'b1;
                    3: salt[field_index[5:0]]<=field_data;
                    4: dc[field_index[5:0]]<=field_data;
                    5: d2[field_index[5:0]]<=field_data;
                    default: begin end
                  endcase
              end
              if(x_valid) begin hm[hcount[5:0]]<=x_data; hcount<=hcount+1'b1; end
              if(p_done) parsed<=1;
              if(x_done) hashed<=1;
              if((parsed || p_done) && (hashed || x_done)) begin
                  if(hcount!=b || msg_count!=mlen) state<=ABORT;
                  else begin emit_idx<=0; state<=HMSG_EMIT; end
              end
          end
          HMSG_EMIT: if(out_ready) begin
              if(emit_idx==bb-1'b1) begin
                  emit_idx<=0; feed<=0; part<=0; state<=H1_START;
              end else emit_idx<=emit_idx+1'b1;
          end
          H1_START: state<=H1_RUN;
          H1_RUN: begin
              if(part!=3 && x_ready) begin
                  if(feed==b-1'b1) begin feed<=0; part<=part+1'b1; end
                  else feed<=feed+1'b1;
              end
              if(out_valid && out_ready) begin
                  d1[emit_idx[5:0]]<=x_data; emit_idx<=emit_idx+1'b1;
              end
              if(x_done) begin
                  if(part!=3 || emit_idx!=bb) state<=ABORT;
                  else begin feed<=0; emit_idx<=0; state<=C1_START; end
              end
          end
          C1_START: state<=C1_RUN;
          C1_RUN: begin
              if(feed<b && a_ready) feed<=feed+1'b1;
              if(out_valid && out_ready) emit_idx<=emit_idx+1'b1;
              if(a_done) begin
                  if(feed!=b || emit_idx!=rounds) state<=ABORT;
                  else begin feed<=0; emit_idx<=0; weight<=0; state<=C2_START; end
              end
          end
          C2_START: state<=C2_RUN;
          C2_RUN: begin
              if(feed<b && c_ready) feed<=feed+1'b1;
              if(out_valid && out_ready) begin
                  emit_idx<=emit_idx+1'b1;
                  if(c_bit) weight<=weight+1'b1;
              end
              if(c_done) begin
                  if(feed!=b || emit_idx!=rounds || weight!=w) state<=ABORT;
                  else begin done<=1; state<=IDLE; end
              end
          end
          ABORT: begin done<=1; error<=1; state<=IDLE; end
          default: state<=ABORT;
        endcase
    end
end

assign bus_x_rst_n=local_rst_n;
assign bus_x_start=c1_sel?a_xstart:c2_sel?c_xstart:
        ((state==HMSG_START && p_busy && !p_error)||state==H1_START);
assign bus_x_mode_shake256=c1_sel?a_xmode:c2_sel?c_xmode:mode;
wire [15:0] compat_bus_x_msg_len = c1_sel?a_xmsg:c2_sel?c_xmsg:
          (state==HMSG_START?mlen:(bb+(bb<<1)));
assign bus_x_msg_len={2'b0,compat_bus_x_msg_len};
assign bus_x_out_len=c1_sel?a_xlen:c2_sel?c_xlen:bb;
assign bus_x_dsc=c1_sel?a_xdsc:c2_sel?c_xdsc:16'h8000;
assign bus_x_in_data=c1_sel?a_xid:c2_sel?c_xid:
          state==H1_RUN?h1_input:field_data;
assign bus_x_in_valid=c1_sel?a_xiv:c2_sel?c_xiv:
           state==H1_RUN?(part!=3):(active && msg && p_valid && field_ready);
assign bus_x_out_ready=c1_sel?a_xor:c2_sel?c_xor:
            (active || (state==H1_RUN && out_ready));
assign x_ready=bus_x_in_ready;
assign x_data=bus_x_out_data;
assign x_valid=bus_x_out_valid;
assign x_busy=bus_x_busy;
assign x_done=bus_x_done;
assign x_error=bus_x_error;
endmodule
