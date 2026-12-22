`timescale 1ns/1ps
module tb_cross_p8_dashboard;
    reg clk=0, rst_n=0; // Assert reset before the first clock edge.
    always #10 clk=~clk;
    reg start=0, active=0, finished=0, failed=0, accepted=0;
    reg [1:0] opcode=0;
    reg [4:0] profile=0;
    reg [31:0] cycles=0;
    wire [8:0] ledg;
    wire [55:0] hex_n;
    wire [7:0] lcd_data;
    wire lcd_rs, lcd_en, lcd_rw, lcd_on;
    integer passed=0;
    cross_p8_dashboard #(
        .HEARTBEAT_HALF_CYCLES(4), .OP_HOLD_CYCLES(3),
        .POWER_WAIT_CYCLES(8), .FIRST_WAIT_CYCLES(5),
        .SECOND_WAIT_CYCLES(3), .NORMAL_WAIT_CYCLES(4),
        .LONG_WAIT_CYCLES(9), .SETUP_CYCLES(2),
        .ENABLE_CYCLES(2), .HOLD_CYCLES(2)
    ) dut (.*);

    // Scoreboard observes the actual LCD bus, not formatter output.
    reg en_seen_high=0;
    integer init_count=0, byte_index=0, frames=0;
    reg [127:0] row1=0, row2=0, last1=0, last2=0;
    function [7:0] init_expected(input integer i);
        case(i)
            0,1,2: init_expected=8'h30;
            3: init_expected=8'h38;
            4: init_expected=8'h08;
            5: init_expected=8'h01;
            6: init_expected=8'h06;
            7: init_expected=8'h0c;
            default: init_expected=8'hxx;
        endcase
    endfunction
    // Count only a real 1-to-0 enable pulse, never an initial X-to-0.
    always @(lcd_en or negedge rst_n) begin
        if (!rst_n) begin
            en_seen_high=0;
            init_count=0; byte_index=0; frames=0;
            row1=0; row2=0; last1=0; last2=0;
        end else if (lcd_en === 1'b1) begin
            en_seen_high=1;
        end else if (lcd_en === 1'b0 && en_seen_high) begin
            en_seen_high=0;
            if (lcd_rw !== 0 || lcd_on !== 1) $fatal(1,"FAIL LCD control");
            if (init_count < 8) begin
                if (lcd_rs !== 0 || lcd_data !== init_expected(init_count))
                    $fatal(1,"FAIL initialization byte %0d",init_count);
                init_count=init_count+1;
            end else begin
                if (byte_index==0 || byte_index==17) begin
                    if (lcd_rs !== 0 || lcd_data !== ((byte_index==0)?8'h80:8'hc0))
                        $fatal(1,"FAIL row command index=%0d",byte_index);
                end else begin
                    if (lcd_rs !== 1) $fatal(1,"FAIL data RS");
                    if (byte_index<=16) row1={row1[119:0],lcd_data};
                    else row2={row2[119:0],lcd_data};
                end
                if (byte_index==33) begin
                    last1=row1; last2=row2; frames=frames+1; byte_index=0;
                end else byte_index=byte_index+1;
            end
        end
    end
    function [6:0] seg(input integer d);
        case(d)
            0:seg=~7'h3f; 1:seg=~7'h06; 2:seg=~7'h5b;
            3:seg=~7'h4f; 4:seg=~7'h66; 5:seg=~7'h6d;
            6:seg=~7'h7d; 7:seg=~7'h07; 8:seg=~7'h7f;
            9:seg=~7'h6f; default:seg=7'h3f;
        endcase
    endfunction
    function [55:0] expected_hex(input [31:0] value);
        integer i;
        reg [31:0] v;
        begin
            if(value>99999999) expected_hex={8{7'h3f}};
            else begin
                v=value;
                for(i=0;i<8;i=i+1) begin
                    expected_hex[7*i+:7]=seg(v%10); v=v/10;
                end
            end
        end
    endfunction
    task tick; begin @(posedge clk); #1; end endtask
    task check(input condition,input [639:0] label);
        begin
            if(condition !== 1'b1) $fatal(1,"FAIL %0s",label);
            passed=passed+1; $display("PASS T%02d %0s",passed,label);
        end
    endtask
    task reset_all;
        begin
            @(negedge clk); rst_n=0; start=0; active=0; finished=0;
            failed=0; accepted=0; cycles=0;
            tick;
            @(negedge clk); rst_n=1; tick;
        end
    endtask
    task begin_op(input [1:0] op,input [4:0] p);
        begin
            @(negedge clk); opcode=op; profile=p; start=1; active=1;
            finished=0; failed=0; accepted=0; cycles=0;
            tick;
            @(negedge clk); start=0;
        end
    endtask
    task end_op(input [31:0] c,input f,input a);
        begin
            @(negedge clk); cycles=c; active=0; finished=1; failed=f; accepted=a;
            tick;
        end
    endtask
    task wait_text(input [127:0] a,input [127:0] b);
        integer timeout;
        begin
            timeout=0;
            while ((last1!==a || last2!==b || dut.frame_busy || dut.frame_valid) && timeout<6000) begin
                tick; timeout=timeout+1;
            end
            if(timeout==6000) $fatal(1,"FAIL LCD expected [%s][%s] got [%s][%s]",a,b,last1,last2);
        end
    endtask
    integer before_frames;
    initial begin
        reset_all;
        check(ledg[8] && ledg[7:1]==0 && hex_n=={8{7'h7f}} && lcd_rw==0 && lcd_on==1,
              "reset ready, blank HEX and safe LCD controls");
        wait_text("CROSS R02 READY ","Waiting for Host");
        check(init_count==8 && frames==1,"eight init bytes and initial READY frame");
        begin_op(0,9);
        check(ledg[1] && ledg[7:4]==0,"KEYGEN activity");
        end_op(5888,0,0);
        repeat(40) tick;
        wait_text("CROSS P09 KEYGEN","DONE            ");
        check(ledg[7:4]==4'h1 && hex_n==expected_hex(5888),"short KEYGEN converges across all displays");
        before_frames=frames;
        @(negedge clk); opcode=2; profile=31; cycles=123;
        repeat(1000) tick;
        check(frames==before_frames && hex_n==expected_hex(5888) && ledg[7:4]==1,
              "sticky finished and reconfiguration preserve prior result");
        begin_op(1,9);
        wait_text("CROSS P09 SIGN  ","Processing...   ");
        check(ledg[2] && ledg[7:4]==0 && hex_n==expected_hex(5888),"SIGN busy and previous HEX");
        end_op(1741938,0,0);
        repeat(40) tick;
        wait_text("CROSS P09 SIGN  ","DONE            ");
        check(ledg[7:4]==1 && hex_n==expected_hex(1741938),"SIGN completion");
        begin_op(2,9);
        wait_text("CROSS P09 VERIFY","Processing...   ");
        check(ledg[3] && ledg[7:4]==0,"VERIFY busy");
        end_op(1145396,0,1);
        repeat(40) tick;
        wait_text("CROSS P09 VERIFY","SIGNATURE VALID ");
        check(ledg[7:4]==3 && hex_n==expected_hex(1145396),"VERIFY valid");
        // A fast pair of transactions while LCD cannot keep up.
        begin_op(2,9); end_op(1145382,0,0);
        repeat(40) tick;
        wait_text("CROSS P09 VERIFY","SIG INVALID     ");
        check(ledg[7:4]==5 && hex_n==expected_hex(1145382),"VERIFY invalid distinct from error");
        begin_op(2,9); end_op(100000000,1,1);
        repeat(40) tick;
        wait_text("CROSS P09 VERIFY","CONTROLLER ERROR");
        check(ledg[7:4]==9 && hex_n=={8{7'h3f}},"error priority and HEX overflow");
        begin_op(1,10);
        // Reset while a frame is physically being sent.
        wait(lcd_en===1'b1);
        reset_all;
        wait_text("CROSS R02 READY ","Waiting for Host");
        check(init_count==8 && frames==1 && ledg[7:1]==0 && hex_n=={8{7'h7f}},"reset during LCD transfer and clean restart");
        begin_op(0,0); end_op(42,0,0);
        begin_op(2,17); end_op(99,0,1);
        repeat(80) tick;
        wait_text("CROSS P17 VERIFY","SIGNATURE VALID ");
        check(ledg[7:4]==3 && hex_n==expected_hex(99),"latest completion survives overlapping display work");
        $display("PASS P8A051 DASHBOARD 13/13");
        $finish;
    end
    initial begin #2000000; $fatal(1,"FAIL global timeout"); end
endmodule
