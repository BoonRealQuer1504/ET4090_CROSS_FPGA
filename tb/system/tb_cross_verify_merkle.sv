`timescale 1ns/1ps

module tb_cross_verify_merkle;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0;
reg [4:0] profile=0;
reg [15:0] payload_words=0;
reg [31:0] in_data=0;
reg in_valid=0,out_ready=0;

wire in_ready,out_valid,busy,done,error;
wire [31:0] out_data;
wire [10:0] out_node,published_count;
wire [3:0] out_word;

cross_verify_merkle dut(.*);

reg [31:0] inp[0:8191],gold[0:8191];
reg [10:0] nodes[0:8191];
reg [3:0] indices[0:8191];

integer f,n,j,i,rc,cid,pid,variant;
integer pw,ni,no,err,pub,hashes;

integer good=0,bad=0;
integer total_in=0,total_out=0,total_hash=0;

task launch(input integer p,l);
begin
    @(negedge clk);
    profile=p;
    payload_words=l;
    start=1;
    in_valid=0;
    out_ready=0;

    @(negedge clk);
    start=0;
end
endtask


task reject_header(input integer p,l);
integer c;
begin
    launch(p,l);
    c=0;

    while(!done) begin

        if(in_ready || out_valid)
            $fatal(1,"FAIL header accepted");

        @(negedge clk);
        c=c+1;

        if(c>20)
            $fatal(1,"FAIL header timeout");
    end

    if(!error || busy)
        $fatal(1,"FAIL malformed header");
end
endtask


task run_case;

integer ii,oi,cyc,hc,stalls;
reg ih,oh,ti,to_;
reg [46:0] held;

begin
    launch(pid,pw);

    ii=0;
    oi=0;
    cyc=0;
    hc=0;
    stalls=0;
    ih=0;
    oh=0;

    while(!done) begin

        if(!ih) begin

            in_valid=(ii<ni && cyc%7!=2);

            if(ii<ni)
                in_data=inp[ii];
        end

        out_ready=(cyc%5>=2 && cyc%11!=3);

        // Inject an additional start while busy.

        start=(cyc==12);

        if(start) begin
            profile=31;
            payload_words=0;
        end

        @(posedge clk);

        ti=in_valid && in_ready;
        to_=out_valid && out_ready;

        if(dut.shake_start)
            hc=hc+1;

        if(oh &&
           (!out_valid ||
            {out_data,out_node,out_word}!==held))
            $fatal(1,"FAIL output changed under backpressure");

        if(out_valid) begin

            if(oi>=no ||
               out_node!==nodes[oi] ||
               out_word!==indices[oi] ||
               out_data!==gold[oi])

                $fatal(
                    1,
                    "FAIL root case=%0d variant=%0d index=%0d got=%08x expected=%08x",
                    cid,variant,oi,out_data,gold[oi]
                );
        end

        ih=in_valid && !in_ready;
        oh=out_valid && !out_ready;

        held={out_data,out_node,out_word};

        if(oh)
            stalls=stalls+1;

        if(ti)
            ii=ii+1;

        if(to_)
            oi=oi+1;

        cyc=cyc+1;

        #1;

        if(cyc>2000000)
            $fatal(
                1,
                "FAIL Merkle timeout case=%0d variant=%0d",
                cid,variant
            );

        if(done &&
           (busy ||
            error!==err[0] ||
            ii!=ni ||
            oi!=no ||
            published_count!==pub[10:0] ||
            hc!=hashes))

            $fatal(
                1,
                "FAIL totals case=%0d v=%0d ii=%0d/%0d oi=%0d/%0d err=%b/%0d pub=%0d/%0d hash=%0d/%0d",
                cid,variant,ii,ni,oi,no,
                error,err,published_count,pub,hc,hashes
            );

        @(negedge clk);
    end

    in_valid=0;
    out_ready=0;
    start=0;

    if(err)
        bad=bad+1;
    else
        good=good+1;

    total_in=total_in+ii;
    total_out=total_out+oi;
    total_hash=total_hash+hc;

    $display(
        "PASS case=%0d profile=%0d variant=%0d in=%0d out=%0d error=%0d published=%0d hashes=%0d cycles=%0d stalls=%0d",
        cid,pid,variant,ii,oi,err,
        published_count,hc,cyc,stalls
    );
end
endtask


initial begin

    repeat(3) @(negedge clk);
    rst_n=1;

    // Profile 0:
    // 82 proof slots * 32 bytes / 4 = 656 words.

    reject_header(31,656);
    reject_header(0,655);
    reject_header(0,657);

    $display("PASS malformed headers rejected");

    // Reset during challenge-mask loading.

    launch(0,656);

    wait(in_ready);

    @(negedge clk);
    in_data=32'd1;
    in_valid=1;

    @(negedge clk);
    rst_n=0;
    in_valid=0;

    repeat(3) @(negedge clk);
    rst_n=1;

    #1;

    if(busy || done || error || in_ready || out_valid)
        $fatal(1,"FAIL reset");

    $display("PASS reset during mask load");

    f=$fopen("tb/system/vectors/verify_merkle.txt","r");

    if(!f || $fscanf(f,"%d",n)!=1 || n<40)
        $fatal(1,"FAIL corpus");

    for(j=0;j<n;j=j+1) begin

        rc=$fscanf(
            f,"%d %d %d %d %d %d %d %d %d",
            cid,pid,variant,pw,ni,no,err,pub,hashes
        );

        if(rc!=9 || pid!=cid/2 ||
           ni>8192 || no>8192)
            $fatal(1,"FAIL vector header");

        for(i=0;i<ni;i=i+1)
            if($fscanf(f,"%h",inp[i])!=1)
                $fatal(1,"FAIL input vector");

        for(i=0;i<no;i=i+1)
            if($fscanf(
                f,"%d %d %h",
                nodes[i],indices[i],gold[i]
            )!=3)
                $fatal(1,"FAIL Merkle vector");

        run_case();
    end

    $fclose(f);

    if(good!=40 || bad!=n-good)
        $fatal(1,"FAIL counts");

    $display(
        "PASS busy start ignored; root words and backpressure checked"
    );

    $display(
        "PASS transactions=%0d accepted_structural=%0d rejected_structural=%0d in=%0d out=%0d hashes=%0d",
        n,good,bad,total_in,total_out,total_hash
    );

    $display(
        "PASS P5.5.5 CROSS Verify Merkle root reconstruction regression"
    );

    $finish;
end

endmodule
