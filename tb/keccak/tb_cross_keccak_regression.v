`timescale 1ns/1ps

module tb_cross_keccak_regression;

    reg clk;
    reg rst_n;
    reg start;
    reg [1599:0] state_in;

    wire [1599:0] state_out;
    wire busy;
    wire done;
    wire [4:0] round_idx;

    // Six initial states.
    reg [1599:0] inputs [0:5];

    // Six vectors x 24 rounds = 144 expected states.
    reg [1599:0] expected [0:143];

    integer i;
    integer errors;
    integer comparisons;

    reg [1599:0] saved_output;

    cross_keccak_f1600 dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .state_in(state_in),
        .state_out(state_out),
        .busy(busy),
        .done(done),
        .round_idx(round_idx)
    );

    // 10 ns clock period.
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Run one permutation and check all intermediate states.
    task automatic run_vector;
        input integer vector_id;
        input integer inject_busy_start;

        integer r;
        integer errors_before;

        begin
            errors_before = errors;

            // Apply start before the next rising clock edge.
            @(negedge clk);
            state_in = inputs[vector_id];
            start = 1'b1;

            // The DUT accepts the input state here.
            @(posedge clk);
            #1;

            if (busy !== 1'b1 ||
                done !== 1'b0 ||
                round_idx !== 5'd0) begin
                $display("FAIL: start handshake, vector=%0d",
                         vector_id);
                errors = errors + 1;
            end

            @(negedge clk);
            start = 1'b0;

            // Execute and inspect all 24 rounds.
            for (r = 0; r < 24; r = r + 1) begin

                // Negative test: a new start while busy.
                if (inject_busy_start && r == 6) begin
                    @(negedge clk);
                    start = 1'b1;
                    state_in = {1600{1'b1}};
                end

                @(posedge clk);
                #1;

                comparisons = comparisons + 1;

                if (dut.state_reg !==
                    expected[vector_id*24+r]) begin

                    $display(
                        "FAIL: vector=%0d round=%0d state mismatch",
                        vector_id, r
                    );
                    errors = errors + 1;
                end

                if (r < 23) begin
                    if (busy !== 1'b1 ||
                        done !== 1'b0 ||
                        round_idx !== (r+1)) begin

                        $display(
                            "FAIL: vector=%0d round=%0d control",
                            vector_id, r
                        );
                        errors = errors + 1;
                    end
                end else begin
                    if (busy !== 1'b0 ||
                        done !== 1'b1 ||
                        round_idx !== 5'd0 ||
                        state_out !== expected[vector_id*24+23]) begin

                        $display(
                            "FAIL: vector=%0d final result/control",
                            vector_id
                        );
                        errors = errors + 1;
                    end
                end

                // Deassert the injected start before next clock.
                if (inject_busy_start && r == 6) begin
                    @(negedge clk);
                    start = 1'b0;
                end
            end

            saved_output = state_out;

            // Check done is a one-cycle pulse.
            @(posedge clk);
            #1;

            if (done !== 1'b0 ||
                busy !== 1'b0 ||
                state_out !== saved_output) begin

                $display(
                    "FAIL: done pulse/output stability, vector=%0d",
                    vector_id
                );
                errors = errors + 1;
            end

            if (errors == errors_before)
                $display(
                    "PASS: vector %0d, 24 round states",
                    vector_id
                );
        end
    endtask

    initial begin
        errors = 0;
        comparisons = 0;

        rst_n = 1'b0;
        start = 1'b0;
        state_in = 1600'd0;

        $readmemh(
            "tb/keccak/vectors/round_trace_inputs.hex",
            inputs
        );

        $readmemh(
            "tb/keccak/vectors/round_trace_expected.hex",
            expected
        );

        #12;
        rst_n = 1'b1;

        // Six complete permutations.
        for (i = 0; i < 6; i = i + 1)
            run_vector(i, i == 3);

        // Begin an operation, then reset it mid-run.
        @(negedge clk);
        state_in = inputs[2];
        start = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        start = 1'b0;

        repeat (5) begin
            @(posedge clk);
            #1;
        end

        if (busy !== 1'b1) begin
            $display("FAIL: busy before mid-run reset");
            errors = errors + 1;
        end

        // Asynchronous active-low reset.
        @(negedge clk);
        rst_n = 1'b0;
        #1;

        if (busy !== 1'b0 ||
            done !== 1'b0 ||
            round_idx !== 5'd0 ||
            dut.state_reg !== 1600'd0 ||
            state_out !== 1600'd0) begin

            $display("FAIL: asynchronous reset");
            errors = errors + 1;
        end else begin
            $display("PASS: reset during processing");
        end

        @(negedge clk);
        rst_n = 1'b1;

        // Verify that the core can work again after reset.
        run_vector(0, 0);

        if (errors == 0) begin
            $display(
                "PASS: %0d intermediate state checks",
                comparisons
            );
            $display(
                "PASS: busy-start ignored, reset recovery, done pulse"
            );
            $display("PASS: Keccak regression completed");
        end else begin
            $display(
                "FAIL: Keccak regression, %0d errors",
                errors
            );
        end

        $finish;
    end

endmodule
