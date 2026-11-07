`timescale 1ns/1ps

module tb_cross_mod509;

    reg  [17:0] x;
    wire [8:0]  y;

    integer i;
    integer expected;
    integer errors;

    cross_mod509 dut (
        .x(x),
        .y(y)
    );

    initial begin
        x = 0;
        errors = 0;

        for (i = 0; i < 262144; i = i + 1) begin
            x = i;
            #1;

            expected = i % 509;

            if (y !== expected[8:0]) begin
                $display(
                    "FAIL: x=%0d y=%0d expected=%0d",
                    i, y, expected
                );
                errors = errors + 1;
            end
        end

        if (errors == 0)
            $display("PASS: all 262144 inputs verified.");
        else
            $display("FAIL: %0d mismatches.", errors);

        $finish;
    end

endmodule
