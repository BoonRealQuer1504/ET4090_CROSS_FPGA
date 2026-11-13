`timescale 1ns/1ps
module tb_cross_arithmetic_board_top;
    reg         CLOCK_50;
    reg  [17:0] SW;
    reg  [3:0]  KEY;
    wire [17:0] LEDR;
    wire [8:0]  LEDG;
    wire [6:0]  HEX0, HEX1, HEX2;
    integer errors, tests;

    cross_arithmetic_board_top dut (
        .CLOCK_50(CLOCK_50), .SW(SW), .KEY(KEY),
        .LEDR(LEDR), .LEDG(LEDG),
        .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2)
    );

    // 50 MHz: one clock cycle is 20 ns.
    initial CLOCK_50 = 1'b0;
    always #10 CLOCK_50 = ~CLOCK_50;

    task wait_cycles;
        input integer count;
        integer n;
        begin
            for (n = 0; n < count; n = n + 1)
                @(posedge CLOCK_50);
            #1; // check after nonblocking register updates
        end
    endtask

    task press_a;
        begin
            KEY[0] = 1'b0;
            wait_cycles(5);
            KEY[0] = 1'b1;
            wait_cycles(5);
        end
    endtask

    task press_b;
        begin
            KEY[1] = 1'b0;
            wait_cycles(5);
            KEY[1] = 1'b1;
            wait_cycles(5);
        end
    endtask

    task test_vector;
        input [1:0] f;
        input [1:0] op;
        input [8:0] ta;
        input [8:0] tb;
        input [8:0] expected_result;
        input       expected_valid;
        begin
            SW[10:9] = f;
            SW[12:11] = op;
            SW[8:0] = ta;
            wait_cycles(3);
            press_a;
            SW[8:0] = tb;
            wait_cycles(3);
            press_b;
            wait_cycles(2);
            tests = tests + 1;
            if (LEDR[8:0] !== expected_result ||
                LEDR[9]   !== expected_valid ||
                LEDG[0]  !== expected_valid ||
                LEDG[1]  !== 1'b1 || LEDG[2] !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL f=%0d op=%0d a=%0d b=%0d: got %0d valid=%b, expected %0d valid=%b",
                         f, op, ta, tb, LEDR[8:0], LEDG[0], expected_result, expected_valid);
            end else
                $display("PASS f=%0d op=%0d a=%0d b=%0d: y=%0d valid=%b",
                         f, op, ta, tb, LEDR[8:0], LEDG[0]);
        end
    endtask

    initial begin
        errors = 0;
        tests = 0;
        KEY = 4'b1111;
        SW = 18'd0;
        KEY[3] = 1'b0;  // reset
        wait_cycles(4);
        KEY[3] = 1'b1;  // release reset
        wait_cycles(4);
        if (LEDG[2:0] !== 3'b000 || LEDR[9:0] !== 10'd0) begin
            errors = errors + 1;
            $display("FAIL reset state");
        end
        tests = tests + 1;

        test_vector(2'b00,2'b00,  5,  4,  2,1'b1); // F7: add
        test_vector(2'b00,2'b01,  2,  5,  4,1'b1); // F7: subtract
        test_vector(2'b00,2'b10,  6,  6,  1,1'b1); // F7: multiply
        test_vector(2'b01,2'b10,100,  3, 46,1'b1); // F127: multiply
        test_vector(2'b10,2'b00,508,  2,  1,1'b1); // F509: add
        test_vector(2'b10,2'b01,  4,  8,505,1'b1); // F509: subtract
        test_vector(2'b10,2'b10,508,508,  1,1'b1); // F509: multiply
        test_vector(2'b00,2'b00,  7,  1,  0,1'b0); // invalid a
        test_vector(2'b11,2'b00,  1,  2,  0,1'b0); // invalid field
        test_vector(2'b01,2'b11,  1,  2,  0,1'b0); // invalid operation

        // Check a representative seven-segment pattern for the 1 displayed.
        test_vector(2'b10,2'b10,508,508,  1,1'b1);
        if (HEX0 !== 7'b1111001 || HEX1 !== 7'b1000000 || HEX2 !== 7'b1000000) begin
            errors = errors + 1;
            $display("FAIL hexadecimal 7-segment encoding");
        end
        tests = tests + 1;

        if (errors == 0) $display("PASS: board top, %0d checks, 0 errors.", tests);
        else             $display("FAIL: board top, %0d errors in %0d checks.",errors,tests);
        $finish;
    end
endmodule
