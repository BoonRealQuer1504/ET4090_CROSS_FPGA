`timescale 1ns/1ps
module tb_cross_sign_disclosure;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0,in_valid=0,out_ready=0;
reg [4:0] profile=0;
reg [31:0] in_data=0;

wire in_ready,busy,done,error,out_valid,out_kind;
wire [15:0] out_index;
wire [31:0] out_data;

cross_sign_disclosure dut(.*);

integer fd,rc,cases,case_id,pid,ci,t,b,w,cap;
integer pc,qc,ns,nr,ni,no,npad,nx;
integer i,j,v,k,node,word_id;

reg [31:0] inp[0:15000];
reg [31:0] seed[0:7000];
reg [31:0] root[0:15];
reg [31:0] expected[0:20000];

reg ek[0:20000];
reg [10:0] en[0:20000];
reg [3:0] ew[0:20000];

integer ins,os,ss,rs,ps,qs,pads,xc;
integer cycles,stalls,mask0,mask1;
integer sc,mc,dc;
integer tc,ts,tm,tf,tp,tq,tz,th,t0;

integer tot_in=0,tot_out=0,tot_seed=0,tot_root=0;
integer tot_pad=0,tot_xof=0,tot_stall=0,tot_t=0;
integer passed=0;

reg held_valid,input_held,wave_only;
reg wave_done=0,selected;
reg [48:0] held;

task fail(input string why);
    $display("FAIL case=%0d profile=%0d time=%0t: %s",
             case_id,pid,$time,why);
    $fatal(1);
endtask

task launch(input integer p);
    @(negedge clk);
    profile=p;
    start=1;

    @(negedge clk);
    start=0;
endtask

task send(input [31:0] d);
    in_data=d;
    in_valid=1;

    @(posedge clk);
    while(!in_ready)
        @(posedge clk);

    @(negedge clk);
    in_valid=0;
endtask

task await_error;
    integer timeout;
    begin
        timeout=0;

        while(!done && timeout<50) begin
            @(negedge clk);
            timeout++;
        end

        if(!done || !error || busy ||
           out_valid || dut.locked)
            fail("expected clean rejection");
    end
endtask

initial begin

    wave_only=$test$plusargs("WAVE_ONLY");

    repeat(4) @(negedge clk);
    rst_n=1;

    launch(31);
    await_error();

    launch(0);
    send(2);
    await_error();

    launch(0);
    for(i=0;i<157;i++)
        send(0);
    await_error();

    $display("PASS invalid profile, challenge bit and weight rejected");

    launch(0);
    for(i=0;i<157;i++)
        send(i<82?1:0);

    send(32'h55);

    if(!busy || !dut.seed_busy)
        fail("reset not in seed load");

    rst_n=0;

    repeat(3) @(negedge clk);

    if(busy || out_valid || dut.locked || dut.xof_busy)
        fail("reset failed");

    rst_n=1;

    $display("PASS reset during seed load");

    fd=$fopen("tb/system/vectors/sign_disclosure.txt","r");

    if(fd==0)
        fail("vector file missing");

    rc=$fscanf(fd,"%d",cases);

    if(rc!=1 || cases!=36)
        fail("case count");

    for(case_id=0;case_id<cases;case_id++) begin

        rc=$fscanf(fd,
            "%d %d %d %d %d %d %d %d %d %d %d %d %d %d",
            pid,ci,t,b,w,cap,pc,qc,ns,nr,ni,no,npad,nx);

        if(rc!=14 || pid!=case_id/2 || ci!=case_id%2 ||
           ns!=t*b/8 || nr!=b/4 ||
           ni!=t+3*b/2+t*b/4 ||
           no!=cap*3*b/8 ||
           ni>15000 || no>20000 || ns>7000)
            fail("case header");

        for(i=0;i<ni;i++) begin
            rc=$fscanf(fd,"%h",inp[i]);
            if(rc!=1) fail("input");
        end

        for(i=0;i<ns;i++) begin
            rc=$fscanf(fd,"%h",seed[i]);
            if(rc!=1) fail("seed");
        end

        for(i=0;i<nr;i++) begin
            rc=$fscanf(fd,"%h",root[i]);
            if(rc!=1) fail("root");
        end

        for(i=0;i<no;i++) begin
            rc=$fscanf(fd,"%d %d %d %h",k,node,word_id,v);
            if(rc!=4) fail("expected output");
            ek[i]=k;
            en[i]=node;
            ew[i]=word_id;
            expected[i]=v;
        end

        selected=!wave_done && npad>0;

        if(!wave_only || selected) begin

            ins=0; os=0; ss=0; rs=0;
            ps=0; qs=0; pads=0; xc=0;
            mask0=0; mask1=0;
            cycles=0; stalls=0;
            sc=0; mc=0; dc=0;

            tc=0; ts=0; tm=0; tf=0;
            tp=0; tq=0; tz=0; th=0;

            held_valid=0;
            input_held=0;
            t0=$time;

            launch(pid);

            while(!done) begin

                if(cycles>1500000)
                    fail("timeout");

                in_valid=ins<ni &&
                         (input_held || cycles%11!=0);

                in_data=ins<ni?inp[ins]:32'd0;

                out_ready=cycles%7>=2;

                if(out_valid && !out_kind && th==0)
                    out_ready=0;

                // Busy start must not modify active profile.
                start=cycles==20;
                profile=start?31:pid;

                @(posedge clk);

                cycles++;

                if(dut.seed_start) sc++;
                if(dut.merkle_start) mc++;
                if(dut.disclosure_start) dc++;

                if(dut.active_profile!=pid)
                    fail("busy start changed profile");

                if(dut.seed_busy &&
                   (!dut.locked || dut.resource_owner!=0))
                    fail("seed owner");

                if(dut.merkle_busy &&
                   (!dut.locked || dut.resource_owner!=1))
                    fail("Merkle owner");

                if(dut.disclosure_busy &&
                   (!dut.locked || dut.resource_owner!=2))
                    fail("disclosure owner");

                if(dut.xof_start) begin

                    if(dut.xof_mode_shake256!=(b!=32))
                        fail("SHAKE mode");

                    if(dut.resource_owner==0) begin

                        if(dut.xof_msg_len!=3*b/2)
                            fail("seed hash length");

                        if(ts==0) ts=$time;

                    end else if(dut.resource_owner==1) begin

                        if(dut.xof_dsc!=32768 ||
                           dut.xof_out_len!=b)
                            fail("Merkle hash domain/length");

                        if(tm==0) tm=$time;

                    end else begin
                        fail("unexpected disclosure SHAKE");
                    end

                    xc++;
                end

                input_held=in_valid && !in_ready;

                if(in_valid && in_ready) begin
                    if(tc==0) tc=$time;
                    ins++;
                end

                if(dut.seed_out_valid &&
                   dut.seed_out_ready) begin

                    if(ss>=ns ||
                       dut.seed_out_data!==seed[ss] ||
                       dut.seed_out_leaf!=ss/(b/8) ||
                       dut.seed_out_word!=ss%(b/8))
                        fail("seed leaf mismatch");

                    ss++;
                end

                if(dut.merkle_out_valid &&
                   dut.merkle_out_ready) begin

                    if(rs>=nr ||
                       dut.merkle_out_data!==root[rs] ||
                       dut.merkle_out_word!=rs)
                        fail("Merkle root mismatch");

                    rs++;
                end

                if(dut.disclosure_challenge_valid &&
                   dut.disclosure_challenge_ready) begin

                    if(tf==0) tf=$time;

                    j=dut.proof_phase?mask1:mask0;

                    if(j>=t ||
                       dut.mask_bit!==inp[j][0] ||
                       dut.challenge_idx!=j)
                        fail("challenge replay mismatch");

                    if(dut.proof_phase)
                        mask1++;
                    else
                        mask0++;
                end

                if(held_valid &&
                   (!out_valid ||
                    {out_kind,out_index,out_data}!==held))
                    fail("output unstable while stalled");

                held_valid=out_valid && !out_ready;

                if(held_valid) begin
                    held={out_kind,out_index,out_data};
                    stalls++;
                    if(th==0) th=$time;
                end

                if(out_valid && out_ready) begin

                    if(os>=no ||
                       out_kind!==ek[os] ||
                       out_data!==expected[os] ||
                       out_index!=(out_kind?qs:ps) ||
                       dut.disclosure_out_node!==en[os])
                        fail("path/proof word or node mismatch");

                    if(en[os]==2047) begin
                        if(out_data!==32'd0)
                            fail("padding value");

                        if(tz==0) tz=$time;

                        pads++;

                    end else if(dut.disclosure_out_word!==ew[os])
                        fail("node word order");

                    if(out_kind) begin
                        if(tq==0) tq=$time;
                        qs++;
                    end else begin
                        if(tp==0) tp=$time;
                        ps++;
                    end

                    os++;
                end

                @(negedge clk);
            end

            in_valid=0;
            out_ready=0;
            start=0;

            if(error || busy || held_valid || dut.locked ||
               ins!=ni || os!=no ||
               ps!=cap*b/8 || qs!=cap*b/4 ||
               ss!=ns || rs!=nr ||
               pads!=npad || xc!=nx ||
               sc!=1 || mc!=1 || dc!=2 ||
               mask0!=t || mask1!=t ||
               dut.path_count!=pc || dut.proof_count!=qc ||
               stalls==0)
                fail("transaction totals");

            if(selected) begin

                if(tc==0 || ts==0 || tm==0 || tf==0 ||
                   tp==0 || tq==0 || tz==0 || th==0)
                    fail("wave markers missing");

                $display("WAVE overview {%0d ns} {%0d ns}",t0,$time);
                $display("WAVE mask {%0d ns} {%0d ns}",tc-30,tc+250);
                $display("WAVE seed {%0d ns} {%0d ns}",ts-40,ts+1500);
                $display("WAVE merkle {%0d ns} {%0d ns}",tm-40,tm+1500);
                $display("WAVE replay {%0d ns} {%0d ns}",tf-40,tf+250);
                $display("WAVE path {%0d ns} {%0d ns}",tp-40,tp+500);
                $display("WAVE proof {%0d ns} {%0d ns}",tq-40,tq+500);
                $display("WAVE pad {%0d ns} {%0d ns}",tz-50,tz+250);
                $display("WAVE stall {%0d ns} {%0d ns}",th-50,th+250);

                wave_done=1;
            end

            $display(
                "PASS case=%0d profile=%0d rounds=%0d path=%0d proof=%0d seed=%0d root=%0d in=%0d out=%0d pad=%0d xof=%0d cycles=%0d stalls=%0d",
                case_id,pid,t,pc,qc,ss,rs,ins,os,pads,xc,cycles,stalls
            );

            passed++;
            tot_t+=t;
            tot_in+=ins;
            tot_out+=os;
            tot_seed+=ss;
            tot_root+=rs;
            tot_pad+=pads;
            tot_xof+=xc;
            tot_stall+=stalls;

            if(wave_only) break;
        end
    end

    $fclose(fd);

    if(!wave_done)
        fail("no padded waveform case");

    $display("PASS busy start ignored");

    if(!wave_only) begin

        if(passed!=36 || tot_t!=14036 || tot_root!=432)
            fail("aggregate counts");

        $display("PASS 18/18 profiles, 36/36 disclosure transactions");

        $display(
            "PASS rounds=%0d seed=%0d root=%0d in=%0d out=%0d pad=%0d xof=%0d stalls=%0d",
            tot_t,tot_seed,tot_root,tot_in,tot_out,tot_pad,
            tot_xof,tot_stall
        );

        $display("PASS P5.4.6 CROSS seed path and Merkle proof regression");

    end else begin
        $display("PASS padded disclosure waveform");
    end

    $finish;
end

initial begin
    #1000000000;
    fail("global watchdog");
end

endmodule
