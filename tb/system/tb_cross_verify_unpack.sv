`timescale 1ns/1ps

module tb_cross_verify_unpack;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0;

reg [4:0] profile=0;
reg [1:0] field_kind=0;

reg [7:0] in_data=0;
reg in_valid=0,out_ready=0;

wire in_ready,out_valid,busy,done,error;
wire [8:0] out_data;
wire [7:0] out_index;

cross_verify_unpack dut(.*);

reg [7:0] inp[0:255];
reg [8:0] gold[0:250];

integer f,n,j,i;
integer cid,pid,rid,kind,var_id,ni,no,err;

integer good_cnt=0,bad_cnt=0;
integer total_in=0,total_out=0,total_stalls=0;

task launch(input integer p,k);
begin

 @(negedge clk);

 profile=p;
 field_kind=k;
 start=1;
 in_valid=0;
 out_ready=0;

 @(negedge clk);
 start=0;

end
endtask

task bad_header(input integer p,k);
begin

 launch(p,k);

 if(!done||!error||busy||out_valid||in_ready)
   $fatal(1,"FAIL header p=%d kind=%d",p,k);

end
endtask

task run_case;

integer ii,oi,cyc,stalls;

reg ih,oh,ti,to_;
reg [16:0] held;

begin

 launch(pid,kind);

 ii=0;
 oi=0;
 cyc=0;
 stalls=0;
 ih=0;
 oh=0;
 held=0;

 while(!done)begin

  if(!ih)begin

   in_valid=ii<ni && cyc%7!=2;

   if(ii<ni)
    in_data=inp[ii];

  end

  out_ready=(cyc%7>=3);

  // Attempt invalid start while busy.

  start=(cyc==2);

  if(start)begin
   profile=31;
   field_kind=3;
  end

  @(posedge clk);

  ti=in_valid&&in_ready;
  to_=out_ready&&out_valid;

  if(oh&&(
      !out_valid||
      {out_index,out_data}!==held
  ))
    $fatal(1,"FAIL unstable output");

  if(out_valid)begin

    if(err||oi>=no||
       out_index!==oi[7:0]||
       out_data!==gold[oi])

      $fatal(
        1,
        "FAIL cid=%d round=%d kind=%d var=%d idx=%d data=%h",
        cid,rid,kind,var_id,oi,out_data
      );

    if(ii!=ni)
      $fatal(1,"FAIL output before validation");

  end

  ih=in_valid&&!in_ready;
  oh=out_valid&&!out_ready;

  held={out_index,out_data};

  if(ti)ii=ii+1;
  if(to_)oi=oi+1;
  if(oh)stalls=stalls+1;

  cyc=cyc+1;

  #1;

  if(cyc>5000)
    $fatal(1,"FAIL timeout");

  if(done&&(
      busy||
      error!==err[0]||
      ii!=ni||
      oi!=no
  ))
    $fatal(
      1,
      "FAIL totals cid=%d kind=%d var=%d in=%d/%d out=%d/%d error=%b",
      cid,kind,var_id,ii,ni,oi,no,error
    );

  @(negedge clk);

 end

 in_valid=0;
 out_ready=0;
 start=0;

 if(err)
  bad_cnt=bad_cnt+1;
 else
  good_cnt=good_cnt+1;

 total_in=total_in+ii;
 total_out=total_out+oi;
 total_stalls=total_stalls+stalls;

 $display(
  "PASS case=%0d profile=%0d round=%0d kind=%0d variant=%0d in=%0d out=%0d error=%0d cycles=%0d stalls=%0d",
  cid,pid,rid,kind,var_id,ii,oi,err,cyc,stalls
 );

end
endtask

initial begin

 #30000000;
 $fatal(1,"FAIL watchdog");

end

initial begin

 repeat(3)@(negedge clk);
 rst_n=1;

 // Invalid headers.

 bad_header(31,0);
 bad_header(0,3);

 $display("PASS invalid headers rejected");

 // Reset during input load.

 launch(0,0);

 in_valid=1;
 in_data=8'h23;

 @(negedge clk);

 rst_n=0;
 in_valid=0;

 repeat(3)@(negedge clk);
 rst_n=1;

 #1;

 if(busy||done||error||out_valid||in_ready)
   $fatal(1,"FAIL reset load");

 $display("PASS reset during load");

 // Valid zero-filled public syndrome.
 // Deliberately stall output and reset.

 launch(0,2);

 for(i=0;i<45;i=i+1)begin

  while(!in_ready)
   @(negedge clk);

  in_data=0;
  in_valid=1;

  @(negedge clk);
  in_valid=0;

 end

 wait(out_valid);

 @(negedge clk);
 rst_n=0;

 repeat(3)@(negedge clk);
 rst_n=1;

 #1;

 if(busy||done||error||out_valid||in_ready)
   $fatal(1,"FAIL reset output");

 $display("PASS reset during output stall");

 // Reference regression.

 f=$fopen("tb/system/vectors/verify_unpack.txt","r");

 if(!f||$fscanf(f,"%d",n)!=1||n!=354)
   $fatal(1,"FAIL corpus header");

 for(j=0;j<n;j=j+1)begin

  if($fscanf(
       f,"%d %d %d %d %d %d %d %d",
       cid,pid,rid,kind,var_id,ni,no,err
     )!=8||
     pid!=cid/2||
     ni>256||
     no>251||
     ni<=0)

   $fatal(1,"FAIL header");

  for(i=0;i<ni;i=i+1)
   if($fscanf(f,"%h",inp[i])!=1)
     $fatal(1,"FAIL input");

  for(i=0;i<no;i=i+1)
   if($fscanf(f,"%h",gold[i])!=1)
     $fatal(1,"FAIL expected output");

  run_case();

 end

 $fclose(f);

 if(good_cnt!=252||bad_cnt!=102)
   $fatal(1,"FAIL coverage");

 $display(
  "PASS busy start ignored; atomic rejection and backpressure checked"
 );

 $display(
  "PASS accepted=%0d rejected=%0d in=%0d out=%0d stalls=%0d",
  good_cnt,bad_cnt,total_in,total_out,total_stalls
 );

 $display(
  "PASS P5.5.4b1 CROSS Verify unpack regression"
 );

 $finish;

end

endmodule
