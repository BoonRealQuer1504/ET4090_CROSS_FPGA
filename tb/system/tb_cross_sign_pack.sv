`timescale 1ns/1ps

module tb_cross_sign_pack;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0;
reg [4:0] profile=0;
reg [7:0] in_data=0;
reg in_valid=0,out_ready=0;

wire in_ready,out_valid,busy,done,error;
wire [7:0] out_data;
wire [2:0] out_kind;
wire [16:0] out_index;

cross_sign_pack dut(.*);

reg [7:0] inp[0:470239],expected[0:74589];

integer f,rc,cases,cid,pid,ci,t,w,b,pb,vp,pl,ql,ni,no;
integer i,ii,oi,cycles,stalls;
integer total_in,total_out,total_t,total_stalls;
integer prefix_len,cmt_end,kind_seen[0:7],k;

reg hold_in,hold_out;
reg [27:0] held;
reg wave_only;

task reset_dut;
begin
    @(negedge clk);

    rst_n=0;
    start=0;
    in_valid=0;
    out_ready=0;

    repeat(3) @(negedge clk);

    rst_n=1;
end
endtask

task launch(input integer p);
begin
    @(negedge clk);
    profile=p;
    start=1;

    @(posedge clk);
    #1;

    @(negedge clk);
    start=0;
end
endtask

task feed(input [7:0] x);
begin
    in_valid=1;
    in_data=x;
    out_ready=1;

    @(posedge clk);

    if(!in_ready)
        $fatal(1,"FAIL directed input not ready");

    #1;

    @(negedge clk);
    in_valid=0;
end
endtask

function integer expected_kind(input integer a);

integer q;

begin

    if(a<b)
        expected_kind=0;
    else if(a<2*b)
        expected_kind=1;
    else if(a<3*b)
        expected_kind=2;
    else if(a<3*b+pl)
        expected_kind=3;
    else if(a<prefix_len)
        expected_kind=4;
    else if(a<cmt_end)
        expected_kind=5;
    else begin
        q=(a-cmt_end)%(pb+vp);
        expected_kind=(q<pb)?6:7;
    end

end
endfunction

initial begin

    wave_only=$test$plusargs("WAVE_ONLY");

    reset_dut();

    // Invalid profile.

    launch(31);

    if(!done || !error || busy)
        $fatal(1,"FAIL invalid profile");

    // Invalid challenge bit.

    launch(0);
    feed(2);

    if(!done || !error || busy)
        $fatal(1,"FAIL invalid challenge bit");

    // Incorrect challenge weight.

    launch(0);

    for(i=0;i<157;i=i+1)
        feed(0);

    if(!done || !error || busy)
        $fatal(1,"FAIL invalid weight");

    $display(
        "PASS invalid profile, challenge bit and weight rejected"
    );

    // Reset during mask loading.

    launch(0);
    feed(1);

    reset_dut();

    if(busy || done || error || out_valid)
        $fatal(1,"FAIL reset");

    $display("PASS reset during mask load");

    f=$fopen("tb/system/vectors/sign_pack.txt","r");

    if(!f)
        $fatal(1,"FAIL open vectors");

    rc=$fscanf(f,"%d",cases);

    if(rc!=1 || cases!=36)
        $fatal(1,"FAIL header");

    total_in=0;
    total_out=0;
    total_t=0;
    total_stalls=0;

    for(cid=0;cid<(wave_only?1:cases);cid=cid+1) begin

        rc=$fscanf(
            f,"%d %d %d %d %d %d %d %d %d %d %d",
            pid,ci,t,w,b,pb,vp,pl,ql,ni,no
        );

        if(rc!=11 || pid!=cid/2 || ci!=cid%2 ||
           ni>470240 || no>74590)
            $fatal(1,"FAIL case header");

        for(i=0;i<ni;i=i+1)
            if($fscanf(f,"%h",inp[i])!=1)
                $fatal(1,"FAIL input file");

        for(i=0;i<no;i=i+1)
            if($fscanf(f,"%h",expected[i])!=1)
                $fatal(1,"FAIL expected file");

        prefix_len=3*b+pl+ql;
        cmt_end=prefix_len+(t-w)*b;

        // Directed invalid exponent test.

        if(cid==0) begin

            launch(pid);

            ii=0;
            cycles=0;

            while(!done) begin

                in_valid=1;
                out_ready=1;

                in_data=(ii==t+prefix_len+t*b+pb)?
                    8'hff:inp[ii];

                @(posedge clk);

                if(in_ready)
                    ii=ii+1;

                #1;

                if(cycles>100000)
                    $fatal(1,"FAIL bad exponent timeout");

                cycles=cycles+1;

                @(negedge clk);

            end

            if(!error || busy ||
               ii!=t+prefix_len+t*b+pb+1)
                $fatal(1,"FAIL bad exponent");

            in_valid=0;
            out_ready=0;

            $display("PASS invalid exponent rejected");

        end

        // Byte-exact normal transaction.

        launch(pid);

        ii=0;
        oi=0;
        cycles=0;
        stalls=0;
        hold_in=0;
        hold_out=0;

        for(k=0;k<8;k=k+1)
            kind_seen[k]=0;

        while(!done) begin

            if(!hold_in) begin
                in_valid=(ii<ni && cycles%13!=3);
                in_data=ii<ni ? inp[ii]:0;
            end

            out_ready=(cycles%7>=2);

            // Start and profile changes while busy are ignored.

            start=(cycles==3);

            if(start)
                profile=31;

            @(posedge clk);

            // Output must remain stable under backpressure.

            if(hold_out &&
               (!out_valid ||
                {out_kind,out_index,out_data}!==held))

                $fatal(
                    1,"FAIL output stall case=%0d byte=%0d",
                    cid,oi
                );

            if(out_valid && out_ready) begin

                if(oi>=no ||
                   out_index!==oi[16:0] ||
                   out_data!==expected[oi] ||
                   out_kind!==expected_kind(oi))

                    $fatal(
                        1,
                        "FAIL case=%0d index=%0d got=%02x kind=%0d expected=%02x kind=%0d",
                        cid,oi,out_data,out_kind,
                        expected[oi],expected_kind(oi)
                    );

                kind_seen[out_kind]=kind_seen[out_kind]+1;

                oi=oi+1;

            end

            hold_out=out_valid && !out_ready;

            if(hold_out) begin
                held={out_kind,out_index,out_data};
                stalls=stalls+1;
            end

            hold_in=in_valid && !in_ready;

            if(in_valid && in_ready)
                ii=ii+1;

            cycles=cycles+1;

            #1;

            if(error || cycles>3000000)
                $fatal(1,"FAIL case=%0d timeout/error",cid);

            @(negedge clk);

        end

        in_valid=0;
        out_ready=0;
        start=0;

        if(ii!=ni || oi!=no || busy ||
           kind_seen[0]!=b ||
           kind_seen[1]!=b ||
           kind_seen[2]!=b ||
           kind_seen[3]!=pl ||
           kind_seen[4]!=ql ||
           kind_seen[5]!=(t-w)*b ||
           kind_seen[6]!=(t-w)*pb ||
           kind_seen[7]!=(t-w)*vp ||
           stalls==0)

            $fatal(1,"FAIL case=%0d counts",cid);

        $display(
            "PASS case=%0d profile=%0d rounds=%0d responses=%0d in=%0d out=%0d cycles=%0d stalls=%0d",
            cid,pid,t,t-w,ii,oi,cycles,stalls
        );

        total_t=total_t+t;
        total_in=total_in+ii;
        total_out=total_out+oi;
        total_stalls=total_stalls+stalls;

    end

    $fclose(f);

    if(wave_only)
        $display("PASS waveform case 0");
    else begin

        $display("PASS busy start ignored");
        $display("PASS 18/18 profiles, 36/36 full signature transactions");

        $display(
            "PASS rounds=%0d inputs=%0d signature_bytes=%0d stalls=%0d",
            total_t,total_in,total_out,total_stalls
        );

        $display(
            "PASS P5.4.7 CROSS signature packing regression"
        );

    end

    $finish;

end

endmodule
