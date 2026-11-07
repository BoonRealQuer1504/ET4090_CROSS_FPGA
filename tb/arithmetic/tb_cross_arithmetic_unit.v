`timescale 1ns/1ps

module tb_cross_arithmetic_unit;

    reg  [1:0] field_sel;
    reg  [1:0] opcode;
    reg  [8:0] a, b;

    wire [8:0] result;
    wire       valid;

    integer i, j, k;
    integer errors;
    integer tests;

    cross_arithmetic_unit dut (
        .field_sel(field_sel),
        .opcode(opcode),
        .a(a),
        .b(b),
        .result(result),
        .valid(valid)
    );

    // One self-checking transaction
    task check_case;
        input [1:0] f;
        input [1:0] op;
        input [8:0] ta;
        input [8:0] tb;

        integer p;
        integer expected;

        begin
            field_sel = f;
            opcode = op;
            a = ta;
            b = tb;

            #1;

            case (f)
                2'b00: p = 7;
                2'b01: p = 127;
                2'b10: p = 509;
                default: p = 1;
            endcase

            case (op)
                2'b00: expected = (ta + tb) % p;
                2'b01: expected = (ta + p - tb) % p;
                2'b10: expected = (ta * tb) % p;
                default: expected = 0;
            endcase

            if (valid !== 1'b1 ||
                result !== expected[8:0]) begin

                $display(
                    "FAIL f=%0d op=%0d a=%0d b=%0d y=%0d expected=%0d",
                    f, op, ta, tb, result, expected
                );

                errors = errors + 1;
            end

            tests = tests + 1;
        end
    endtask

    task check_invalid;
        input [1:0] f;
        input [1:0] op;
        input [8:0] ta;
        input [8:0] tb;


        begin
            field_sel = f;
            opcode = op;
            a = ta;
            b = tb;

            #1;

            if (valid !== 1'b0 || result !== 9'd0) begin
                $display("FAIL: invalid input handling");
                errors = errors + 1;
            end

            tests = tests + 1;
        end
    endtask
    

    initial begin
        errors = 0;
        tests = 0;

        field_sel = 0;
        opcode = 0;
        a = 0;
        b = 0;

        // Exhaustive operand pairs for mod7
        for (i = 0; i < 7; i = i + 1)
            for (j = 0; j < 7; j = j + 1)
                for (k = 0; k < 3; k = k + 1)
                    check_case(2'b00, k, i, j);

        // Exhaustive operand pairs for mod127
        for (i = 0; i < 127; i = i + 1)
            for (j = 0; j < 127; j = j + 1)
                for (k = 0; k < 3; k = k + 1)
                    check_case(2'b01, k, i, j);

        // Deterministic test sample for mod509
        for (i = 0; i < 10000; i = i + 1)
            for (k = 0; k < 3; k = k + 1)
                check_case(
                    2'b10,
                    k,
                    (i * 37 + i / 509) % 509,
                    (i * 101 + i / 17 + 13) % 509
                );

        // Important boundary combinations
        for (k = 0; k < 3; k = k + 1) begin
            check_case(2'b10, k, 0, 0);
            check_case(2'b10, k, 508, 508);
            check_case(2'b10, k, 0, 508);
            check_case(2'b10, k, 508, 0);
            check_case(2'b10, k, 1, 508);
        end


        check_invalid(2'b11, 2'b00, 0, 0);
        check_invalid(2'b00, 2'b11, 1, 1);
        check_invalid(2'b00, 2'b00, 7, 1);
        check_invalid(2'b01, 2'b10, 127, 1);
        check_invalid(2'b10, 2'b01, 509, 1);


        if (errors == 0)
            $display("PASS: %0d ALU tests verified.", tests);
        else
            $display("FAIL: %0d errors in %0d tests.",
                     errors, tests);

        $finish;
    end

endmodule
