`timescale 1ns/1ps

module tb_cross_sign_init;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0,in_valid=0,out_ready=0;

reg [4:0] profile=0;
reg [7:0] in_data=0;

wire in_ready,out_valid,busy,done,error;
wire [31:0] out_data;
wire [2:0] out_kind;
wire [15:0] out_index;

cross_sign_init dut(.*);

integer job_id=-1,fd,rc,jobs,pid,ilen,olen,i;

integer ins,outs,stalls,cycles;
integer raw_calls,sample_calls,tree_calls,vec_calls;

integer total_in=0,total_out=0,total_stalls=0;

integer t_start,t_raw,t_mat,t_expand,t_seed,t_leaf;

reg measure=0,stalled=0;
reg [50:0] held;

reg [7:0] inp[0:159];
reg [2:0] kinds[0:32767];
reg [15:0] indices[0:32767];
reg [31:0] expected[0:32767];

task fail(input string why);
    $display("FAIL job=%0d: %s",job_id,why);
    $fatal(1);
endtask

always @(posedge clk) if(rst_n && measure) begin

    if(dut.accepted_start[3]) raw_calls++;

    if(dut.accepted_start[0]) sample_calls++;

    if(dut.accepted_start[2]) tree_calls++;

    if(dut.vec_start) vec_calls++;

    if(|dut.rejected_start)
        fail("unexpected competing start");

    if(dut.raw_start) t_raw=$time;

    if(dut.seed_start) t_seed=$time;

    if(t_mat==0 && out_valid && out_kind==2)
        t_mat=$time;

    if(t_expand==0 && out_valid && out_kind==4)
        t_expand=$time;

    if(t_leaf==0 && out_valid && out_kind==5)
        t_leaf=$time;

    if(stalled &&
       (!out_valid ||
        {out_kind,out_index,out_data}!==held))
        fail("unstable output while stalled");

    stalled=out_valid && !out_ready;

    if(stalled) begin
        held={out_kind,out_index,out_data};
        stalls++;
    end

    if(in_valid && in_ready)
        ins++;

    if(out_valid && out_ready) begin

        if(outs>=olen ||
           out_kind!==kinds[outs] ||
           out_index!==indices[outs] ||
           out_data!==expected[outs])

            fail($sformatf(
                "word %0d kind=%0d index=%0d expected=%08x actual=%08x",
                outs,out_kind,out_index,
                expected[outs],out_data
            ));

        if(out_kind==5 &&
          (int'(dut.seed_out_leaf)!=
            int'(out_index)/(int'(dut.seed_len)/8) ||
           int'(dut.seed_out_word)!=
            int'(out_index)%(int'(dut.seed_len)/8)))

            fail("round seed address order");

        outs++;

    end

end

task launch;

    @(negedge clk);
    profile=pid;
    start=1;

    @(negedge clk);
    start=0;

endtask

task feed_input;

    for(integer j=0;j<ilen;j++) begin

        @(negedge clk);
        in_valid=0;

        if(j%3==0)
            @(negedge clk);

        in_data=inp[j];
        in_valid=1;

        do @(posedge clk);
        while(!in_ready);

        @(negedge clk);
        in_valid=0;

    end

endtask

task run_job;

    ins=0;
    outs=0;
    stalls=0;
    cycles=0;
    stalled=0;

    raw_calls=0;
    sample_calls=0;
    tree_calls=0;
    vec_calls=0;

    t_raw=0;
    t_mat=0;
    t_expand=0;
    t_seed=0;
    t_leaf=0;

    measure=1;
    t_start=$time;

    launch();
    feed_input();

    // Busy-start must not replace active_profile.
    profile=31;
    start=1;

    @(negedge clk);
    start=0;

    while(!done) begin

        out_ready=(cycles%5>=2);

        @(negedge clk);
        cycles++;

        if(error || cycles>2000000)
            fail("error or timeout");

    end

    measure=0;
    out_ready=0;

    if(error || busy ||
       ins!=ilen || outs!=olen ||
       stalls==0 ||
       raw_calls!=1 ||
       sample_calls!=2 ||
       tree_calls!=1 ||
       vec_calls!=(pid>=9 ? 3:1) ||
       dut.locked ||
       dut.tree_locked)

        fail("transaction counters");

    total_in+=ins;
    total_out+=outs;
    total_stalls+=stalls;

    $display(
        "PASS job=%0d profile=%0d input=%0d output=%0d SHAKE_clients=%0d vec=%0d cycles=%0d stalls=%0d",
        job_id,pid,ins,outs,
        raw_calls+sample_calls+tree_calls,
        vec_calls,($time-t_start)/10,stalls
    );

    if(job_id==0) begin

        $display("WAVE overview {%0d ns} {%0d ns}",
                 t_start,$time+100);

        $display("WAVE derive {%0d ns} {%0d ns}",
                 t_raw-20,t_raw+1500);

        $display("WAVE seed {%0d ns} {%0d ns}",
                 t_seed-20,t_seed+1500);

        $display("WAVE leaf {%0d ns} {%0d ns}",
                 t_leaf-30,t_leaf+850);

    end

    if(job_id==18) begin

        $display("WAVE matrix {%0d ns} {%0d ns}",
                 t_mat-80,t_mat+500);

        $display("WAVE expand {%0d ns} {%0d ns}",
                 t_expand-50,t_expand+800);

    end

    repeat(2) @(negedge clk);

endtask

initial begin

    repeat(4) @(negedge clk);
    rst_n=1;

    // Invalid profile.
    pid=31;
    launch();

    if(!done || !error || busy || out_valid)
        fail("invalid profile");

    $display("PASS invalid profile rejected");

    repeat(2) @(negedge clk);

    // Reset while the seed-tree client is active.
    pid=0;
    ilen=80;

    for(i=0;i<ilen;i++)
        inp[i]=i;

    launch();
    feed_input();

    out_ready=1;

    wait(dut.seed_busy);

    repeat(30) @(negedge clk);

    rst_n=0;
    out_ready=0;

    repeat(4) @(negedge clk);

    if(busy || out_valid ||
       dut.locked || dut.tree_locked)
        fail("reset");

    rst_n=1;

    $display("PASS reset during seed generation");

    fd=$fopen("tb/system/vectors/sign_init.txt","r");

    if(!fd)
        fail("missing vectors");

    rc=$fscanf(fd,"%d",jobs);

    if(rc!=1 || jobs!=36)
        fail("case count");

    for(job_id=0;job_id<jobs;job_id++) begin

        rc=$fscanf(fd,"%d %d %d",pid,ilen,olen);

        if(rc!=3 || pid!=job_id/2 ||
           ilen>160 || olen>32768)
            fail("header");

        for(i=0;i<ilen;i++) begin

            rc=$fscanf(fd,"%h",inp[i]);

            if(rc!=1)
                fail("input file");

        end

        for(i=0;i<olen;i++) begin

            rc=$fscanf(
                fd,"%d %d %h",
                kinds[i],indices[i],expected[i]
            );

            if(rc!=3)
                fail("output file");

        end

        run_job();

    end

    $fclose(fd);

    $display(
        "PASS 18/18 profiles, 36/36 C-reference Sign initialization cases"
    );

    $display(
        "PASS input_bytes=%0d output_words=%0d stalls=%0d",
        total_in,total_out,total_stalls
    );

    $display(
        "PASS P5.4.2 Sign initialization regression"
    );

    $finish;

end

initial begin
    #500000000;
    fail("global timeout");
end

endmodule
