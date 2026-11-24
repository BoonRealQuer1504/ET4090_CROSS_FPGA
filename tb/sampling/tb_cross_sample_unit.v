`timescale 1ns/1ps

module tb_cross_sample_unit;

    reg clk;
    reg rst_n;
    reg start;

    reg mode_shake256;
    reg [1:0] field_sel;
    reg [15:0] msg_len;
    reg [15:0] byte_budget;
    reg [15:0] num_samples;

    reg [7:0] in_data;
    reg in_valid;
    wire in_ready;

    wire [8:0] sample_data;
    wire sample_valid;
    reg sample_ready;

    wire busy;
    wire done;
    wire error;
    wire [15:0] rejected_count;

    reg [7:0] messages [0:23];
    reg [8:0] expected [0:191];
    reg [15:0] rejects [0:5];

    integer errors;
    integer comparisons;
    integer full_cycles;
    integer shake_stalls;
    integer i;

    reg stalled;
    reg [8:0] held_sample;

    cross_sample_unit dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),

        .mode_shake256(mode_shake256),
        .field_sel(field_sel),
        .msg_len(msg_len),
        .byte_budget(byte_budget),
        .num_samples(num_samples),

        .in_data(in_data),
        .in_valid(in_valid),
        .in_ready(in_ready),

        .sample_data(sample_data),
        .sample_valid(sample_valid),
        .sample_ready(sample_ready),

        .busy(busy),
        .done(done),
        .error(error),
        .rejected_count(rejected_count)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (!rst_n) begin
            stalled = 0;
            held_sample = 0;
        end else begin

            if (dut.fifo_level == 16)
                full_cycles = full_cycles + 1;

            if (dut.shake_out_valid &&
                !dut.shake_out_ready)
                shake_stalls = shake_stalls + 1;

            if (stalled) begin
                if (!sample_valid ||
                    sample_data !== held_sample) begin
                    $display("FAIL: stalled sample changed");
                    errors = errors + 1;
                end
            end

            stalled = sample_valid && !sample_ready;
            held_sample = sample_data;
        end
    end

    task run_case;
        input integer vector_id;
        input integer budget;
        input integer expect_error;

        integer sent;
        integer received;
        integer cycles;
        integer old_errors;

        begin
            old_errors = errors;
            sent = 0;
            received = 0;
            cycles = 0;

            @(negedge clk);

            mode_shake256 = (vector_id >= 3);
            field_sel = vector_id % 3;
            msg_len = 16'd4;
            byte_budget = budget;
            num_samples = 16'd32;

            in_valid = 0;
            sample_ready = 0;
            start = 1;

            @(negedge clk);
            start = 0;

            while (!done && cycles < 10000) begin

                in_valid = (sent < 4);

                if (sent < 4)
                    in_data = messages[vector_id*4+sent];

                // Force a long stall, then periodic stalls.
                sample_ready =
                    (cycles >= 150) &&
                    ((cycles % 4) != 0);

                @(posedge clk);

                if (in_valid && in_ready)
                    sent = sent + 1;

                if (sample_valid && sample_ready) begin
                    if (expect_error == 0) begin

                        if (received >= 32) begin
                            $display("FAIL: extra sample");
                            errors = errors + 1;
                        end else begin
                            comparisons = comparisons + 1;

                            if (sample_data !==
                                expected[vector_id*32+
                                         received]) begin

                                $display(
                                    "FAIL: vector=%0d sample=%0d",
                                    vector_id, received
                                );

                                errors = errors + 1;
                            end
                        end
                    end

                    received = received + 1;
                end

                cycles = cycles + 1;
                @(negedge clk);
            end

            in_valid = 0;
            sample_ready = 0;

            if (!done || busy || sent != 4) begin
                $display("FAIL: transaction completion");
                errors = errors + 1;
            end

            if (error !== (expect_error != 0)) begin
                $display("FAIL: unexpected error status");
                errors = errors + 1;
            end

            if (expect_error == 0) begin
                if (received != 32 ||
                    rejected_count !== rejects[vector_id]) begin

                    $display("FAIL: sample/reject count");
                    errors = errors + 1;
                end
            end else begin
                if (received != 0) begin
                    $display("FAIL: unexpected partial sample");
                    errors = errors + 1;
                end
            end

            if (errors == old_errors)
                $display(
                    "PASS: vector=%0d samples=%0d error=%0d cycles=%0d",
                    vector_id, received, error, cycles
                );

            @(negedge clk);

            if (done) begin
                $display("FAIL: done pulse too long");
                errors = errors + 1;
            end
        end
    endtask

    task immediate_case;
        input [1:0] field;
        input [15:0] samples;
        input [15:0] budget;
        input expected_error;

        begin
            @(negedge clk);

            field_sel = field;
            num_samples = samples;
            byte_budget = budget;
            msg_len = 0;
            start = 1;

            @(negedge clk);
            start = 0;

            if (!done || busy ||
                error !== expected_error) begin

                $display("FAIL: immediate request");
                errors = errors + 1;
            end else begin
                $display(
                    "PASS: immediate request field=%0d samples=%0d budget=%0d",
                    field, samples, budget
                );
            end

            @(negedge clk);

            if (done) begin
                $display("FAIL: immediate done pulse");
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        rst_n = 0;
        start = 0;

        mode_shake256 = 0;
        field_sel = 0;
        msg_len = 0;
        byte_budget = 0;
        num_samples = 0;

        in_data = 0;
        in_valid = 0;
        sample_ready = 0;

        errors = 0;
        comparisons = 0;
        full_cycles = 0;
        shake_stalls = 0;

        $readmemh(
            "tb/sampling/vectors/sample_unit_messages.hex",
            messages
        );

        $readmemh(
            "tb/sampling/vectors/sample_unit_expected.hex",
            expected
        );

        $readmemh(
            "tb/sampling/vectors/sample_unit_rejects.hex",
            rejects
        );

        repeat (3) @(negedge clk);
        rst_n = 1;

        for (i = 0; i < 6; i = i + 1)
            run_case(i, 200, 0);

        // GF(509) needs 9 bits per candidate.
        // One byte cannot produce even one candidate.
        run_case(2, 1, 1);

        immediate_case(2'b00, 0, 200, 0);
        immediate_case(2'b11, 32, 200, 1);
        immediate_case(2'b00, 32, 0, 1);

        // Recovery after failed transactions.
        run_case(0, 200, 0);

        if (comparisons != 224) begin
            $display("FAIL: comparison count=%0d",
                     comparisons);
            errors = errors + 1;
        end

        if (full_cycles == 0 || shake_stalls == 0) begin
            $display("FAIL: FIFO backpressure not exercised");
            errors = errors + 1;
        end

        $display("FIFO full cycles: %0d", full_cycles);
        $display("SHAKE stall cycles: %0d", shake_stalls);

        if (errors == 0) begin
            $display("PASS: 224/224 sample comparisons");
            $display("PASS: FIFO full and SHAKE backpressure");
            $display("PASS: Sample Unit end-to-end regression");
        end else begin
            $display("FAIL: %0d errors", errors);
        end

        $finish;
    end

    initial begin
        #2000000;
        $display("FAIL: global simulation timeout");
        $finish;
    end

endmodule
