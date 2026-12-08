module cross_sign_full(
    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire [15:0] message_len,
    input wire [7:0] in_data,
    input wire in_valid,
    output wire in_ready,
    output wire [7:0] out_data,
    output wire [2:0] out_kind,
    output wire [16:0] out_index,
    output wire out_valid,
    input wire out_ready,
    output wire busy,
    output reg done,error,

    output reg mem_valid,
    input wire mem_ready,
    output reg [18:0] mem_addr,
    output reg [31:0] mem_wdata,
    output reg [3:0] mem_wstrb,
    input wire mem_rvalid,
    output wire mem_rready,
    input wire [31:0] mem_rdata
);

localparam IDLE=0,CONFIG=1,LOAD=2,INIT=3,CTX=4,ROUND=5,
           CH1=6,CH2=7,DISC=8,PACK=9,ABORT=10;

// 505896 logical words = 2023584 bytes.
localparam [18:0]
 A_PAIR=0,A_Y=208832,A_C1=391872,A_C0=445120,
 A_SEED=458432,A_CTX=465088,A_MSG=481472,A_DISC=497856,
 A_HEAD=503880,A_DC=504040,A_D1=504104,A_D2=504168,
 A_ALPHA=504232,A_MASK=505064;

reg [3:0] stage;
reg [4:0] active_profile;
reg [15:0] active_message_len;

wire core_rst_n=rst_n && stage!=ABORT;

wire [1:0] owner=stage==CTX || stage==ROUND ? 2'd1:
                 stage==CH1 ? 2'd2:
                 stage==DISC ? 2'd3:2'd0;

wire [9:0] t,w;
wire [7:0] b,pb,L,n,m,k;
wire [3:0] vw;
wire [15:0] path_len,proof_len;
wire [16:0] sig_len;
wire pg,cfg_valid;
wire [14:0] v_words,w_words;

cross_sign_pack_profile u_p(
 active_profile,t,w,b,pb,L,vw,path_len,proof_len,sig_len
);

cross_vector_profile u_v(
 active_profile,cfg_valid,pg,n,k,m,v_words,w_words
);

wire [7:0] s=b>>1;
wire [8:0] header_len={1'b0,b}+{1'b0,b}+{1'b0,s};

wire [17:0] context_len=
    {3'd0,v_words}+{3'd0,w_words}
    +{10'd0,L}+(pg?{10'd0,n}:18'd0);

wire [17:0] cmt_bytes=t*b;
wire [17:0] seed_words=(t*s)>>2;
wire [17:0] packed_total=t*pb;
wire [17:0] disc_bytes={2'd0,path_len}+{2'd0,proof_len};
wire [17:0] load_len={9'd0,header_len}+{2'd0,active_message_len};

reg launch,done_seen,feed_done,feed_valid,waiting_read;
reg [17:0] load_pos,feed_pos,write_count;
reg [3:0] seg;
reg [9:0] round_id,feed_round;
reg [17:0] round_pair,round_cmt,round_seed,feed_pair,feed_y;
reg [31:0] feed_data;
reg [1:0] read_fmt,read_lane;

wire run=stage>=INIT && stage<=PACK && !launch;
wire can_queue=!mem_valid && !waiting_read;

assign mem_rready=waiting_read;
assign busy=stage!=IDLE;
assign in_ready=stage==LOAD && can_queue && load_pos<load_len;

// Controller interfaces.
wire init_start=launch && stage==INIT;
wire round_start=launch && (stage==CTX || stage==ROUND);
wire chall1_start=launch && stage==CH1;
wire chall2_start=launch && stage==CH2;
wire disclosure_start=launch && stage==DISC;
wire pack_start=launch && stage==PACK;

wire init_iv=run && stage==INIT && feed_valid;
wire round_iv=run && (stage==CTX || stage==ROUND) && feed_valid;
wire chall1_iv=run && stage==CH1 && feed_valid;
wire chall2_iv=run && stage==CH2 && feed_valid;
wire disclosure_iv=run && stage==DISC && feed_valid;
wire pack_iv=run && stage==PACK && feed_valid;

wire init_ir,round_ir,chall1_ir,chall2_ir,disclosure_ir,pack_ir;

wire init_done,round_done,chall1_done,chall2_done;
wire disclosure_done,pack_done;

wire init_error,round_error,chall1_error,chall2_error;
wire disclosure_error,pack_error;

wire init_ov,round_ov,chall1_ov,chall2_ov;
wire disclosure_ov,round_context;

wire [31:0] init_od,chall1_od,disclosure_od;
wire [8:0] round_od,chall2_od;
wire [2:0] init_ok,chall1_ok;
wire [3:0] round_ok;
wire [1:0] chall2_ok;
wire disclosure_ok;
wire [15:0] init_oi,round_oi,chall1_oi,disclosure_oi;
wire [17:0] chall2_oi;

wire init_or=stage==INIT && (init_ok==0 || can_queue);

wire round_store=(round_ok==(pg?4'd2:4'd0))
                 || round_ok==1
                 || round_ok==(pg?4'd3:4'd4)
                 || round_ok==9 || round_ok==10;

wire round_or=(stage==CTX || stage==ROUND)
              && (!round_store || can_queue);

wire chall1_store=chall1_ok==2 || chall1_ok==4 || chall1_ok==5;

wire chall1_or=stage==CH1 && (!chall1_store || can_queue);
wire chall2_or=stage==CH2 && (chall2_ok==0 || can_queue);
wire disclosure_or=stage==DISC && can_queue;

wire pack_ov;
wire [7:0] pack_od;
wire [2:0] pack_ok;
wire [16:0] pack_oi;

assign out_valid=stage==PACK && pack_ov;
assign out_data=pack_od;
assign out_kind=pack_ok;
assign out_index=pack_oi;

`include "cross_sign_full_shared.vh"

cross_sign_chall2 u_chall2(
 .clk(clk),.rst_n(core_rst_n),
 .start(chall2_start),.profile(active_profile),
 .in_data(feed_data[15:0]),
 .in_valid(chall2_iv),.in_ready(chall2_ir),
 .out_kind(chall2_ok),.out_index(chall2_oi),
 .out_data(chall2_od),.out_valid(chall2_ov),
 .out_ready(chall2_or),.busy(),
 .done(chall2_done),.error(chall2_error)
);

cross_sign_pack u_pack(
 .clk(clk),.rst_n(core_rst_n),
 .start(pack_start),.profile(active_profile),
 .in_data(feed_data[7:0]),
 .in_valid(pack_iv),.in_ready(pack_ir),
 .out_kind(pack_ok),.out_index(pack_oi),
 .out_data(pack_od),.out_valid(pack_ov),
 .out_ready(out_ready && stage==PACK),.busy(),
 .done(pack_done),.error(pack_error)
);

wire selected_ir=stage==INIT ? init_ir:
 (stage==CTX || stage==ROUND) ? round_ir:
 stage==CH1 ? chall1_ir:
 stage==CH2 ? chall2_ir:
 stage==DISC ? disclosure_ir:
 stage==PACK ? pack_ir:1'b0;

wire selected_done=stage==INIT ? init_done:
 (stage==CTX || stage==ROUND) ? round_done:
 stage==CH1 ? chall1_done:
 stage==CH2 ? chall2_done:
 stage==DISC ? disclosure_done:
 stage==PACK ? pack_done:1'b0;

wire selected_error=stage==INIT ? init_error:
 (stage==CTX || stage==ROUND) ? round_error:
 stage==CH1 ? chall1_error:
 stage==CH2 ? chall2_error:
 stage==DISC ? disclosure_error:
 stage==PACK ? pack_error:1'b0;

// fmt: 0 = word, 1 = byte, 2 = coefficient pair
reg [18:0] rd_addr;
reg [1:0] rd_fmt,rd_lane;
reg [17:0] seg_len,rel;

always @* begin
 rd_addr=0;rd_fmt=1;rd_lane=0;seg_len=0;rel=0;

 case(stage)
 INIT: begin
    rd_addr=A_HEAD+feed_pos;
    seg_len=header_len;
 end

 CTX: begin
    rd_addr=A_CTX+feed_pos;
    rd_fmt=0;
    seg_len=context_len;
 end

 ROUND: begin
    seg_len={10'd0,b}+{10'd0,s};

    if(feed_pos<s) begin
        rd_addr=A_SEED+round_seed+(feed_pos>>2);
        rd_lane=feed_pos[1:0];
    end else
        rd_addr=A_HEAD+b+feed_pos;
 end

 CH1: case(seg)
    0: begin
        rd_addr=A_C0+feed_pos;
        rd_fmt=0;seg_len=cmt_bytes>>2;
    end
    1: begin
        rd_addr=A_C1+feed_pos;
        seg_len=cmt_bytes;
    end
    2: begin
        rd_addr=A_MSG+(feed_pos>>2);
        rd_lane=feed_pos[1:0];
        seg_len=active_message_len;
    end
    3: begin
        rd_addr=A_HEAD+b+s+feed_pos;
        seg_len=b;
    end
    default: begin end
 endcase

 CH2: case(seg)
    0: begin
        rd_addr=A_ALPHA+feed_round;
        rd_fmt=0;seg_len=1;
    end
    1: begin
        rd_addr=A_PAIR+feed_pair+feed_pos;
        rd_fmt=2;seg_len=n;
    end
    2: begin
        rd_addr=A_D1+feed_pos;seg_len=b;
    end
    default: begin end
 endcase

 DISC: case(seg)
    0: begin
        rd_addr=A_MASK+feed_pos;seg_len=t;
    end
    1: begin
        rd_addr=A_HEAD+b+feed_pos;seg_len=b+s;
    end
    2: begin
        rd_addr=A_C0+feed_pos;
        rd_fmt=0;seg_len=cmt_bytes>>2;
    end
    default: begin end
 endcase

 PACK: case(seg)
    0: begin rd_addr=A_MASK+feed_pos;seg_len=t;end
    1: begin rd_addr=A_HEAD+b+s+feed_pos;seg_len=b;end
    2: begin rd_addr=A_DC+feed_pos;seg_len=b;end
    3: begin rd_addr=A_D2+feed_pos;seg_len=b;end
    4: begin
        rd_addr=A_DISC+(feed_pos>>2);
        rd_lane=feed_pos[1:0];seg_len=disc_bytes;
    end
    5: begin rd_addr=A_C1+feed_pos;seg_len=cmt_bytes;end
    6: begin rd_addr=A_Y+feed_y+feed_pos;seg_len=pb;end
    7: begin
        rd_addr=A_PAIR+feed_pair+feed_pos;
        rd_lane=3;seg_len=L;
    end
    default: begin end
 endcase

 default: begin end
 endcase
end

// Scratch writes with byte enables.
reg wr_fire;
reg [18:0] wr_addr;
reg [31:0] wr_data;
reg [3:0] wr_strb;
reg [17:0] wr_rel;
reg [17:0] expected_writes;

always @* begin
 wr_fire=0;wr_addr=0;wr_data=0;wr_strb=4'hf;
 wr_rel=0;expected_writes=0;

 case(stage)

 LOAD: begin
    wr_fire=in_valid && in_ready;

    if(load_pos<header_len) begin
        wr_addr=A_HEAD+load_pos;
        wr_data={24'd0,in_data};
        wr_strb=1;
    end else begin
        wr_rel=load_pos-header_len;
        wr_addr=A_MSG+(wr_rel>>2);
        wr_strb=4'b0001<<wr_rel[1:0];
        wr_data={4{in_data}};
    end
 end

 INIT: begin
    expected_writes=context_len+seed_words;
    wr_fire=init_ov && init_or && init_ok!=0;
    wr_addr=init_ok==5 ? A_SEED+init_oi:A_CTX+write_count;
    wr_data=init_od;
 end

 ROUND: begin
    expected_writes={10'd0,n}+{10'd0,n}
                    +{10'd0,L}+({10'd0,b}<<1);

    wr_fire=round_ov && round_or && round_store;
    wr_addr=A_PAIR+round_pair+round_oi;

    if(round_ok==(pg?4'd2:4'd0)) begin
        wr_strb=1;
        wr_data={23'd0,round_od};
    end else if(round_ok==1) begin
        wr_strb=6;
        wr_data={15'd0,round_od,8'd0};
    end else if(round_ok==(pg?4'd3:4'd4)) begin
        wr_strb=8;
        wr_data={round_od[7:0],24'd0};
    end else if(round_ok==9) begin
        wr_rel=round_cmt+round_oi;
        wr_addr=A_C0+(wr_rel>>2);
        wr_strb=4'b0001<<wr_rel[1:0];
        wr_data={4{round_od[7:0]}};
    end else begin
        wr_addr=A_C1+round_cmt+round_oi;
        wr_data={23'd0,round_od};
    end
 end

 CH1: begin
    expected_writes=({10'd0,b}<<1)+t;
    wr_fire=chall1_ov && chall1_or && chall1_store;
    wr_addr=(chall1_ok==2?A_DC:chall1_ok==4?A_D1:A_ALPHA)
            +chall1_oi;
    wr_data=chall1_od;
 end

 CH2: begin
    expected_writes=packed_total+b+t;
    wr_fire=chall2_ov && chall2_or && chall2_ok!=0;
    wr_addr=(chall2_ok==1?A_Y:chall2_ok==2?A_D2:A_MASK)
            +chall2_oi;
    wr_data={23'd0,chall2_od};
 end

 DISC: begin
    expected_writes=disc_bytes>>2;
    wr_fire=disclosure_ov && disclosure_or;
    wr_addr=A_DISC+(disclosure_ok?(path_len>>2):0)
            +disclosure_oi;
    wr_data=disclosure_od;
 end

 default: begin end
 endcase
end

wire take_feed=run && feed_valid && selected_ir;

wire rd_issue=run && !done_seen && !feed_done
              && !feed_valid && can_queue
              && selected_ir && !wr_fire && seg_len!=0;

wire [7:0] response_byte=mem_rdata >> {read_lane,3'b000};

task next_stage(input [3:0] ns);
begin
 stage<=ns;launch<=1;done_seen<=0;
 feed_done<=0;feed_pos<=0;seg<=0;feed_round<=0;
 feed_pair<=0;feed_y<=0;write_count<=0;
end
endtask

always @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin
    stage<=IDLE;
    active_profile<=0;active_message_len<=0;
    done<=0;error<=0;launch<=0;
    done_seen<=0;feed_done<=0;feed_valid<=0;
    waiting_read<=0;feed_data<=0;
    read_fmt<=0;read_lane<=0;
    mem_valid<=0;mem_addr<=0;
    mem_wdata<=0;mem_wstrb<=0;
    load_pos<=0;feed_pos<=0;write_count<=0;seg<=0;
    round_id<=0;round_pair<=0;round_cmt<=0;round_seed<=0;
    feed_round<=0;feed_pair<=0;feed_y<=0;

 end else begin
    done<=0;error<=0;launch<=0;

    if(mem_valid && mem_ready) begin
        mem_valid<=0;
        if(mem_wstrb==0)
            waiting_read<=1;
    end

    if(waiting_read && mem_rvalid) begin
        waiting_read<=0;

        if(stage!=ABORT) begin
            feed_valid<=1;

            case(read_fmt)
            1: feed_data<={24'd0,response_byte};
            2: feed_data<={16'd0,mem_rdata[16:8],mem_rdata[6:0]};
            default: feed_data<=mem_rdata;
            endcase
        end
    end

    if(wr_fire && stage!=ABORT) begin
        mem_valid<=1;
        mem_addr<=wr_addr;
        mem_wdata<=wr_data;
        mem_wstrb<=wr_strb;

        if(stage!=LOAD)
            write_count<=write_count+1'b1;

    end else if(rd_issue) begin
        mem_valid<=1;
        mem_addr<=rd_addr;
        mem_wdata<=0;
        mem_wstrb<=0;
        read_fmt<=rd_fmt;
        read_lane<=rd_lane;
    end

    if(take_feed) begin
        feed_valid<=0;

        if(feed_pos==seg_len-1'b1) begin
            feed_pos<=0;

            case(stage)
            CH1:
                if(seg==3)
                    feed_done<=1;
                else if(seg==1 && active_message_len==0)
                    seg<=3;
                else seg<=seg+1'b1;

            DISC:
                if(seg==2) feed_done<=1;
                else seg<=seg+1'b1;

            CH2:
                if(seg==0) seg<=1;
                else if(seg==2) feed_done<=1;
                else if(feed_round==t-1'b1) seg<=2;
                else begin
                    seg<=0;
                    feed_round<=feed_round+1'b1;
                    feed_pair<=feed_pair+n;
                end

            PACK:
                if(seg<7) seg<=seg+1'b1;
                else if(feed_round==t-1'b1) feed_done<=1;
                else begin
                    seg<=6;
                    feed_round<=feed_round+1'b1;
                    feed_pair<=feed_pair+n;
                    feed_y<=feed_y+pb;
                end

            default: feed_done<=1;
            endcase
        end else feed_pos<=feed_pos+1'b1;
    end

    if(run && selected_done)
        done_seen<=1;

    if(run && selected_error)
        stage<=ABORT;
    else case(stage)

    IDLE: if(start) begin
        active_profile<=profile;
        active_message_len<=message_len;
        load_pos<=0;
        stage<=CONFIG;
    end

    CONFIG:
        if(!cfg_valid || active_message_len>65533)
            stage<=ABORT;
        else stage<=LOAD;

    LOAD: begin
        if(wr_fire)
            load_pos<=load_pos+1'b1;

        if(load_pos==load_len && can_queue)
            next_stage(INIT);
    end

    INIT,CTX,ROUND,CH1,CH2,DISC,PACK:
      if(done_seen && can_queue && !feed_valid) begin

        if(!feed_done || write_count!=expected_writes)
            stage<=ABORT;
        else case(stage)

        INIT: next_stage(CTX);

        CTX:
            if(!round_context) stage<=ABORT;
            else begin
                round_id<=0;
                round_pair<=0;
                round_seed<=0;
                round_cmt<=0;
                next_stage(ROUND);
            end

        ROUND:
            if(round_id==t-1'b1)
                next_stage(CH1);
            else begin
                round_id<=round_id+1'b1;
                round_pair<=round_pair+n;
                round_cmt<=round_cmt+b;
                round_seed<=round_seed+(s>>2);
                next_stage(ROUND);
            end

        CH1: next_stage(CH2);
        CH2: next_stage(DISC);
        DISC: next_stage(PACK);

        PACK: begin
            done<=1;
            stage<=IDLE;
        end

        default: stage<=ABORT;
        endcase
    end

    ABORT: begin
        feed_valid<=0;
        if(can_queue) begin
            stage<=IDLE;
            done<=1;
            error<=1;
        end
    end

    default: stage<=ABORT;
    endcase
 end
end
endmodule
