`timescale 1ns/1ps
module tb_cross_p8_lcd_status;
    reg clk=0;
    always #10 clk=~clk;
    reg rst_n=0, start=0, finished=0, failed=0, accepted=0;
    reg [1:0] opcode=0;
    reg [4:0] profile=0;
    reg frame_ready=0;
    wire frame_valid;
    wire [127:0] line1,line2;
    cross_p8_lcd_status dut (.*);
    integer passed=0, transfers=0;
    reg stalled=0;
    reg [255:0] previous;

    task check;
        input condition;
        input [799:0] label;
        begin
            if (condition !== 1'b1) begin
                $display("FAIL %0s at %0t line1='%0s' line2='%0s' valid=%b ready=%b",
                         label,$time,line1,line2,frame_valid,frame_ready);
                $fatal(1);
            end
        end
    endtask
    task tick;
        begin @(posedge clk); #2; end
    endtask
    task pass_case;
        input [799:0] label;
        begin passed=passed+1; $display("PASS T%02d %0s",passed,label); end
    endtask
    // Check at the sampling edge, before sequential updates.
    always @(posedge clk) begin
        if (!rst_n) begin stalled=0; transfers=0; end
        else begin
            if (stalled) check(frame_valid && {line1,line2}===previous,
                               "valid and payload stable under backpressure");
            stalled=frame_valid && !frame_ready;
            previous={line1,line2};
            if (frame_valid && frame_ready) transfers=transfers+1;
        end
    end
    task expect_frame;
        input [127:0] a,b;
        begin
            check(frame_valid && line1===a && line2===b,"expected queued frame");
        end
    endtask
    task take_frame;
        input [127:0] a,b;
        begin
            expect_frame(a,b);
            @(negedge clk); frame_ready=1;
            tick;
            @(negedge clk); frame_ready=0;
        end
    endtask
    task begin_op;
        input [1:0] op;
        input [4:0] pr;
        begin
            @(negedge clk); opcode=op; profile=pr; start=1;
            finished=0; failed=0; accepted=0;
            tick;
            @(negedge clk); start=0;
            tick; // publish the new status frame
        end
    endtask
    task finish_op;
        input err, ok;
        begin
            @(negedge clk); finished=1; failed=err; accepted=ok;
            tick;
            tick;
        end
    endtask
    localparam [127:0] R1="CROSS R02 READY ", R2="Waiting for Host";
    localparam [127:0] K1="CROSS P09 KEYGEN", S1="CROSS P09 SIGN  ", V1="CROSS P09 VERIFY";
    localparam [127:0] B="Processing...   ", D="DONE            ";
    localparam [127:0] V="SIGNATURE VALID ", I="SIG INVALID     ", E="CONTROLLER ERROR";
    initial begin
        repeat(2) tick;
        check(!frame_valid && line1===128'd0 && line2===128'd0,"reset");
        pass_case("reset safe outputs");
        @(negedge clk); rst_n=1;
        tick;
        expect_frame(R1,R2);
        repeat(3) tick;
        take_frame(R1,R2);
        check(!frame_valid && transfers==1,"ready frame only once");
        pass_case("startup ready and held valid");
        repeat(4) tick;
        check(!frame_valid && transfers==1,"no periodic retransmission");
        pass_case("idle no duplicate frame");
        @(negedge clk); finished=1; failed=1; accepted=1; opcode=2; profile=31;
        repeat(3) tick;
        check(!frame_valid,"finished without start ignored");
        pass_case("unsolicited completion ignored");
        begin_op(0,9); take_frame(K1,B);
        pass_case("KEYGEN busy");
        finish_op(0,1); take_frame(K1,D);
        pass_case("KEYGEN done not signature valid");
        @(negedge clk); opcode=2; profile=31; failed=1; accepted=0;
        repeat(3) tick;
        check(!frame_valid && line1===K1 && line2===D,"sticky and config ignored");
        pass_case("sticky completion and configuration preserve snapshot");
        begin_op(1,9); take_frame(S1,B); finish_op(0,1); take_frame(S1,D);
        pass_case("SIGN busy and done");
        begin_op(2,9); take_frame(V1,B); finish_op(0,1); take_frame(V1,V);
        pass_case("VERIFY VALID");
        begin_op(2,9); take_frame(V1,B); finish_op(0,0); take_frame(V1,I);
        pass_case("VERIFY INVALID");
        begin_op(2,9); take_frame(V1,B); finish_op(1,1); take_frame(V1,E);
        pass_case("error priority over accepted");
        begin_op(3,31); take_frame("CROSS P31 OP ERR",B);
        finish_op(0,1); take_frame("CROSS P31 OP ERR",E);
        pass_case("unsupported opcode and profile 31");
        begin_op(0,10); take_frame("CROSS P10 KEYGEN",B);
        finish_op(0,0); take_frame("CROSS P10 KEYGEN",D);
        begin_op(1,20); take_frame("CROSS P20 SIGN  ",B);
        finish_op(0,0); take_frame("CROSS P20 SIGN  ",D);
        pass_case("decimal profile boundaries 10 and 20");
        // Do not accept RUNNING. Finish this op, then finish a later op.
        begin_op(0,9);
        expect_frame(K1,B);
        finish_op(0,0);
        expect_frame(K1,B);
        begin_op(2,9); finish_op(0,1);
        expect_frame(K1,B);
        pass_case("stalled frame stays unchanged despite newer results");
        take_frame(K1,B);
        take_frame(V1,V);
        check(!frame_valid,"latest result sent, intermediate states coalesced");
        pass_case("latest status delivered after backpressure");
        begin_op(1,9);
        expect_frame(S1,B);
        @(negedge clk); rst_n=0; start=0; finished=0;
        tick;
        check(!frame_valid,"reset clears queued frame");
        pass_case("reset aborts pending display frame");
        @(negedge clk); rst_n=1;
        tick; take_frame(R1,R2);
        check(!frame_valid,"no stale frame after reset");
        pass_case("ready frame after reset");
        begin_op(2,0); take_frame("CROSS P00 VERIFY",B);
        finish_op(0,0); take_frame("CROSS P00 VERIFY",I);
        check(!frame_valid,"last result delivered");
        pass_case("recovery and profile zero");
        $display("PASS P8A043 LCD STATUS 18/18");
        $finish;
    end
    initial begin #100000; $fatal(1,"FAIL timeout"); end
endmodule
