// Bring-up controller, independent of JTAG PHY. Buffers: 16 KiB each.
module cross_p8_ctrl(input wire clk,rst_n,input wire cmd_valid,input wire [63:0] cmd,
 output reg rsp_valid,output reg [6:0] rsp_code,output reg [31:0] rsp_data,
 output reg start,output reg [1:0] opcode,output reg [4:0] profile,
 output reg [15:0] pk_len,message_len,output reg [16:0] signature_len,
 output reg [7:0] in_data,output wire in_valid,in_last,input wire in_ready,
 input wire [7:0] out_data,input wire out_valid,output wire out_ready,
 input wire busy,done,error,verified,
 output wire diag_active,output reg diag_valid,output reg [18:0] diag_addr,
 output reg [31:0] diag_wdata,output reg [3:0] diag_wstrb,
 input wire mem_ready,mem_rvalid,input wire [31:0] mem_rdata,output wire diag_rready,
 output reg active,finished,failed,accepted,
 output wire [31:0] telemetry_cycles);
 localparam C_IDLE=0,C_RESP=1,C_READ=2,C_DREQ=3,C_DWAIT=4;
 reg [2:0] cstate; reg [1:0] istate;
 reg [15:0] ni,no,ic,oc; reg [12:0] uploaded;
 reg [31:0] cycles,pack; reg length_fault;
 assign telemetry_cycles=cycles;
 reg [31:0] ibuf[0:4095],obuf[0:4095];
 reg [31:0] iw,ow; reg [11:0] oa;
 wire [7:0] c=cmd[63:56];wire [23:0] a=cmd[55:32];wire [31:0] d=cmd[31:0];
 wire upload=cmd_valid&&cstate==C_IDLE&&!active&&!busy&&c==8'h01&&a<4096&&a==uploaded;
 assign in_valid=active&&istate==2&&ic<ni;
 assign in_last=in_valid&&(ic==ni-1'b1);
 assign out_ready=active;
 assign diag_active=cstate==C_DREQ||cstate==C_DWAIT;
 assign diag_rready=cstate==C_DWAIT;
 function [31:0] byteput; input [31:0] old;input [1:0] lane;input [7:0] b;
 begin byteput=old;case(lane)0:byteput[7:0]=b;1:byteput[15:8]=b;2:byteput[23:16]=b;3:byteput[31:24]=b;endcase end endfunction
 wire [31:0] packed_next=byteput(oc[1:0]==0?32'd0:pack,oc[1:0],out_data);
 always @(posedge clk)begin
  if(upload)ibuf[a[11:0]]<=d;
  iw<=ibuf[ic[13:2]];
  if(active&&out_valid&&oc<no&&oc<16384&&(oc[1:0]==3||oc==no-1'b1))obuf[oc[13:2]]<=packed_next;
  ow<=obuf[oa];
 end
 task reply;input [6:0] code;input [31:0] data;
 begin rsp_code<=code;rsp_data<=data;rsp_valid<=1;cstate<=C_RESP;end endtask
 always @(posedge clk or negedge rst_n)begin
  if(!rst_n)begin
   cstate<=C_IDLE;istate<=0;rsp_valid<=0;rsp_code<=0;rsp_data<=0;
   start<=0;opcode<=0;profile<=0;pk_len<=0;message_len<=0;signature_len<=0;
   ni<=0;no<=0;ic<=0;oc<=0;uploaded<=0;cycles<=0;pack<=0;in_data<=0;oa<=0;
   diag_valid<=0;diag_addr<=0;diag_wdata<=0;diag_wstrb<=0;
   active<=0;finished<=0;failed<=0;accepted<=0;length_fault<=0;
  end else begin
   start<=0;rsp_valid<=0;
   if(active)begin
    cycles<=cycles+1'b1;
    case(istate)
     0:istate<=1;
     1:begin in_data<=iw>>(8*ic[1:0]);istate<=2;end
     2:if(in_valid&&in_ready)begin ic<=ic+1'b1;istate<=0;end
     default:istate<=0;
    endcase
    if(out_valid)begin
     if(oc<no&&oc<16384)begin pack<=packed_next;oc<=oc+1'b1;end
     else length_fault<=1;
    end
    if(done)begin active<=0;finished<=1;accepted<=verified;
     failed<=error||length_fault||(ic+(in_valid&&in_ready))!=ni||(oc+(out_valid&&oc<no&&oc<16384))!=no||(out_valid&&oc>=no);end
   end
   case(cstate)
    C_IDLE:if(cmd_valid)begin
     case(c)
      8'h00:reply(0,32'h43503631); // CP61
      8'h15:reply(0,{28'd0,accepted,failed,finished,active});
      8'h16:reply(0,cycles);
      8'h17:reply(0,{oc,ic});
      default:if(active||busy||!mem_ready)reply(1,0);else case(c)
       8'h01:if(upload)begin uploaded<=uploaded+1'b1;reply(0,0);end else reply(2,0);
       8'h02:if(finished&&a<4096&&(a*4)<oc)begin oa<=a[11:0];cstate<=C_READ;end else reply(2,0);
       8'h10:begin opcode<=d[1:0];profile<=d[6:2];uploaded<=0;finished<=0;failed<=0;accepted<=0;reply(0,0);end
       8'h11:begin pk_len<=d[31:16];message_len<=d[15:0];reply(0,0);end
       8'h12:begin signature_len<=d[16:0];reply(0,0);end
       8'h13:begin ni<=d[15:0];no<=d[31:16];reply(0,0);end
       8'h14:if(ni>16384||no>16384||uploaded!=(({1'b0,ni}+17'd3)>>2))reply(2,0);
        else begin ic<=0;oc<=0;cycles<=0;pack<=0;istate<=0;length_fault<=0;
         active<=1;finished<=0;failed<=0;accepted<=0;start<=1;reply(0,0);end
       8'h20,8'h21:if(c==8'h20&&a[22:19]==0)reply(2,0);
        else begin diag_addr<=a[18:0];diag_wdata<=d;diag_wstrb <= (c == 8'h20) ? a[22:19] : 4'd0;
         diag_valid<=1;cstate<=C_DREQ;end
       default:reply(3,0);
      endcase
     endcase
    end
    C_READ:begin cstate<=3'd5;end // synchronous RAM read latency
    3'd5:reply(0,ow);
    C_DREQ:if(mem_ready)begin diag_valid<=0;cstate<=C_DWAIT;end
    C_DWAIT:if(diag_wstrb!=0)begin if(mem_ready)reply(0,0);end else if(mem_rvalid)reply(0,mem_rdata);
    C_RESP:if(!cmd_valid)cstate<=C_IDLE;
    default:cstate<=C_IDLE;
   endcase
  end
 end
endmodule
