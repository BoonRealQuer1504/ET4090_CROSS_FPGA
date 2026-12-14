`timescale 1ns/1ps
module tb_cross_p6_sram;
 reg clk=0;always #10 clk=~clk;
 reg rst_n=0,valid=0,rready=0;reg [18:0] addr=0;reg [31:0] wdata=0;reg [3:0] wstrb=0;
 wire ready,rvalid;wire [31:0] rdata;wire [19:0] SRAM_ADDR;wire [15:0] SRAM_DQ;
 wire SRAM_CE_N,SRAM_OE_N,SRAM_WE_N,SRAM_LB_N,SRAM_UB_N;
 reg [15:0] mem[0:1048575];reg passed=0;
 cross_p6_sram dut(.*);
 assign SRAM_DQ=(!SRAM_CE_N&&!SRAM_OE_N&&SRAM_WE_N)?mem[SRAM_ADDR]:16'bz;
 // Ideal behavioral SRAM; samples on end of write pulse, not a timing model.
 always @(posedge SRAM_WE_N)if(rst_n&&!SRAM_CE_N)begin
  if(!SRAM_LB_N)mem[SRAM_ADDR][7:0]=SRAM_DQ[7:0];
  if(!SRAM_UB_N)mem[SRAM_ADDR][15:8]=SRAM_DQ[15:8];
 end
 task req(input [18:0] a,input [31:0] d,input [3:0] s);
 begin @(negedge clk);while(!ready)@(negedge clk);addr=a;wdata=d;wstrb=s;valid=1;
  @(negedge clk);valid=0;end endtask
 task wr(input [18:0] a,input [31:0] d,input [3:0] s);
 begin req(a,d,s);while(!ready)@(negedge clk);end endtask
 task rd(input [18:0] a,input [31:0] want);
 begin req(a,0,0);while(!rvalid)@(negedge clk);repeat(3)begin if(!rvalid||rdata!==want)$fatal(1,"SRAM data expected %h got %h",want,rdata);@(negedge clk);end
 rready=1;@(negedge clk);rready=0;end endtask
 initial begin repeat(4)@(negedge clk);rst_n=1;
 wr(0,32'haaaaaaaa,15);wr(1,32'h55555555,15);wr(19'h7ffff,32'h12345678,15);
 rd(0,32'haaaaaaaa);rd(1,32'h55555555);rd(19'h7ffff,32'h12345678);
 wr(0,32'h11223344,5);rd(0,32'haa22aa44);rd(19'h7ffff,32'h12345678);
 passed=1;$display("PASS P6 SRAM adapter ideal-model checks");end
endmodule
