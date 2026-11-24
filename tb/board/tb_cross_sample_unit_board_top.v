`timescale 1ns/1ps

module tb_cross_sample_unit_board_top;

    reg CLOCK_50;
    reg [3:0] KEY;

    wire [17:0] LEDR;
    wire [8:0] LEDG;

    integer errors;

    cross_sample_unit_board_top dut (
        .CLOCK_50(CLOCK_50),
        .KEY(KEY),
        .LEDR(LEDR),
        .LEDG(LEDG)
    );

    initial CLOCK_50 = 0;

    // 50 MHz clock.
    always #10 CLOCK_50 = ~CLOCK_50;

    task reset_board;
        begin
            @(negedge CLOCK_50);
            KEY[3] = 0;

            repeat (5) @(negedge CLOCK_50);

            KEY[3] = 1;

            repeat (5) @(negedge CLOCK_50);

            if (LEDG[2:0] !== 3'b000 ||
                LEDR[17:10] !== 8'd0) begin
                $display("FAIL: board reset");
                errors = errors + 1;
            end else begin
                $display("PASS: board reset");
            end
        end
    endtask

    task press_start;
        begin
            @(negedge CLOCK_50);
            KEY[0] = 0;

            repeat (8) @(negedge CLOCK_50);

            KEY[0] = 1;
        end
    endtask

    task check_all_pass;
        begin
            wait (LEDG[0] === 1'b1 ||
                  LEDG[2] === 1'b1);

            #1;

            if (LEDG[2:0] !== 3'b001 ||
                LEDR[17:10] !== 8'hFF) begin
                $display("FAIL: hardware self-test");
                errors = errors + 1;
            end else begin
                $display("PASS: board self-test 8/8");
                $display("PASS: bitmap = %02h",
                         LEDR[17:10]);
            end
        end
    endtask

    initial begin
        KEY = 4'b1111;
        errors = 0;

        reset_board;

        press_start;
        check_all_pass;

        // Start a new transaction and interrupt it.
        press_start;
        wait (LEDG[1] === 1'b1);

        repeat (30) @(negedge CLOCK_50);

        reset_board;

        // Confirm recovery after reset.
        press_start;
        check_all_pass;

        // Fault injection: an impossible GF(7) value.
        // This modifies only the simulation.
        reset_board;

        force dut.expected_sample = 9'd511;

        press_start;
        wait (LEDG[0] === 1'b1 ||
              LEDG[2] === 1'b1);

        #1;

        if (LEDG[2:0] !== 3'b100) begin
            $display("FAIL: error detection");
            errors = errors + 1;
        end else begin
            $display("PASS: injected mismatch detected");
        end

        release dut.expected_sample;

        reset_board;

        if (errors == 0)
            $display("PASS: board self-test regression");
        else
            $display("FAIL: %0d errors", errors);

        $finish;
    end

    initial begin
        #2000000;
        $display("FAIL: board simulation timeout");
        $finish;
    end

endmodule
