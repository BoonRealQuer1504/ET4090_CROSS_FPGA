// P6 async SRAM adapter: one 32-bit word maps to two 16-bit halfwords.
// Conservative multicycle accesses; board timing still requires review.
module cross_p6_sram(input wire clk,rst_n,
 input wire valid, output wire ready, input wire [18:0] addr,
 input wire [31:0] wdata,input wire [3:0] wstrb,
 output reg rvalid,input wire rready,output reg [31:0] rdata,
 output wire [19:0] SRAM_ADDR,inout wire [15:0] SRAM_DQ,
 output wire SRAM_CE_N,SRAM_OE_N,SRAM_WE_N,SRAM_LB_N,SRAM_UB_N);
 localparam IDLE=0,SETUP=1,ACCESS=2,HOLD=3,TURN=4,RESP=5;
 reg [2:0] state; reg [1:0] count; reg half;
 reg [18:0] a; reg [31:0] d; reg [3:0] mask;
 wire wr=|mask;
 wire [1:0] lanes=wr?(half?mask[3:2]:mask[1:0]):2'b11;
 wire selected=rst_n&&(state==SETUP||state==ACCESS||state==HOLD)&&(|lanes);
 assign ready=rst_n&&state==IDLE;
 assign SRAM_ADDR={a,half};
 assign SRAM_CE_N=!selected;
 assign SRAM_OE_N=!(selected&&!wr&&state==ACCESS);
 assign SRAM_WE_N=!(selected&&wr&&state==ACCESS);
 assign SRAM_LB_N=!(selected&&lanes[0]);
 assign SRAM_UB_N=!(selected&&lanes[1]);
 assign SRAM_DQ=selected&&wr?(half?d[31:16]:d[15:0]):16'bz;
 always @(posedge clk or negedge rst_n) begin
  if(!rst_n)begin state<=IDLE;count<=0;half<=0;a<=0;d<=0;mask<=0;rvalid<=0;rdata<=0;end
  else case(state)
   IDLE: if(valid)begin a<=addr;d<=wdata;mask<=wstrb;half<=0;state<=SETUP;end
   SETUP: begin count<=0;state<=ACCESS;end
   ACCESS: if(count==2)begin
    if(!wr)begin if(half)rdata[31:16]<=SRAM_DQ;else rdata[15:0]<=SRAM_DQ;end
    state<=HOLD;
   end else count<=count+1'b1;
   HOLD:state<=TURN;
   TURN:if(!half)begin half<=1;state<=SETUP;end
        else if(wr)state<=IDLE;else begin rvalid<=1;state<=RESP;end
   RESP:if(rready)begin rvalid<=0;state<=IDLE;end
   default:state<=IDLE;
  endcase
 end
endmodule
