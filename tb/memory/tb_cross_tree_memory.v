`timescale 1ns/1ps

module tb_cross_tree_memory;

    localparam NODES = 1663;

    reg clk = 0;
    always #10 clk = ~clk;

    reg rst_n;

    reg wr_valid;
    wire wr_ready;
    reg wr_bank;
    reg [10:0] wr_node;
    reg [3:0] wr_word;
    reg [31:0] wr_data;
    wire wr_error;

    reg rd_valid;
    wire rd_ready;
    reg rd_bank;
    reg [10:0] rd_node;
    reg [3:0] rd_word;

    wire rsp_valid;
    reg rsp_ready;
    wire [31:0] rsp_data;
    wire rsp_error;

    integer b, n, w;
    integer full_checks;

    cross_tree_memory dut (
        .clk(clk),
        .rst_n(rst_n),

        .wr_valid(wr_valid),
        .wr_ready(wr_ready),
        .wr_bank(wr_bank),
        .wr_node(wr_node),
        .wr_word(wr_word),
        .wr_data(wr_data),
        .wr_error(wr_error),

        .rd_valid(rd_valid),
        .rd_ready(rd_ready),
        .rd_bank(rd_bank),
        .rd_node(rd_node),
        .rd_word(rd_word),

        .rsp_valid(rsp_valid),
        .rsp_ready(rsp_ready),
        .rsp_data(rsp_data),
        .rsp_error(rsp_error)
    );

    function [31:0] pattern;
        input bank;
        input [10:0] node;
        input [3:0] word_idx;
        begin
            pattern = 32'hC2050000 ^
                      {16'd0, bank, node, word_idx};
        end
    endfunction

    task check;
        input condition;
        input [799:0] message;
        begin
            if (condition !== 1'b1) begin
                $display("FAIL: %0s at %0t",
                         message, $time);
                $finish;
            end
        end
    endtask

    task check_response;
        input [31:0] expected;
        input expected_error;
        begin
            check(rsp_valid === 1'b1,
                  "Missing response");
            check(rsp_error === expected_error,
                  "Response error mismatch");
            if (rsp_data !== expected) begin
                $display("FAIL: expected=%h got=%h",
                         expected, rsp_data);
                $finish;
            end
        end
    endtask

    task write_word;
        input bank;
        input [10:0] node;
        input [3:0] word_idx;
        input [31:0] data;
        input expected_error;
        begin
            @(negedge clk);
            wr_valid = 1;
            wr_bank = bank;
            wr_node = node;
            wr_word = word_idx;
            wr_data = data;

            #1;
            check(wr_ready, "Write not ready");

            @(posedge clk);
            #1;
            check(wr_error === expected_error,
                  "Write error mismatch");

            @(negedge clk);
            wr_valid = 0;
        end
    endtask

    task read_word;
        input bank;
        input [10:0] node;
        input [3:0] word_idx;
        input [31:0] expected;
        input expected_error;
        begin
            @(negedge clk);
            rd_valid = 1;
            rd_bank = bank;
            rd_node = node;
            rd_word = word_idx;
            rsp_ready = 1;

            #1;
            check(rd_ready, "Read not ready");

            @(posedge clk);
            #1;
            check_response(expected, expected_error);

            @(negedge clk);
            rd_valid = 0;

            @(posedge clk);
            #1;
            check(!rsp_valid, "Response not consumed");
        end
    endtask

    initial begin
        rst_n = 0;
        wr_valid = 0;
        wr_bank = 0;
        wr_node = 0;
        wr_word = 0;
        wr_data = 0;

        rd_valid = 0;
        rd_bank = 0;
        rd_node = 0;
        rd_word = 0;
        rsp_ready = 1;

        full_checks = 0;

        repeat (3) @(negedge clk);
        rst_n = 1;

        // Test 1: Write every valid location
        for (b = 0; b < 2; b = b + 1)
            for (n = 0; n < NODES; n = n + 1)
                for (w = 0; w < (b ? 16 : 8); w = w + 1)
                    write_word(
                        b[0], n[10:0], w[3:0],
                        pattern(b[0], n[10:0], w[3:0]),
                        1'b0
                    );

        $display("PASS: all memory locations written");

        // Test 2: Read and compare every location
        for (b = 0; b < 2; b = b + 1)
            for (n = 0; n < NODES; n = n + 1)
                for (w = 0; w < (b ? 16 : 8); w = w + 1) begin
                    read_word(
                        b[0], n[10:0], w[3:0],
                        pattern(b[0], n[10:0], w[3:0]),
                        1'b0
                    );
                    full_checks = full_checks + 1;
                end

        check(full_checks == 39912, "Wrong check count");

        $display("PASS: %0d/39912 full memory comparisons",
                 full_checks);

        $display("DIRECTED TESTS START: %0t", $time);

        // Test 3: Invalid node and word indices
        write_word(0, 1663, 0, 32'hFFFFFFFF, 1);
        write_word(1, 2047, 0, 32'hFFFFFFFF, 1);
        write_word(0, 0, 8, 32'hFFFFFFFF, 1);

        read_word(0, 1663, 0, 0, 1);
        read_word(1, 2047, 0, 0, 1);
        read_word(0, 0, 8, 0, 1);

        read_word(0, 0, 0, pattern(0,0,0), 0);
        read_word(1, 1662, 15, pattern(1,1662,15), 0);

        $display("PASS: invalid address protection");

        // Test 4: Same bank, different addresses
        @(negedge clk);
        wr_valid = 1;
        wr_bank = 0;
        wr_node = 0;
        wr_word = 0;
        wr_data = 32'h11223344;

        rd_valid = 1;
        rd_bank = 0;
        rd_node = 0;
        rd_word = 1;

        #1;
        check(wr_ready && rd_ready,
              "Parallel access blocked");

        @(posedge clk);
        #1;
        check_response(pattern(0,0,1), 0);
        check(!wr_error, "Parallel write error");

        @(negedge clk);
        wr_valid = 0;
        rd_valid = 0;

        read_word(0, 0, 0, 32'h11223344, 0);
        $display("PASS: same-bank parallel read/write");

        // Test 5: Different banks, same relative address
        @(negedge clk);
        wr_valid = 1;
        wr_bank = 1;
        wr_node = 0;
        wr_word = 0;
        wr_data = 32'h55667788;

        rd_valid = 1;
        rd_bank = 0;
        rd_node = 0;
        rd_word = 0;

        #1;
        check(wr_ready && rd_ready,
              "Independent bank access blocked");

        @(posedge clk);
        #1;
        check_response(32'h11223344, 0);

        @(negedge clk);
        wr_valid = 0;
        rd_valid = 0;

        read_word(1, 0, 0, 32'h55667788, 0);
        $display("PASS: independent memory banks");

        // Test 6: Same-address collision
        @(negedge clk);
        wr_valid = 1;
        wr_bank = 0;
        wr_node = 0;
        wr_word = 0;
        wr_data = 32'hAABBCCDD;

        rd_valid = 1;
        rd_bank = 0;
        rd_node = 0;
        rd_word = 0;

        #1;
        check(wr_ready && !rd_ready,
              "Write priority failed");

        @(posedge clk);
        #1;
        check(!rsp_valid, "Unexpected collision response");

        @(negedge clk);
        wr_valid = 0;

        #1;
        check(rd_ready, "Read not released");

        @(posedge clk);
        #1;
        check_response(32'hAABBCCDD, 0);

        @(negedge clk);
        rd_valid = 0;

        $display("PASS: collision and write priority");

        // Test 7: Response backpressure
        @(negedge clk);
        rsp_ready = 0;
        rd_valid = 1;
        rd_bank = 0;
        rd_node = 0;
        rd_word = 0;

        @(posedge clk);
        #1;
        check_response(32'hAABBCCDD, 0);

        @(negedge clk);
        rd_word = 1;

        wr_valid = 1;
        wr_bank = 0;
        wr_node = 0;
        wr_word = 2;
        wr_data = 32'hCAFEBABE;

        repeat (4) begin
            @(posedge clk);
            #1;
            check_response(32'hAABBCCDD, 0);
            check(!rd_ready, "Read accepted while stalled");

            @(negedge clk);
            wr_valid = 0;
        end

        rsp_ready = 1;

        #1;
        check(rd_ready, "Backpressure release failed");

        @(posedge clk);
        #1;
        check_response(pattern(0,0,1), 0);

        @(negedge clk);
        rd_valid = 0;

        read_word(0, 0, 2, 32'hCAFEBABE, 0);
        $display("PASS: backpressure and independent write");

        // Test 8: Continuous pipelined reads
        for (w = 0; w < 16; w = w + 1) begin
            @(negedge clk);
            rd_valid = 1;
            rd_bank = 1;
            rd_node = 1;
            rd_word = w[3:0];

            #1;
            check(rd_ready, "Read pipeline stalled");

            @(posedge clk);
            #1;
            check_response(pattern(1,1,w[3:0]), 0);
        end

        @(negedge clk);
        rd_valid = 0;

        @(posedge clk);
        #1;
        check(!rsp_valid, "Pipeline not drained");

        $display("PASS: 16 consecutive read cycles");

        // Test 9: Reset while response is pending
        @(negedge clk);
        rsp_ready = 0;
        rd_valid = 1;
        rd_bank = 0;
        rd_node = 0;
        rd_word = 0;

        @(posedge clk);
        #1;
        check_response(32'hAABBCCDD, 0);

        @(negedge clk);
        rd_valid = 0;
        rst_n = 0;

        #1;
        check(!rsp_valid, "Reset did not clear valid");
        check(!rd_ready && !wr_ready,
              "Interface active during reset");

        @(negedge clk);
        rst_n = 1;
        rsp_ready = 1;

        read_word(0, 0, 0, 32'hAABBCCDD, 0);
        read_word(1, 0, 0, 32'h55667788, 0);

        $display("PASS: reset recovery and RAM retention");
        $display("PASS: Memory Unit regression completed");

        $finish;
    end

    // Watchdog
    initial begin
        #10000000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
