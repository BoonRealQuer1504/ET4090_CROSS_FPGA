`timescale 1ns/1ps
module tb_cross_p8_lcd_writer;
    reg clk = 0;
    always #10 clk = ~clk;
    reg rst_n = 0, tx_valid = 0, tx_rs = 0;
    reg [7:0] tx_data = 0;
    wire tx_ready, tx_done, init_done, lcd_rs, lcd_en, lcd_rw, lcd_on;
    wire [7:0] lcd_data;
    localparam PWR=12, FIRST=9, SECOND=7, NORMAL=5, LONG=11;
    localparam SU=2, EN=3, HD=2;
    cross_p8_lcd_writer #(
        .POWER_WAIT_CYCLES(PWR), .FIRST_WAIT_CYCLES(FIRST),
        .SECOND_WAIT_CYCLES(SECOND), .NORMAL_WAIT_CYCLES(NORMAL),
        .LONG_WAIT_CYCLES(LONG), .SETUP_CYCLES(SU),
        .ENABLE_CYCLES(EN), .HOLD_CYCLES(HD)
    ) dut (.*);

    integer passed = 0, writes = 0, dones = 0;
    reg [8:0] expected [0:13];
    integer waits [0:13];
    time rise_at, fall_at, changed_at, reset_at, accepted_at;
    reg seen_rise = 0, seen_fall = 0;
    reg [8:0] sampled;

    task check;
        input condition;
        input [8*100-1:0] label;
        begin
            if (condition !== 1'b1) begin
                $display("FAIL %0s time=%0t writes=%0d", label, $time, writes);
                $fatal(1);
            end
        end
    endtask
    task pass_case;
        input [8*100-1:0] label;
        begin
            passed = passed + 1;
            $display("PASS T%02d %0s", passed, label);
        end
    endtask

    // Independent LCD bus monitor: sample bytes on EN falling edge.
    always @(negedge rst_n) begin
        writes = 0;
        dones = 0;
        seen_rise = 0;
        seen_fall = 0;
    end
    always @(posedge rst_n) reset_at = $time;
    always @(lcd_data or lcd_rs) begin
        if (rst_n) begin
            check(!lcd_en, "data/RS changed while EN high");
            if (seen_fall) check($time-fall_at >= HD*20, "data hold too short");
        end
        changed_at = $time;
    end
    always @(posedge lcd_en) if (rst_n) begin
        check(writes < 14, "unexpected LCD write");
        check(lcd_rw === 0 && lcd_on === 1, "write mode and power");
        check($time-changed_at >= SU*20, "data setup too short");
        if (writes == 0)
            check($time-reset_at >= (PWR+SU)*20-20, "power wait too short");
        if (seen_fall)
            check($time-fall_at >= (HD+waits[writes-1]+SU)*20,
                  "instruction gap too short");
        sampled = {lcd_rs,lcd_data};
        rise_at = $time;
        seen_rise = 1;
    end
    always @(negedge lcd_en) if (rst_n && seen_rise) begin
        check($time-rise_at == EN*20, "EN pulse width");
        check({lcd_rs,lcd_data} === sampled, "byte unstable");
        check(sampled === expected[writes], "wrong LCD byte or RS");
        fall_at = $time;
        seen_fall = 1;
        seen_rise = 0;
        writes = writes + 1;
    end
    always @(posedge clk) begin
        #1;
        if (rst_n) begin
            check(lcd_rw === 0 && lcd_on === 1, "constant control pins");
            check(init_done || !tx_ready, "ready before initialization");
            if (tx_done) begin
                check(tx_ready, "done without ready");
                dones = dones + 1;
            end
        end
    end
    task tick;
        begin @(posedge clk); #2; end
    endtask
    task request;
        input rs;
        input [7:0] data;
        input integer wait_cycles;
        integer old_writes, old_dones;
        begin
            @(negedge clk);
            check(tx_ready, "request while not ready");
            old_writes = writes;
            old_dones = dones;
            tx_valid = 1; tx_rs = rs; tx_data = data;
            tick;
            accepted_at = $time-2;
            check(!tx_ready && !tx_done, "request handshake");
            // Present a different, unaccepted byte during busy. Must not leak.
            @(negedge clk); tx_rs = !rs; tx_data = 8'hff;
            tick;
            @(negedge clk); tx_valid = 0;
            while (!tx_ready) tick;
            check(tx_done && writes == old_writes+1 && dones == old_dones+1,
                  "one completion per accepted byte");
            check($time-2-accepted_at == (SU+EN+HD+wait_cycles)*20,
                  "exact transaction duration");
            tick;
            check(!tx_done && tx_ready && writes == old_writes+1,
                  "done single cycle");
        end
    endtask

    initial begin
        expected[0]=9'h030; expected[1]=9'h030; expected[2]=9'h030;
        expected[3]=9'h038; expected[4]=9'h008; expected[5]=9'h001;
        expected[6]=9'h006; expected[7]=9'h00c;
        expected[8]=9'h080; expected[9]=9'h143; expected[10]=9'h0c0;
        expected[11]=9'h001; expected[12]=9'h003; expected[13]=9'h101;
        waits[0]=FIRST; waits[1]=SECOND; waits[2]=NORMAL;
        waits[3]=NORMAL; waits[4]=NORMAL; waits[5]=LONG;
        waits[6]=NORMAL; waits[7]=NORMAL; waits[8]=NORMAL;
        waits[9]=NORMAL; waits[10]=NORMAL; waits[11]=LONG;
        waits[12]=LONG; waits[13]=NORMAL;
        repeat (2) tick;
        check(!lcd_en && !tx_ready && !init_done && !tx_done, "reset outputs");
        pass_case("reset safe outputs");
        @(negedge clk); rst_n=1; tx_valid=1; tx_rs=1; tx_data=8'hff;
        tick;
        check(!tx_ready && !init_done, "no requests during startup");
        @(negedge clk); tx_valid=0;
        while (!init_done) tick;
        check(writes==8 && tx_ready && dones==0, "initialization complete");
        check($time-2-fall_at == (HD+NORMAL)*20, "last init execution wait");
        pass_case("eight initialization bytes, setup/pulse/hold and wait gaps");
        pass_case("startup request ignored and no external done during init");
        request(0,8'h80,NORMAL); pass_case("DDRAM row 1 command");
        request(1,8'h43,NORMAL); pass_case("ASCII C data and busy request ignored");
        request(0,8'hc0,NORMAL); pass_case("DDRAM row 2 command");
        request(0,8'h01,LONG); pass_case("clear display long wait");
        request(0,8'h03,LONG); pass_case("return home DB0 don't care long wait");
        request(1,8'h01,NORMAL); pass_case("data 01 is not a clear command");
        repeat (8) tick;
        check(writes==14 && dones==6 && tx_ready && !lcd_en, "idle no extra writes");
        pass_case("idle and single-cycle done");
        // Begin an operation and reset before EN rises. No stale completion.
        @(negedge clk); tx_valid=1; tx_data=8'h55; tx_rs=1;
        tick;
        @(negedge clk); rst_n=0; tx_valid=0;
        tick;
        check(!lcd_en && !init_done && !tx_ready && !tx_done, "abort on reset");
        pass_case("reset aborts in-flight request");
        @(negedge clk); rst_n=1;
        while (!init_done) tick;
        check(writes==8 && dones==0 && tx_ready, "reinitialization");
        request(0,8'h80,NORMAL);
        pass_case("reinitialize and recover after reset");
        $display("PASS P8A041 LCD WRITER 12/12");
        $finish;
    end
    initial begin
        #100000;
        $fatal(1,"FAIL timeout");
    end
endmodule
