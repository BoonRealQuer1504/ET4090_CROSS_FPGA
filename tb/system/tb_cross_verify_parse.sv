`timescale 1ns/1ps

module tb_cross_verify_parse;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0;
reg [4:0] profile=0;

reg [15:0] pk_len=0,message_len=0;
reg [16:0] signature_len=0;

reg [7:0] in_data=0;
reg in_valid=0,in_last=0,out_ready=0;

wire in_ready,busy,done,error,out_valid,out_last;
wire [7:0] out_data;
wire [3:0] out_kind;
wire [15:0] out_index;
wire [9:0] out_response;

cross_verify_parse dut(.*);

integer pk[0:17],b[0:17],t[0:17],w[0:17],pb[0:17];
integer vp[0:17],pl[0:17],ql[0:17],sl[0:17];

reg [7:0] packet[0:140999];

integer f,g,i,j,num,pid,ci,kl,ml,sg,nt,rc;
integer cases,cid,tar,ofs,xorval,exp;
integer total_bytes,total_stalls;
integer case_bytes,case_stalls;

task launch(input integer p,k,m,s);
begin
    @(negedge clk);

    profile=p;
    pk_len=k;
    message_len=m;
    signature_len=s;

    start=1;
    in_valid=0;
    in_last=0;
    out_ready=0;

    @(posedge clk); #1;
    @(negedge clk); start=0;
end
endtask

task bad_header(input integer p,k,m,s);
begin
    launch(p,k,m,s);

    if(!done || !error || busy || in_ready || out_valid)
        $fatal(1,
            "FAIL malformed header p=%0d k=%0d m=%0d s=%0d",
            p,k,m,s);
end
endtask

// Independent expected classification:
// absolute byte offsets rather than DUT FSM.

task classify(
    input integer pos,active_ml,
    output integer kind,rid,idx
);

integer a,r,bc,nr;

begin
    a=pos;
    bc=b[pid];
    nr=t[pid]-w[pid];
    rid=0;

    if(a<bc) begin
        kind=0;
        idx=a;

    end else if(a<kl) begin
        kind=1;
        idx=a-bc;

    end else if(a<kl+active_ml) begin
        kind=2;
        idx=a-kl;

    end else begin

        a=a-kl-active_ml;

        if(a<bc) begin
            kind=3;
            idx=a;

        end else if(a<2*bc) begin
            kind=4;
            idx=a-bc;

        end else if(a<3*bc) begin
            kind=5;
            idx=a-2*bc;

        end else if(a<3*bc+pl[pid]) begin
            kind=6;
            idx=a-3*bc;

        end else if(a<3*bc+pl[pid]+ql[pid]) begin
            kind=7;
            idx=a-3*bc-pl[pid];

        end else begin

            a=a-3*bc-pl[pid]-ql[pid];

            if(a<nr*bc) begin

                kind=8;
                rid=a/bc;
                idx=a%bc;

            end else begin

                a=a-nr*bc;

                rid=a/(pb[pid]+vp[pid]);
                r=a%(pb[pid]+vp[pid]);

                if(r<pb[pid]) begin
                    kind=9;
                    idx=r;
                end else begin
                    kind=10;
                    idx=r-pb[pid];
                end
            end
        end
    end
end
endtask

task run_case(
    input integer active_ml,
    input bit omit_last
);

integer ii,oi,cyc,len,k,r,x,src,stalls;
reg hold_in,hold_out,take_i,take_o,expected_last,bad;
reg [38:0] held;

begin
    launch(pid,kl,active_ml,sg);

    if(!busy || done || error)
        $fatal(1,"FAIL valid launch");

    ii=0;
    oi=0;
    cyc=0;
    stalls=0;
    hold_in=0;
    hold_out=0;

    len=kl+active_ml+sg;

    while(!done) begin

        // Maintain stable input under backpressure.

        if(!hold_in) begin

            in_valid=(ii<len) && ((cyc%7)!=2);

            src=ii;

            if(active_ml==0 && ii>=kl)
                src=ii+ml;

            if(ii<len)
                in_data=packet[src];

            in_last=(ii==len-1) && !omit_last;
        end

        out_ready=(cyc%5)!=1 && (cyc%11)!=3;

        // Verify busy start cannot replace transaction.

        start=(cyc==7);

        if(start) begin
            profile=31;
            pk_len=0;
            signature_len=0;
        end

        @(posedge clk);

        take_i=in_valid && in_ready;
        take_o=out_valid && out_ready;

        expected_last=(ii==len-1);
        bad=omit_last && expected_last && in_valid;

        if(out_valid !== (in_valid && !bad))
            $fatal(1,
                "FAIL valid case=%0d pos=%0d",cid,ii);

        if(hold_out && (!out_valid ||
            {out_data,out_kind,out_index,out_response,out_last}
            !==held))
            $fatal(1,"FAIL output changed under stall");

        if(out_valid) begin

            classify(ii,active_ml,k,r,x);

            src=ii;

            if(active_ml==0 && ii>=kl)
                src=ii+ml;

            if(out_data!==packet[src] ||
               out_kind!==k[3:0] ||
               out_response!==r[9:0] ||
               out_index!==x[15:0] ||
               out_last!==expected_last)

                $fatal(1,
                    "FAIL field case=%0d pos=%0d expected=%0d/%0d/%0d got=%0d/%0d/%0d",
                    cid,ii,k,r,x,
                    out_kind,out_response,out_index);
        end

        if(bad && (!take_i || take_o))
            $fatal(1,"FAIL missing last transfer");

        hold_in=in_valid && !in_ready;
        hold_out=out_valid && !out_ready;

        held={
            out_data,out_kind,out_index,
            out_response,out_last
        };

        if(hold_out) stalls=stalls+1;
        if(take_i) ii=ii+1;
        if(take_o) oi=oi+1;

        cyc=cyc+1;

        #1;

        if(cyc>4*len+100)
            $fatal(1,"FAIL timeout");

        if(done && (error!==omit_last ||
                   busy ||
                   ii!=len ||
                   oi!=len-omit_last))

            $fatal(1,
                "FAIL completion case=%0d in=%0d out=%0d err=%b",
                cid,ii,oi,error);

        @(negedge clk);
    end

    start=0;
    in_valid=0;
    in_last=0;
    out_ready=0;

    case_bytes=oi;
    case_stalls=stalls;
end
endtask

initial begin

    repeat(3) @(negedge clk);
    rst_n=1;

    f=$fopen(
        "tb/system/vectors/verify_parse_profiles.txt","r"
    );

    if(!f || $fscanf(f,"%d",num)!=1 || num!=18)
        $fatal(1,"FAIL profiles file");

    for(i=0;i<18;i=i+1) begin

        rc=$fscanf(f,
            "%d %d %d %d %d %d %d %d %d %d",
            j,pk[i],b[i],t[i],w[i],
            pb[i],vp[i],pl[i],ql[i],sl[i]);

        if(rc!=10 || j!=i)
            $fatal(1,"FAIL profile row");
    end

    $fclose(f);

    // Invalid profile and invalid lengths.

    bad_header(31,77,32,18432);

    for(i=0;i<18;i=i+1) begin
        bad_header(i,pk[i]-1,32,sl[i]);
        bad_header(i,pk[i]+1,32,sl[i]);
        bad_header(i,pk[i],32,sl[i]-1);
        bad_header(i,pk[i],32,sl[i]+1);
        bad_header(i,pk[i],65534,sl[i]);
    end

    $display(
        "PASS invalid profile and 90 invalid length headers"
    );

    // Early end-of-packet.

    launch(0,pk[0],32,sl[0]);

    in_valid=1;
    in_last=1;
    in_data=8'h12;
    out_ready=0;

    @(posedge clk);

    if(!in_ready || out_valid)
        $fatal(1,"FAIL early last transfer");

    #1;

    if(!done || !error || busy)
        $fatal(1,"FAIL early last completion");

    @(negedge clk);
    in_valid=0;
    in_last=0;

    $display("PASS early last rejected");

    // Reset under output backpressure.

    launch(0,pk[0],32,sl[0]);

    in_valid=1;
    in_data=8'h55;
    out_ready=0;

    @(posedge clk);

    if(!out_valid || in_ready)
        $fatal(1,"FAIL reset setup");

    @(negedge clk);
    rst_n=0;
    in_valid=0;

    repeat(3) @(negedge clk);
    rst_n=1;

    if(busy || done || error || out_valid)
        $fatal(1,"FAIL reset");

    $display("PASS reset during output stall");

    g=$fopen(
        "tb/system/vectors/verify_reference.txt","r"
    );

    if(!g || $fscanf(g,"%d",cases)!=1 || cases!=36)
        $fatal(1,"FAIL vectors");

    total_bytes=0;
    total_stalls=0;

    for(cid=0;cid<cases;cid=cid+1) begin

        rc=$fscanf(g,"%d %d %d %d %d %d",
                  pid,ci,kl,ml,sg,nt);

        if(rc!=6 ||
           pid!=cid/2 ||
           ci!=cid%2 ||
           nt!=11 ||
           kl!=pk[pid] ||
           sg!=sl[pid] ||
           kl+ml+sg>141000)

            $fatal(1,"FAIL reference header");

        for(i=0;i<kl+ml+sg;i=i+1)
            if($fscanf(g,"%h",packet[i])!=1)
                $fatal(1,"FAIL reference bytes");

        for(i=0;i<nt;i=i+1)
            if($fscanf(g,"%d %d %d %d",
               tar,ofs,xorval,exp)!=4)
                $fatal(1,"FAIL mutation record");

        if(cid==0) begin

            run_case(ml,1);

            $display(
                "PASS missing final last rejected"
            );

            run_case(0,0);

            $display(
                "PASS empty message framing"
            );

            packet[kl+ml]=packet[kl+ml]^8'h01;

            run_case(ml,0);

            packet[kl+ml]=packet[kl+ml]^8'h01;

            $display(
                "PASS altered bytes parsed structurally (not Verify)"
            );

        end

        run_case(ml,0);

        total_bytes=total_bytes+case_bytes;
        total_stalls=total_stalls+case_stalls;

        $display(
            "PASS case=%0d profile=%0d bytes=%0d stalls=%0d",
            cid,pid,case_bytes,case_stalls
        );

    end

    $fclose(g);

    $display(
        "PASS busy start ignored; all output fields and backpressure checked"
    );

    $display(
        "PASS cases=36 bytes=%0d stalls=%0d",
        total_bytes,total_stalls
    );

    $display(
        "PASS P5.5.2a CROSS Verify parser regression"
    );

    $finish;

end

endmodule
