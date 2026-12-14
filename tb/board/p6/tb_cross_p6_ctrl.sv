`timescale 1ns/1ps
module tb_cross_p6_ctrl;
 reg clk=0;always #10 clk=~clk;reg rst_n=0,cmd_valid=0;reg [63:0] cmd=0;
 wire rsp_valid;wire [6:0] rsp_code;wire [31:0] rsp_data;
 wire start;wire [1:0] opcode;wire [4:0] profile;wire [15:0] pk_len,message_len;wire [16:0] signature_len;
 wire [7:0] in_data;wire in_valid,in_last,out_ready;reg in_ready=0,out_valid=0;reg [7:0] out_data=0;
 reg busy=0,done=0,error=0,verified=0;
 wire diag_active,diag_valid,diag_rready;wire [18:0] diag_addr;wire [31:0] diag_wdata;wire [3:0] diag_wstrb;
 reg mem_ready=1,mem_rvalid=0;reg [31:0] mem_rdata=0;wire active,finished,failed,accepted;
 reg passed=0;reg [31:0] result;integer n=0;reg [7:0] expect_bytes[0:4];
 cross_p6_ctrl dut(.*);
 task rpc(input [7:0] op,input [23:0] a,input [31:0] d,input [6:0] want,output [31:0] got);
 begin @(negedge clk);cmd={op,a,d};cmd_valid=1;while(!rsp_valid)@(negedge clk);
 if(rsp_code!==want)$fatal(1,"RPC code op=%h got=%d",op,rsp_code);got=rsp_data;cmd_valid=0;repeat(2)@(negedge clk);end endtask
 // Mock core: checks the 5 streamed bytes and returns a 5-byte response.
 initial begin expect_bytes[0]=8'h11;expect_bytes[1]=8'h22;expect_bytes[2]=8'h33;expect_bytes[3]=8'h44;expect_bytes[4]=8'h55;
  wait(start);@(negedge clk);busy=1;in_ready=1;
  while(n<5)begin @(posedge clk);if(in_valid&&in_ready)begin if(in_data!==expect_bytes[n]||in_last!==(n==4))$fatal(1,"Input byte %d",n);n=n+1;end end
  @(negedge clk);in_ready=0;for(integer k=0;k<5;k=k+1)begin out_data=8'ha0+k;out_valid=1;@(negedge clk);end
  out_valid=0;busy=0;done=1;@(negedge clk);done=0;
 end
 initial begin repeat(4)@(negedge clk);rst_n=1;
  rpc(0,0,0,0,result);if(result!==32'h43503631)$fatal(1,"ID");
  rpc(8'h10,0,36,0,result);rpc(8'h13,0,32'h00050005,0,result);
  rpc(8'h14,0,0,2,result);rpc(1,0,32'h44332211,0,result);rpc(1,0,0,2,result);rpc(1,1,32'h55,0,result);
  rpc(8'h14,0,0,0,result);wait(finished);if(failed)$fatal(1,"Mock job failed");
  rpc(8'h17,0,0,0,result);if(result!==32'h00050005)$fatal(1,"Counts");
  rpc(2,0,0,0,result);if(result!==32'ha3a2a1a0)$fatal(1,"Output word 0 %h",result);
  rpc(2,1,0,0,result);if(result!==32'h000000a4)$fatal(1,"Output word 1 %h",result);
  passed=1;$display("PASS P6 controller with mock core");end
endmodule
