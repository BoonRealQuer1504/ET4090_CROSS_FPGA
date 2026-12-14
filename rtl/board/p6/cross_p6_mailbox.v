// Bundled-data CDC: request/response held stable until toggle acknowledgement.
// One outstanding request, IR1 writes request, IR2 captures response.
module cross_p6_mailbox(input wire clk,rst_n,tck,tdi,
 input wire [1:0] ir,input wire capture,shift,update,output wire tdo,
 output wire cmd_valid,output reg [63:0] cmd,
 input wire rsp_valid,input wire [6:0] rsp_code,input wire [31:0] rsp_data);
 reg [63:0] dr,req_bus; reg req_toggle,ack_sys;
 reg [38:0] rsp_bus;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg req_meta,req_sync,ack_meta,ack_sync;
 reg pending;
 assign tdo=dr[0]; assign cmd_valid=pending;
 always @(posedge tck or negedge rst_n)begin
  if(!rst_n)begin dr<=0;req_bus<=0;req_toggle<=0;ack_meta<=0;ack_sync<=0;end
  else begin
   ack_meta<=ack_sys;ack_sync<=ack_meta;
   if(capture)dr<=ir==2?{ack_sync,24'd0,rsp_bus}:64'd0;
   else if(shift)dr<={tdi,dr[63:1]};
   if(update&&ir==1&&req_toggle==ack_sync)begin req_bus<=dr;req_toggle<=~req_toggle;end
  end
 end
 always @(posedge clk or negedge rst_n)begin
  if(!rst_n)begin req_meta<=0;req_sync<=0;ack_sys<=0;cmd<=0;rsp_bus<=0;pending<=0;end
  else begin
   req_meta<=req_toggle;req_sync<=req_meta;
   if(!pending&&req_sync!=ack_sys)begin cmd<=req_bus;pending<=1;end
   if(pending&&rsp_valid)begin rsp_bus<={rsp_code,rsp_data};ack_sys<=req_sync;pending<=0;end
  end
 end
endmodule
