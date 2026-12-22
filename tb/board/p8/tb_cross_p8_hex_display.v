`timescale 1ns/1ps
module tb_cross_p8_hex_display;
    reg clk = 0;
    always #10 clk = ~clk;
    reg rst_n = 0;
    reg start = 0, finished = 0;
    reg [31:0] cycles = 0;
    wire [55:0] hex_n;
    wire display_valid, display_overflow;
    integer passed = 0;
    localparam [55:0] BLANK = {8{7'h7f}};
    localparam [55:0] DASH  = {8{7'h3f}};
    cross_p8_hex_display dut (.*);

    // Independent segment oracle: active-high mask, then invert.
    function [6:0] seg;
        input integer d;
        begin
            case (d)
                0: seg = ~7'h3f;
                1: seg = ~7'h06;
                2: seg = ~7'h5b;
                3: seg = ~7'h4f;
                4: seg = ~7'h66;
                5: seg = ~7'h6d;
                6: seg = ~7'h7d;
                7: seg = ~7'h07;
                8: seg = ~7'h7f;
                9: seg = ~7'h6f;
                default: seg = 7'h3f;
            endcase
        end
    endfunction
    function [55:0] expected_hex;
        input [31:0] value;
        integer i;
        reg [31:0] v;
        begin
            if (value > 32'd99999999) expected_hex = DASH;
            else begin
                v = value;
                for (i = 0; i < 8; i = i + 1) begin
                    expected_hex[7*i +: 7] = seg(v % 10);
                    v = v / 10;
                end
            end
        end
    endfunction
    task check;
        input condition;
        input [8*80-1:0] label;
        begin
            if (condition !== 1'b1) $fatal(1, "FAIL %0s", label);
            passed = passed + 1;
            $display("PASS T%02d %0s", passed, label);
        end
    endtask
    task tick;
        begin @(posedge clk); #1; end
    endtask
    task begin_op;
        begin
            @(negedge clk); start = 1; finished = 0;
            tick;
            @(negedge clk); start = 0;
        end
    endtask
    task end_op;
        input [31:0] v;
        begin
            @(negedge clk); cycles = v; finished = 1;
            tick;
        end
    endtask
    task settle;
        begin repeat (75) tick; end
    endtask
    task reset;
        begin
            @(negedge clk); rst_n = 0; start = 0; finished = 0;
            tick;
            @(negedge clk); rst_n = 1;
            tick;
        end
    endtask
    task expect_value;
        input [31:0] v;
        input [8*80-1:0] label;
        begin
            check(display_valid &&
                  display_overflow == (v > 32'd99999999) &&
                  hex_n === expected_hex(v), label);
        end
    endtask

    initial begin
        reset;
        check(!display_valid && !display_overflow && hex_n === BLANK,
              "reset blanks all digits");
        end_op(32'd999); settle;
        check(!display_valid && hex_n === BLANK,
              "finished without start ignored");
        begin_op; end_op(32'd5888);
        check(!display_valid && hex_n === BLANK, "first capture stays blank");
        // capture at edge 0, launch at +1, converter done at +33,
        // display register consumes done at +34.
        repeat (33) tick;
        check(!display_valid && hex_n === BLANK, "no early display commit");
        tick;
        expect_value(32'd5888, "KEYGEN display commits at capture+34 clocks");
        @(negedge clk); cycles = 32'd777; settle;
        expect_value(32'd5888, "sticky finished cannot recapture cycles");
        begin_op;
        expect_value(32'd5888, "new operation preserves previous display");
        end_op(32'd1741938); repeat (15) tick;
        expect_value(32'd5888, "conversion preserves previous display");
        settle; expect_value(32'd1741938, "SIGN display and digit order");
        begin_op; end_op(32'd1145396); settle;
        expect_value(32'd1145396, "VERIFY display and digit order");
        begin_op; end_op(32'd99999999); settle;
        expect_value(32'd99999999, "maximum eight digits");
        begin_op; end_op(32'd100000000); settle;
        expect_value(32'd100000000, "first overflow all dashes");
        begin_op; end_op(32'hffffffff); settle;
        expect_value(32'hffffffff, "maximum uint32 overflow");
        begin_op; end_op(32'd0); settle;
        expect_value(32'd0, "zero clears overflow");
        // Complete two more operations while the first is converting.
        begin_op; end_op(32'd11111111);
        begin_op; end_op(32'd22222222);
        begin_op; end_op(32'd33333333);
        check(dut.bcd_busy && dut.queued && dut.queued_cycles == 32'd33333333,
              "latest waiting completion retained");
        settle; expect_value(32'd33333333, "queued latest result displayed");
        // Arrange a completion on the edge that launches an older request.
        begin_op; end_op(32'd44444444);
        begin_op; end_op(32'd55555555);
        begin_op;
        // Now wait for converter completion (busy low, queue still set).
        wait (dut.launch === 1'b1);
        @(negedge clk); cycles = 32'd66666666; finished = 1;
        tick;
        check(dut.queued && dut.queued_cycles == 32'd66666666,
              "simultaneous launch and capture keeps new request");
        repeat (75) tick;
        expect_value(32'd66666666, "simultaneous capture final result");
        begin_op; end_op(32'd12345678); repeat (4) tick;
        reset;
        check(!display_valid && !display_overflow && hex_n === BLANK &&
              !dut.queued && !dut.pending && !dut.bcd_busy,
              "reset aborts in-flight conversion");
        settle;
        check(!display_valid && hex_n === BLANK, "no stale result after reset");
        begin_op; end_op(32'd42); settle;
        expect_value(32'd42, "recovery after reset");
        $display("PASS P8A033 HEX DISPLAY %0d/21", passed);
        $finish;
    end
    initial begin #100000; $fatal(1,"FAIL watchdog"); end
endmodule
