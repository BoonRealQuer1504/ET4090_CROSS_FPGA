`timescale 1ns/1ps

module tb_cross_sign_round;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0,load_context=0;
reg in_valid=0,out_ready=0;

reg [4:0] profile=0;
reg [9:0] round_index=0;
reg [8:0] in_data=0;

wire in_ready,busy,done,error;
wire context_valid,out_valid;

wire [3:0] out_kind;
wire [15:0] out_index;
wire [8:0] out_data;

cross_sign_round dut(.*);

// Chained RTL evaluation, simulation only.

reg init_start=0,init_in_valid=0,init_ready=0;
reg [4:0] init_profile=0;
reg [7:0] init_in_data=0;

wire init_in_ready,init_valid;
wire init_busy,init_done,init_error;

wire [31:0] init_data;
wire [2:0] init_kind;
wire [15:0] init_index;

cross_sign_init u_init(
 .clk(clk),
 .rst_n(rst_n),
 .start(init_start),
 .profile(init_profile),
 .in_data(init_in_data),
 .in_valid(init_in_valid),
 .in_ready(init_in_ready),
 .out_data(init_data),
 .out_kind(init_kind),
 .out_index(init_index),
 .out_valid(init_valid),
 .out_ready(init_ready),
 .busy(init_busy),
 .done(init_done),
 .error(init_error)
);

integer fd,fi,rc,cases,icases;
integer case_id,pid,ci,t,n,k,m,b,nr,rid,olen;
integer ip,ilen,iolen,i,j,r;

integer ins,outs,cycles,stalls;
integer sample_calls,raw_calls,vec_calls;

integer init_pos,ctx_count,ctx_expected,seed_count;

integer total_init=0,total_round=0;
integer total_out=0,total_stalls=0,total_ctx=0;

integer ts,tm,tp,th,te,begin_time;

reg init_measure=0,measure=0,stalled=0;
reg [28:0] held;

reg [7:0] init_input[0:159];
reg [7:0] leaves[0:26623];

reg [8:0] ctx[0:18000];

reg [31:0] init_expected[0:32767];
reg [2:0] init_kinds[0:32767];
reg [15:0] init_indices[0:32767];

reg [3:0] kinds[0:4095];
reg [15:0] indices[0:4095];
reg [8:0] expected[0:4095];

task fail(input string why);
    $display(
      "FAIL case=%0d profile=%0d round=%0d: %s",
      case_id,pid,rid,why
    );
    $fatal(1);
endtask

// Capture and verify actual Sign Init RTL outputs.

always @(posedge clk)
if(rst_n && init_measure && init_valid && init_ready) begin

    if(init_pos>=iolen ||
       init_kind!==init_kinds[init_pos] ||
       init_index!==init_indices[init_pos] ||
       init_data!==init_expected[init_pos])

        fail("Sign Init chain mismatch");

    init_pos++;

    if(init_kind>=1 && init_kind<=4) begin
        ctx[ctx_count]=init_data[8:0];
        ctx_count++;
    end

    if(init_kind==5) begin
        for(integer l=0;l<4;l++)
            leaves[4*int'(init_index)+l]=init_data[8*l+:8];

        seed_count+=4;
    end
end

// Deterministic output backpressure.

always @(negedge clk)
    out_ready<=measure && cycles%5>=2;

// Round output scoreboard.

always @(posedge clk)
if(rst_n && measure) begin

    cycles++;

    if(dut.accepted_start[0]) sample_calls++;
    if(dut.accepted_start[3]) raw_calls++;
    if(dut.vec_start) vec_calls++;

    if(|dut.rejected_start)
        fail("unexpected resource rejection");

    if(ts==0 && dut.sample_segment && dut.sample_valid)
        ts=$time;

    if(tm==0 && dut.step==5 &&
       dut.u_datapath.u_vector.state==3)
        tm=$time;

    if(tp==0 && out_valid && out_kind==8)
        tp=$time;

    if(dut.raw_start && !dut.hash_one)
        th=$time;

    if(te==0 && out_valid && out_kind==2)
        te=$time;

    if(stalled &&
       (!out_valid ||
        {out_kind,out_index,out_data}!==held))

        fail("unstable output under backpressure");

    stalled=out_valid && !out_ready;

    if(stalled) begin
        stalls++;
        held={out_kind,out_index,out_data};
    end

    if(in_valid && in_ready)
        ins++;

    if(out_valid && out_ready) begin

        if(outs>=olen ||
           out_kind!==kinds[outs] ||
           out_index!==indices[outs] ||
           out_data!==expected[outs])

            fail($sformatf(
              "output %0d kind=%0d idx=%0d expected=%0d actual=%0d",
              outs,out_kind,out_index,
              expected[outs],out_data
            ));

        outs++;
    end
end

task launch(
    input bit context_load,
    input integer p,
    input integer rd
);
    @(negedge clk);

    load_context=context_load;
    profile=p;
    round_index=rd;
    start=1;

    @(negedge clk);
    start=0;
endtask

task send(input [8:0] value);

    in_data=value;
    in_valid=1;

    do @(posedge clk);
    while(!in_ready);

    @(negedge clk);
    in_valid=0;

endtask

task await_done;
    integer watchdog;

    watchdog=0;

    while(!done) begin
        @(negedge clk);
        watchdog++;

        if(watchdog>1000000)
            fail("timeout");
    end

    if(error || busy || !context_valid || dut.locked)
        fail("completion");
endtask

task run_init;

    init_pos=0;
    ctx_count=0;
    seed_count=0;

    @(negedge clk);

    init_measure=1;
    init_profile=pid;
    init_start=1;
    init_ready=1;

    @(negedge clk);
    init_start=0;

    for(integer l=0;l<ilen;l++) begin

        init_in_data=init_input[l];
        init_in_valid=1;

        do @(posedge clk);
        while(!init_in_ready);

        @(negedge clk);
        init_in_valid=0;

    end

    while(!init_done) begin
        @(negedge clk);

        if(init_error)
            fail("init error");
    end

    init_measure=0;
    init_ready=0;

    ctx_expected=m*(n-m)+k*(n-k)+(m?m+n:n);

    if(init_error ||
       init_pos!=iolen ||
       ctx_count!=ctx_expected ||
       seed_count!=t*b/2)

        fail("init/context counts");

    total_init+=init_pos;
endtask

task run_round;

    ins=0;
    outs=0;
    cycles=0;
    stalls=0;
    stalled=0;

    sample_calls=0;
    raw_calls=0;
    vec_calls=0;

    ts=0;
    tm=0;
    tp=0;
    th=0;
    te=0;

    @(negedge clk);
    measure=1;
    begin_time=$time;

    launch(0,pid,rid);

    // Round seed captured from the actual RTL tree output.

    for(integer l=0;l<b/2;l++)
        send({1'b0,leaves[rid*(b/2)+l]});

    // Salt from the same signing session.

    for(integer l=0;l<b;l++)
        send({1'b0,init_input[b+b/2+l]});

    // Competing start cannot replace the accepted round.

    profile=31;
    round_index=1023;
    start=1;

    @(negedge clk);
    start=0;

    await_done();

    measure=0;

    if(ins!=b+b/2 ||
       outs!=olen ||
       sample_calls!=1 ||
       raw_calls!=2 ||
       vec_calls!=(m?6:4) ||
       stalls==0)

        fail("round counters");

    total_round++;
    total_out+=outs;
    total_stalls+=stalls;

    $display(
      "PASS case=%0d profile=%0d round=%0d out=%0d SHAKE=3 vec=%0d cycles=%0d stalls=%0d",
      case_id,pid,rid,outs,vec_calls,cycles,stalls
    );

    // Automatic waveform observation windows.

    if(case_id==0 && rid==0) begin

        $display(
          "WAVE overview {%0d ns} {%0d ns}",
          begin_time,$time+20
        );

        $display(
          "WAVE sample {%0d ns} {%0d ns}",
          ts-650,ts+850
        );

        $display(
          "WAVE syndrome {%0d ns} {%0d ns}",
          tm-40,tm+440
        );

        $display(
          "WAVE pack {%0d ns} {%0d ns}",
          tp-60,tp+600
        );

        $display(
          "WAVE hash {%0d ns} {%0d ns}",
          th-20,th+4500
        );
    end

    if(case_id==18 && rid==0)
        $display(
          "WAVE expand {%0d ns} {%0d ns}",
          te-80,te+800
        );

    repeat(2) @(negedge clk);

endtask

initial begin

    repeat(4) @(negedge clk);
    rst_n=1;

    launch(0,0,0);

    if(!done || !error || busy || context_valid)
        fail("missing context not rejected");

    launch(1,31,0);

    if(!done || !error || busy || context_valid)
        fail("invalid profile not rejected");

    $display(
      "PASS missing context and invalid profile rejected"
    );

    fi=$fopen("tb/system/vectors/sign_init.txt","r");
    fd=$fopen("tb/system/vectors/sign_round.txt","r");

    if(!fi || !fd)
        fail("missing vectors");

    rc=$fscanf(fi,"%d",icases);

    if(rc!=1 || icases!=36)
        fail("init header");

    rc=$fscanf(fd,"%d",cases);

    if(rc!=1 || cases!=36)
        fail("round header");

    for(case_id=0;case_id<cases;case_id++) begin

        rc=$fscanf(fi,"%d %d %d",ip,ilen,iolen);

        if(rc!=3 || ilen>160 || iolen>32768)
            fail("init case header");

        for(i=0;i<ilen;i++) begin

            rc=$fscanf(fi,"%h",init_input[i]);

            if(rc!=1)
                fail("init input");

        end

        for(i=0;i<iolen;i++) begin

            rc=$fscanf(
                fi,"%d %d %h",
                init_kinds[i],
                init_indices[i],
                init_expected[i]
            );

            if(rc!=3)
                fail("init output");

        end

        rc=$fscanf(
            fd,"%d %d %d %d %d %d %d %d",
            pid,ci,t,n,k,m,b,nr
        );

        if(rc!=8 ||
           ip!=pid ||
           pid!=case_id/2 ||
           ci!=case_id%2 ||
           nr!=3)

            fail("round case header");

        run_init();

        // Context load and matrix reuse.

        launch(1,pid,0);

        for(i=0;i<ctx_count;i++)
            send(ctx[i]);

        await_done();

        total_ctx+=ctx_count;

        if(!dut.vec_v_loaded ||
           (m && !dut.vec_w_loaded))

            fail("matrix context");

        if(case_id==0) begin

            launch(0,pid,t);

            if(!done || !error || !context_valid)
                fail("invalid round");

            launch(0,1,0);

            if(!done || !error || !context_valid)
                fail("profile mismatch");

            $display(
              "PASS out-of-range round and context profile mismatch rejected"
            );

        end

        repeat(2) @(negedge clk);

        for(r=0;r<nr;r++) begin

            rc=$fscanf(fd,"%d %d",rid,olen);

            if(rc!=2 ||
               rid!=(r==0?0:r==1?t/2:t-1) ||
               olen>4096)

                fail("round header");

            for(j=0;j<olen;j++) begin

                rc=$fscanf(
                    fd,"%d %d %h",
                    kinds[j],
                    indices[j],
                    expected[j]
                );

                if(rc!=3)
                    fail("round output file");

            end

            run_round();

        end
    end

    // Reset during a new sampling operation.

    launch(0,pid,0);

    for(i=0;i<b+b/2;i++)
        send(9'd0);

    wait(dut.sample_busy);

    repeat(10) @(negedge clk);
    rst_n=0;

    repeat(4) @(negedge clk);

    if(busy || context_valid || out_valid || dut.locked)
        fail("reset");

    rst_n=1;

    launch(0,pid,0);

    if(!done || !error || context_valid)
        fail("reset context");

    $display(
      "PASS reset during sampling invalidated context"
    );

    $fclose(fd);
    $fclose(fi);

    $display(
      "PASS 18/18 profiles, 36/36 actual RTL initializations, 108/108 sampled rounds"
    );

    $display(
      "PASS init_words=%0d context_words=%0d round_outputs=%0d stalls=%0d",
      total_init,total_ctx,total_out,total_stalls
    );

    $display(
      "PASS P5.4.3 CROSS round commitment regression"
    );

    $finish;

end

initial begin
    #1000000000;
    fail("global timeout");
end

endmodule
