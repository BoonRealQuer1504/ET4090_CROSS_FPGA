`timescale 1ns/1ps

module tb_cross_mod7;

    reg  [5:0] x;
    wire [2:0] y;

    integer i;
    integer expected;
    integer errors;

    cross_mod7 dut (
        .x(x),
        .y(y)
    );

    initial begin
        errors = 0;
        x = 0;

        for (i = 0; i < 64; i = i + 1) begin
            x = i;
            #1;

            expected = i % 7;

            if (y !== expected[2:0]) begin
                $display("FAIL: x=%0d y=%0d expected=%0d",
                         i, y, expected);
                errors = errors + 1;
            end
        end

        if (errors == 0)
            $display("PASS: all 64 inputs verified.");
        else
            $display("FAIL: %0d mismatches.", errors);

        $finish;
    end

endmodule
