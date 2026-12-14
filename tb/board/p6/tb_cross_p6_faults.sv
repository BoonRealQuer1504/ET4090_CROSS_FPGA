`timescale 1ns/1ps
// R01 wrapper functional fault tests; mock core, not cryptographic/physical fault injection.
module tb_cross_p6_faults;
 reg clk=0; always #10 clk=~clk;
 reg rst_n=0,cmd_valid=0; reg [63:0] cmd=0;
 wire rsp_valid; wire [6:0] rsp_code; wire [31:0] rsp_data;
 wire start; wire [1:0] opcode; wire [4:0] profile; wire [15:0] pk_len,message_len; wire [16:0] signature_len;
 wire [7:0] in_data; wire in_valid,in_last,out_ready; reg in_ready=0,out_valid=0; reg [7:0] out_data=0;
 reg busy=0,done=0,error=0,verified=0;
 wire diag_active,diag_valid,diag_rready; wire [18:0] diag_addr; wire [31:0] diag_wdata; wire [3:0] diag_wstrb;
 reg mem_ready=1,mem_rvalid=0; reg [31:0] mem_rdata=0; wire active,finished,failed,accepted;
 reg passed=0; reg [31:0] result;
 cross_p6_ctrl dut(.*);
 task rpc(input [7:0] op,input [23:0] a,input [31:0] d,input [6:0] want);
 integer k;
 begin @(negedge clk);cmd={op,a,d};cmd_valid=1;k=0;
 while(!rsp_valid&&k<50)begin @(negedge clk);k=k+1;end
 if(!rsp_valid||rsp_code!==want)$fatal(1,"RPC op=%h code=%d want=%d",op,rsp_code,want);
 result=rsp_data;cmd_valid=0;repeat(2)@(negedge clk);end endtask
 task reset_dut;begin @(negedge clk);rst_n=0;cmd_valid=0;busy=0;done=0;error=0;verified=0;in_ready=0;out_valid=0;mem_ready=1;repeat(4)@(negedge clk);rst_n=1;repeat(2)@(negedge clk);end endtask
 task cfg(input [15:0] ni,input [15:0] no);begin rpc(8'h10,0,36,0);rpc(8'h13,0,{no,ni},0);end endtask
 task finish_mock(input bad);begin @(negedge clk);error=bad;done=1;@(negedge clk);done=0;error=0; if(!finished||active)$fatal(1,"completion state");end endtask
 task expect_failed;begin rpc(8'h15,0,0,0);if((result&7)!==32'd6)$fatal(1,"expected failed status got %h",result);end endtask
 initial begin
  reset_dut;
  cfg(8,0);rpc(1,0,32'h44332211,0);rpc(8'h14,0,0,2);if(active)$fatal(1,"missing word launched");$display("PASS F01 missing word");
  cfg(8,0);rpc(1,1,0,2);rpc(1,0,0,0);rpc(1,0,0,2);$display("PASS F02 out of order and duplicate");
  cfg(0,0);rpc(1,4096,0,2);$display("PASS F03 buffer address overflow");
  cfg(16385,0);rpc(8'h14,0,0,2);cfg(0,16385);rpc(8'h14,0,0,2);$display("PASS F04 oversized input/output");
  rpc(8'hfe,0,0,3);rpc(8'h20,0,0,2);$display("PASS F05 unknown opcode and zero SRAM write mask");
  cfg(0,0);rpc(8'h14,0,0,0);rpc(8'h10,0,36,1);rpc(1,0,0,1);rpc(8'h20,24'h780000,0,1);finish_mock(0);$display("PASS F06 busy command rejection");
  cfg(1,0);rpc(1,0,32'hAA,0);rpc(8'h14,0,0,0);finish_mock(0);expect_failed;$display("PASS F07 premature core done / short input");
  cfg(0,2);rpc(8'h14,0,0,0);finish_mock(0);expect_failed;$display("PASS F08 short core output");
  cfg(0,0);rpc(8'h14,0,0,0);@(negedge clk);out_valid=1;out_data=8'hAB;@(negedge clk);out_valid=0;finish_mock(0);expect_failed;$display("PASS F09 excess core output");
  cfg(0,0);rpc(8'h14,0,0,0);finish_mock(1);expect_failed;$display("PASS F10 propagated core error");
  cfg(1,0);rpc(1,0,32'hAA,0);rpc(8'h14,0,0,0);reset_dut;rpc(8'h15,0,0,0);if(result!==0)$fatal(1,"reset status");rpc(0,0,0,0);if(result!==32'h43503631)$fatal(1,"reset ID");$display("PASS F11 reset during active transaction");
  cfg(1,1);rpc(1,0,32'h5A,0);rpc(8'h14,0,0,0);wait(in_valid);repeat(3)begin @(negedge clk);if(!in_valid||in_data!==8'h5A||!in_last)$fatal(1,"stalled input changed");end
  in_ready=1;@(negedge clk);in_ready=0;out_valid=1;out_data=8'hC3;@(negedge clk);out_valid=0;finish_mock(0);rpc(8'h15,0,0,0);if(result!==2)$fatal(1,"recovery status %h",result);rpc(8'h17,0,0,0);if(result!==32'h00010001)$fatal(1,"recovery counts");rpc(2,0,0,0);if(result!==32'hC3)$fatal(1,"recovery output");$display("PASS F12 recovery and input backpressure");
  passed=1;$display("PASS P6 FAULT SUITE 12/12");
 end
endmodule
