`timescale 1ns/1ps
module tb_cross_verify_round_open;
reg clk=0;always #5 clk=~clk;
reg rst_n=0,start=0,load_context=0;
reg [4:0] profile=0;
reg [9:0] round_index=0;
reg [8:0] alpha=0,in_data=0;
reg in_valid=0,out_ready=0;
wire in_ready,out_kind,out_valid,busy,done,error,context_valid;
wire [7:0] out_index;
wire [8:0] out_data;
cross_verify_round_open dut(.*);
reg [8:0] inp[0:4095],gold[0:511];
reg kinds[0:511];reg [7:0] ids[0:511];
integer f,n,j,i,rc,cid,pid,rid,ctx,a,ni,no,err;
integer rounds=0,contexts=0,total_in=0,total_out=0,total_stalls=0;

task launch(input integer p,r,c,al);
begin
 @(negedge clk);profile=p;round_index=r;load_context=c;alpha=al;
 start=1;in_valid=0;out_ready=0;
 @(negedge clk);start=0;
end
endtask
task bad_header(input integer p,r,c,al);
begin
 launch(p,r,c,al);
 if(!done||!error||busy||in_ready||out_valid)$fatal(1,"FAIL invalid header");
end
endtask

task run_case;
integer ii,oi,cyc,stalls,hashes;
reg ih,oh,ti,to_;
reg [17:0] held;
begin
 launch(pid,rid,ctx,a);ii=0;oi=0;cyc=0;stalls=0;hashes=0;ih=0;oh=0;
 while(!done)begin
  if(!ih)begin
   in_valid=ii<ni && cyc%7!=2;
   if(ii<ni)in_data=inp[ii];
  end
  out_ready=cyc%5>=2&&cyc%11!=3;
  start=cyc==12;
  if(start)begin profile=31;round_index=1023;alpha=0;load_context=1;end
  @(posedge clk);
  ti=in_valid&&in_ready;to_=out_valid&&out_ready;
  if(dut.u_xof.start)hashes=hashes+1;
  if(oh&&(!out_valid||{out_kind,out_index,out_data}!==held))
      $fatal(1,"FAIL output changed while stalled");
  if(out_valid&&(oi>=no||out_kind!==kinds[oi]||out_index!==ids[oi]||out_data!==gold[oi]))
      $fatal(1,"FAIL case=%0d round=%0d output=%0d got=%0d:%0d:%03h expected=%0d:%0d:%03h",
       cid,rid,oi,out_kind,out_index,out_data,kinds[oi],ids[oi],gold[oi]);
  ih=in_valid&&!in_ready;oh=out_valid&&!out_ready;
  held={out_kind,out_index,out_data};
  if(oh)stalls=stalls+1;
  if(ti)ii=ii+1;if(to_)oi=oi+1;
  cyc=cyc+1;
  #1;
  if(cyc>100000)$fatal(1,"FAIL timeout case=%0d round=%0d",cid,rid);
  if(done&&(busy||error!==err[0]||ii!=ni||oi!=no||hashes!=(ctx?0:2)||
      (ctx&&!context_valid)))$fatal(1,"FAIL totals case=%0d round=%0d ii=%0d/%0d oi=%0d/%0d err=%b hashes=%0d",
        cid,rid,ii,ni,oi,no,error,hashes);
  @(negedge clk);
 end
 in_valid=0;out_ready=0;start=0;
 if(ctx)contexts=contexts+1;else rounds=rounds+1;
 total_in=total_in+ii;total_out=total_out+oi;total_stalls=total_stalls+stalls;
 $display("PASS case=%0d profile=%0d round=%0d context=%0d in=%0d out=%0d hashes=%0d cycles=%0d stalls=%0d",
  cid,pid,rid,ctx,ii,oi,hashes,cyc,stalls);
end
endtask

initial begin
 #200000000; $fatal(1,"FAIL global watchdog");
end
initial begin
 repeat(3)@(negedge clk);rst_n=1;
 bad_header(31,0,0,1);
 bad_header(0,157,0,1);
 bad_header(0,0,0,0);
 bad_header(0,0,0,127);
 bad_header(9,0,0,1);
 bad_header(9,0,0,509);
 bad_header(0,0,1,0);
 $display("PASS invalid profile, round, alpha and missing W context rejected");
 // Invalid byte and reset during input load.
 launch(0,0,0,1);in_data=9'h100;in_valid=1;
 @(negedge clk);in_valid=0;
 wait(done);#1;if(!error||busy)$fatal(1,"FAIL non-byte input");
 $display("PASS invalid seed byte rejected");
 launch(0,0,0,1);in_data=9'h011;in_valid=1;
 @(negedge clk);rst_n=0;in_valid=0;
 repeat(3)@(negedge clk);rst_n=1;
 #1;if(busy||done||error||context_valid||out_valid||in_ready)$fatal(1,"FAIL reset");
 $display("PASS reset during seed load");
 f=$fopen("tb/system/vectors/verify_round_open.txt","r");
 if(!f||$fscanf(f,"%d",n)!=1||n!=126)$fatal(1,"FAIL corpus");
 for(j=0;j<n;j=j+1)begin
   rc=$fscanf(f,"%d %d %d %d %d %d %d %d",cid,pid,rid,ctx,a,ni,no,err);
   if(rc!=8||pid!=cid/2||ni>4096||no>512)$fatal(1,"FAIL vector header");
   for(i=0;i<ni;i=i+1)if($fscanf(f,"%h",inp[i])!=1)$fatal(1,"FAIL input");
   for(i=0;i<no;i=i+1)
     if($fscanf(f,"%d %d %h",kinds[i],ids[i],gold[i])!=3)$fatal(1,"FAIL output");
   run_case();
 end
 $fclose(f);
 if(rounds!=108||contexts!=18)$fatal(1,"FAIL counts");
 bad_header(17,0,0,509);
 bad_header(9,0,0,1);
 $display("PASS wrong-profile W context rejected; busy start ignored; outputs stable under stalls");
 $display("PASS rounds=%0d contexts=%0d in=%0d out=%0d stalls=%0d",
      rounds,contexts,total_in,total_out,total_stalls);
 $display("PASS P5.5.4a CROSS Verify disclosed round regression");
 $finish;
end
endmodule
