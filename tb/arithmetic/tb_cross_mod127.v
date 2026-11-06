`timescale 1ns/1ps
module tb_cross_mod127;

    reg  [13:0] x;
    wire [6:0]  y;

    integer i;
    integer errors;

    cross_mod127 dut (
        .x(x),
        .y(y)
    );

    initial begin
        x = 0;
        errors = 0;

        for (i = 0; i < 16384; i = i + 1) begin
            x = i;
            #1;

            if (y !== (i % 127)) begin
                $display("FAIL: x=%0d, y=%0d, expected=%0d",
                         i, y, i % 127);
                errors = errors + 1;
            end
        end

        if (errors == 0)
            $display("PASS: all 16384 inputs verified.");
        else
            $display("FAIL: %0d mismatches.", errors);

        $finish;
    end

endmodule
