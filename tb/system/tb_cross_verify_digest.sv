`timescale 1ns/1ps

module tb_cross_verify_digest;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0;
reg checks_ok=0;
reg in_valid=0,out_ready=0;

reg [4:0] profile=0;
reg [15:0] in_data=0;

wire in_ready,out_valid,busy;
wire done,error,verified;
wire match_cmt,match_chall2;

wire [1:0] out_kind;
wire [7:0] out_index,out_data;

cross_verify_digest dut(.*);

// Largest profile requires 262336 input elements.

reg [15:0] inp[0:299999];
reg [7:0] gold[0:191];

integer f,n,j,i,rc;
integer cid,pid,v,prior,B;
integer ni,no,err,ok,mc,md,hc;

integer good=0;
integer bad=0;
integer malformed=0;

integer total_in=0;
integer total_out=0;
integer total_hash=0;


task launch(input integer p,prior_flag);
begin

    @(negedge clk);

    profile=p;
    checks_ok=prior_flag;

    start=1;
    in_valid=0;
    out_ready=0;

    @(negedge clk);

    start=0;
end
endtask


task run_case;

integer ii,oi,cyc,h,stalls;

reg ih,oh,ti,to_;
reg [17:0] held;

begin

    launch(pid,prior);

    ii=0;
    oi=0;
    cyc=0;
    h=0;
    stalls=0;

    ih=0;
    oh=0;

    while(!done) begin

        // Input backpressure.

        if(!ih) begin

            in_valid=(ii<ni && cyc%7!=2);

            if(ii<ni)
                in_data=inp[ii];
        end

        // Output backpressure.

        out_ready=(cyc%5>=2 && cyc%11!=3);

        // Start must be ignored while busy.

        start=(cyc==12);

        if(start) begin

            profile=31;
            checks_ok=0;
        end

        @(posedge clk);

        ti=in_valid && in_ready;
        to_=out_valid && out_ready;

        if(dut.xof_start)
            h=h+1;

        // Output must remain stable during stalls.

        if(oh &&
           (!out_valid ||
            {out_kind,out_index,out_data}!==held))

            $fatal(1,"FAIL output stability");

        // Check all digest bytes and output ordering.

        if(out_valid) begin

            if(oi>=no ||
               {30'd0,out_kind}!==(oi/B) ||
               {24'd0,out_index}!==(oi%B) ||
               out_data!==gold[oi])

                $fatal(
                    1,
                    "FAIL digest case=%0d variant=%0d index=%0d got=%02x expected=%02x",
                    cid,v,oi,out_data,gold[oi]
                );
        end

        ih=in_valid && !in_ready;
        oh=out_valid && !out_ready;

        held={out_kind,out_index,out_data};

        if(oh)
            stalls=stalls+1;

        if(ti)
            ii=ii+1;

        if(to_)
            oi=oi+1;

        cyc=cyc+1;

        #1;

        if(cyc>3000000)
            $fatal(1,"FAIL timeout");

        // Check final verification decision.

        if(done &&
           (busy ||
            error!==err[0] ||
            verified!==ok[0] ||
            match_cmt!==mc[0] ||
            match_chall2!==md[0] ||
            ii!=ni ||
            oi!=no ||
            h!=hc))

            $fatal(
                1,
                "FAIL final case=%0d variant=%0d i=%0d/%0d o=%0d/%0d error=%b verified=%b match=%b%b hashes=%0d/%0d",
                cid,v,ii,ni,oi,no,error,
                verified,match_cmt,match_chall2,h,hc
            );

        @(negedge clk);
    end

    start=0;
    in_valid=0;
    out_ready=0;

    if(err)
        malformed=malformed+1;

    else if(ok)
        good=good+1;

    else
        bad=bad+1;

    total_in=total_in+ii;
    total_out=total_out+oi;
    total_hash=total_hash+h;

    $display(
        "PASS case=%0d profile=%0d variant=%0d prior=%0d b=%0d in=%0d out=%0d error=%0d verified=%0d mc=%0d md=%0d hashes=%0d cycles=%0d stalls=%0d",
        cid,pid,v,prior,B,ii,oi,err,ok,mc,md,h,cyc,stalls
    );
end
endtask


initial begin

    repeat(3) @(negedge clk);

    rst_n=1;

    // Invalid profile.

    launch(31,1);

    if(!done || !error || busy || verified)
        $fatal(1,"FAIL invalid profile");

    $display("PASS invalid profile rejected");

    // Reset during header loading.

    launch(0,1);

    wait(in_ready);

    @(negedge clk);

    in_data=16'h0034;
    in_valid=1;

    @(negedge clk);

    in_valid=0;
    rst_n=0;

    repeat(3) @(negedge clk);

    rst_n=1;

    #1;

    if(busy || done || error ||
       verified || out_valid || in_ready)

        $fatal(1,"FAIL reset");

    $display("PASS reset during header");


    // Full regression corpus.

    f=$fopen(
        "tb/system/vectors/verify_digest.txt","r"
    );

    if(!f ||
       $fscanf(f,"%d",n)!=1 ||
       n!=56)

        $fatal(1,"FAIL corpus");

    for(j=0;j<n;j=j+1) begin

        rc=$fscanf(
            f,"%d %d %d %d %d %d %d %d %d %d %d %d",
            cid,pid,v,prior,B,ni,no,err,ok,mc,md,hc
        );

        if(rc!=12 ||
           pid!=cid/2 ||
           ni>300000 ||
           no>192 ||
           !(B==32 || B==48 || B==64))

            $fatal(1,"FAIL header");

        for(i=0;i<ni;i=i+1)

            if($fscanf(f,"%h",inp[i])!=1)
                $fatal(1,"FAIL input");

        for(i=0;i<no;i=i+1)

            if($fscanf(f,"%h",gold[i])!=1)
                $fatal(1,"FAIL golden");

        run_case();
    end

    $fclose(f);

    if(good!=36 || bad!=14 || malformed!=6)
        $fatal(1,"FAIL counts");

    $display(
        "PASS busy start ignored; digest order and backpressure checked"
    );

    $display(
        "PASS transactions=%0d verified=%0d rejected=%0d malformed=%0d in=%0d out=%0d hashes=%0d",
        n,good,bad,malformed,total_in,total_out,total_hash
    );

    $display(
        "PASS P5.5.6 CROSS Verify digest recomputation regression"
    );

    $finish;
end

endmodule
