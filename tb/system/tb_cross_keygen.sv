`timescale 1ns/1ps

module tb_cross_keygen;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0;
reg start=0;
reg in_valid=0;
reg out_ready=0;

reg [4:0] profile=0;
reg [7:0] in_data=0;

wire in_ready,out_valid;
wire out_is_pk,out_last;
wire busy,done,error;

wire [7:0] out_data,out_index;

cross_keygen dut(.*);

integer job_id=-1;
integer jobs,fd,rc,pid,sklen,pklen,i;

integer total_in=0;
integer total_out=0;
integer total_stalls=0;

integer raw_calls,sample_calls,vec_calls;
integer mat_count,e_count;

integer in_count,out_count,stalls,cycles;

integer start_ns,pack_ns,out_ns,raw_ns,pg_w_end;

reg measure=0;

reg [7:0] seed[0:63];
reg [7:0] expected[0:216];

reg stalled=0;
reg [17:0] held;

task fail(input string why);
    $display("FAIL job=%0d: %s",job_id,why);
    $fatal(1);
endtask

// ============================================================
// Transaction monitor and byte-level scoreboard
// ============================================================

always @(posedge clk)
if (rst_n && measure) begin

    if (dut.accepted_start[3])
        raw_calls=raw_calls+1;

    if (dut.accepted_start[0])
        sample_calls=sample_calls+1;

    if (dut.vec_start)
        vec_calls=vec_calls+1;

    if (dut.matrix_active &&
        dut.sample_valid &&
        dut.sample_ready)
        mat_count=mat_count+1;

    if (dut.e_write)
        e_count=e_count+1;

    if (|dut.rejected_start)
        fail("internal competing start");

    if (dut.raw_start)
        raw_ns=$time;

    if (dut.state==7)
        pg_w_end=$time;

    if (pack_ns==0 &&
        dut.calc_cmd==2 &&
        dut.vec_out_valid &&
        dut.vec_out_ready)
        pack_ns=$time;

    if (stalled &&
        (!out_valid ||
         {out_data,out_index,out_is_pk,out_last}!==held))
        fail("output changed while stalled");

    stalled=out_valid && !out_ready;

    if (stalled) begin
        held={out_data,out_index,out_is_pk,out_last};
        stalls=stalls+1;

        if (out_ns==0 &&
            out_is_pk &&
            out_index>=sklen)
            out_ns=$time;
    end

    if (in_valid && in_ready)
        in_count=in_count+1;

    if (out_valid && out_ready) begin

        if (out_count>=sklen+pklen ||
            out_data!==expected[out_count] ||

            out_is_pk!==(out_count>=sklen) ||

            out_index!==
                (8'(out_count<sklen ?
                    out_count:out_count-sklen)) ||

            out_last!==
                (out_count==sklen+pklen-1))

            fail($sformatf(
                "byte %0d expected=%02x actual=%02x",
                out_count,
                expected[out_count],
                out_data
            ));

        out_count=out_count+1;
    end
end

// ============================================================
// Start a KeyGen transaction
// ============================================================

task launch;
    @(negedge clk);

    profile=pid;
    start=1;

    @(negedge clk);
    start=0;
endtask

// ============================================================
// Input seed with input stalls
// ============================================================

task feed_seed;
    for (integer j=0;j<sklen;j=j+1) begin

        @(negedge clk);
        in_valid=0;

        if (j%3==0)
            @(negedge clk);

        in_data=seed[j];
        in_valid=1;

        do @(posedge clk);
        while (!in_ready);

        @(negedge clk);
        in_valid=0;
    end
endtask

// ============================================================
// Execute and validate one full keypair
// ============================================================

task run_job;

    raw_calls=0;
    sample_calls=0;
    vec_calls=0;
    mat_count=0;
    e_count=0;

    in_count=0;
    out_count=0;
    stalls=0;
    cycles=0;
    stalled=0;

    out_ns=0;
    raw_ns=0;
    pg_w_end=0;
    pack_ns=0;

    measure=1;
    start_ns=$time;

    launch();
    feed_seed();

    // Busy-start and profile-change test.
    profile=31;
    start=1;

    @(negedge clk);
    start=0;

    while (!done) begin

        out_ready=(cycles%5>=2);

        @(negedge clk);

        cycles=cycles+1;

        if (cycles>500000)
            fail("timeout");

        if (error)
            fail("unexpected error");
    end

    out_ready=0;
    measure=0;

    if (error ||
        busy ||
        in_count!=sklen ||
        out_count!=sklen+pklen ||
        raw_calls!=1 ||
        sample_calls!=2 ||
        vec_calls!=(pid>=9 ? 5:3) ||
        mat_count!=int'(dut.cfg_v)+int'(dut.cfg_w) ||
        e_count!=int'(dut.e_len) ||
        stalls==0)

        fail("transaction counters");

    total_in+=in_count;
    total_out+=out_count;
    total_stalls+=stalls;

    $display(
       "PASS job=%0d profile=%0d SK=%0d PK=%0d SHAKE=%0d vector_jobs=%0d matrix=%0d e=%0d cycles=%0d stalls=%0d",
       job_id,
       pid,
       sklen,
       pklen,
       raw_calls+sample_calls,
       vec_calls,
       mat_count,
       e_count,
       ($time-start_ns)/10,
       stalls
    );

    if (job_id==0) begin

        $display(
            "WAVE derive {%0d ns} {%0d ns}",
            raw_ns-20,
            raw_ns+1300
        );

        $display(
            "WAVE output {%0d ns} {%0d ns}",
            out_ns-30,
            out_ns+270
        );
    end

    if (job_id==18) begin

        $display(
            "WAVE overview {%0d ns} {%0d ns}",
            start_ns,
            $time+100
        );

        $display(
            "WAVE matrices {%0d ns} {%0d ns}",
            pg_w_end-150,
            pg_w_end+1500
        );

        $display(
            "WAVE pack {%0d ns} {%0d ns}",
            pack_ns-30,
            pack_ns+170
        );
    end

    repeat(2) @(negedge clk);
endtask

// ============================================================
// Main regression
// ============================================================

initial begin

    repeat(4) @(negedge clk);
    rst_n=1;

    // Test 1: invalid profile.
    pid=31;
    launch();

    if (!done || !error || busy || out_valid)
        fail("invalid profile");

    $display("PASS invalid profile rejected");

    repeat(2) @(negedge clk);

    // Test 2: reset during active matrix generation.
    pid=0;
    sklen=32;

    for (i=0;i<32;i=i+1)
        seed[i]=i;

    launch();
    feed_seed();

    wait(
        dut.state==6 &&
        dut.sample_busy &&
        dut.vec_busy
    );

    repeat(20) @(negedge clk);

    rst_n=0;

    repeat(4) @(negedge clk);

    if (busy ||
        out_valid ||
        dut.locked ||
        dut.vec_busy)
        fail("reset failed");

    rst_n=1;

    $display("PASS reset during matrix generation");

    // Test 3: actual C-reference keypairs.
    fd=$fopen(
        "tb/system/vectors/keygen.txt","r"
    );

    if (!fd)
        fail("missing vectors");

    rc=$fscanf(fd,"%d",jobs);

    if (rc!=1 || jobs!=36)
        fail("bad case count");

    for (job_id=0;job_id<jobs;job_id=job_id+1) begin

        rc=$fscanf(
            fd,"%d %d %d",
            pid,sklen,pklen
        );

        if (rc!=3 ||
            pid!=job_id/2 ||
            sklen>64 ||
            sklen+pklen>217)
            fail("bad header");

        for (i=0;i<sklen;i=i+1) begin

            rc=$fscanf(fd,"%h",seed[i]);

            if (rc!=1)
                fail("bad seed");

            expected[i]=seed[i];
        end

        for (i=sklen;i<sklen+pklen;i=i+1) begin

            rc=$fscanf(fd,"%h",expected[i]);

            if (rc!=1)
                fail("bad public key");
        end

        run_job();
    end

    $fclose(fd);

    $display(
        "PASS 18/18 profiles, 36/36 actual C-reference keypairs"
    );

    $display(
        "PASS input_bytes=%0d output_bytes=%0d output_stalls=%0d",
        total_in,total_out,total_stalls
    );

    $display(
        "PASS P5.3 CROSS KeyGen end-to-end regression"
    );

    $finish;
end

initial begin
    #200000000;
    fail("global timeout");
end

endmodule
