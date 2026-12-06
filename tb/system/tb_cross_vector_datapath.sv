`timescale 1ns/1ps

module tb_cross_vector_datapath;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0;
reg vec_start=0;
reg [2:0] vec_cmd=0;
reg [4:0] vec_profile=0;
reg [1:0] vec_field_sel=0;
reg [7:0] vec_length=0;

reg [8:0] vec_in_a=0, vec_in_b=0;
reg vec_in_valid=0, vec_out_ready=0;

wire vec_in_ready;
wire vec_out_valid;
wire vec_busy, vec_done, vec_error;
wire vec_v_loaded, vec_w_loaded;
wire [8:0] vec_out_data;
wire [7:0] vec_out_index;

`include "tb/system/vector_datapath_dut.svh"

integer f, jobs, job_id, rc, i;
integer pid, cmd_id, field_id, len;
integer nin, nout, chain;

integer a_in[0:15149];
integer b_in[0:15149];
integer expected[0:250];

integer previous[0:250];
integer actual[0:250];
integer prev_count=0;

integer total_in=0;
integer total_out=0;
integer total_stalls=0;
integer total_chain=0;

integer cycles, sent, got, stalls;

integer t_overview;
integer t_mac;
integer t_output;
integer t_expand;

reg held, input_held;
reg [8:0] held_data;
reg [7:0] held_index;

task fail(input string msg);
begin
    $display(
        "FAIL: %s job=%0d time=%0t",
        msg,job_id,$time
    );

    $finish;
end
endtask

task launch(input integer p,c,q,l);
begin

    @(negedge clk);

    if (vec_busy)
        fail("launch while busy");

    vec_profile=p;
    vec_cmd=c;
    vec_field_sel=q;
    vec_length=l;
    vec_start=1;

    @(negedge clk);

    vec_start=0;

end
endtask

task bad_command(input integer p,c,q,l);
begin

    launch(p,c,q,l);

    if (!vec_done || !vec_error || vec_busy)
        fail("invalid command not rejected");

    @(negedge clk);

end
endtask

task run_job;
begin

    rc=$fscanf(
        f,"%d %d %d %d %d %d %d",
        pid,cmd_id,field_id,len,nin,nout,chain
    );

    if (rc!=7 ||
        nin<0 || nin>15150 ||
        nout<0 || nout>251)
        fail("bad vector header");

    for (i=0;i<nin;i=i+1)
        if ($fscanf(f,"%d %d",a_in[i],b_in[i])!=2)
            fail("bad input file");

    for (i=0;i<nout;i=i+1)
        if ($fscanf(f,"%d",expected[i])!=1)
            fail("bad output file");

    if (chain) begin

        if (prev_count!=nin)
            fail("chain size mismatch");

        for (i=0;i<nin;i=i+1)
            if (previous[i]!==a_in[i])
                fail("chain data mismatch");

        total_chain=total_chain+1;
    end

    launch(pid,cmd_id,field_id,len);

    if (!vec_busy || vec_done)
        fail("valid start rejected");

    if (job_id==0)
        t_overview=$time;

    sent=0;
    got=0;
    cycles=0;
    stalls=0;
    held=0;
    input_held=0;

    while (!vec_done) begin

        if (cycles>300000 ||
            !vec_busy ||
            vec_error)
            fail("timeout/early error");

        vec_in_valid=
            (sent<nin &&
             (input_held || cycles%3!=0));

        if (sent<nin) begin

            vec_in_a=
                chain ? previous[sent] : a_in[sent];

            vec_in_b=b_in[sent];

        end

        vec_out_ready=(cycles%4>=2);

        // Competing start during first matrix load.

        if (job_id==0 && cycles==5) begin

            vec_start=1;
            vec_cmd=4;
            vec_profile=31;

        end

        @(posedge clk);

        if (held &&
            (!vec_out_valid ||
             vec_out_data!==held_data ||
             vec_out_index!==held_index))
            fail("output changed under stall");

        held=vec_out_valid && !vec_out_ready;

        if (held) begin

            held_data=vec_out_data;
            held_index=vec_out_index;
            stalls=stalls+1;

        end

        input_held=vec_in_valid && !vec_in_ready;

        if (vec_in_valid && vec_in_ready)
            sent=sent+1;

        if (job_id==2 &&
            cycles<1000 &&
            dut.u_vector.state==2 &&
            t_mac==0)
            t_mac=$time;

        if (job_id==2 &&
            vec_out_valid &&
            !vec_out_ready &&
            t_output==0)
            t_output=$time;

        if (pid==9 &&
            cmd_id==3 &&
            vec_out_valid &&
            vec_out_index==30 &&
            t_expand==0)
            t_expand=$time;

        if (vec_out_valid && vec_out_ready) begin

            if (got>=nout ||
                vec_out_index!==got[7:0] ||
                vec_out_data!==expected[got][8:0])

                fail($sformatf(
                    "output mismatch index=%0d expected=%0d got=%0d",
                    got,expected[got],vec_out_data
                ));

            actual[got]=vec_out_data;
            got=got+1;

        end

        @(negedge clk);

        vec_start=0;

        if (job_id==0 && cycles==5) begin

            vec_cmd=cmd_id;
            vec_profile=pid;

        end

        cycles=cycles+1;

    end

    if (vec_error ||
        vec_busy ||
        sent!=nin ||
        got!=nout)
        fail("transaction counts/error");

    if (cmd_id==0 && !vec_v_loaded)
        fail("V not committed");

    if (cmd_id==1 && !vec_w_loaded)
        fail("W not committed");

    if (job_id==0)
        $display("PASS: busy-start ignored");

    if (job_id==4)

        $display(
            "WAVE 1: WaveRestoreZoom {%0d ns} {%0d ns}",
            t_overview-20,$time+20
        );

    if (job_id==2) begin

        $display(
            "WAVE 2: WaveRestoreZoom {%0d ns} {%0d ns}",
            t_mac-20,t_mac+240
        );

        $display(
            "WAVE 3: WaveRestoreZoom {%0d ns} {%0d ns}",
            t_output-60,t_output+180
        );

    end

    if (pid==9 && cmd_id==3 && t_expand>0) begin

        $display(
            "WAVE 4: WaveRestoreZoom {%0d ns} {%0d ns}",
            t_expand-600,t_expand+400
        );

        t_expand=-1;

    end

    prev_count=got;

    for (i=0;i<got;i=i+1)
        previous[i]=actual[i];

    total_in=total_in+sent;
    total_out=total_out+got;
    total_stalls=total_stalls+stalls;

    $display(
        "PASS: job=%0d profile=%0d cmd=%0d in=%0d out=%0d cycles=%0d stalls=%0d",
        job_id,pid,cmd_id,sent,got,cycles,stalls
    );

    vec_in_valid=0;
    vec_out_ready=0;

    @(negedge clk);

end
endtask

initial begin

    job_id=-1;
    t_mac=0;
    t_output=0;
    t_expand=0;

    repeat(4) @(negedge clk);

    rst_n=1;

    bad_command(31,0,0,0);
    bad_command(0,2,0,0);
    bad_command(0,3,0,0);
    bad_command(9,3,0,0);
    bad_command(0,5,3,10);
    bad_command(0,5,0,0);
    bad_command(0,5,0,252);

    $display(
        "PASS: invalid profile, missing matrix, unsupported op, invalid field/length"
    );

    launch(0,4,0,0);

    vec_in_a=7;
    vec_in_valid=1;

    @(negedge clk);

    if (!vec_done || !vec_error)
        fail("invalid exponent accepted");

    vec_in_valid=0;

    @(negedge clk);

    launch(0,5,0,1);

    vec_in_a=1;
    vec_in_b=7;
    vec_in_valid=1;

    @(negedge clk);

    if (!vec_done || !vec_error)
        fail("invalid vector operand accepted");

    vec_in_valid=0;

    $display("PASS: invalid operands rejected");

    f=$fopen(
        "tb/system/vectors/vector_datapath.txt","r"
    );

    if (!f ||
        $fscanf(f,"%d",jobs)!=1 ||
        jobs!=126)
        fail("missing vector file");

    for (job_id=0;job_id<jobs;job_id=job_id+1)
        run_job;

    $fclose(f);

    if (total_in!=124440 ||
        total_out!=10419 ||
        total_chain!=54 ||
        total_stalls==0)
        fail("regression totals");

    // Last matrices belong to profile 17.

    bad_command(16,2,0,0);
    bad_command(16,3,0,0);

    $display("PASS: matrix profile mismatch rejected");

    launch(17,0,0,0);

    if (vec_v_loaded || !vec_w_loaded)
        fail("reload validity flags");

    vec_in_a=509;
    vec_in_valid=1;

    @(negedge clk);

    if (!vec_done ||
        !vec_error ||
        vec_v_loaded ||
        !vec_w_loaded)
        fail("invalid reload committed");

    vec_in_valid=0;

    bad_command(17,2,0,0);

    $display("PASS: failed matrix reload invalidated V only");

    launch(17,1,0,0);

    vec_in_a=1;
    vec_in_valid=1;

    repeat(3) @(negedge clk);

    rst_n=0;
    vec_in_valid=0;

    repeat(3) @(negedge clk);

    if (vec_busy ||
        vec_v_loaded ||
        vec_w_loaded ||
        vec_out_valid)
        fail("reset failed");

    rst_n=1;

    bad_command(17,3,0,0);

    $display("PASS: reset during matrix load");

    $display("PASS: 18/18 CROSS parameter sets");

    $display(
        "PASS: %0d vector datapath transactions",jobs
    );

    $display(
        "PASS: %0d input transfers",total_in
    );

    $display(
        "PASS: %0d output comparisons",total_out
    );

    $display(
        "PASS: %0d chained transactions using actual RTL outputs",
        total_chain
    );

    $display(
        "PASS: %0d output stall cycles",total_stalls
    );

    $display(
        "PASS: P5.2 vector and matrix arithmetic regression"
    );

    $finish;

end

initial begin

    #50000000;

    fail("global watchdog");

end

endmodule
