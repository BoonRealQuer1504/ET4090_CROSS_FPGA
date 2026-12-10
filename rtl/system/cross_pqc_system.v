module cross_pqc_system(
 input wire clk,rst_n,start,
 input wire [1:0] opcode,
 input wire [4:0] profile,
 input wire [15:0] pk_len,message_len,
 input wire [16:0] signature_len,
 input wire [7:0] in_data,
 input wire in_valid,in_last,
 output wire in_ready,
 output wire [7:0] out_data,
 output wire [2:0] out_kind,
 output wire [16:0] out_index,
 output wire out_valid,
 input wire out_ready,
 output wire busy,
 output reg done,error,verified,
 output wire mem_valid,
 input wire mem_ready,
 output wire [18:0] mem_addr,
 output wire [31:0] mem_wdata,
 output wire [3:0] mem_wstrb,
 input wire mem_rvalid,
 output wire mem_rready,
 input wire [31:0] mem_rdata
);
localparam IDLE=0,PREP=1,LAUNCH=2,RUN=3;
reg [1:0] state,op;
reg [4:0] pid;
reg [15:0] pklen,mlen;
reg [16:0] siglen;
wire client_rst_n=rst_n && state!=PREP;
wire kg=op==0, sg=op==1, vf=op==2;
wire run=state==RUN;
wire kg_start=state==LAUNCH&&kg;
wire sg_start=state==LAUNCH&&sg;
wire vf_start=state==LAUNCH&&vf;
wire kg_ir,sg_ir,vf_ir,kg_ov,sg_ov;
wire kg_pk,kg_done,sg_done,vf_done;
wire kg_error,sg_error,vf_error,vf_verified;
wire [7:0] kg_data,sg_data,kg_idx;
wire [16:0] sg_idx;
wire [2:0] sg_kind;
wire sg_mv,vf_mv,sg_rr,vf_rr;
wire [18:0] sg_ma,vf_ma;
wire [31:0] sg_wd,vf_wd;
wire [3:0] sg_ws,vf_ws;
assign busy=state!=IDLE;
assign in_ready=run&&(kg?kg_ir:sg?sg_ir:vf_ir);
assign out_valid=run&&(kg?kg_ov:sg?sg_ov:1'b0);
assign out_data=kg?kg_data:sg?sg_data:8'd0;
assign out_index=kg?{9'd0,kg_idx}:sg?sg_idx:17'd0;
// KeyGen: kind 0=SK, 1=PK. Sign: native pack section.
assign out_kind=kg?{2'd0,kg_pk}:sg?sg_kind:3'd0;
assign mem_valid=run&&(sg?sg_mv:vf?vf_mv:1'b0);
assign mem_addr=sg?sg_ma:vf?vf_ma:19'd0;
assign mem_wdata=sg?sg_wd:vf?vf_wd:32'd0;
assign mem_wstrb=sg?sg_ws:vf?vf_ws:4'd0;
assign mem_rready=run&&(sg?sg_rr:vf?vf_rr:1'b0);
wire child_done=kg?kg_done:sg?sg_done:vf_done;
wire child_error=kg?kg_error:sg?sg_error:vf_error;
`include "cross_pqc_system_shared.vh"
always @(posedge clk or negedge rst_n) begin
 if(!rst_n)begin
  state<=IDLE;op<=0;pid<=0;pklen<=0;mlen<=0;siglen<=0;
  done<=0;error<=0;verified<=0;
 end else begin
  done<=0;
  case(state)
   IDLE:if(start)begin
    error<=0;verified<=0;
    if(opcode==3||profile>=18)begin done<=1;error<=1;end
    else begin
     op<=opcode;pid<=profile;pklen<=pk_len;
     mlen<=message_len;siglen<=signature_len;state<=PREP;
    end
   end
   PREP:state<=LAUNCH;
   LAUNCH:state<=RUN;
   RUN:if(child_done)begin
    done<=1;error<=child_error;
    verified<=vf&&!child_error&&vf_verified;
    state<=IDLE;
   end
   default:state<=IDLE;
  endcase
 end
end
endmodule
