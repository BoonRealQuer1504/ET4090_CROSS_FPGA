`timescale 1ns/1ps

module tb_cross_verify_round_hidden;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0,load_context=0;

reg [4:0] profile=0;
reg [9:0] round_index=0;
reg [8:0] alpha=0,in_data=0;

reg in_valid=0,out_ready=0;

wire in_ready,out_valid,busy,done,error,context_valid;

wire [1:0] out_kind;
wire [7:0] out_index;
wire [8:0] out_data;

cross_verify_round_hidden dut(.*);

// Input/expected output buffers.

reg [8:0] inp[0:16383],gold[0:511];
reg [1:0] kinds[0:511];
reg [7:0] ids[0:511];

integer f,n,j,i;
integer cid,pid,rid,ctx,var_id,a,ni,no,err;

integer rounds=0,contexts=0,rejects=0;

integer total_in=0,total_out=0;
integer total_stalls=0,total_hashes=0;

// =====================================================
// LAUNCH TRANSACTION
// =====================================================

task launch(input integer p,r,c,al);
begin

 @(negedge clk);

 profile=p;
 round_index=r;
 load_context=c;
 alpha=al;

 start=1;
 in_valid=0;
 out_ready=0;

 @(negedge clk);

 start=0;

end
endtask

// =====================================================
// INVALID HEADER
// =====================================================

task bad_header(input integer p,r,c,al);

reg saved_context;

begin

 saved_context=context_valid;

 launch(p,r,c,al);

 if(!done||!error||busy||in_ready||out_valid||
    context_valid!==saved_context)

   $fatal(1,"FAIL invalid header");

end
endtask

// =====================================================
// RUN REFERENCE TRANSACTION
// =====================================================

task run_case;

integer ii,oi,cyc,stalls,hashes;

reg ih,oh,ti,to_;
reg [18:0] held;

begin

 launch(pid,rid,ctx,a);

 ii=0;
 oi=0;
 cyc=0;
 stalls=0;
 hashes=0;

 ih=0;
 oh=0;
 held=0;

 while(!done)begin

  // Hold input stable during backpressure.

  if(!ih)begin

   in_valid=ii<ni&&cyc%7!=2;

   if(ii<ni)
    in_data=inp[ii];

  end

  out_ready=cyc%5>=2&&cyc%11!=3;

  // Invalid concurrent start must be ignored.

  start=cyc==12;

  if(start)begin
   profile=31;
   round_index=1023;
   alpha=0;
   load_context=1;
  end

  @(posedge clk);

  ti=in_valid&&in_ready;
  to_=out_valid&&out_ready;

  if(dut.u_xof.start)
   hashes=hashes+1;

  // Output stability.

  if(oh&&(
      !out_valid||
      {out_kind,out_index,out_data}!==held
  ))
    $fatal(1,"FAIL unstable output");

  // Golden output comparison.

  if(out_valid)begin

   if(ii!=ni||oi>=no||err||
      out_kind!==kinds[oi]||
      out_index!==ids[oi]||
      out_data!==gold[oi])

    $fatal(
      1,
      "FAIL case=%0d round=%0d variant=%0d output=%0d got=%0d:%0d:%03h",
      cid,rid,var_id,oi,
      out_kind,out_index,out_data
    );

  end

  ih=in_valid&&!in_ready;
  oh=out_valid&&!out_ready;

  held={out_kind,out_index,out_data};

  if(oh)
   stalls=stalls+1;

  if(ti)
   ii=ii+1;

  if(to_)
   oi=oi+1;

  cyc=cyc+1;

  #1;

  if(cyc>250000)

   $fatal(
     1,
     "FAIL timeout case=%0d round=%0d",
     cid,rid
   );

  if(done&&(
      busy||
      error!==err[0]||
      ii!=ni||
      oi!=no||
      hashes!=((ctx||err)?0:1)||
      context_valid!==(!err)
  ))

    $fatal(
      1,
      "FAIL totals case=%0d variant=%0d input=%0d/%0d output=%0d/%0d err=%b hashes=%0d",
      cid,var_id,ii,ni,oi,no,error,hashes
    );

  @(negedge clk);

 end

 in_valid=0;
 out_ready=0;
 start=0;

 if(ctx)
  contexts=contexts+1;

 else if(err)
  rejects=rejects+1;

 else
  rounds=rounds+1;

 total_in=total_in+ii;
 total_out=total_out+oi;
 total_stalls=total_stalls+stalls;
 total_hashes=total_hashes+hashes;

 $display(
  "PASS case=%0d profile=%0d round=%0d context=%0d variant=%0d in=%0d out=%0d error=%0d hashes=%0d cycles=%0d stalls=%0d",
  cid,pid,rid,ctx,var_id,ii,oi,
  err,hashes,cyc,stalls
 );

end
endtask

// =====================================================
// WATCHDOG
// =====================================================

initial begin

 #300000000;

 $fatal(1,"FAIL global watchdog");

end

// =====================================================
// REGRESSION
// =====================================================

initial begin

 repeat(3)@(negedge clk);
 rst_n=1;

 bad_header(31,0,1,0);
 bad_header(0,0,0,1);

 $display(
  "PASS invalid profile and missing context rejected"
 );

 // Illegal first V coefficient.

 launch(0,0,1,0);

 while(!in_ready)
  @(negedge clk);

 in_data=127;
 in_valid=1;

 @(negedge clk);

 in_valid=0;

 wait(done);
 #1;

 if(!error||busy||context_valid||out_valid)

   $fatal(1,"FAIL illegal matrix coefficient");

 $display(
  "PASS illegal matrix coefficient rejected"
 );

 // Reset during matrix loading.

 launch(0,0,1,0);

 while(!in_ready)
  @(negedge clk);

 in_data=1;
 in_valid=1;

 @(negedge clk);

 rst_n=0;
 in_valid=0;

 repeat(3)@(negedge clk);

 rst_n=1;

 #1;

 if(busy||done||error||
    context_valid||out_valid||in_ready)

   $fatal(1,"FAIL reset");

 $display(
  "PASS reset during context load"
 );

 // All reference transactions.

 f=$fopen(
  "tb/system/vectors/verify_round_hidden.txt",
  "r"
 );

 if(!f||$fscanf(f,"%d",n)!=1||n!=180)

  $fatal(1,"FAIL corpus");

 for(j=0;j<n;j=j+1)begin

  if($fscanf(
      f,"%d %d %d %d %d %d %d %d %d",
      cid,pid,rid,ctx,var_id,a,ni,no,err
     )!=9||
     pid!=cid/2||
     ni>16384||
     no>512||
     ni<=0)

   $fatal(1,"FAIL vector header");

  for(i=0;i<ni;i=i+1)

   if($fscanf(f,"%h",inp[i])!=1)

    $fatal(1,"FAIL input");

  for(i=0;i<no;i=i+1)

   if($fscanf(
       f,"%d %d %h",
       kinds[i],ids[i],gold[i]
      )!=3)

    $fatal(1,"FAIL output");

  run_case();

  // Preserve valid context after invalid headers.

  if(ctx)begin

   bad_header((pid+1)%18,0,0,1);
   bad_header(pid,1023,0,1);
   bad_header(pid,0,0,0);
   bad_header(pid,0,0,pid>=9?509:127);

  end
 end

 $fclose(f);

 if(rounds!=108||
    contexts!=36||
    rejects!=36||
    total_hashes!=108)

   $fatal(1,"FAIL totals");

 $display(
  "PASS wrong context, invalid round and alpha rejected; busy start ignored"
 );

 $display(
  "PASS rounds=%0d contexts=%0d rejects=%0d in=%0d out=%0d hashes=%0d stalls=%0d",
  rounds,contexts,rejects,total_in,
  total_out,total_hashes,total_stalls
 );

 $display(
  "PASS P5.5.4 CROSS Verify hidden round regression"
 );

 $finish;

end

endmodule
