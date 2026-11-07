module cross_mod509_timing (
    input  wire        clk,
    input  wire [17:0] x,
    output wire [8:0]  y
);


reg  [17:0] x_reg;
wire [8:0]  mod_result;
reg  [8:0]  y_reg;

cross_mod509 dut (
.x(x_reg),
.y(mod_result)
);

always @(posedge clk) begin
x_reg <= x;
y_reg <= mod_result;
end

assign y = y_reg;

endmodule