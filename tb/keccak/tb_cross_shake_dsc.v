`timescale 1ns/1ps

module tb_cross_shake_dsc;

    localparam CASES   = 84;
    localparam MAX_MSG = 168;
    localparam MAX_OUT = 180;

    reg clk;
    reg rst_n;
    reg start;

    reg mode_shake256;
    reg [15:0] msg_len;
    reg [15:0] out_len;
    reg [15:0] dsc;

    reg [7:0] in_data;
    reg in_valid;
    wire in_ready;

    wire [7:0] out_data;
    wire out_valid;
    reg out_ready;

    wire busy;
    wire done;
    wire error;

    reg [63:0] cases [0:CASES-1];
    reg [7:0] messages [0:CASES*MAX_MSG-1];
    reg [7:0] expected [0:CASES*MAX_OUT-1];

    integer i;
    integer total_output;
    integer total_absorb;
    integer stall_cycles;

    cross_shake_dsc dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),

        .mode_shake256(mode_shake256),
        .msg_len(msg_len),
        .out_len(out_len),
        .dsc(dsc),

        .in_data(in_data),
        .in_valid(in_valid),
        .in_ready(in_ready),

        .out_data(out_data),
        .out_valid(out_valid),
        .out_ready(out_ready),

        .busy(busy),
        .done(done),
        .error(error)
    );

    always #5 clk = ~clk;

    task fail;
        input [799:0] reason;
        begin
            $display("FAIL: %0s", reason);
            $finish;
        end
    endtask

    task run_case;
        input integer idx;

        integer sent;
        integer received;
        integer absorbed;
        integer cycles;

        reg [15:0] ml;
        reg [15:0] ol;
        reg [15:0] tag;

        reg took_input;
        reg was_stalled;
        reg [7:0] held_data;
        reg [7:0] expected_input;

        begin
            ml  = cases[idx][31:16];
            ol  = cases[idx][15:0];
            tag = cases[idx][47:32];

            sent = 0;
            received = 0;
            absorbed = 0;
            cycles = 0;
            was_stalled = 0;

            @(negedge clk);

            mode_shake256 = cases[idx][48];
            msg_len = ml;
            out_len = ol;
            dsc = tag;

            in_valid = 0;
            out_ready = 0;
            start = 1;

            @(negedge clk);
            start = 0;

            while (done !== 1'b1) begin

                // Source holds its byte while waiting for ready.
                if (sent < ml) begin
                    if (!in_valid && (cycles % 4 != 0)) begin
                        in_valid = 1;
                        in_data = messages[idx*MAX_MSG + sent];
                    end
                end else begin
                    in_valid = 0;
                end

                // Exercise output backpressure.
                out_ready = (cycles % 5 < 3);

                // Change config and request start while busy.
                if (idx == 0 && cycles == 5) begin
                    dsc = ~tag;
                    msg_len = 16'd1;
                    out_len = 16'd1;
                    mode_shake256 = ~cases[idx][48];
                    start = 1;
                end else begin
                    start = 0;
                end

                @(posedge clk);

                if (busy !== 1'b1)
                    fail("Busy deasserted before done");

                if (idx == 0 && cycles == 5)
                    if (dut.shake_start !== 1'b0)
                        fail("Start accepted while busy");

                took_input = in_valid && in_ready;

                if (took_input)
                    sent = sent + 1;

                // Check bytes entering the original SHAKE core.
                if (dut.shake_in_valid &&
                    dut.shake_in_ready) begin

                    if (absorbed < ml)
                        expected_input =
                            messages[idx*MAX_MSG + absorbed];
                    else if (absorbed == ml)
                        expected_input = tag[7:0];
                    else if (absorbed == ml + 1)
                        expected_input = tag[15:8];
                    else
                        fail("Unexpected additional input byte");

                    if (dut.shake_in_data !== expected_input)
                        fail("Message or DSC byte mismatch");

                    absorbed = absorbed + 1;
                end

                // Output must remain stable during a stall.
                if (was_stalled)
                    if (out_valid !== 1'b1 ||
                        out_data !== held_data)
                        fail("Output changed during backpressure");

                was_stalled = out_valid && !out_ready;

                if (was_stalled) begin
                    held_data = out_data;
                    stall_cycles = stall_cycles + 1;
                end

                if (out_valid && out_ready) begin
                    if (received >= ol)
                        fail("Unexpected extra output byte");

                    if (out_data !==
                        expected[idx*MAX_OUT + received]) begin

                        $display(
                            "Case=%0d byte=%0d actual=%02x expected=%02x",
                            idx, received, out_data,
                            expected[idx*MAX_OUT + received]
                        );

                        fail("SHAKE output mismatch");
                    end

                    received = received + 1;
                end

                cycles = cycles + 1;

                if (cycles > 20000)
                    fail("Transaction timeout");

                @(negedge clk);

                if (took_input)
                    in_valid = 0;
            end

            if (sent != ml || absorbed != ml + 2 ||
                received != ol || error !== 1'b0 ||
                busy !== 1'b0)
                fail("Incorrect transaction completion");

            total_output = total_output + received;
            total_absorb = total_absorb + absorbed;

            $display(
                "PASS: case=%0d mode=%0d DSC=%04x in=%0d out=%0d cycles=%0d",
                idx, cases[idx][48], tag, ml, ol, cycles
            );

            start = 0;
            in_valid = 0;
            out_ready = 0;

            @(negedge clk);

            if (done !== 1'b0)
                fail("Done pulse longer than one cycle");
        end
    endtask

    task check_invalid;
        input [15:0] length;
        begin
            @(negedge clk);

            msg_len = length;
            start = 1;

            @(posedge clk);

            if (dut.shake_start !== 1'b0)
                fail("Invalid length started SHAKE");

            @(negedge clk);

            if (done !== 1'b1 || error !== 1'b1 ||
                busy !== 1'b0)
                fail("Invalid length not detected");

            start = 0;

            @(negedge clk);

            if (done !== 1'b0 || error !== 1'b0)
                fail("Error or done pulse not cleared");

            $display("PASS: length overflow %0d", length);
        end
    endtask

    initial begin
        clk = 0;
        rst_n = 0;
        start = 0;

        mode_shake256 = 0;
        msg_len = 0;
        out_len = 0;
        dsc = 0;

        in_data = 0;
        in_valid = 0;
        out_ready = 0;

        total_output = 0;
        total_absorb = 0;
        stall_cycles = 0;

        $readmemh("tb/sampling/vectors/dsc_cases.hex", cases);
        $readmemh("tb/sampling/vectors/dsc_messages.hex", messages);
        $readmemh("tb/sampling/vectors/dsc_expected.hex", expected);

        repeat (3) @(negedge clk);
        rst_n = 1;

        check_invalid(16'hFFFE);
        check_invalid(16'hFFFF);

        // Abort a transaction using reset.
        @(negedge clk);
        msg_len = 16;
        out_len = 32;
        dsc = 16'h1234;
        start = 1;

        @(negedge clk);
        start = 0;
        in_valid = 1;
        in_data = 8'hA5;

        repeat (4) @(negedge clk);

        if (busy !== 1'b1)
            fail("Reset test transaction not active");

        rst_n = 0;
        in_valid = 0;

        repeat (2) @(negedge clk);

        if (busy !== 1'b0 || done !== 1'b0 ||
            error !== 1'b0 || out_valid !== 1'b0)
            fail("Reset did not clear controller");

        rst_n = 1;

        $display("PASS: reset during processing");

        for (i = 0; i < CASES; i = i + 1)
            run_case(i);

        if (total_output != 3422 ||
            total_absorb != 3376 ||
            stall_cycles == 0)
            fail("Regression coverage mismatch");

        $display("PASS: 84/84 DSC test cases");
        $display("PASS: %0d/3422 output byte comparisons",
                 total_output);
        $display("PASS: %0d/3376 absorbed byte comparisons",
                 total_absorb);
        $display("PASS: output stall cycles = %0d", stall_cycles);
        $display("PASS: busy-start ignored, reset recovery, overflow");
        $display("PASS: CROSS domain separation regression");

        $finish;
    end

endmodule
