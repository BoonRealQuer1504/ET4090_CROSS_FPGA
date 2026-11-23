`timescale 1ns/1ps

module tb_cross_shake;

    localparam CASE_COUNT = 11;
    localparam MAX_IN = 192;
    localparam MAX_OUT = 200;

    reg clk;
    reg rst_n;
    reg start;
    reg mode_shake256;

    reg [15:0] msg_len;
    reg [15:0] out_len;

    reg [7:0] in_data;
    reg in_valid;
    wire in_ready;

    wire [7:0] out_data;
    wire out_valid;
    reg out_ready;

    wire busy;
    wire done;

    reg [7:0] input_bytes [0:CASE_COUNT*MAX_IN-1];
    reg [7:0] expected_bytes [0:CASE_COUNT*MAX_OUT-1];
    reg [31:0] case_meta [0:CASE_COUNT-1];

    integer errors;
    integer i;

    cross_shake dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .mode_shake256(mode_shake256),
        .msg_len(msg_len),
        .out_len(out_len),
        .in_data(in_data),
        .in_valid(in_valid),
        .in_ready(in_ready),
        .out_data(out_data),
        .out_valid(out_valid),
        .out_ready(out_ready),
        .busy(busy),
        .done(done)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    task automatic run_case;
        input integer id;

        integer k;
        integer errors_before;
        reg [7:0] stalled_byte;

        begin
            errors_before = errors;

            @(negedge clk);
            start = 1'b1;

            mode_shake256 = case_meta[id][31];
            msg_len = {1'b0, case_meta[id][30:16]};
            out_len = case_meta[id][15:0];

            in_valid = 1'b0;
            out_ready = 1'b0;

            // Start the SHAKE request.
            @(negedge clk);
            start = 1'b0;

            if (busy !== 1'b1) begin
                $display("FAIL: busy after start, case=%0d", id);
                errors = errors + 1;
            end

            // Send message bytes using the valid/ready handshake.
            for (k = 0; k < msg_len; k = k + 1) begin
                @(negedge clk);

                in_data = input_bytes[id*MAX_IN+k];
                in_valid = 1'b1;

                while (in_ready !== 1'b1)
                    @(negedge clk);

                @(posedge clk);
                #1;
            end

            @(negedge clk);
            in_valid = 1'b0;

            // Test backpressure in the "abc" SHAKE128 case.
            // The output must remain unchanged while ready=0.
            if (id == 2) begin
                wait (out_valid === 1'b1);
                stalled_byte = out_data;

                repeat (3) begin
                    @(posedge clk);
                    #1;

                    if (out_valid !== 1'b1 ||
                        out_data !== stalled_byte) begin
                        $display("FAIL: output stall, case=2");
                        errors = errors + 1;
                    end
                end
            end

            // Start with ready=0 to avoid skipping a byte.
            // Receive and check output bytes.
            for (k = 0; k < out_len; k = k + 1) begin
                @(negedge clk);

                while (out_valid !== 1'b1)
                    @(negedge clk);

                if (out_data !== expected_bytes[id*MAX_OUT+k]) begin
                    $display(
                        "FAIL: case=%0d byte=%0d got=%02h expected=%02h",
                        id, k, out_data,
                        expected_bytes[id*MAX_OUT+k]
                    );
                    errors = errors + 1;
                end

                // Consume exactly one byte on the next clock.
                out_ready = 1'b1;
                @(posedge clk);
                #1;
                out_ready = 1'b0;
            end

            // Zero-output requests complete without output bytes.
            if (out_len == 0) begin
                wait (done === 1'b1);
                #1;
            end

            if (done !== 1'b1 || busy !== 1'b0) begin
                $display("FAIL: completion, case=%0d", id);
                errors = errors + 1;
            end

            @(posedge clk);
            #1;

            if (done !== 1'b0) begin
                $display("FAIL: done pulse, case=%0d", id);
                errors = errors + 1;
            end

            @(negedge clk);
            out_ready = 1'b0;

            if (errors == errors_before)
                $display(
                    "PASS: SHAKE case %0d, mode=%0d, in=%0d, out=%0d",
                    id, case_meta[id][31],
                    case_meta[id][30:16],
                    case_meta[id][15:0]
                );
        end
    endtask

    initial begin
        rst_n = 1'b0;
        start = 1'b0;
        mode_shake256 = 1'b0;
        msg_len = 0;
        out_len = 0;
        in_data = 0;
        in_valid = 0;
        out_ready = 0;
        errors = 0;

        $readmemh(
            "tb/keccak/vectors/shake_input_bytes.hex",
            input_bytes
        );

        $readmemh(
            "tb/keccak/vectors/shake_expected_bytes.hex",
            expected_bytes
        );

        $readmemh(
            "tb/keccak/vectors/shake_cases.hex",
            case_meta
        );

        #12;
        rst_n = 1'b1;

        for (i = 0; i < CASE_COUNT; i = i + 1)
            run_case(i);

        if (errors == 0)
            $display("PASS: all 11 SHAKE test cases verified.");
        else
            $display("FAIL: %0d SHAKE errors.", errors);

        $finish;
    end

    // Stop simulation if an unexpected deadlock occurs.
    initial begin
        #500000;
        $display("FAIL: SHAKE simulation timeout.");
        $finish;
    end

endmodule
