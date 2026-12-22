`timescale 1ns/1ps
// Real R01 and R02 controllers, identical stimulus; mock core only.
module tb_cross_p8_ctrl_dashboard;
    reg clk=0, rst_n=0;
    always #10 clk=~clk;
    reg cmd_valid=0; reg [63:0] cmd=0;
    reg in_ready=0, out_valid=0, busy=0, done=0, error=0, verified=0;
    reg [7:0] out_data=0;
    reg mem_ready=1, mem_rvalid=0; reg [31:0] mem_rdata=0;
    integer passed=0;
    wire [8:0] ledg; wire [55:0] hex_n;
    wire [7:0] lcd_data; wire lcd_rs,lcd_en,lcd_rw,lcd_on;
    wire [31:0] telemetry_cycles;
    wire rsp_valid, ref_rsp_valid;
    wire [6:0] rsp_code, ref_rsp_code;
    wire [31:0] rsp_data, ref_rsp_data;
    wire start, ref_start;
    wire [1:0] opcode, ref_opcode;
    wire [4:0] profile, ref_profile;
    wire [15:0] pk_len, ref_pk_len;
    wire [15:0] message_len, ref_message_len;
    wire [16:0] signature_len, ref_signature_len;
    wire [7:0] in_data, ref_in_data;
    wire in_valid, ref_in_valid;
    wire in_last, ref_in_last;
    wire out_ready, ref_out_ready;
    wire diag_active, ref_diag_active;
    wire diag_valid, ref_diag_valid;
    wire [18:0] diag_addr, ref_diag_addr;
    wire [31:0] diag_wdata, ref_diag_wdata;
    wire [3:0] diag_wstrb, ref_diag_wstrb;
    wire diag_rready, ref_diag_rready;
    wire active, ref_active;
    wire finished, ref_finished;
    wire failed, ref_failed;
    wire accepted, ref_accepted;
    cross_p6_ctrl reference (
        .clk(clk), .rst_n(rst_n), .cmd_valid(cmd_valid), .cmd(cmd),
        .in_ready(in_ready), .out_data(out_data), .out_valid(out_valid), .busy(busy),
        .done(done), .error(error), .verified(verified), .mem_ready(mem_ready),
        .mem_rvalid(mem_rvalid), .mem_rdata(mem_rdata), .rsp_valid(ref_rsp_valid), .rsp_code(ref_rsp_code),
        .rsp_data(ref_rsp_data), .start(ref_start), .opcode(ref_opcode), .profile(ref_profile),
        .pk_len(ref_pk_len), .message_len(ref_message_len), .signature_len(ref_signature_len), .in_data(ref_in_data),
        .in_valid(ref_in_valid), .in_last(ref_in_last), .out_ready(ref_out_ready), .diag_active(ref_diag_active),
        .diag_valid(ref_diag_valid), .diag_addr(ref_diag_addr), .diag_wdata(ref_diag_wdata), .diag_wstrb(ref_diag_wstrb),
        .diag_rready(ref_diag_rready), .active(ref_active), .finished(ref_finished), .failed(ref_failed),
        .accepted(ref_accepted)
    );
    cross_p8_ctrl ctrl (
        .clk(clk), .rst_n(rst_n), .cmd_valid(cmd_valid), .cmd(cmd),
        .in_ready(in_ready), .out_data(out_data), .out_valid(out_valid), .busy(busy),
        .done(done), .error(error), .verified(verified), .mem_ready(mem_ready),
        .mem_rvalid(mem_rvalid), .mem_rdata(mem_rdata), .rsp_valid(rsp_valid), .rsp_code(rsp_code),
        .rsp_data(rsp_data), .start(start), .opcode(opcode), .profile(profile),
        .pk_len(pk_len), .message_len(message_len), .signature_len(signature_len), .in_data(in_data),
        .in_valid(in_valid), .in_last(in_last), .out_ready(out_ready), .diag_active(diag_active),
        .diag_valid(diag_valid), .diag_addr(diag_addr), .diag_wdata(diag_wdata), .diag_wstrb(diag_wstrb),
        .diag_rready(diag_rready), .active(active), .finished(finished), .failed(failed),
        .accepted(accepted), .telemetry_cycles(telemetry_cycles)
    );
    cross_p8_dashboard #(
        .HEARTBEAT_HALF_CYCLES(4), .OP_HOLD_CYCLES(3),
        .POWER_WAIT_CYCLES(8), .FIRST_WAIT_CYCLES(5),
        .SECOND_WAIT_CYCLES(3), .NORMAL_WAIT_CYCLES(4),
        .LONG_WAIT_CYCLES(9), .SETUP_CYCLES(2),
        .ENABLE_CYCLES(2), .HOLD_CYCLES(2)
    ) dut (
        .clk(clk),.rst_n(rst_n),.start(start),.opcode(opcode),.profile(profile),
        .active(active),.finished(finished),.failed(failed),.accepted(accepted),
        .cycles(telemetry_cycles),.ledg(ledg),.hex_n(hex_n),.lcd_data(lcd_data),
        .lcd_rs(lcd_rs),.lcd_en(lcd_en),.lcd_rw(lcd_rw),.lcd_on(lcd_on)
    );
    // Compare every original output after sequential updates settle.
    always @(posedge clk) begin
        #1;
        if (rst_n) begin
            if (rsp_valid !== ref_rsp_valid) $fatal(1,"FAIL R01/R02 mismatch rsp_valid");
            if (rsp_code !== ref_rsp_code) $fatal(1,"FAIL R01/R02 mismatch rsp_code");
            if (rsp_data !== ref_rsp_data) $fatal(1,"FAIL R01/R02 mismatch rsp_data");
            if (start !== ref_start) $fatal(1,"FAIL R01/R02 mismatch start");
            if (opcode !== ref_opcode) $fatal(1,"FAIL R01/R02 mismatch opcode");
            if (profile !== ref_profile) $fatal(1,"FAIL R01/R02 mismatch profile");
            if (pk_len !== ref_pk_len) $fatal(1,"FAIL R01/R02 mismatch pk_len");
            if (message_len !== ref_message_len) $fatal(1,"FAIL R01/R02 mismatch message_len");
            if (signature_len !== ref_signature_len) $fatal(1,"FAIL R01/R02 mismatch signature_len");
            if (in_data !== ref_in_data) $fatal(1,"FAIL R01/R02 mismatch in_data");
            if (in_valid !== ref_in_valid) $fatal(1,"FAIL R01/R02 mismatch in_valid");
            if (in_last !== ref_in_last) $fatal(1,"FAIL R01/R02 mismatch in_last");
            if (out_ready !== ref_out_ready) $fatal(1,"FAIL R01/R02 mismatch out_ready");
            if (diag_active !== ref_diag_active) $fatal(1,"FAIL R01/R02 mismatch diag_active");
            if (diag_valid !== ref_diag_valid) $fatal(1,"FAIL R01/R02 mismatch diag_valid");
            if (diag_addr !== ref_diag_addr) $fatal(1,"FAIL R01/R02 mismatch diag_addr");
            if (diag_wdata !== ref_diag_wdata) $fatal(1,"FAIL R01/R02 mismatch diag_wdata");
            if (diag_wstrb !== ref_diag_wstrb) $fatal(1,"FAIL R01/R02 mismatch diag_wstrb");
            if (diag_rready !== ref_diag_rready) $fatal(1,"FAIL R01/R02 mismatch diag_rready");
            if (active !== ref_active) $fatal(1,"FAIL R01/R02 mismatch active");
            if (finished !== ref_finished) $fatal(1,"FAIL R01/R02 mismatch finished");
            if (failed !== ref_failed) $fatal(1,"FAIL R01/R02 mismatch failed");
            if (accepted !== ref_accepted) $fatal(1,"FAIL R01/R02 mismatch accepted");
        end
    end
    time launch_time;
    reg last_finished=0;
    reg [31:0] measured_cycles=0;
    always @(posedge clk) begin
        #1;
        if (!rst_n) begin
            last_finished=0; launch_time=0; measured_cycles=0;
        end else begin
            if (start) launch_time=$time;
            if (finished && !last_finished) begin
                measured_cycles=($time-launch_time)/20;
                if (telemetry_cycles !== measured_cycles)
                    $fatal(1,"FAIL cycle counter measured=%0d telemetry=%0d",measured_cycles,telemetry_cycles);
            end
            last_finished=finished;
        end
    end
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
    reg [31:0] result;
    task rpc(input [7:0] op,input [23:0] addr,input [31:0] data,input [6:0] want);
        integer k;
        begin
            @(negedge clk); cmd={op,addr,data}; cmd_valid=1; k=0;
            while(rsp_valid!==1'b1 && k<50) begin @(negedge clk); k=k+1; end
            if(rsp_valid!==1'b1 || rsp_code!==want)
                $fatal(1,"FAIL RPC op=%h code=%d want=%d",op,rsp_code,want);
            result=rsp_data;
            cmd_valid=0; repeat(2) @(negedge clk);
        end
    endtask
    task reset_all;
        begin
            @(negedge clk); rst_n=0; cmd_valid=0; busy=0; done=0;
            error=0; verified=0; in_ready=0; out_valid=0; mem_ready=1;
            repeat(4) @(negedge clk); rst_n=1; tick;
        end
    endtask
    task cfg(input [1:0] op,input [4:0] p,input [15:0] ni,input [15:0] no);
        begin
            rpc(8'h10,0,{25'd0,p,op},0);
            rpc(8'h13,0,{no,ni},0);
        end
    endtask
    task end_op(input bad,input accept);
        begin
            @(negedge clk); error=bad; verified=accept; done=1;
            @(negedge clk); done=0; error=0; verified=0;
            tick;
        end
    endtask
    task check_completion(input [31:0] status_word,input [3:0] leds,
                          input [127:0] a,input [127:0] b);
        begin
            rpc(8'h15,0,0,0);
            if(result!==status_word) $fatal(1,"FAIL raw status %h expected %h",result,status_word);
            rpc(8'h16,0,0,0);
            if(result!==measured_cycles || result!==telemetry_cycles || result==0)
                $fatal(1,"FAIL JTAG cycle count");
            repeat(40) tick;
            wait_text(a,b);
            if(hex_n!==expected_hex(result) || ledg[7:4]!==leds)
                $fatal(1,"FAIL display count/status cycles=%0d",result);
            $display("INFO matched JTAG/HEX cycles=%0d status=%h",result,status_word);
        end
    endtask
    reg [55:0] prev_hex;
    integer prev_frames;
    initial begin
        reset_all;
        wait_text("CROSS R02 READY ","Waiting for Host");
        rpc(0,0,0,0);
        check(result==32'h43503631 && telemetry_cycles==0 && hex_n=={8{7'h7f}},"CP61 and reset READY");
        cfg(0,9,8,0); rpc(1,0,32'h12345678,0); rpc(8'h14,0,0,2);
        check(!active && !start && telemetry_cycles==0 && ledg[7:1]==0,"missing upload rejected without dashboard start");
        cfg(0,9,1,1); rpc(1,0,32'h5A,0); rpc(8'h14,0,0,0);
        wait(in_valid===1'b1); repeat(3) begin
            @(negedge clk); if(in_data!==8'h5a || !in_last || !in_valid) $fatal(1,"FAIL input stall");
        end
        check(active && ledg[1] && ledg[7:4]==0,"real controller start and input backpressure");
        rpc(8'h10,0,0,1);
        check(opcode==0 && profile==9 && active,"busy command cannot change snapshot");
        @(negedge clk); in_ready=1;
        @(negedge clk); in_ready=0; out_valid=1; out_data=8'hc3;
        @(negedge clk); out_valid=0;
        end_op(0,0);
        check_completion(2,1,"CROSS P09 KEYGEN","DONE            ");
        rpc(8'h17,0,0,0); if(result!==32'h00010001) $fatal(1,"FAIL byte counts");
        rpc(2,0,0,0);
        check(result==32'hc3,"KEYGEN byte path and measured JTAG/HEX count");
        prev_hex=hex_n; prev_frames=frames;
        cfg(1,10,0,0); repeat(100) tick;
        check(hex_n==prev_hex && frames==prev_frames && ledg[7:4]==1,"configuration does not erase prior display");
        rpc(8'h14,0,0,0);
        wait_text("CROSS P10 SIGN  ","Processing...   ");
        check(active && ledg[2] && hex_n==prev_hex,"SIGN running while previous HEX retained");
        end_op(0,0); check_completion(2,1,"CROSS P10 SIGN  ","DONE            ");
        check(1'b1,"SIGN completion and JTAG count");
        cfg(2,9,0,0); rpc(8'h14,0,0,0); end_op(0,1);
        check_completion(10,3,"CROSS P09 VERIFY","SIGNATURE VALID ");
        check(1'b1,"VERIFY VALID");
        cfg(2,9,0,0); rpc(8'h14,0,0,0); end_op(0,0);
        check_completion(2,5,"CROSS P09 VERIFY","SIG INVALID     ");
        check(1'b1,"VERIFY INVALID");
        cfg(2,9,0,1); rpc(8'h14,0,0,0); end_op(0,1);
        check_completion(14,9,"CROSS P09 VERIFY","CONTROLLER ERROR");
        check(1'b1,"short output error overrides accepted");
        cfg(2,17,0,0); rpc(8'h14,0,0,0); end_op(1,0);
        check_completion(6,9,"CROSS P17 VERIFY","CONTROLLER ERROR");
        check(1'b1,"propagated core error");
        cfg(1,9,0,0); rpc(8'h14,0,0,0);
        reset_all; wait_text("CROSS R02 READY ","Waiting for Host");
        rpc(8'h15,0,0,0);
        check(result==0 && telemetry_cycles==0 && hex_n=={8{7'h7f}} && ledg[7:1]==0,"reset active and dashboard clear");
        cfg(0,0,0,0); rpc(8'h14,0,0,0); end_op(0,0);
        check_completion(2,1,"CROSS P00 KEYGEN","DONE            ");
        check(1'b1,"recovery after reset");
        $display("PASS P8A052 CTRL DASHBOARD 14/14"); $finish;
    end
    initial begin #4000000; $fatal(1,"FAIL global timeout"); end
endmodule
