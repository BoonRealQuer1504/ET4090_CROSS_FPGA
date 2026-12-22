`timescale 1ns/1ps
module tb_cross_p8_hex7seg;
    reg [3:0] digit;
    reg blank, dash;
    wire [6:0] seg_n;
    integer passed = 0;
    integer mode, value;

    cross_p8_hex7seg dut (
        .digit(digit), .blank(blank), .dash(dash), .seg_n(seg_n)
    );

    // Independent active-high reference constructed from segment indices.
    function [6:0] lit_segments;
        input [3:0] d;
        begin
            case (d)
                0: lit_segments = 7'h3f; // a,b,c,d,e,f
                1: lit_segments = 7'h06; // b,c
                2: lit_segments = 7'h5b; // a,b,d,e,g
                3: lit_segments = 7'h4f; // a,b,c,d,g
                4: lit_segments = 7'h66; // b,c,f,g
                5: lit_segments = 7'h6d; // a,c,d,f,g
                6: lit_segments = 7'h7d; // a,c,d,e,f,g
                7: lit_segments = 7'h07; // a,b,c
                8: lit_segments = 7'h7f; // all
                9: lit_segments = 7'h6f; // a,b,c,d,f,g
                default: lit_segments = 7'h40;
            endcase
        end
    endfunction

    task check_output;
        input [6:0] expected;
        begin
            #1;
            if (seg_n !== expected) begin
                $display("FAIL digit=%b blank=%b dash=%b expected=%b actual=%b",
                         digit, blank, dash, expected, seg_n);
                $fatal(1, "HEX decoder mismatch");
            end
            passed = passed + 1;
        end
    endtask

    initial begin
        // All 64 combinations of the six binary inputs.
        for (mode = 0; mode < 4; mode = mode + 1) begin
            blank = mode[1];
            dash = mode[0];
            for (value = 0; value < 16; value = value + 1) begin
                digit = value[3:0];
                if (blank) check_output(7'h7f);
                else if (dash) check_output(7'h3f);
                else check_output(~lit_segments(digit));
            end
            $display("PASS T%0d blank=%b dash=%b 16/16", mode+1, blank, dash);
        end
        // Simulation-only unknown inputs: case default gives a dash.
        blank = 0; dash = 0;
        digit = 4'bxxxx; check_output(7'h3f);
        digit = 4'bzzzz; check_output(7'h3f);
        $display("PASS T5 X/Z digit fallback 2/2");
        $display("PASS P8A032 HEX7SEG %0d/66", passed);
        $finish;
    end
endmodule
