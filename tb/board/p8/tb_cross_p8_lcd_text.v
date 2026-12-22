`timescale 1ns/1ps
module tb_cross_p8_lcd_text;
    reg clk=0;
    always #10 clk=~clk;
    reg rst_n=0, frame_valid=0;
    reg [127:0] line1=0, line2=0;
    wire frame_ready, frame_busy, frame_done;
    wire tx_valid, tx_rs, tx_ready, tx_done, init_done;
    wire [7:0] tx_data, lcd_data;
    wire lcd_rs, lcd_en, lcd_rw, lcd_on;
    cross_p8_lcd_text dut (.*);
    cross_p8_lcd_writer #(
        .POWER_WAIT_CYCLES(12), .FIRST_WAIT_CYCLES(9),
        .SECOND_WAIT_CYCLES(7), .NORMAL_WAIT_CYCLES(5),
        .LONG_WAIT_CYCLES(11), .SETUP_CYCLES(2),
        .ENABLE_CYCLES(3), .HOLD_CYCLES(2)
    ) writer (.*);

    localparam [127:0] A1="CROSS P09 VERIFY", A2="SIGNATURE VALID ";
    localparam [127:0] B1="CROSS P09 SIGN  ", B2="DONE            ";
    localparam [127:0] C1="0123456789ABCDEF", C2="fedcba9876543210";
    reg [8:0] expected [0:255];
    integer total=0, writes=0, accepted=0, completed=0, passed=0;

    task check;
        input condition;
        input [799:0] label;
        begin
            if (condition !== 1'b1) begin
                $display("FAIL %0s time=%0t writes=%0d expected=%0d",label,$time,writes,total);
                $fatal(1);
            end
        end
    endtask
    task pass_case;
        input [799:0] label;
        begin
            passed=passed+1;
            $display("PASS T%02d %0s",passed,label);
        end
    endtask
    task append_init;
        begin
            total=8;
            expected[0]=9'h030; expected[1]=9'h030; expected[2]=9'h030;
            expected[3]=9'h038; expected[4]=9'h008; expected[5]=9'h001;
            expected[6]=9'h006; expected[7]=9'h00c;
        end
    endtask
    task append_frame;
        input [127:0] a,b;
        integer j;
        begin
            expected[total]=9'h080; total=total+1;
            for(j=0;j<16;j=j+1) begin
                expected[total]={1'b1,a[127-8*j -: 8]}; total=total+1;
            end
            expected[total]=9'h0c0; total=total+1;
            for(j=0;j<16;j=j+1) begin
                expected[total]={1'b1,b[127-8*j -: 8]}; total=total+1;
            end
        end
    endtask
    // Observe the actual LCD bus, not merely the renderer's tx_data.
    always @(negedge rst_n) begin
        writes=0; accepted=0; completed=0;
    end
    always @(negedge lcd_en) if (rst_n) begin
        check(writes<total,"unexpected extra LCD byte");
        if ({lcd_rs,lcd_data} !== expected[writes]) begin
            $display("FAIL LCD byte index=%0d got=%03h expected=%03h",writes,{lcd_rs,lcd_data},expected[writes]);
            $fatal(1);
        end
        check(lcd_rw===0 && lcd_on===1,"write mode and power");
        writes=writes+1;
    end
    always @(posedge clk) begin
        if (rst_n && frame_ready && frame_valid) accepted=accepted+1;
        #1;
        if (rst_n && frame_done) completed=completed+1;
    end
    task tick;
        begin @(posedge clk); #2; end
    endtask
    task send_frame;
        input [127:0] a,b;
        begin
            @(negedge clk);
            check(frame_ready,"frame must be ready");
            line1=a; line2=b; frame_valid=1;
            tick;
            check(frame_busy && !frame_ready && !frame_done,"accepted frame");
            @(negedge clk); frame_valid=0;
        end
    endtask
    task await_frame;
        input integer target;
        begin
            while (writes<target) tick;
            // Last byte has reached LCD but writer must still complete its wait.
            check(frame_busy && !frame_done,"no early frame completion");
            while (!frame_done) tick;
            check(writes==target && frame_ready && !frame_busy,"frame completion");
            tick;
            check(!frame_done,"frame_done is a single cycle pulse");
        end
    endtask

    initial begin
        append_init;
        repeat(2) tick;
        check(!frame_ready && !frame_busy && !frame_done && !tx_valid,"reset outputs");
        pass_case("reset safe outputs");
        @(negedge clk); rst_n=1; frame_valid=1; line1=C1; line2=C2;
        tick;
        check(!frame_ready && !frame_busy && !tx_valid && accepted==0,"startup backpressure");
        @(negedge clk); frame_valid=0;
        while (!init_done) tick;
        check(writes==8 && frame_ready && accepted==0 && completed==0,"startup only init bytes");
        pass_case("initialization and startup backpressure");

        append_frame(A1,A2);
        send_frame(A1,A2);
        pass_case("frame accepted through valid-ready");
        // Change input rows and pulse a request while renderer is busy.
        line1=C1; line2=C2; frame_valid=1;
        tick;
        check(accepted==1 && !frame_ready,"busy request not accepted");
        @(negedge clk); frame_valid=0;
        await_frame(42);
        check(accepted==1 && completed==1,"exactly one frame done");
        pass_case("snapshot stable despite input changes and busy pulse");
        pass_case("34 ordered LCD bytes including row commands and spaces");
        pass_case("done after final byte execution and one cycle only");
        repeat(10) tick;
        check(writes==42 && completed==1 && !tx_valid,"no idle retransmission");
        pass_case("idle no retransmission");

        append_frame(B1,B2);
        append_frame(C1,C2);
        send_frame(B1,B2);
        // A compliant producer holds its next frame valid until ready.
        line1=C1; line2=C2; frame_valid=1;
        while (!frame_ready) tick;
        check(frame_done && writes==76 && accepted==2,"second frame completes first");
        tick;
        check(frame_busy && accepted==3 && !frame_done,"held valid accepted when ready");
        @(negedge clk); frame_valid=0;
        pass_case("held valid accepted after busy backpressure");
        await_frame(110);
        check(accepted==3 && completed==3,"all frames complete");
        pass_case("successive frames preserve both rows and character order");

        append_frame(A1,A2);
        send_frame(A1,A2);
        while(writes<113) tick;
        @(negedge clk); rst_n=0;
        tick;
        check(!frame_busy && !frame_ready && !tx_valid && !frame_done,"reset aborts frame");
        pass_case("reset aborts in-flight frame");
        append_init;
        @(negedge clk); rst_n=1;
        while (!init_done) tick;
        check(writes==8 && accepted==0 && completed==0 && frame_ready,"no stale data after reinit");
        pass_case("reinitialization without stale frame");
        append_frame(B1,B2);
        send_frame(B1,B2);
        await_frame(42);
        check(accepted==1 && completed==1,"recovery frame");
        pass_case("complete frame after reset");
        $display("PASS P8A042 LCD TEXT 12/12");
        $finish;
    end
    initial begin
        #200000;
        $fatal(1,"FAIL timeout");
    end
endmodule
