`timescale 1ns/1ps

module tb_cross_challenge2_unit;

    localparam CASES   = 44;
    localparam MAX_T   = 832;
    localparam MAX_MSG = 64;

    reg clk = 0;
    always #5 clk = ~clk;

    reg rst_n, start, mode_shake256;

    reg [15:0] msg_len;
    reg [9:0] length_t, weight_w;
    reg [15:0] byte_budget;

    reg [7:0] in_data;
    reg in_valid;
    wire in_ready;

    wire out_bit;
    wire [9:0] out_index;
    wire out_valid;
    reg out_ready;

    wire busy, done, error;

    reg [95:0] cases [0:CASES-1];
    reg [7:0] messages [0:CASES*MAX_MSG-1];
    reg expected [0:CASES*MAX_T-1];

    integer total_bits;
    integer total_bytes;
    integer total_rejects;
    integer total_stalls;
    integer i;

    cross_challenge2_unit dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),

        .mode_shake256(mode_shake256),
        .msg_len(msg_len),
        .length_t(length_t),
        .weight_w(weight_w),
        .byte_budget(byte_budget),

        .in_data(in_data),
        .in_valid(in_valid),
        .in_ready(in_ready),

        .out_bit(out_bit),
        .out_index(out_index),
        .out_valid(out_valid),
        .out_ready(out_ready),

        .busy(busy),
        .done(done),
        .error(error)
    );

    task fail;
        input [8*100-1:0] reason;
        begin
            $display("FAIL: %0s", reason);
            $finish;
        end
    endtask

    task run_case;
        input integer id;

        reg [95:0] cfg;
        reg expected_error;

        integer expected_rejects;
        integer sent, received, ones;
        integer bytes_used, rejects;
        integer cycles;

        reg stalled, held_bit;
        reg [9:0] held_index;

        begin
            cfg = cases[id];

            @(negedge clk);

            mode_shake256 = cfg[80];
            expected_error = cfg[81];

            msg_len     = cfg[79:64];
            length_t    = cfg[57:48];
            weight_w    = cfg[41:32];
            byte_budget = cfg[31:16];

            expected_rejects = cfg[15:0];

            sent = 0;
            received = 0;
            ones = 0;
            bytes_used = 0;
            rejects = 0;
            cycles = 0;
            stalled = 0;

            in_valid = 0;
            out_ready = 0;
            start = 1;

            @(posedge clk);
            #1;

            if (busy !== 1'b1)
                fail("Transaction not started");

            @(negedge clk);
            start = 0;

            while (!done) begin

                // Verify start is ignored while busy.
                start = (id == 0 && cycles == 3);

                in_valid = (sent < msg_len);

                if (in_valid)
                    in_data = messages[id*MAX_MSG + sent];
                else
                    in_data = 0;

                // Intentional backpressure.
                out_ready = (cycles % 5 >= 2);

                @(posedge clk);

                if (in_valid && in_ready)
                    sent = sent + 1;

                // Count every SHAKE byte transferred.
                if (dut.shake_out_valid &&
                    dut.shake_out_ready)
                    bytes_used = bytes_used + 1;

                // Count rejected random indices.
                if (dut.u_sampler.reject_candidate)
                    rejects = rejects + 1;

                // Output must remain stable during stall.
                if (stalled) begin
                    if (out_valid !== 1'b1 ||
                        out_bit !== held_bit ||
                        out_index !== held_index)
                        fail("Output changed during stall");
                end

                stalled = out_valid && !out_ready;

                if (stalled) begin
                    held_bit = out_bit;
                    held_index = out_index;
                    total_stalls = total_stalls + 1;
                end

                if (out_valid && out_ready) begin

                    if (expected_error)
                        fail("Unexpected output on exhaustion");

                    if (received >= length_t)
                        fail("Too many output bits");

                    if (out_index !== received[9:0])
                        fail("Wrong output index");

                    if (out_bit !==
                        expected[id*MAX_T + received]) begin

                        $display(
                            "case=%0d index=%0d got=%0d exp=%0d",
                            id, received, out_bit,
                            expected[id*MAX_T + received]
                        );

                        fail("Challenge 2 bit mismatch");
                    end

                    if (out_bit)
                        ones = ones + 1;

                    received = received + 1;
                end

                cycles = cycles + 1;

                if (cycles > 50000)
                    fail("Transaction timeout");

                #1;

                if (!done)
                    @(negedge clk);
            end

            if (sent != msg_len)
                fail("Wrong input length");

            if (bytes_used != byte_budget)
                fail("Wrong fixed randomness budget");

            if (rejects != expected_rejects)
                fail("Wrong rejection count");

            if (error !== expected_error)
                fail("Wrong error flag");

            if (!expected_error) begin

                if (received != length_t)
                    fail("Wrong Challenge 2 length");

                if (ones != weight_w)
                    fail("Wrong Hamming weight");

            end else if (received != 0) begin
                fail("Unexpected partial challenge");
            end

            if (busy !== 1'b0)
                fail("Busy was not cleared");

            total_bits    = total_bits + received;
            total_bytes   = total_bytes + bytes_used;
            total_rejects = total_rejects + rejects;

            $display(
                "PASS: case=%0d t=%0d w=%0d bits=%0d",
                id, length_t, weight_w, received
            );

            $display(
                "      bytes=%0d rejects=%0d error=%0d cycles=%0d",
                bytes_used, rejects, error, cycles
            );

            @(negedge clk);
            start = 0;
            in_valid = 0;
            out_ready = 0;

            @(posedge clk);
            #1;

            if (done || error || busy)
                fail("Done/error pulse not cleared");
        end
    endtask

    task check_invalid;
        input [9:0] test_t;
        input [9:0] test_w;
        input [15:0] test_len;

        begin
            @(negedge clk);

            length_t = test_t;
            weight_w = test_w;
            msg_len = test_len;
            byte_budget = 32;
            start = 1;

            @(posedge clk);
            #1;

            if (done !== 1'b1 ||
                error !== 1'b1 ||
                busy !== 1'b0)
                fail("Invalid request not rejected");

            @(negedge clk);
            start = 0;

            @(posedge clk);
            #1;

            if (done || error)
                fail("Invalid-request pulse not cleared");

            $display("PASS: invalid configuration");
        end
    endtask

    task check_reset;
        begin
            @(negedge clk);

            mode_shake256 = 0;
            msg_len = 0;
            length_t = 20;
            weight_w = 10;
            byte_budget = 128;

            in_valid = 0;
            out_ready = 0;
            start = 1;

            @(negedge clk);
            start = 0;

            repeat (70) @(negedge clk);

            if (busy !== 1'b1)
                fail("Expected busy before reset");

            rst_n = 0;
            #1;

            if (busy || done || error || out_valid)
                fail("Reset failed");

            repeat (3) @(negedge clk);
            rst_n = 1;

            $display("PASS: reset during transaction");
        end
    endtask

    initial begin
        $readmemh(
            "tb/sampling/vectors/chall2_cases.hex",
            cases
        );

        $readmemh(
            "tb/sampling/vectors/chall2_messages.hex",
            messages
        );

        $readmemh(
            "tb/sampling/vectors/chall2_expected.hex",
            expected
        );

        rst_n = 0;
        start = 0;
        mode_shake256 = 0;

        msg_len = 0;
        length_t = 0;
        weight_w = 0;
        byte_budget = 0;

        in_data = 0;
        in_valid = 0;
        out_ready = 0;

        total_bits = 0;
        total_bytes = 0;
        total_rejects = 0;
        total_stalls = 0;

        repeat (4) @(negedge clk);
        rst_n = 1;

        check_invalid(10'd0,   10'd0, 16'd0);
        check_invalid(10'd8,   10'd9, 16'd0);
        check_invalid(10'd833, 10'd1, 16'd0);
        check_invalid(10'd1,   10'd1, 16'd65534);

        check_reset;

        for (i = 0; i < CASES; i = i + 1)
            run_case(i);

        if (total_stalls == 0)
            fail("Backpressure was not exercised");

        if (total_rejects == 0)
            fail("Rejection was not exercised");

        $display("PASS: 44/44 Challenge 2 cases");

        $display("PASS: %0d bit comparisons",
                 total_bits);

        $display("PASS: %0d exact-budget bytes",
                 total_bytes);

        $display("PASS: %0d rejected candidates",
                 total_rejects);

        $display("PASS: %0d output stall cycles",
                 total_stalls);

        $display("PASS: Hamming weight and bit order");
        $display("PASS: Fisher-Yates regression");

        $finish;
    end

    initial begin
        #50000000;
        fail("Global watchdog timeout");
    end
endmodule
