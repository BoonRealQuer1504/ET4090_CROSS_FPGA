module cross_sign_chall2_profile(input wire [4:0] profile,
output reg [9:0] t,w, output reg [7:0] n,b,
output reg [15:0] budget, output reg [17:0] hash_len);
always @* begin t=0; w=0; n=0; b=0; budget=0; hash_len=0; case(profile)
5'd0: begin t=157; w=82; n=127; b=32; budget=457; hash_len=17616; end
5'd1: begin t=256; w=215; n=127; b=32; budget=597; hash_len=28704; end
5'd2: begin t=520; w=488; n=127; b=32; budget=1299; hash_len=58272; end
5'd3: begin t=239; w=125; n=187; b=48; budget=658; hash_len=39244; end
5'd4: begin t=384; w=321; n=187; b=48; budget=1074; hash_len=63024; end
5'd5: begin t=580; w=527; n=187; b=48; budget=1610; hash_len=95168; end
5'd6: begin t=321; w=167; n=251; b=64; budget=1043; hash_len=70684; end
5'd7: begin t=512; w=427; n=251; b=64; budget=1344; hash_len=112704; end
5'd8: begin t=832; w=762; n=251; b=64; budget=2269; hash_len=183104; end
5'd9: begin t=147; w=76; n=55; b=32; budget=434; hash_len=9146; end
5'd10: begin t=256; w=220; n=55; b=32; budget=597; hash_len=15904; end
5'd11: begin t=512; w=484; n=55; b=32; budget=1145; hash_len=31776; end
5'd12: begin t=224; w=119; n=79; b=48; budget=641; hash_len=19984; end
5'd13: begin t=268; w=196; n=79; b=48; budget=806; hash_len=23900; end
5'd14: begin t=512; w=463; n=79; b=48; budget=1248; hash_len=45616; end
5'd15: begin t=300; w=153; n=106; b=64; budget=992; hash_len=36064; end
5'd16: begin t=356; w=258; n=106; b=64; budget=1118; hash_len=42784; end
5'd17: begin t=642; w=575; n=106; b=64; budget=1893; hash_len=77104; end
default: begin end
endcase end endmodule
