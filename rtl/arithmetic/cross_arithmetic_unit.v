module cross_arithmetic_unit (
    input  wire [1:0] field_sel,
    input  wire [1:0] opcode,
    input  wire [8:0] a,
    input  wire [8:0] b,
    output wire [8:0] result,
    output wire       valid
);

    // Supported finite-field moduli
    wire [17:0] modulus;

    assign modulus =
        (field_sel == 2'b00) ? 18'd7   :
        (field_sel == 2'b01) ? 18'd127 :
        (field_sel == 2'b10) ? 18'd509 :
                              18'd0;

    // Check valid field and operands
    assign valid =
        (field_sel != 2'b11) &&
        (opcode != 2'b11) &&
        ({9'b0, a} < modulus) &&
        ({9'b0, b} < modulus);

    // Arithmetic operations
    wire [17:0] add_raw;
    wire [17:0] sub_raw;
    wire [17:0] mul_raw;

    assign add_raw = {9'b0, a} + {9'b0, b};

    assign sub_raw = {9'b0, a}
                   + modulus
                   - {9'b0, b};

    assign mul_raw = a * b;

    reg [17:0] raw;

    always @(*) begin
        case (opcode)
            2'b00: raw = add_raw;
            2'b01: raw = sub_raw;
            2'b10: raw = mul_raw;
            default: raw = 18'd0;
        endcase
    end

    // Existing modular reduction units
    wire [2:0] y7;
    wire [6:0] y127;
    wire [8:0] y509;

    cross_mod7 u_mod7 (
        .x(raw[5:0]),
        .y(y7)
    );

    cross_mod127 u_mod127 (
        .x(raw[13:0]),
        .y(y127)
    );

    cross_mod509 u_mod509 (
        .x(raw),
        .y(y509)
    );

    // Choose field result
    assign result = !valid ? 9'd0 :
                    (field_sel == 2'b00) ? {6'b0, y7} :
                    (field_sel == 2'b01) ? {2'b0, y127} :
                    (field_sel == 2'b10) ? y509 :
                                           9'd0;

endmodule
