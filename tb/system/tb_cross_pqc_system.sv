`timescale 1ns/1ps
module tb_cross_pqc_system;
reg clk=0; always #5 clk=~clk;
reg rst_n=0,start=0;
reg [1:0] opcode=0;
reg [4:0] profile=0;
reg [15:0] pk_len=0,message_len=0;
reg [16:0] signature_len=0;
reg [7:0] in_data=0;
reg in_valid=0,in_last=0,out_ready=0;
wire in_ready,out_valid,busy,done,error,verified;
wire [7:0] out_data;
wire [2:0] out_kind;
wire [16:0] out_index;
wire mem_valid,mem_rready;
wire [18:0] mem_addr;
wire [31:0] mem_wdata;
wire [3:0] mem_wstrb;
reg mem_rvalid=0;
reg [31:0] mem_rdata=0;
reg [31:0] scratch[0:524287];
reg [18:0] addr;
reg [1:0] delay_rd=0;
reg [3:0] tick=0;
wire mem_ready=rst_n&&!mem_rvalid&&delay_rd==0&&tick!=3;
cross_pqc_system dut(.*);
integer lane;
reg held_mem=0;
reg [54:0] old_mem;
always @(posedge clk)begin
 if(!rst_n)begin
  tick<=0;delay_rd<=0;mem_rvalid<=0;held_mem<=0;
 end else begin
  tick<=tick+1'b1;
  if(held_mem&&(!mem_valid||{mem_addr,mem_wdata,mem_wstrb}!==old_mem))
   $fatal(1,"FAIL memory request stability");
  held_mem<=mem_valid&&!mem_ready;
  old_mem<={mem_addr,mem_wdata,mem_wstrb};
  if(mem_valid&&mem_ready)begin
   if(mem_addr>=505896)$fatal(1,"FAIL scratch overflow");
   if(mem_wstrb!=0)begin
    for(lane=0;lane<4;lane=lane+1)if(mem_wstrb[lane])
      scratch[mem_addr][lane*8+:8]<=mem_wdata[lane*8+:8];
   end else begin addr<=mem_addr;delay_rd<=2;end
  end
  if(delay_rd!=0)begin
   delay_rd<=delay_rd-1'b1;
   if(delay_rd==1)begin mem_rdata<=scratch[addr];mem_rvalid<=1;end
  end
  if(mem_rvalid&&mem_rready)mem_rvalid<=0;
 end
end
reg [7:0] sk[0:63],pk[0:216],entropy[0:95],msg[0:65533],sig[0:74589];
reg [7:0] rtl_sk[0:63],rtl_pk[0:216],rtl_sig[0:74589];
reg [7:0] inp[0:150275],gold[0:74589];
integer f,ncase,cid,pid,b,np,nm,ns,i,j,rc;
integer target,offset,xorval,expected,at;
integer kg_count=0,sg_count=0,accept_count=0,reject_count=0;
integer selected_case;reg quick,has_case,selected;

task launch(input integer op,p);
begin
 @(negedge clk); opcode=op;profile=p;
 pk_len=np;message_len=nm;signature_len=ns;
 start=1;in_valid=0;in_last=0;out_ready=0;
 @(negedge clk);start=0;
end
endtask

task run_job(input integer op,variant,ni,no,want);
integer ii,oi,cy,rd,wr,st;
reg ti,to_,ih,oh;
reg [27:0] held;
begin

 $display("START case=%0d profile=%0d op=%0d variant=%0d",
          cid,pid,op,variant);

 launch(op,pid);

 ii=0;oi=0;cy=0;rd=0;wr=0;st=0;ih=0;oh=0;held=0;
 while(!done&&cy<150000000)begin
  if(!ih)begin
   in_valid=ii<ni&&cy%7!=2;
   in_data=ii<ni?inp[ii]:0;
   in_last=in_valid&&ii==ni-1;
  end
  out_ready=cy%5>=2&&cy%11!=3;
  // Challenge the latched operation/profile/length ownership.
  start=cy==12;
  if(start)begin opcode=3;profile=31;pk_len=0;message_len=0;signature_len=0;end
  @(posedge clk);
  ti=in_valid&&in_ready;to_=out_valid&&out_ready;
  if(oh&&(!out_valid||{out_kind,out_index,out_data}!==held))
   $fatal(1,"FAIL output stability");
  if(out_valid)begin
   if(oi>=no||out_data!==gold[oi])
    $fatal(1,"FAIL output case=%0d op=%0d idx=%0d got=%02x expected=%02x",cid,op,oi,out_data,gold[oi]);
   if(op==0)begin
    if(out_kind!==(oi<b?3'd0:3'd1)||out_index!==(oi<b?oi:oi-b))
     $fatal(1,"FAIL key output index");
   end else if(op==1&&out_index!==oi[16:0])$fatal(1,"FAIL signature index");
  end
  if(to_)begin
   if(op==0)begin if(oi<b)rtl_sk[oi]=out_data;else rtl_pk[oi-b]=out_data;end
   if(op==1)rtl_sig[oi]=out_data;
   oi=oi+1;
  end
  if(ti)ii=ii+1;
  if(mem_valid&&mem_ready)begin if(mem_wstrb==0)rd=rd+1;else wr=wr+1;end
  if(mem_valid&&!mem_ready)st=st+1;
  if(op==0&&(mem_valid||mem_rready))$fatal(1,"FAIL KeyGen scratch access");
  if(op!=2&&dut.p_d_rejected_start!=0)$fatal(1,"FAIL shared datapath request rejected");
  ih=in_valid&&!in_ready;oh=out_valid&&!out_ready;held={out_kind,out_index,out_data};

  cy=cy+1;

  if(cy%100000==0)begin

   $display(
    "PROGRESS case=%0d op=%0d variant=%0d cycles=%0d in=%0d/%0d out=%0d/%0d",
    cid,op,variant,cy,ii,ni,oi,no
   );

   if(op==1)begin

    $display(
     "SIGN stage=%0d round=%0d feed_pos=%0d",
     dut.u_sg.stage,
     dut.u_sg.round_id,
     dut.u_sg.feed_pos
    );

   end

   $display(
    "SHARED SHAKE_state=%0d busy=%b Vector_state=%0d busy=%b",
    dut.u_shake.state,
    dut.p_x_busy,
    dut.u_vec.state,
    dut.p_v_busy
   );

   $display(
    "HANDSHAKE XOF_in=%b/%b XOF_out=%b/%b mem=%b/%b",
    dut.p_x_in_valid,
    dut.p_x_in_ready,
    dut.p_x_out_valid,
    dut.p_x_out_ready,
    mem_valid,
    mem_ready
   );

  end

  @(negedge clk);
 end
 in_valid=0;in_last=0;out_ready=0;start=0;
 if(done!==1||busy!==0||error!==0||ii!=ni||oi!=no||verified!==want[0]||mem_rvalid||delay_rd!=0||mem_valid)
  $fatal(1,"FAIL totals case=%0d op=%0d variant=%0d cycles=%0d input=%0d/%0d output=%0d/%0d verified=%b error=%b",cid,op,variant,cy,ii,ni,oi,no,verified,error);
 if(op==0)kg_count=kg_count+1;
 else if(op==1)sg_count=sg_count+1;
 else if(want)accept_count=accept_count+1;
 else reject_count=reject_count+1;
 $display("PASS case=%0d profile=%0d op=%0d variant=%0d verified=%0d in=%0d out=%0d cycles=%0d reads=%0d writes=%0d stalls=%0d",cid,pid,op,variant,want,ii,oi,cy,rd,wr,st);
end
endtask

task bad_command(input integer op,p);
begin
 launch(op,p);
 if(done!==1||busy!==0||error!==1||verified!==0||in_ready||out_valid||mem_valid)
  $fatal(1,"FAIL invalid command");
end
endtask
initial begin
 quick=$test$plusargs("QUICK");has_case=$value$plusargs("CASE_ID=%d",selected_case);
 if(has_case&&(selected_case<0||selected_case>=36))$fatal(1,"FAIL case selector");
 repeat(4)@(negedge clk);rst_n=1;np=0;nm=0;ns=0;
 bad_command(3,0);bad_command(0,31);
 $display("PASS invalid opcode and profile rejected");
 // Reset during an active KeyGen input phase.
 launch(0,0);repeat(5)@(negedge clk);if(!busy)$fatal(1,"FAIL reset setup");
 rst_n=0;repeat(4)@(negedge clk);rst_n=1;#1;
 if(busy||done||error||verified||mem_valid||out_valid)$fatal(1,"FAIL reset");
 $display("PASS reset during active command");
 f=$fopen("tb/system/vectors/pqc_system.txt","r");
 if(!f||$fscanf(f,"%d",ncase)!=1||ncase!=36)$fatal(1,"FAIL corpus");
 for(cid=0;cid<36;cid=cid+1)begin
  if($fscanf(f,"%d %d %d %d %d %d",rc,pid,b,np,nm,ns)!=6||rc!=cid||pid!=cid/2||b>64||np>217||nm>65533||ns>74590)$fatal(1,"FAIL header");
  for(i=0;i<b;i=i+1)if($fscanf(f,"%h",sk[i])!=1)$fatal(1,"FAIL sk");
  for(i=0;i<np;i=i+1)if($fscanf(f,"%h",pk[i])!=1)$fatal(1,"FAIL pk");
  for(i=0;i<b+b/2;i=i+1)if($fscanf(f,"%h",entropy[i])!=1)$fatal(1,"FAIL entropy");
  for(i=0;i<nm;i=i+1)if($fscanf(f,"%h",msg[i])!=1)$fatal(1,"FAIL message");
  for(i=0;i<ns;i=i+1)if($fscanf(f,"%h",sig[i])!=1)$fatal(1,"FAIL signature");
  selected=has_case?cid==selected_case:(!quick||cid==0||cid==18);
  if(selected)begin
   // KeyGen takes the C secret seed; compare both emitted keys.
   for(i=0;i<b;i=i+1)begin inp[i]=sk[i];gold[i]=sk[i];end
   for(i=0;i<np;i=i+1)gold[b+i]=pk[i];
   run_job(0,0,b,b+np,0);
   // Sign uses RTL-generated SK, not C SK.
   for(i=0;i<b;i=i+1)inp[i]=rtl_sk[i];
   for(i=0;i<b+b/2;i=i+1)inp[b+i]=entropy[i];
   for(i=0;i<nm;i=i+1)inp[b+b+b/2+i]=msg[i];
   for(i=0;i<ns;i=i+1)gold[i]=sig[i];
   run_job(1,0,b+b+b/2+nm,ns,0);
   // Verify uses RTL-generated PK and signature.
   for(i=0;i<np;i=i+1)inp[i]=rtl_pk[i];
   for(i=0;i<nm;i=i+1)inp[np+i]=msg[i];
   for(i=0;i<ns;i=i+1)inp[np+nm+i]=rtl_sig[i];
  end
  for(j=0;j<11;j=j+1)begin
   if($fscanf(f,"%d %d %d %d",target,offset,xorval,expected)!=4||expected!=(j==0))$fatal(1,"FAIL mutation record");
   if(selected&&(j==0||(has_case||cid==0||cid==18)&&(!quick||j==1||j==7)))begin
    at=-1;
    if(target==1&&offset<np)at=offset;
    if(target==2&&offset<nm)at=np+offset;
    if(target==3&&offset<ns)at=np+nm+offset;
    if(j!=0&&at<0)$fatal(1,"FAIL mutation offset");
    if(at>=0)inp[at]=inp[at]^xorval[7:0];
    run_job(2,j,np+nm+ns,0,expected);
    if(at>=0)inp[at]=inp[at]^xorval[7:0];
   end
  end
 end
 $fclose(f);
 if(!has_case&&(kg_count!=(quick?2:36)||sg_count!=kg_count||accept_count!=kg_count||reject_count!=(quick?4:20)))$fatal(1,"FAIL coverage");
 $display("PASS chained RTL keys and signatures; busy start ignored; no external reset between commands");
 $display("PASS keygen=%0d sign=%0d accepted=%0d rejected=%0d",kg_count,sg_count,accept_count,reject_count);
 $display("PASS P5.6 CROSS system integration regression");
 $finish;
end
endmodule
