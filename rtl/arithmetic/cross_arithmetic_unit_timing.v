module cross_arithmetic_unit_timing (
        input  wire       clk,
        input  wire [1:0] field_sel,
        input  wire [1:0] opcode,
        input  wire [8:0] a,
        input  wire [8:0] b,
        output wire [8:0] result,
        output wire       valid
    );


    reg [1:0] f_reg, op_reg;
    reg [8:0] a_reg, b_reg;

    wire [8:0] result_comb;
    wire valid_comb;

    reg [8:0] result_reg;
    reg valid_reg;

    cross_arithmetic_unit dut (
    .field_sel(f_reg),
    .opcode(op_reg),
    .a(a_reg),
    .b(b_reg),
    .result(result_comb),
    .valid(valid_comb)
    );

    always @(posedge clk) begin
    f_reg <= field_sel;
    op_reg <= opcode;
    a_reg <= a;
    b_reg <= b;

    result_reg <= result_comb;
    valid_reg <= valid_comb;
    end

    assign result = result_reg;
    assign valid = valid_reg;

endmodule