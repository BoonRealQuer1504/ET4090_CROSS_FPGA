`timescale 1ns/1ps
module tb_cross_p8_bin2bcd;
    reg clk = 0;
    always #10 clk = ~clk;
    reg rst_n = 0;
    reg start = 0;
    reg [31:0] binary = 0;
    wire busy, done, overflow;
    wire [39:0] bcd;
    integer passed = 0;
    integer i;
    reg [31:0] prng = 32'hC0123456;

    cross_p8_bin2bcd dut (
        .clk(clk), .rst_n(rst_n), .start(start), .binary(binary),
        .busy(busy), .done(done), .bcd(bcd), .overflow(overflow)
    );

    // Independent reference, division only in the testbench.
    function [39:0] ref_bcd(input [31:0] value);
        reg [31:0] n;
        integer j;
        begin
            n = value;
            for (j = 0; j < 10; j = j + 1) begin
                ref_bcd[4*j +: 4] = n % 32'd10;
                n = n / 32'd10;
            end
        end
    endfunction

    task check(input condition, input string label_text);
        begin
            if (condition !== 1'b1)
                $fatal(1, "FAIL %s time=%0t", label_text, $time);
        end
    endtask

    task run_case(input [31:0] value, input inject_start);
        reg [39:0] old_bcd;
        reg old_overflow;
        integer k;
        begin
            @(negedge clk);
            check(!busy && !done, "idle before start");
            old_bcd = bcd;
            old_overflow = overflow;
            binary = value;
            start = 1;
            @(posedge clk); #1;
            check(busy && !done && bcd == old_bcd, "start accepted");
            for (k = 1; k <= 32; k = k + 1) begin
                @(negedge clk);
                // Inject even on the last busy clock; never queue a request.
                start = inject_start && (k == 5 || k == 32);
                binary = ~value; // change input after acceptance
                @(posedge clk); #1;
                if (k < 32) begin
                    check(busy && !done, "busy before clock 32");
                    check(bcd == old_bcd && overflow == old_overflow,
                          "stable previous result while busy");
                end else begin
                    check(!busy && done, "done at clock 32");
                    check(bcd == ref_bcd(value), "decimal result");
                    check(overflow == (value > 32'd99999999), "overflow");
                end
            end
            @(negedge clk); start = 0;
            @(posedge clk); #1;
            check(!busy && !done && bcd == ref_bcd(value),
                  "one-cycle done, no queued request, stable result");
        end
    endtask

    task directed(input [31:0] value, input string name);
        begin
            run_case(value, 0);
            passed = passed + 1;
            $display("PASS T%02d %s value=%0d bcd=%010h overflow=%b",
                     passed, name, value, bcd, overflow);
        end
    endtask

    initial begin
        // Force a reset edge then release away from the sampling edge.
        #1 rst_n = 1;
        #1 rst_n = 0;
        #1 check(!busy && !done && bcd == 0 && !overflow, "reset");
        @(negedge clk); rst_n = 1;
        directed(32'd0, "zero");
        directed(32'd1, "one");
        directed(32'd9, "digit boundary 9");
        directed(32'd10, "digit boundary 10");
        directed(32'd99, "digit boundary 99");
        directed(32'd100, "digit boundary 100");
        directed(32'd5888, "HW04 KEYGEN cycles");
        directed(32'd1741938, "HW10 SIGN cycles example");
        directed(32'd1145396, "HW09 VERIFY cycles");
        directed(32'd99999999, "maximum eight digits");
        directed(32'd100000000, "first display overflow");
        directed(32'd999999999, "nine digits");
        directed(32'd1000000000, "ten digits");
        directed(32'hFFFFFFFF, "maximum uint32");

        run_case(32'd12345678, 1);
        passed = passed + 1;
        $display("PASS T15 ignores start while busy");

        @(negedge clk); binary = 32'd98765432; start = 1;
        @(posedge clk); #1; check(busy, "start before reset");
        @(negedge clk); start = 0;
        repeat (5) @(posedge clk);
        @(negedge clk); rst_n = 0;
        #1 check(!busy && !done && bcd == 0 && !overflow, "abort reset");
        @(negedge clk); rst_n = 1;
        repeat (35) begin
            @(posedge clk); #1;
            check(!busy && !done && bcd == 0, "no stale completion");
        end
        passed = passed + 1;
        $display("PASS T16 reset aborts conversion");
        directed(32'd42, "conversion after reset");

        for (i = 0; i < 256; i = i + 1) begin
            prng = prng * 32'd1664525 + 32'd1013904223;
            run_case(prng, 0);
        end
        passed = passed + 1;
        $display("PASS T18 deterministic random vectors 256/256");
        $display("PASS P8A031 BIN2BCD %0d/18", passed);
        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "FAIL timeout");
    end
endmodule
