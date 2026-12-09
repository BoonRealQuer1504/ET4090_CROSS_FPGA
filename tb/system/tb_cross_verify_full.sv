`timescale 1ns/1ps

module tb_cross_verify_full;

reg clk=0;
always #5 clk=~clk;

reg rst_n=0,start=0,in_valid=0,in_last=0;
reg [4:0] profile=0;
reg [15:0] pk_len=0,message_len=0;
reg [16:0] signature_len=0;
reg [7:0] in_data=0;

wire in_ready,busy,done,error,verified;
wire mem_valid,mem_rready;
wire [18:0] mem_addr;
wire [31:0] mem_wdata;
wire [3:0] mem_wstrb;

reg mem_rvalid=0;
reg [31:0] mem_rdata=0;
reg [31:0] scratch[0:524287];

reg [18:0] pending_addr;
reg [1:0] delay_read=0;
reg [3:0] tick=0;

wire mem_ready=
 rst_n&&!mem_rvalid&&delay_read==0&&tick!=3;

cross_verify_full dut(.*);

// Scratch memory model with stalls.
integer lane;

reg req_held=0;
reg [54:0] saved_req;

always @(posedge clk)begin
 if(!rst_n)begin
  tick<=0;
  delay_read<=0;
  mem_rvalid<=0;
  req_held<=0;
 end else begin
  tick<=tick+1'b1;

  if(req_held&&
     (!mem_valid||
      {mem_addr,mem_wdata,mem_wstrb}!==saved_req))
   $fatal(1,"FAIL memory request changed under stall");

  req_held<=mem_valid&&!mem_ready;
  saved_req<={mem_addr,mem_wdata,mem_wstrb};

  if(mem_valid&&mem_ready)begin

   if(mem_addr>=409016)
    $fatal(1,"FAIL scratch overflow %0d",mem_addr);

   if(mem_wstrb!=0)begin

    for(lane=0;lane<4;lane=lane+1)
     if(mem_wstrb[lane])
      scratch[mem_addr][8*lane+:8]
       <=mem_wdata[8*lane+:8];

   end else begin
    pending_addr<=mem_addr;
    delay_read<=2;
   end
  end

  if(delay_read!=0)begin
   delay_read<=delay_read-1'b1;

   if(delay_read==1)begin
    mem_rdata<=scratch[pending_addr];
    mem_rvalid<=1;
   end
  end

  if(mem_rvalid&&mem_rready)
   mem_rvalid<=0;
 end
end

integer f,rc,ncases,cid,pid,ci,np,nm,ns,nt;
integer i,j,target,offset,xorval,expected;

integer selected_case,selected_variant;
integer accepted,rejected,passed;

integer cycles,reads,writes,stalls,sent,change_at;

reg quick,exhaustive,has_case,has_variant,run_this;
reg [7:0] bytes[0:150275];
reg [3:0] last_stage;
reg fire;

task reset_dut;
begin
 @(negedge clk);
 rst_n=0;
 start=0;
 in_valid=0;
 in_last=0;

 repeat(4)@(negedge clk);
 rst_n=1;
end
endtask

task launch(
 input integer p,
 input integer a,
 input integer b,
 input integer c
);
begin
 @(negedge clk);

 profile=p;
 pk_len=a;
 message_len=b;
 signature_len=c;
 start=1;

 @(negedge clk);
 start=0;
end
endtask

task bad_header(
 input integer p,
 input integer a,
 input integer b,
 input integer c
);
integer count;
begin
 launch(p,a,b,c);
 count=0;

 while(!done&&count<500)begin
  @(negedge clk);
  count=count+1;
 end

 if(done!==1||error!==1||verified!==0||busy!==0)
  $fatal(1,"FAIL malformed header");
end
endtask

initial begin

 quick=$test$plusargs("QUICK");
 exhaustive=$test$plusargs("ALL");

 has_case=$value$plusargs(
  "CASE_ID=%d",selected_case
 );

 has_variant=$value$plusargs(
  "VARIANT=%d",selected_variant
 );

 if(has_case&&(selected_case<0||selected_case>=36))
  $fatal(1,"FAIL case selector");

 if(has_variant&&!has_case)
  $fatal(1,"FAIL variant requires case selector");

 if(has_variant&&(selected_variant<0||selected_variant>10))
  $fatal(1,"FAIL variant selector");

 reset_dut();

 // Invalid configuration tests.
 bad_header(31,77,32,18432);
 bad_header(0,76,32,18432);
 bad_header(0,77,32,18431);
 bad_header(0,77,65535,18432);

 $display("PASS invalid profile and framing lengths rejected");

 // Early last.
 launch(0,77,32,18432);

 @(negedge clk);
 in_valid=1;
 in_last=1;
 in_data=0;

 while(!in_ready)@(negedge clk);

 @(posedge clk);
 @(negedge clk);

 in_valid=0;
 in_last=0;

 i=0;

 while(!done&&i<1000)begin
  @(negedge clk);
  i=i+1;
 end

 if(done!==1||error!==1||verified!==0)
  $fatal(1,"FAIL early last");

 $display("PASS early last rejected");

 // Reset while transaction is active.
 launch(0,77,32,18432);
 repeat(8)@(negedge clk);

 reset_dut();

 if(busy!==0||verified!==0)
  $fatal(1,"FAIL reset");

 $display("PASS reset during transaction");

 // Read C reference corpus.
 f=$fopen("tb/system/vectors/verify_reference.txt","r");

 if(!f)
  $fatal(1,"FAIL corpus open");

 rc=$fscanf(f,"%d",ncases);

 if(rc!=1||ncases!=36)
  $fatal(1,"FAIL corpus count");

 accepted=0;
 rejected=0;
 passed=0;

 for(cid=0;cid<ncases;cid=cid+1)begin

  rc=$fscanf(
      f,"%d %d %d %d %d %d",
      pid,ci,np,nm,ns,nt
  );

  if(rc!=6||pid!=cid/2||ci!=cid%2||
     nt!=11||np+nm+ns>150276)

   $fatal(1,"FAIL corpus header");

  for(i=0;i<np+nm+ns;i=i+1)begin

   rc=$fscanf(f,"%h",bytes[i]);

   if(rc!=1)
    $fatal(1,"FAIL truncated corpus");
  end

  for(j=0;j<nt;j=j+1)begin

   rc=$fscanf(
       f,"%d %d %d %d",
       target,offset,xorval,expected
   );

   if(rc!=4||expected!=(j==0))
    $fatal(1,"FAIL corpus expected");

   run_this=
    has_case?
      (cid==selected_case&&
       (!has_variant||j==selected_variant)):
    quick?
      ((cid==0||cid==18)&&
       (j==0||j==1||j==7)):
    exhaustive?1'b1:
      (j==0||cid==0||cid==18);

   if(run_this)begin

    change_at=-1;

    if(target==1&&offset<np)
     change_at=offset;

    if(target==2&&offset<nm)
     change_at=np+offset;

    if(target==3&&offset<ns)
     change_at=np+nm+offset;

    if(j!=0&&change_at<0)
     $fatal(1,"FAIL mutation offset");

    if(change_at>=0)
     bytes[change_at]=bytes[change_at]^xorval[7:0];

    launch(pid,np,nm,ns);

    cycles=0;
    reads=0;
    writes=0;
    stalls=0;
    sent=0;
    last_stage=15;

    while(!done&&cycles<150000000)begin

     in_valid=sent<np+nm+ns;
     in_data=in_valid?bytes[sent]:0;
     in_last=in_valid&&sent==np+nm+ns-1;

     // A busy-start request must not restart the DUT.
     start=(cycles==20);

     @(posedge clk);

     fire=in_valid&&in_ready;

     if(mem_valid&&mem_ready)begin
      if(mem_wstrb!=0)
       writes=writes+1;
      else
       reads=reads+1;
     end

     if(mem_valid&&!mem_ready)
      stalls=stalls+1;

     if(dut.stage!=last_stage&&
        dut.stage!=6&&dut.stage!=7&&dut.stage!=8)begin

      $display(
       "STAGE case=%0d variant=%0d stage=%0d cycles=%0d",
       cid,j,dut.stage,cycles
      );
     end

     last_stage=dut.stage;

     @(negedge clk);

     if(fire)
      sent=sent+1;

     cycles=cycles+1;
    end

    in_valid=0;
    in_last=0;
    start=0;

    if(done!==1||busy!==0||
       verified!==expected[0]||
       (expected==1&&error!==0)||
       sent!=np+nm+ns)

     $fatal(
      1,
      "FAIL case=%0d variant=%0d stage=%0d sent=%0d cycles=%0d verified=%b error=%b",
      cid,j,dut.stage,sent,cycles,verified,error
     );

    // Restore the original corpus before the next mutation.
    if(change_at>=0)
     bytes[change_at]=bytes[change_at]^xorval[7:0];

    $display(
     "PASS case=%0d profile=%0d variant=%0d expected=%0d verified=%0d error=%0d in=%0d cycles=%0d reads=%0d writes=%0d stalls=%0d",
     cid,pid,j,expected,verified,error,sent,cycles,reads,writes,stalls
    );

    passed=passed+1;

    if(verified)
     accepted=accepted+1;
    else
     rejected=rejected+1;

   end
  end
 end

 $fclose(f);

 if(!has_case&&
    passed!=(quick?6:exhaustive?396:56))

  $fatal(1,"FAIL coverage");

 $display(
  "PASS transactions=%0d accepted=%0d rejected=%0d",
  passed,accepted,rejected
 );

 $display("PASS P5.5.7 CROSS Full Verify integration regression");

 $finish;
end
endmodule
