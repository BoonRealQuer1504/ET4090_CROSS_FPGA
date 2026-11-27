`timescale 1ns/1ps

module tb_cross_sample_unit_v22;

    localparam CASES       = 75;
    localparam MAX_MSG     = 64;
    localparam MAX_SAMPLES = 1024;
    localparam MAX_TAIL    = 16;

    reg clk = 0;
    always #5 clk = ~clk;

    reg rst_n, start, mode_shake256;
    reg [15:0] msg_len, dsc;

    reg [1:0] field0, field1;
    reg nonzero0, nonzero1;

    reg [15:0] count0, count1;
    reg [15:0] budget0, budget1;
    reg [15:0] tail_len;

    reg [7:0] in_data;
    reg in_valid;
    wire in_ready;

    wire [8:0] sample_data;
    wire sample_valid;
    reg sample_ready;
    wire sample_segment;

    wire [7:0] tail_data;
    wire tail_valid;
    reg tail_ready;

    wire busy, done, error;

    reg [191:0] cases [0:CASES-1];

    reg [7:0] messages
        [0:CASES*MAX_MSG-1];

    reg [8:0] expected
        [0:CASES*MAX_SAMPLES-1];

    reg [7:0] expected_tail
        [0:CASES*MAX_TAIL-1];

    integer total_samples;
    integer total_bytes;
    integer total_tail;
    integer total_stalls;
    integer i;

    cross_sample_unit_v22 dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),

        .mode_shake256(mode_shake256),
        .msg_len(msg_len),
        .dsc(dsc),

        .field0(field0),
        .nonzero0(nonzero0),
        .count0(count0),
        .budget0(budget0),

        .field1(field1),
        .nonzero1(nonzero1),
        .count1(count1),
        .budget1(budget1),

        .tail_len(tail_len),

        .in_data(in_data),
        .in_valid(in_valid),
        .in_ready(in_ready),

        .sample_data(sample_data),
        .sample_valid(sample_valid),
        .sample_ready(sample_ready),
        .sample_segment(sample_segment),

        .tail_data(tail_data),
        .tail_valid(tail_valid),
        .tail_ready(tail_ready),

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

        reg [191:0] cfg;
        reg expected_error;

        integer exp0, exp1;
        integer sent, got;
        integer got_tail;
        integer used0, used1;
        integer cycles;

        reg stalled;
        reg [8:0] held_data;
        reg held_segment;

        reg tail_stalled;
        reg [7:0] held_tail;

        begin
            cfg = cases[id];

            @(negedge clk);

            mode_shake256 = cfg[176];
            expected_error = cfg[177];

            dsc      = cfg[175:160];
            msg_len  = cfg[159:144];
            tail_len = cfg[143:128];

            field0   = cfg[113:112];
            nonzero0 = cfg[114];
            count0   = cfg[111:96];
            budget0  = cfg[95:80];

            field1   = cfg[65:64];
            nonzero1 = cfg[66];
            count1   = cfg[63:48];
            budget1  = cfg[47:32];

            exp0 = cfg[31:16];
            exp1 = cfg[15:0];

            sent = 0;
            got = 0;
            got_tail = 0;
            used0 = 0;
            used1 = 0;
            cycles = 0;

            stalled = 0;
            tail_stalled = 0;

            start = 1;
            in_valid = 0;
            sample_ready = 0;
            tail_ready = 0;

            @(posedge clk);
            #1;

            if (busy !== 1'b1)
                fail("Valid request did not start");

            @(negedge clk);
            start = 0;

            while (!done) begin

                // Repeat start once while busy.
                start = (id == 0 && cycles == 3);

                // Keep the input byte until accepted.
                in_valid = (sent < msg_len);

                if (in_valid)
                    in_data =
                        messages[id*MAX_MSG + sent];
                else
                    in_data = 0;

                // Intentional output backpressure.
                sample_ready = (cycles % 5 >= 2);
                tail_ready   = (cycles % 3 != 0);

                @(posedge clk);

                if (in_valid && in_ready)
                    sent = sent + 1;

                // Exact byte budget per object.
                if (dut.sampler_in_valid &&
                    dut.sampler_in_ready) begin

                    if (sample_segment)
                        used1 = used1 + 1;
                    else
                        used0 = used0 + 1;
                end

                // Check stable sample during stall.
                if (stalled) begin
                    if (sample_valid !== 1'b1 ||
                        sample_data !== held_data ||
                        sample_segment !== held_segment)
                        fail("Sample changed during stall");
                end

                stalled =
                    sample_valid && !sample_ready;

                if (stalled) begin
                    held_data = sample_data;
                    held_segment = sample_segment;
                    total_stalls = total_stalls + 1;
                end

                // Compare every accepted sample.
                if (sample_valid && sample_ready) begin

                    if (got >= exp0 + exp1)
                        fail("Unexpected extra sample");

                    if (sample_segment !== (got >= exp0))
                        fail("Wrong sample segment");

                    if (sample_data !==
                        expected[id*MAX_SAMPLES + got]) begin

                        $display(
                            "case=%0d sample=%0d got=%0d exp=%0d",
                            id, got, sample_data,
                            expected[id*MAX_SAMPLES + got]
                        );

                        fail("Sample mismatch");
                    end

                    got = got + 1;
                end

                // Check stable tail during stall.
                if (tail_stalled) begin
                    if (tail_valid !== 1'b1 ||
                        tail_data !== held_tail)
                        fail("Tail changed during stall");
                end

                tail_stalled = tail_valid && !tail_ready;

                if (tail_stalled)
                    held_tail = tail_data;

                if (tail_valid && tail_ready) begin
                    if (got_tail >= tail_len)
                        fail("Unexpected extra tail byte");

                    if (tail_data !==
                        expected_tail[id*MAX_TAIL +
                                      got_tail])
                        fail("Tail mismatch");

                    got_tail = got_tail + 1;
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

            if (got != exp0 + exp1)
                fail("Wrong sample count");

            if (used0 != budget0 || used1 != budget1)
                fail("Wrong randomness budget");

            if (got_tail != tail_len)
                fail("Wrong tail length");

            if (error !== expected_error)
                fail("Wrong error flag");

            if (busy !== 1'b0)
                fail("Busy not cleared");

            total_samples = total_samples + got;
            total_bytes = total_bytes + used0 + used1;
            total_tail = total_tail + got_tail;

            $display(
                "PASS: case=%0d samples=%0d bytes=%0d/%0d",
                id, got, used0, used1
            );

            $display(
                "      tail=%0d error=%0d cycles=%0d",
                got_tail, error, cycles
            );

            @(negedge clk);
            start = 0;
            in_valid = 0;
            sample_ready = 0;
            tail_ready = 0;

            @(posedge clk);
            #1;

            if (done || busy || error)
                fail("Done/error was not a single pulse");
        end
    endtask

    task check_invalid;
        input [1:0] test_field;
        input [15:0] test_budget0;
        input [15:0] test_budget1;

        begin
            @(negedge clk);

            msg_len = 0;
            field0 = test_field;
            field1 = 0;
            budget0 = test_budget0;
            budget1 = test_budget1;
            tail_len = 0;
            count0 = 0;
            count1 = 0;
            start = 1;

            @(posedge clk);
            #1;

            if (done !== 1'b1 ||
                error !== 1'b1 ||
                busy !== 1'b0)
                fail("Invalid configuration not rejected");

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
            dsc = 16'h1234;

            field0 = 0;
            field1 = 0;

            nonzero0 = 0;
            nonzero1 = 0;

            count0 = 20;
            count1 = 0;

            budget0 = 50;
            budget1 = 0;

            tail_len = 0;

            in_valid = 0;
            sample_ready = 0;
            tail_ready = 0;
            start = 1;

            @(negedge clk);
            start = 0;

            repeat (10) @(negedge clk);

            if (busy !== 1'b1)
                fail("Expected busy before reset");

            rst_n = 0;
            #1;

            if (busy || done || error)
                fail("Reset did not clear controller");

            repeat (3) @(negedge clk);
            rst_n = 1;

            $display("PASS: reset during transaction");
        end
    endtask

    initial begin
        $readmemh(
            "tb/sampling/vectors/compat_sample_cases.hex",
            cases
        );

        $readmemh(
            "tb/sampling/vectors/compat_sample_messages.hex",
            messages
        );

        $readmemh(
            "tb/sampling/vectors/compat_sample_expected.hex",
            expected
        );

        $readmemh(
            "tb/sampling/vectors/compat_sample_tail.hex",
            expected_tail
        );

        rst_n = 0;
        start = 0;
        mode_shake256 = 0;

        msg_len = 0;
        dsc = 0;
        field0 = 0;
        field1 = 0;

        nonzero0 = 0;
        nonzero1 = 0;

        count0 = 0;
        count1 = 0;
        budget0 = 0;
        budget1 = 0;
        tail_len = 0;

        in_data = 0;
        in_valid = 0;
        sample_ready = 0;
        tail_ready = 0;

        total_samples = 0;
        total_bytes = 0;
        total_tail = 0;
        total_stalls = 0;

        repeat (4) @(negedge clk);
        rst_n = 1;

        check_invalid(2'b11, 16'd10, 16'd10);

        check_invalid(2'b00, 16'd65535, 16'd1);

        check_reset;

        for (i = 0; i < CASES; i = i + 1)
            run_case(i);

        if (total_stalls == 0)
            fail("Backpressure not exercised");

        $display("PASS: 75/75 transaction cases");

        $display("PASS: %0d sample comparisons",
                 total_samples);

        $display("PASS: %0d exact-budget input bytes",
                 total_bytes);

        $display("PASS: %0d tail byte comparisons",
                 total_tail);

        $display("PASS: %0d sample stall cycles",
                 total_stalls);

        $display("PASS: fixed-budget sampling regression");

        $finish;
    end

    initial begin
        #50000000;
        fail("Global watchdog timeout");
    end
endmodule
