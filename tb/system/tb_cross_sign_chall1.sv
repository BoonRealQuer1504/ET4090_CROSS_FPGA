`timescale 1ns/1ps

module tb_cross_sign_chall1;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0,in_valid=0,out_ready=0;
reg [4:0] profile=0;
reg [15:0] message_len=0;
reg [31:0] in_data=0;

wire in_ready,busy,done,error,out_valid;
wire [2:0] out_kind;
wire [15:0] out_index;
wire [31:0] out_data;

cross_sign_chall1 dut(.*);

integer fd,rc,cases,case_id,pid,ci,t,b,ml,ilen,olen;
integer i,k,idx,cycles,ins,outs,stalls;
integer merkle_calls,raw_calls,sample_calls;

integer total_in=0;
integer total_out=0;
integer total_rounds=0;
integer total_stalls=0;

integer t0,tr,th,tc,ts;

reg [31:0] word_in;
reg [2:0] kinds[0:2047];
reg [15:0] indices[0:2047];
reg [31:0] expected[0:2047];

reg measure=0,stalled=0;
reg [50:0] held;

task fail(input string why);
    $display(
        "FAIL case=%0d profile=%0d: %s",
        case_id,pid,why
    );
    $fatal(1);
endtask

// Deterministic output backpressure.
always @(negedge clk)
    out_ready<=measure && cycles%7>=2;

// Scoreboard and resource monitoring.
always @(posedge clk) if(rst_n && measure) begin

    cycles++;

    if(cycles>5000000)
        fail("timeout");

    if(dut.accepted_start[2]) merkle_calls++;
    if(dut.accepted_start[3]) raw_calls++;
    if(dut.accepted_start[0]) sample_calls++;

    if(|dut.rejected_start)
        fail("unexpected client rejection");

    if(error)
        fail("unexpected RTL error");

    if(in_valid && in_ready)
        ins++;

    if(tr==0 && out_valid && out_kind==0)
        tr=$time;

    if(th==0 && dut.raw_start && dut.phase==1)
        th=$time;

    if(tc==0 && dut.sample_start)
        tc=$time;

    if(ts==0 && out_valid &&
       !out_ready && out_kind==5)
        ts=$time;

    if(stalled &&
       (!out_valid ||
        {out_kind,out_index,out_data}!==held))
        fail("unstable output during stall");

    stalled=out_valid && !out_ready;

    if(stalled) begin
        stalls++;
        held={out_kind,out_index,out_data};
    end

    if(out_valid && out_ready) begin

        if(outs>=olen ||
           out_kind!==kinds[outs] ||
           out_index!==indices[outs] ||
           out_data!==expected[outs])

            fail($sformatf(
                "out=%0d kind=%0d index=%0d expected=%h actual=%h",
                outs,out_kind,out_index,
                expected[outs],out_data
            ));

        if(out_kind==5 &&
           (out_data==0 || out_data>=(pid<9?127:509)))
            fail("challenge outside nonzero field");

        outs++;
    end
end

task launch(input integer p,input integer l);

    @(negedge clk);
    profile=p;
    message_len=l;
    start=1;

    @(negedge clk);
    start=0;

endtask

task feed(input reg [31:0] v);

    @(negedge clk);
    in_data=v;
    in_valid=1;

    @(posedge clk);
    while(!in_ready)
        @(posedge clk);

    @(negedge clk);
    in_valid=0;

endtask

initial begin

    repeat(4) @(negedge clk);
    rst_n=1;

    // Negative configuration tests.
    launch(31,1);

    if(!done || !error || busy)
        fail("invalid profile accepted");

    launch(0,65534);

    if(!done || !error || busy)
        fail("invalid message length accepted");

    $display(
        "PASS invalid profile and oversized message rejected"
    );

    // Reset during a real Merkle transaction.
    launch(0,4);

    repeat(4)
        feed(32'h11223344);

    if(!busy || !dut.locked)
        fail("reset test not active");

    @(negedge clk);
    rst_n=0;

    repeat(4) @(negedge clk);

    if(busy || dut.locked || out_valid)
        fail("reset did not clear transaction");

    rst_n=1;

    $display("PASS reset during Merkle leaf load");

    fd=$fopen(
        "tb/system/vectors/sign_chall1.txt",
        "r"
    );

    if(!fd)
        fail("cannot open vectors");

    rc=$fscanf(fd,"%d",cases);

    if(rc!=1 || cases!=36)
        fail("bad case count");

    // All 18 profiles, two cases each.
    for(case_id=0;case_id<cases;case_id++) begin

        rc=$fscanf(
            fd,"%d %d %d %d %d %d %d",
            pid,ci,t,b,ml,ilen,olen
        );

        if(rc!=7 ||
           case_id!=2*pid+ci ||
           ilen!=t*b/4+t*b+ml+b ||
           olen!=b/4+4*b+t)
            fail("bad case metadata");

        for(i=0;i<olen;i++) begin

            rc=$fscanf(
                fd,"%d %d %h",
                k,idx,word_in
            );

            if(rc!=3)
                fail("bad expected record");

            kinds[i]=k;
            indices[i]=idx;
            expected[i]=word_in;
        end

        @(negedge clk);

        cycles=0;
        ins=0;
        outs=0;
        stalls=0;

        merkle_calls=0;
        raw_calls=0;
        sample_calls=0;

        tr=0;
        th=0;
        tc=0;
        ts=0;

        stalled=0;
        measure=1;
        t0=$time;

        launch(pid,ml);

        for(i=0;i<ilen;i++) begin

            rc=$fscanf(fd,"%h",word_in);

            if(rc!=1)
                fail("bad input record");

            feed(word_in);

            // A start pulse while busy must not alter
            // the currently latched configuration.
            if(case_id==0 && i==3) begin

                launch(31,65535);

                if(!busy ||
                   dut.active_profile!=pid ||
                   dut.active_message_len!=ml)
                    fail("busy start was not ignored");

                $display("PASS busy start ignored");
            end
        end

        while(!done)
            @(negedge clk);

        if(error || busy ||
           ins!=ilen ||
           outs!=olen ||
           stalled ||
           merkle_calls!=1 ||
           raw_calls!=4 ||
           sample_calls!=1 ||
           stalls==0)
            fail("transaction totals mismatch");

        measure=0;

        total_in+=ins;
        total_out+=outs;
        total_rounds+=t;
        total_stalls+=stalls;

        $display(
            "PASS case=%0d profile=%0d rounds=%0d in=%0d out=%0d merkle=1 raw=4 sample=1 cycles=%0d stalls=%0d",
            case_id,pid,t,ins,outs,cycles,stalls
        );

        if(case_id==0) begin

            if(!tr || !th || !tc || !ts)
                fail("missing wave markers");

            $display(
                "WAVE overview {%0d ns} {%0d ns}",
                t0,$time
            );

            $display(
                "WAVE root {%0d ns} {%0d ns}",
                tr-100,tr+1000
            );

            $display(
                "WAVE digest {%0d ns} {%0d ns}",
                th-100,th+4000
            );

            $display(
                "WAVE sample {%0d ns} {%0d ns}",
                tc-100,tc+2500
            );

            $display(
                "WAVE stall {%0d ns} {%0d ns}",
                ts-100,ts+300
            );
        end

        repeat(3) @(negedge clk);
    end

    $fclose(fd);

    if(total_rounds!=14036)
        fail("round coverage");

    $display(
        "PASS 18/18 profiles, 36/36 Challenge 1 transactions"
    );

    $display(
        "PASS commitment_pairs=%0d input_words=%0d output_words=%0d stalls=%0d",
        total_rounds,total_in,total_out,total_stalls
    );

    $display(
        "PASS P5.4.4 CROSS commitment digest and Challenge 1 regression"
    );

    $finish;
end

initial begin
    #1000000000;
    $fatal(1,"global watchdog");
end

endmodule
