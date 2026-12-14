`timescale 1ns/1ps
module tb_cross_p6_mailbox;
 reg clk=0;always #10 clk=~clk;
 reg rst_n=0,tck=0,tdi=0,capture=0,shift=0,update=0;reg [1:0] ir=0;
 wire tdo,cmd_valid;wire [63:0] cmd;reg rsp_valid=0;reg [6:0] rsp_code=0;reg [31:0] rsp_data=0;
 reg passed=0;reg [63:0] value;integer i;
 cross_p6_mailbox dut(.*);
 task pulse;begin #35;tck=1;#35;tck=0;end endtask
 task send(input [63:0] x);begin ir=1;capture=1;pulse;capture=0;shift=1;for(integer j=0;j<64;j=j+1)begin tdi=x[j];pulse;end shift=0;update=1;pulse;update=0;end endtask
 task recv(output [63:0] x);begin ir=2;repeat(4)pulse;capture=1;pulse;capture=0;shift=1;for(integer j=0;j<64;j=j+1)begin x[j]=tdo;pulse;end shift=0;end endtask
 initial begin pulse;rst_n=1;
 send(64'h2107ffff11223344);wait(cmd_valid);@(negedge clk);if(cmd!==64'h2107ffff11223344)$fatal(1,"Request mismatch");
 rsp_data=32'hcafebabe;rsp_code=7'd3;rsp_valid=1;@(negedge clk);rsp_valid=0;
 recv(value);if(value!==64'h80000003cafebabe)$fatal(1,"Response mismatch %h",value);
 send(64'h0100000076543210);wait(cmd_valid);@(negedge clk);if(cmd!==64'h0100000076543210)$fatal(1,"Second request mismatch");
 rsp_data=32'h01234567;rsp_code=0;rsp_valid=1;@(negedge clk);rsp_valid=0;
 recv(value);if(value!==64'h0000000001234567)$fatal(1,"Second response mismatch %h",value);
 passed=1;$display("PASS P6 mailbox CDC functional test (not metastability sign-off)");end
endmodule
