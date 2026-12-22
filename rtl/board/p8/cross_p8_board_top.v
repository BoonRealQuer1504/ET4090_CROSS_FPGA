module cross_p8_board_top(input wire CLOCK_50,input wire [0:0] KEY,
 output wire [3:0] LEDR,
 output wire [8:0] LEDG,
 output wire [6:0] HEX0,HEX1,HEX2,HEX3,HEX4,HEX5,HEX6,HEX7,
 output wire [7:0] LCD_DATA,
 output wire LCD_RS,LCD_EN,LCD_RW,LCD_ON,
 output wire [19:0] SRAM_ADDR,inout wire [15:0] SRAM_DQ,
 output wire SRAM_CE_N,SRAM_OE_N,SRAM_WE_N,SRAM_LB_N,SRAM_UB_N);
 wire clk=CLOCK_50;
 reg [1:0] reset_pipe=0;
 always @(posedge clk or negedge KEY[0])if(!KEY[0])reset_pipe<=0;else reset_pipe<={reset_pipe[0],1'b1};
 wire rst_n=reset_pipe[1];
 wire cmd_valid,rsp_valid;wire [63:0] cmd;wire [6:0] rsp_code;wire [31:0] rsp_data;
 wire start,in_valid,in_last,in_ready,out_valid,out_ready,busy,done,error,verified;
 wire [1:0] opcode;wire [4:0] profile;wire [15:0] pk_len,message_len;wire [16:0] signature_len;
 wire [7:0] in_data,out_data;
 wire mem_valid,mem_rready,mem_ready,mem_rvalid;wire [18:0] mem_addr;wire [31:0] mem_wdata,mem_rdata;wire [3:0] mem_wstrb;
 wire diag_active,diag_valid,diag_rready;wire [18:0] diag_addr;wire [31:0] diag_wdata;wire [3:0] diag_wstrb;
 wire active,finished,failed,accepted;
 wire [31:0] telemetry_cycles;
 assign LEDR={failed,accepted,finished,active};
 cross_p6_jtag jtag(.clk(clk),.rst_n(rst_n),.cmd_valid(cmd_valid),.cmd(cmd),.rsp_valid(rsp_valid),.rsp_code(rsp_code),.rsp_data(rsp_data));
 cross_p8_ctrl ctrl(.clk(clk),.rst_n(rst_n),.cmd_valid(cmd_valid),.cmd(cmd),.rsp_valid(rsp_valid),.rsp_code(rsp_code),.rsp_data(rsp_data),
 .start(start),.opcode(opcode),.profile(profile),.pk_len(pk_len),.message_len(message_len),.signature_len(signature_len),
 .in_data(in_data),.in_valid(in_valid),.in_last(in_last),.in_ready(in_ready),.out_data(out_data),.out_valid(out_valid),.out_ready(out_ready),
 .busy(busy),.done(done),.error(error),.verified(verified),.diag_active(diag_active),.diag_valid(diag_valid),.diag_addr(diag_addr),.diag_wdata(diag_wdata),.diag_wstrb(diag_wstrb),.diag_rready(diag_rready),
 .mem_ready(mem_ready),.mem_rvalid(mem_rvalid),.mem_rdata(mem_rdata),.active(active),.finished(finished),.failed(failed),.accepted(accepted),.telemetry_cycles(telemetry_cycles));
 cross_pqc_system core(.clk(clk),.rst_n(rst_n),.start(start),.opcode(opcode),.profile(profile),.pk_len(pk_len),.message_len(message_len),.signature_len(signature_len),
 .in_data(in_data),.in_valid(in_valid),.in_last(in_last),.in_ready(in_ready),.out_data(out_data),.out_valid(out_valid),.out_ready(out_ready),.out_kind(),.out_index(),
 .busy(busy),.done(done),.error(error),.verified(verified),.mem_valid(mem_valid),.mem_ready(mem_ready&&!diag_active),.mem_addr(mem_addr),.mem_wdata(mem_wdata),.mem_wstrb(mem_wstrb),
 .mem_rvalid(mem_rvalid&&!diag_active),.mem_rready(mem_rready),.mem_rdata(mem_rdata));
 cross_p6_sram sram(.clk(clk),.rst_n(rst_n),.valid(diag_active?diag_valid:mem_valid),.ready(mem_ready),
 .addr(diag_active?diag_addr:mem_addr),.wdata(diag_active?diag_wdata:mem_wdata),.wstrb(diag_active?diag_wstrb:mem_wstrb),
 .rvalid(mem_rvalid),.rready(diag_active?diag_rready:mem_rready),.rdata(mem_rdata),
 .SRAM_ADDR(SRAM_ADDR),.SRAM_DQ(SRAM_DQ),.SRAM_CE_N(SRAM_CE_N),.SRAM_OE_N(SRAM_OE_N),.SRAM_WE_N(SRAM_WE_N),.SRAM_LB_N(SRAM_LB_N),.SRAM_UB_N(SRAM_UB_N));
 // Read-only dashboard; no feedback to the core, JTAG or SRAM.
 cross_p8_dashboard dashboard (
  .clk(clk),.rst_n(rst_n),.start(start),.opcode(opcode),.profile(profile),
  .active(active),.finished(finished),.failed(failed),.accepted(accepted),
  .cycles(telemetry_cycles),.ledg(LEDG),
  .hex_n({HEX7,HEX6,HEX5,HEX4,HEX3,HEX2,HEX1,HEX0}),
  .lcd_data(LCD_DATA),.lcd_rs(LCD_RS),.lcd_en(LCD_EN),
  .lcd_rw(LCD_RW),.lcd_on(LCD_ON));
endmodule
