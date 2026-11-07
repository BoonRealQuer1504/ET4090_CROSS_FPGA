module cross_mod127_timing (
    input  wire        clk,
    input  wire [13:0] x,
    output wire [6:0]  y
);

    // Input register
    reg [13:0] x_reg;

    // Combinational output of mod127
    wire [6:0] mod_result;

    // Output register
    reg [6:0] y_reg;

    // Original combinational module
    cross_mod127 u_mod127 (
        .x(x_reg),
        .y(mod_result)
    );

    // Registers updated on the rising clock edge
    always @(posedge clk) begin
        x_reg <= x;
        y_reg <= mod_result;
    end

    assign y = y_reg;

endmodule
