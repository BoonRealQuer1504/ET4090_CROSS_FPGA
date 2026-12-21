`timescale 1ns/1ps
module tb_cross_p8_led_status;
    reg clk = 0;
    always #10 clk = ~clk;
    reg rst_n = 0;
    reg start = 0, active = 0, finished = 0, failed = 0, accepted = 0;
    reg [1:0] opcode = 0;
    wire [8:0] ledg;
    integer passed = 0;

    cross_p8_led_status #(.HEARTBEAT_HALF_CYCLES(4), .OP_HOLD_CYCLES(3)) dut (
        .clk(clk), .rst_n(rst_n), .start(start), .opcode(opcode),
        .active(active), .finished(finished), .failed(failed),
        .accepted(accepted), .ledg(ledg)
    );

    task tick;
        begin @(posedge clk); #1; end
    endtask
    task check;
        input condition;
        input [8*80-1:0] label;
        begin
            if (condition !== 1'b1) begin
                $display("FAIL %0s LEDG=%b", label, ledg);
                $fatal(1, "LED status mismatch");
            end
            passed = passed + 1;
            $display("PASS %0s", label);
        end
    endtask
    task begin_op;
        input [1:0] op;
        begin
            opcode = op; start = 1; active = 1;
            finished = 0; failed = 0; accepted = 0;
            tick;
            start = 0;
        end
    endtask
    task finish_op;
        input err, valid_sig;
        begin
            active = 0; finished = 1; failed = err; accepted = valid_sig;
            tick;
        end
    endtask

    initial begin
        tick;
        check(ledg === 9'b0, "T01 reset");
        rst_n = 1;
        repeat (3) tick;
        check(ledg[0] == 0 && ledg[8] == 1, "T02 ready and heartbeat before toggle");
        tick;
        check(ledg[0] == 1, "T03 heartbeat first toggle");
        repeat (4) tick;
        check(ledg[0] == 0, "T04 heartbeat second toggle");

        begin_op(0);
        check(ledg[3:1] == 3'b001 && ledg[7:4] == 0, "T05 KEYGEN active");
        finish_op(0, 0);
        check(ledg[3:1] == 3'b001 && ledg[7:4] == 4'b0001, "T06 KEYGEN done");
        repeat (2) tick;
        check(ledg[1] == 1, "T07 pulse hold before expiration");
        tick;
        check(ledg[3:1] == 0 && ledg[4], "T08 hold expires result persists");

        begin_op(1);
        check(ledg[3:1] == 3'b010 && ledg[7:4] == 0, "T09 SIGN clears previous result");
        repeat (5) tick;
        check(ledg[2], "T10 SIGN stays visible while active");
        finish_op(0, 1);
        check(ledg[7:4] == 4'b0001, "T11 SIGN cannot assert VALID");
        // Controller configuration clears finished, changes opcode before start.
        finished = 0; opcode = 2; tick;
        check(ledg[3:1] == 3'b010 && ledg[7:4] == 4'b0001, "T12 configuration preserves snapshot");
        begin_op(2);
        check(ledg[3:1] == 3'b100 && ledg[7:4] == 0, "T13 VERIFY active");
        finish_op(0, 1);
        check(ledg[7:4] == 4'b0011, "T14 VERIFY VALID");
        accepted = 0; tick;
        check(ledg[7:4] == 4'b0011, "T15 sticky finished does not recapture");
        begin_op(2); finish_op(0, 0);
        check(ledg[7:4] == 4'b0101, "T16 VERIFY INVALID");
        begin_op(2); finish_op(1, 1);
        check(ledg[7:4] == 4'b1001, "T17 error takes priority");
        begin_op(3); finish_op(0, 0);
        check(ledg[7:4] == 4'b1001 && ledg[3:1] == 0, "T18 unsupported opcode display");
        begin_op(1); rst_n = 0; tick;
        check(ledg === 9'b0, "T19 reset during active");
        start = 0; active = 0; finished = 0; failed = 0; accepted = 0;
        rst_n = 1; tick;
        check(ledg[8] && ledg[7:1] == 0, "T20 no stale result after reset");
        $display("PASS P8A02 LED STATUS %0d/20", passed);
        $finish;
    end
endmodule
