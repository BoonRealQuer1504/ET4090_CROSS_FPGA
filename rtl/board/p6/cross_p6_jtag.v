module cross_p6_jtag(input wire clk,rst_n,output wire cmd_valid,output wire [63:0] cmd,
 input wire rsp_valid,input wire [6:0] rsp_code,input wire [31:0] rsp_data);
 wire tck,tdi,tdo,capture,shift,update;wire [1:0] ir;
 sld_virtual_jtag #(.sld_auto_instance_index("NO"),.sld_instance_index(0),.sld_ir_width(2)) u_vjtag(
 .tck(tck),.tdi(tdi),.tdo(tdo),.ir_in(ir),.ir_out(2'b00),
 .virtual_state_cdr(capture),.virtual_state_sdr(shift),.virtual_state_udr(update));
 cross_p6_mailbox u_mailbox(.clk(clk),.rst_n(rst_n),.tck(tck),.tdi(tdi),.ir(ir),
 .capture(capture),.shift(shift),.update(update),.tdo(tdo),.cmd_valid(cmd_valid),.cmd(cmd),
 .rsp_valid(rsp_valid),.rsp_code(rsp_code),.rsp_data(rsp_data));
endmodule
