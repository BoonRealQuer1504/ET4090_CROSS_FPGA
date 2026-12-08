`timescale 1ns/1ps
module tb_cross_verify_frontend;
reg clk=0;
always #5 clk=~clk;
reg rst_n=0,start=0;
reg [4:0] profile=0;
reg [15:0] pk_len=0,message_len=0;
reg [16:0] signature_len=0;
reg [7:0] in_data=0;
reg in_valid=0,in_last=0,field_ready=0,out_ready=0;
wire in_ready,busy,done,error,field_valid,field_last,out_valid;
wire [7:0] field_data;
wire [3:0] field_kind;
wire [15:0] field_index,out_index;
wire [9:0] field_response;
wire [8:0] out_data;
wire [1:0] out_kind;
cross_verify_frontend dut(.*);

reg [7:0] packet[0:140999];
reg [8:0] expected[0:1791];
integer f,g,i,j,n,m,cid,pid,ci,kl,ml,sg,nt,b,t,w,nv,v,am;
integer p2,c2,tar,ofs,xr,verdict,rc;
integer transactions=0,bytes_total=0,values_total=0;

task launch(input integer p,k,l,s);
begin
    @(negedge clk);
    profile=p; pk_len=k; message_len=l; signature_len=s;
    start=1; in_valid=0; in_last=0; field_ready=0; out_ready=0;
    @(negedge clk); start=0;
end
endtask

task expect_error;
integer c;
begin
    c=0;
    while(!done) begin
        @(negedge clk); c=c+1;
        if(c>20) $fatal(1,"FAIL error timeout");
    end
    if(!error || busy) $fatal(1,"FAIL expected error");
    in_valid=0; in_last=0;
end
endtask

function [7:0] pkt(input integer pos);
integer src;
begin
    src=pos;
    if(v==5 && pos>=kl) src=pos+ml;
    pkt=packet[src];
    if((v==1 && pos==kl) ||
       (v>=2 && v<=4 && pos==kl+am+(v-2)*b))
        pkt=pkt^8'h01;
end
endfunction

task run_case(input bit missing_last);
integer ii,fi,oi,cyc,len,num,k,x,weight,fs,os;
reg ih,fh,oh,take_i,take_f,take_o;
reg [38:0] prev_f;
reg [26:0] prev_o;
begin
    launch(pid,kl,am,sg);
    ii=0;fi=0;oi=0;cyc=0;weight=0;fs=0;os=0;
    ih=0;fh=0;oh=0;len=kl+am+sg;num=2*b+2*t;
    while(!done) begin
        if(!ih) begin
            in_valid=(ii<len) && (cyc%7!=2);
            if(ii<len)in_data=pkt(ii);
            in_last=(ii==len-1) && !missing_last;
        end
        field_ready=(cyc%5!=1)&&(cyc%11!=3);
        out_ready=(cyc%7!=1)&&(cyc%13!=5);
        start=(cyc==7);
        if(start)begin
            profile=31;pk_len=0;
            message_len=65535;signature_len=0;
        end

        @(posedge clk);
        take_i=in_valid && in_ready;
        take_f=field_valid && field_ready;
        take_o=out_valid && out_ready;

        if(fh && (!field_valid ||
           {field_data,field_kind,field_index,field_response,field_last}!==prev_f))
            $fatal(1,"FAIL field hold");

        if(oh && (!out_valid ||
           {out_data,out_kind,out_index}!==prev_o))
            $fatal(1,"FAIL challenge hold");

        if(field_valid) begin
            if(fi>=len || field_data!==pkt(fi) ||
               field_last!==(fi==len-1))
                $fatal(1,"FAIL forwarded byte case=%0d variant=%0d offset=%0d",cid,v,fi);
            if(fi>=kl && fi<kl+am &&
               (field_kind!==4'd2 || field_index!==(fi-kl)))
                $fatal(1,"FAIL message tag");
        end

        if(out_valid) begin
            if(fi!=len || missing_last || oi>=num)
                $fatal(1,"FAIL premature/excess challenge output");

            if(oi<b)begin k=0;x=oi;end
            else if(oi<2*b)begin k=1;x=oi-b;end
            else if(oi<2*b+t)begin k=2;x=oi-2*b;end
            else begin k=3;x=oi-2*b-t;end

            if(out_kind!==k[1:0] || out_index!==x[15:0] ||
                out_data!==expected[oi])
                $fatal(1,"FAIL challenge case=%0d variant=%0d kind=%0d idx=%0d exp=%0d got=%0d",
                       cid,v,k,x,expected[oi],out_data);

            if(k==3 && take_o && out_data==1)
                weight=weight+1;
        end

        ih=in_valid&&!in_ready;
        fh=field_valid&&!field_ready;
        oh=out_valid&&!out_ready;
        prev_f={field_data,field_kind,field_index,field_response,field_last};
        prev_o={out_data,out_kind,out_index};
        if(fh)fs=fs+1;
        if(oh)os=os+1;
        if(take_i)ii=ii+1;
        if(take_f)fi=fi+1;
        if(take_o)oi=oi+1;
        cyc=cyc+1;

        #1;
        if(cyc>8*len+300000)
            $fatal(1,"FAIL frontend timeout");

        if(done)begin
            if(busy || error!==missing_last || ii!=len ||
               fi!=len-missing_last || oi!=(missing_last?0:num) ||
               (!missing_last && weight!=w))
                $fatal(1,"FAIL completion case=%0d err=%b ii=%0d fi=%0d oi=%0d weight=%0d",
                       cid,error,ii,fi,oi,weight);
        end
        @(negedge clk);
    end
    start=0;in_valid=0;in_last=0;
    if(!missing_last)begin
        transactions=transactions+1;
        bytes_total=bytes_total+fi;
        values_total=values_total+oi;
        $display("PASS case=%0d profile=%0d variant=%0d in=%0d values=%0d weight=%0d cycles=%0d field_stalls=%0d challenge_stalls=%0d",
            cid,pid,v,fi,oi,weight,cyc,fs,os);
    end
end
endtask

initial begin
    repeat(3)@(negedge clk);rst_n=1;

    launch(31,77,32,18432);expect_error();
    launch(0,76,32,18432);expect_error();
    launch(0,77,65534,18432);expect_error();
    launch(0,77,32,18431);expect_error();
    $display("PASS malformed headers rejected");

    launch(0,77,32,18432);
    in_valid=1;in_last=1;field_ready=0;expect_error();
    $display("PASS early last rejected");

    launch(0,77,32,18432);in_valid=1;in_data=8'h55;
    repeat(4)@(negedge clk);
    if(!busy || !field_valid || in_ready)
        $fatal(1,"FAIL reset setup");

    rst_n=0;in_valid=0;
    repeat(3)@(negedge clk);rst_n=1;
    if(busy || done || error || field_valid || out_valid)
        $fatal(1,"FAIL reset");
    $display("PASS reset during field stall");

    f=$fopen("tb/system/vectors/verify_reference.txt","r");
    g=$fopen("tb/system/vectors/verify_frontend.txt","r");

    if(!f || !g || $fscanf(f,"%d",n)!=1 || n!=36 ||
       $fscanf(g,"%d",m)!=1 || m!=36)
        $fatal(1,"FAIL corpus");

    for(cid=0;cid<n;cid=cid+1)begin
        rc=$fscanf(f,"%d %d %d %d %d %d",pid,ci,kl,ml,sg,nt);
        if(rc!=6 || pid!=cid/2 || ci!=cid%2 || nt!=11 ||
           kl+ml+sg>141000)
            $fatal(1,"FAIL reference header");

        for(i=0;i<kl+ml+sg;i=i+1)
            if($fscanf(f,"%h",packet[i])!=1)
                $fatal(1,"FAIL packet");

        for(i=0;i<nt;i=i+1)
            if($fscanf(f,"%d %d %d %d",tar,ofs,xr,verdict)!=4)
                $fatal(1,"FAIL mutation record");

        rc=$fscanf(g,"%d %d %d %d %d %d",p2,c2,nv,b,t,w);
        if(rc!=6 || p2!=pid || c2!=ci ||
           nv!=((cid==0||cid==18)?6:1) || 2*b+2*t>1792)
            $fatal(1,"FAIL challenge header");

        for(j=0;j<nv;j=j+1)begin
            if($fscanf(g,"%d %d",v,am)!=2 || v!=j ||
               am!=((v==5)?0:ml))
                $fatal(1,"FAIL variant");

            for(i=0;i<2*b+2*t;i=i+1)
                if($fscanf(g,"%h",expected[i])!=1)
                    $fatal(1,"FAIL challenge vector");

            if(cid==0 && v==0)begin
                run_case(1);
                $display("PASS missing final last rejected");
            end
            run_case(0);
        end
    end

    $fclose(f);$fclose(g);
    if(transactions!=46)$fatal(1,"FAIL transaction count");

    $display("PASS busy start ignored; both output streams checked under backpressure");
    $display("PASS transactions=%0d bytes=%0d values=%0d",
             transactions,bytes_total,values_total);
    $display("PASS P5.5.2b CROSS Verify challenge frontend regression");
    $finish;
end
endmodule
