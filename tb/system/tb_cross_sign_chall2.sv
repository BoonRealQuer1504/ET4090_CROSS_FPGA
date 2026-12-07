`timescale 1ns/1ps

module tb_cross_sign_chall2;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0,in_valid=0,out_ready=0;
reg [4:0] profile=0;
reg [15:0] in_data=0;

wire in_ready,busy,done,error,out_valid;
wire [1:0] out_kind;
wire [17:0] out_index;
wire [8:0] out_data;

cross_sign_chall2 dut(.*);

integer fd,rc,cases,case_id,pid,ci,t,n,b,w,pb;

integer i,j,r,ni,ny,np;
integer ins,ys,ps,ds,bs,ones,cycles,stalls,xofs;

integer total_rounds=0,total_y=0,total_p=0;
integer total_in=0,total_out=0,total_stalls=0;

integer t0,tm,tp,th,tc,tf,tw,ts;
integer v,v2;

reg [15:0] input_words[0:209727];
reg [8:0] y_expected[0:208831];
reg [7:0] packed_expected[0:183039];

reg [7:0] d1[0:63],d2[0:63],bits2[0:831];

reg held_valid,input_held;
reg [28:0] held;
reg wave_only;

task fail(input string why);
    $display(
        "FAIL case=%0d profile=%0d time=%0t: %s",
        case_id,pid,$time,why
    );
    $fatal(1);
endtask

task launch(input integer pr);
    @(negedge clk);
    profile=pr;
    start=1;

    @(negedge clk);
    start=0;
endtask

task send(input [15:0] data);
    in_data=data;
    in_valid=1;

    @(posedge clk);
    while(!in_ready) @(posedge clk);

    @(negedge clk);
    in_valid=0;
endtask

task await_error;
    integer wait_cycles;
    begin
        wait_cycles=0;

        while(!done && wait_cycles<30) begin
            @(negedge clk);
            wait_cycles++;
        end

        if(!done || !error || busy || out_valid)
            fail("expected clean rejection");
    end
endtask

initial begin
    wave_only=$test$plusargs("WAVE_ONLY");

    repeat(4) @(negedge clk);
    rst_n=1;

    // Invalid profile.
    launch(31);
    await_error();

    // Alpha must be nonzero.
    launch(0);
    send(0);
    await_error();

    // Invalid restricted exponent.
    launch(0);
    send(1);
    send(16'h0007);
    await_error();

    $display("PASS invalid profile, alpha and exponent rejected");

    // Reset while response generation is active.
    launch(0);
    send(1);
    send(0);

    repeat(6) @(negedge clk);

    if(!busy)
        fail("reset test not active");

    rst_n=0;

    repeat(3) @(negedge clk);

    if(busy || out_valid || dut.xof_busy)
        fail("reset failed");

    rst_n=1;

    $display("PASS reset during response generation");

    fd=$fopen("tb/system/vectors/sign_chall2.txt","r");

    if(fd==0)
        fail("vector file not found");

    rc=$fscanf(fd,"%d",cases);

    if(rc!=1 || cases!=36)
        fail("case count");

    for(case_id=0;
        case_id<(wave_only?1:cases);
        case_id++) begin

        rc=$fscanf(
            fd,"%d %d %d %d %d %d %d",
            pid,ci,t,n,b,w,pb
        );

        if(rc!=7 || pid!=case_id/2 || ci!=case_id%2)
            fail("case header");

        for(i=0;i<b;i++) begin
            rc=$fscanf(fd,"%h",v);
            if(rc!=1) fail("d1");
            d1[i]=v;
        end

        for(i=0;i<b;i++) begin
            rc=$fscanf(fd,"%h",v);
            if(rc!=1) fail("d2");
            d2[i]=v;
        end

        for(i=0;i<t;i++) begin
            rc=$fscanf(fd,"%h",v);
            if(rc!=1) fail("bits2");
            bits2[i]=v;
        end

        ni=0;
        ny=0;
        np=0;

        for(r=0;r<t;r++) begin
            rc=$fscanf(fd,"%h",v);

            if(rc!=1) fail("alpha");

            input_words[ni]=v;
            ni++;

            for(j=0;j<n;j++) begin
                rc=$fscanf(fd,"%h %h",v,v2);

                if(rc!=2) fail("pair");

                input_words[ni]=v;
                ni++;

                y_expected[ny]=v2;
                ny++;
            end

            for(j=0;j<pb;j++) begin
                rc=$fscanf(fd,"%h",v);

                if(rc!=1) fail("packed");

                packed_expected[np]=v;
                np++;
            end
        end

        for(i=0;i<b;i++) begin
            input_words[ni]=d1[i];
            ni++;
        end

        ins=0;
        ys=0;
        ps=0;
        ds=0;
        bs=0;
        ones=0;

        cycles=0;
        stalls=0;
        xofs=0;
        held_valid=0;
        input_held=0;

        tm=0;
        tp=0;
        th=0;
        tc=0;
        tf=0;
        tw=0;
        ts=0;

        t0=$time;

        launch(pid);

        while(!done) begin
            if(cycles>5000000)
                fail("timeout");

            in_valid=ins<ni &&
                     (input_held || cycles%11!=0);

            in_data=ins<ni?
                    input_words[ins]:16'd0;

            out_ready=cycles%7>=2;

            // Guarantee a visible packed-output stall.
            if(case_id==0 && ts==0 &&
               dut.state==8 && dut.pack_emit)
                out_ready=0;

            // A busy engine must ignore another start.
            start=case_id==0 && cycles==20;
            profile=start?5'd31:pid;

            @(posedge clk);

            cycles++;

            if(dut.xof_start) begin
                if(xofs==0 &&
                   (dut.xof_msg_len!=np+b ||
                    dut.xof_dsc!=32768))
                    fail("long hash length/domain");

                if(xofs==1 &&
                   (dut.xof_msg_len!=b ||
                    dut.xof_dsc!=3*t))
                    fail("challenge2 domain");

                xofs++;
            end

            input_held=in_valid && !in_ready;

            if(ins<ni && in_valid && in_ready)
                ins++;

            if(held_valid &&
               (!out_valid ||
                {out_kind,out_index,out_data}!==held))
                fail("unstable output during stall");

            held_valid=out_valid && !out_ready;

            if(held_valid) begin
                held={out_kind,out_index,out_data};
                stalls++;

                if(ts==0 && out_kind==1)
                    ts=$time;
            end

            // Automatic waveform markers.
            if(tm==0 && dut.state==4)
                tm=$time;

            if(tp==0 && out_valid && out_kind==1)
                tp=$time;

            if(th==0 && dut.state==9)
                th=$time;

            if(tc==0 && dut.c2_start)
                tc=$time;

            if(tf==0 && dut.u_c2.u_sampler.state==2)
                tf=$time;

            if(tw==0 && out_valid && out_kind==3)
                tw=$time;

            if(out_valid && out_ready) begin
                case(out_kind)
                    0: begin
                        if(ys>=ny ||
                           out_index!=ys ||
                           out_data!==y_expected[ys])
                            fail("y mismatch");

                        ys++;
                    end

                    1: begin
                        if(ps>=np ||
                           out_index!=ps ||
                           out_data!=={1'b0,packed_expected[ps]})
                            fail("packing mismatch");

                        ps++;
                    end

                    2: begin
                        if(ys!=ny || ps!=np ||
                           ds>=b ||
                           out_index!=ds ||
                           out_data!=={1'b0,d2[ds]})
                            fail("digest2 mismatch");

                        ds++;
                    end

                    3: begin
                        if(ds!=b ||
                           bs>=t ||
                           out_index!=bs ||
                           out_data!=={1'b0,bits2[bs]})
                            fail("challenge2 mismatch");

                        ones+=out_data;
                        bs++;
                    end
                endcase
            end

            @(negedge clk);
        end

        in_valid=0;
        out_ready=0;
        start=0;

        if(error || busy || held_valid ||
           ins!=ni || ys!=ny || ps!=np ||
           ds!=b || bs!=t || ones!=w ||
           xofs!=2 ||
           dut.hash_input_count!=np+b ||
           !stalls)
            fail("transaction totals");

        if(case_id==0) begin
            if(tm==0 || tp==0 || th==0 ||
               tc==0 || tf==0 || tw==0 || ts==0)
                fail("missing waveform marker");

            $display("PASS busy start ignored");

            $display("WAVE overview {%0d ns} {%0d ns}",
                     t0,$time);

            $display("WAVE arithmetic {%0d ns} {%0d ns}",
                     tm-30,tm+180);

            $display("WAVE pack {%0d ns} {%0d ns}",
                     tp-40,tp+400);

            $display("WAVE digest {%0d ns} {%0d ns}",
                     th-30,tc+100);

            $display("WAVE sample {%0d ns} {%0d ns}",
                     tf-30,tf+1000);

            $display("WAVE challenge {%0d ns} {%0d ns}",
                     tw-30,tw+500);

            $display("WAVE stall {%0d ns} {%0d ns}",
                     ts-30,ts+180);
        end

        $display(
            "PASS case=%0d profile=%0d rounds=%0d coeff=%0d packed=%0d hash=%0d weight=%0d in=%0d out=%0d xof=%0d cycles=%0d stalls=%0d",
            case_id,pid,t,ny,np,np+b,w,
            ni,ys+ps+ds+bs,xofs,cycles,stalls
        );

        total_rounds+=t;
        total_y+=ys;
        total_p+=ps;
        total_in+=ins;
        total_out+=ys+ps+ds+bs;
        total_stalls+=stalls;
    end

    $fclose(fd);

    if(!wave_only) begin
        if(total_rounds!=14036 ||
           total_y!=2057192 ||
           total_p!=1939868 ||
           total_in!=2072956 ||
           total_out!=4012824)
            fail("aggregate counts");

        $display("PASS 18/18 profiles, 36/36 Challenge 2 transactions");

        $display(
            "PASS rounds=%0d coeff=%0d packed=%0d in=%0d out=%0d stalls=%0d",
            total_rounds,total_y,total_p,total_in,
            total_out,total_stalls
        );

        $display("PASS P5.4.5 CROSS response and Challenge 2 regression");

    end else begin
        $display("PASS waveform case 0");
    end

    $finish;
end

initial begin
    #1000000000;
    fail("global watchdog");
end

endmodule
