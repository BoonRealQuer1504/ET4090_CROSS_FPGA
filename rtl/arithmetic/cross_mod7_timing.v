module cross_mod7_timing (
    input  wire       clk,
    input  wire [5:0] x,
    output wire [2:0] y
);

    reg  [5:0] x_reg;
    wire [2:0] mod_result;
    reg  [2:0] y_reg;

    cross_mod7 dut (
        .x(x_reg),
        .y(mod_result)
    );

    always @(posedge clk) begin
        x_reg <= x;
        y_reg <= mod_result;
    end

    assign y = y_reg;

endmodule
