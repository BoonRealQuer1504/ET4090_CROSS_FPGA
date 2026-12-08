`timescale 1ns/1ps

module tb_cross_sign_full;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0;
reg [4:0] profile=0;
reg [15:0] message_len=0;
reg [7:0] in_data=0;
reg in_valid=0,out_ready=0;

wire in_ready,out_valid,busy,done,error;
wire [7:0] out_data;
wire [2:0] out_kind;
wire [16:0] out_index;

wire mem_valid,mem_rready;
reg mem_rvalid=0;
wire [18:0] mem_addr;
wire [31:0] mem_wdata;
wire [3:0] mem_wstrb;
reg [31:0] mem_rdata=0;

// Behavioral memory; not inferred into FPGA BRAM.
reg [31:0] scratch[0:524287];

reg [1:0] delay_read=0;
reg [18:0] pending_addr;
reg [3:0] tick=0;

wire mem_ready=rst_n && !mem_rvalid
               && delay_read==0 && tick!=3;

cross_sign_full dut(.*);

integer lane;

always @(posedge clk) begin
    if(!rst_n) begin
        tick<=0;
        delay_read<=0;
        mem_rvalid<=0;
    end else begin
        tick<=tick+1'b1;

        if(mem_valid && mem_ready) begin
            if(mem_addr>=505896)
                $fatal(1,"FAIL scratch overflow %0d",mem_addr);

            if(mem_wstrb!=0) begin
                for(lane=0;lane<4;lane=lane+1)
                    if(mem_wstrb[lane])
                        scratch[mem_addr][8*lane+:8]
                            <=mem_wdata[8*lane+:8];
            end else begin
                pending_addr<=mem_addr;
                delay_read<=2;
            end
        end

        if(delay_read!=0) begin
            delay_read<=delay_read-1'b1;

            if(delay_read==1) begin
                mem_rdata<=scratch[pending_addr];
                mem_rvalid<=1;
            end
        end

        if(mem_rvalid && mem_rready)
            mem_rvalid<=0;
    end
end

integer f,rc,cases,cid,pid,ci,ml,ni,no;
integer i,ii,oi,cycles,stalls,reads,writes,mem_stalls;
integer selected_case,selected_profile,passed,total_bytes;

reg quick,has_case,has_profile;
reg [7:0] inp[0:65692],gold[0:74589];

reg hold_in,hold_out,hold_req;
reg [27:0] held_out;
reg [54:0] held_req;
reg [3:0] prev_stage;

task launch(input [4:0] p,input [15:0] len);
begin
    @(negedge clk);
    profile=p;message_len=len;start=1;
    @(posedge clk);#1;
    @(negedge clk);start=0;
end
endtask

task reset_dut;
begin
    @(negedge clk);
    rst_n=0;start=0;in_valid=0;out_ready=0;
    repeat(4) @(negedge clk);
    rst_n=1;
end
endtask

initial begin
    quick=$test$plusargs("QUICK");
    has_case=$value$plusargs("CASE_ID=%d",selected_case);
    has_profile=$value$plusargs("PROFILE=%d",selected_profile);

    if(has_case && (selected_case<0 || selected_case>=36))
        $fatal(1,"FAIL case selector");

    if(has_profile && (selected_profile<0 || selected_profile>=18))
        $fatal(1,"FAIL profile selector");

    reset_dut();

    launch(31,0);
    wait(done);#1;

    if(!error || busy || out_valid)
        $fatal(1,"FAIL bad profile");

    launch(0,65535);
    wait(done);#1;

    if(!error || busy || out_valid)
        $fatal(1,"FAIL bad message length");

    $display("PASS invalid profile and oversized message rejected");

    launch(0,0);

    @(negedge clk);
    in_data=0;in_valid=1;

    @(posedge clk);#1;
    reset_dut();

    if(busy || done || error || out_valid)
        $fatal(1,"FAIL reset");

    $display("PASS reset during input load");

    f=$fopen("tb/system/vectors/sign_full.txt","r");

    if(!f)
        $fatal(1,"FAIL vectors open");

    rc=$fscanf(f,"%d",cases);

    if(rc!=1 || cases!=36)
        $fatal(1,"FAIL header");

    passed=0;total_bytes=0;

    for(cid=0;cid<cases;cid=cid+1) begin

        rc=$fscanf(f,"%d %d %d %d %d",pid,ci,ml,ni,no);

        if(rc!=5 || cid!=2*pid+ci || ni>65693 || no>74590)
            $fatal(1,"FAIL header case");

        for(i=0;i<ni;i=i+1)
            if($fscanf(f,"%h",inp[i])!=1)
                $fatal(1,"FAIL input file");

        for(i=0;i<no;i=i+1)
            if($fscanf(f,"%h",gold[i])!=1)
                $fatal(1,"FAIL signature file");

        if((!has_case || selected_case==cid)
           && (!has_profile || selected_profile==pid)
           && (!quick || cid==0 || cid==18)) begin

            launch(pid,ml);

            ii=0;oi=0;cycles=0;stalls=0;
            reads=0;writes=0;mem_stalls=0;

            hold_in=0;hold_out=0;hold_req=0;
            prev_stage=0;

            while(!done) begin

                if(!hold_in) begin
                    in_valid=ii<ni && cycles%13!=3;
                    in_data=ii<ni?inp[ii]:0;
                end

                out_ready=cycles%7>=2;

                // Start while busy must be ignored.
                start=cycles==9;

                if(start) begin
                    profile=31;
                    message_len=65535;
                end

                @(posedge clk);

                if(dut.stage!=prev_stage) begin
                    $display(
                        "STAGE case=%0d stage=%0d cycles=%0d",
                        cid,dut.stage,cycles
                    );
                    prev_stage=dut.stage;
                end

                if(hold_req &&
                   (!mem_valid ||
                    {mem_addr,mem_wdata,mem_wstrb}!==held_req))
                    $fatal(1,"FAIL scratch request changed under stall");

                hold_req=mem_valid && !mem_ready;

                if(hold_req) begin
                    held_req={mem_addr,mem_wdata,mem_wstrb};
                    mem_stalls=mem_stalls+1;
                end

                if(mem_valid && mem_ready) begin
                    if(mem_wstrb==0) reads=reads+1;
                    else writes=writes+1;
                end

                if(hold_out &&
                   (!out_valid ||
                    {out_kind,out_index,out_data}!==held_out))
                    $fatal(1,"FAIL output stall");

                hold_out=out_valid && !out_ready;

                if(hold_out) begin
                    held_out={out_kind,out_index,out_data};
                    stalls=stalls+1;
                end

                if(out_valid && out_ready) begin
                    if(oi>=no || out_index!==oi[16:0]
                       || out_data!==gold[oi])
                        $fatal(
                            1,
                            "FAIL case=%0d byte=%0d got=%02x expected=%02x",
                            cid,oi,out_data,gold[oi]
                        );

                    oi=oi+1;
                end

                hold_in=in_valid && !in_ready;

                if(in_valid && in_ready)
                    ii=ii+1;

                cycles=cycles+1;

                #1;

                if(error || cycles>500000000)
                    $fatal(
                        1,
                        "FAIL case=%0d stage=%0d round=%0d seg=%0d pos=%0d feeds_done=%0d writes=%0d expected=%0d cycles=%0d",
                        cid,dut.stage,dut.round_id,
                        dut.seg,dut.feed_pos,dut.feed_done,
                        dut.write_count,dut.expected_writes,cycles
                    );

                @(negedge clk);
            end

            in_valid=0;out_ready=0;start=0;

            if(ii!=ni || oi!=no || busy || !stalls
               || !reads || !writes || !mem_stalls)
                $fatal(1,"FAIL case=%0d transfer counts",cid);

            passed=passed+1;
            total_bytes=total_bytes+oi;

            $display(
                "PASS case=%0d profile=%0d in=%0d out=%0d cycles=%0d reads=%0d writes=%0d stalls=%0d mem_stalls=%0d",
                cid,pid,ii,oi,cycles,reads,writes,stalls,mem_stalls
            );
        end
    end

    $fclose(f);

    if(passed==0)
        $fatal(1,"FAIL empty selection");

    $display(
        "PASS full-sign cases=%0d signature_bytes=%0d",
        passed,total_bytes
    );

    if(passed==36)
        $display("PASS P5.4.8 CROSS full Sign integration regression");

    $finish;
end

endmodule
