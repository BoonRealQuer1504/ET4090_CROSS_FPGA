module cross_sign_chall1_profile(input wire [4:0] profile,
output reg [15:0] rounds,budget,cmt_bytes,
output reg [7:0] digest_bytes, output reg [1:0] field_sel);
always @* begin rounds=0; budget=0; cmt_bytes=0; digest_bytes=0; field_sel=0; case(profile)
5'd0: begin rounds=157; digest_bytes=32; field_sel=1; budget=178; cmt_bytes=5024; end
5'd1: begin rounds=256; digest_bytes=32; field_sel=1; budget=272; cmt_bytes=8192; end
5'd2: begin rounds=520; digest_bytes=32; field_sel=1; budget=517; cmt_bytes=16640; end
5'd3: begin rounds=239; digest_bytes=48; field_sel=1; budget=271; cmt_bytes=11472; end
5'd4: begin rounds=384; digest_bytes=48; field_sel=1; budget=407; cmt_bytes=18432; end
5'd5: begin rounds=580; digest_bytes=48; field_sel=1; budget=590; cmt_bytes=27840; end
5'd6: begin rounds=321; digest_bytes=64; field_sel=1; budget=364; cmt_bytes=20544; end
5'd7: begin rounds=512; digest_bytes=64; field_sel=1; budget=544; cmt_bytes=32768; end
5'd8: begin rounds=832; digest_bytes=64; field_sel=1; budget=842; cmt_bytes=53248; end
5'd9: begin rounds=147; digest_bytes=32; field_sel=2; budget=206; cmt_bytes=4704; end
5'd10: begin rounds=256; digest_bytes=32; field_sel=2; budget=336; cmt_bytes=8192; end
5'd11: begin rounds=512; digest_bytes=32; field_sel=2; budget=636; cmt_bytes=16384; end
5'd12: begin rounds=224; digest_bytes=48; field_sel=2; budget=313; cmt_bytes=10752; end
5'd13: begin rounds=268; digest_bytes=48; field_sel=2; budget=366; cmt_bytes=12864; end
5'd14: begin rounds=512; digest_bytes=48; field_sel=2; budget=655; cmt_bytes=24576; end
5'd15: begin rounds=300; digest_bytes=64; field_sel=2; budget=420; cmt_bytes=19200; end
5'd16: begin rounds=356; digest_bytes=64; field_sel=2; budget=488; cmt_bytes=22784; end
5'd17: begin rounds=642; digest_bytes=64; field_sel=2; budget=825; cmt_bytes=41088; end
default: begin end
endcase end endmodule
