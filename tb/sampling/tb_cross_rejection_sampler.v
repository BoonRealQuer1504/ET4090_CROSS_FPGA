`timescale 1ns/1ps

module tb_cross_rejection_sampler;

    localparam CASES = 6;
    localparam BYTES_PER_CASE = 128;
    localparam SAMPLES_PER_CASE = 12;

    reg clk;
    reg rst_n;
    reg start;
    reg [1:0] field_sel;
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

    reg [7:0] input_mem [0:CASES*BYTES_PER_CASE-1];
    reg [8:0] expected_mem [0:CASES*SAMPLES_PER_CASE-1];
    reg [15:0] reject_mem [0:CASES-1];

    integer i;
    integer errors;
    integer total_samples;
    integer total_stalls;

    cross_rejection_sampler dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .field_sel(field_sel),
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

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task automatic run_case;
        input integer id;

        integer cycle;
        integer sent;
        integer received;
        integer errors_before;
        integer finished;

        reg input_fire;
        reg output_fire;
        reg was_stalled;
        reg [8:0] stalled_data;

        begin
            errors_before = errors;
            sent = 0;
            received = 0;
            finished = 0;
            was_stalled = 0;

            @(negedge clk);
            field_sel = id % 3;
            num_samples = SAMPLES_PER_CASE;
            start = 1'b1;
            in_valid = 1'b0;
            sample_ready = 1'b0;

            @(posedge clk);
            #1;

            if (busy !== 1'b1 || error !== 1'b0) begin
                $display("FAIL: start, case %0d", id);
                errors = errors + 1;
            end

            @(negedge clk);
            start = 1'b0;

            // Drive and monitor both sides on every cycle.
            for (cycle = 0;
                 cycle < 2000 && finished == 0;
                 cycle = cycle + 1) begin

                @(negedge clk);

                if (sent < BYTES_PER_CASE) begin
                    in_data = input_mem[id*BYTES_PER_CASE+sent];
                    in_valid = 1'b1;
                end else begin
                    in_data = 8'd0;
                    in_valid = 1'b0;
                end

                // Intentionally create downstream stalls.
                sample_ready = (cycle % 4 != 1);

                input_fire = in_valid && in_ready;
                output_fire = sample_valid && sample_ready;

                // Output must be stable under backpressure.
                if (was_stalled) begin
                    if (sample_valid !== 1'b1 ||
                        sample_data !== stalled_data) begin
                        $display(
                            "FAIL: output changed during stall, case %0d",
                            id
                        );
                        errors = errors + 1;
                    end
                end

                if (sample_valid && !sample_ready) begin
                    was_stalled = 1'b1;
                    stalled_data = sample_data;
                    total_stalls = total_stalls + 1;
                end

                if (output_fire) begin
                    if (received >= SAMPLES_PER_CASE) begin
                        $display("FAIL: extra sample, case %0d", id);
                        errors = errors + 1;
                    end else if (
                        sample_data !==
                        expected_mem[id*SAMPLES_PER_CASE+received]
                    ) begin
                        $display(
                            "FAIL: case=%0d sample=%0d got=%0d expected=%0d",
                            id, received, sample_data,
                            expected_mem[id*SAMPLES_PER_CASE+received]
                        );
                        errors = errors + 1;
                    end

                    received = received + 1;
                    total_samples = total_samples + 1;
                    was_stalled = 1'b0;
                end

                @(posedge clk);
                #1;

                if (input_fire)
                    sent = sent + 1;

                if (done === 1'b1)
                    finished = 1;
            end

            if (finished == 0 ||
                received != SAMPLES_PER_CASE ||
                rejected_count !== reject_mem[id] ||
                error !== 1'b0 ||
                busy !== 1'b0) begin
                $display(
                    "FAIL: case=%0d received=%0d rejected=%0d",
                    id, received, rejected_count
                );
                errors = errors + 1;
            end

            // Completion must only last one clock.
            @(posedge clk);
            #1;
            if (done !== 1'b0) begin
                $display("FAIL: done pulse, case %0d", id);
                errors = errors + 1;
            end

            @(negedge clk);
            in_valid = 1'b0;
            sample_ready = 1'b0;

            if (errors == errors_before)
                $display(
                    "PASS: case %0d, 12 samples, %0d rejects",
                    id, rejected_count
                );
        end
    endtask

    initial begin
        rst_n = 0;
        start = 0;
        field_sel = 0;
        num_samples = 0;
        in_data = 0;
        in_valid = 0;
        sample_ready = 0;

        errors = 0;
        total_samples = 0;
        total_stalls = 0;

        $readmemh(
            "tb/sampling/vectors/sampling_input.hex",
            input_mem
        );
        $readmemh(
            "tb/sampling/vectors/sampling_expected.hex",
            expected_mem
        );
        $readmemh(
            "tb/sampling/vectors/sampling_rejected.hex",
            reject_mem
        );

        #12;
        rst_n = 1'b1;

        for (i = 0; i < CASES; i = i + 1)
            run_case(i);

        // Zero-sample request.
        @(negedge clk);
        field_sel = 2'b00;
        num_samples = 16'd0;
        start = 1'b1;

        @(posedge clk);
        #1;
        if (done !== 1'b1 ||
            busy !== 1'b0 ||
            error !== 1'b0) begin
            $display("FAIL: zero-sample request");
            errors = errors + 1;
        end else begin
            $display("PASS: zero-sample request");
        end

        @(negedge clk);
        start = 1'b0;

        @(posedge clk);
        #1;

        // Invalid field selector.
        @(negedge clk);
        field_sel = 2'b11;
        num_samples = 16'd12;
        start = 1'b1;

        @(posedge clk);
        #1;
        if (done !== 1'b1 ||
            busy !== 1'b0 ||
            error !== 1'b1) begin
            $display("FAIL: invalid field");
            errors = errors + 1;
        end else begin
            $display("PASS: invalid field");
        end

        @(negedge clk);
        start = 1'b0;

        // Reset must clear sampler state and flags.
        @(negedge clk);
        rst_n = 1'b0;
        #1;

        if (busy !== 1'b0 ||
            done !== 1'b0 ||
            error !== 1'b0 ||
            sample_valid !== 1'b0 ||
            rejected_count !== 16'd0) begin
            $display("FAIL: sampler reset");
            errors = errors + 1;
        end else begin
            $display("PASS: sampler reset");
        end

        if (total_stalls == 0) begin
            $display("FAIL: no output stall was exercised");
            errors = errors + 1;
        end

        if (errors == 0 && total_samples == 72) begin
            $display("PASS: 72/72 sampling comparisons");
            $display("PASS: output backpressure exercised");
            $display("PASS: rejection sampler regression");
        end else begin
            $display("FAIL: regression errors=%0d", errors);
        end

        $finish;
    end

    initial begin
        #200000;
        $display("FAIL: global simulation timeout");
        $finish;
    end

endmodule
