module cross_sign_pack_profile(input wire [4:0] profile,
output reg [9:0] t,w, output reg [7:0] b,pb,L,
output reg [3:0] vw,
output reg [15:0] path_len,proof_len,
output reg [16:0] sig_len);
always @* begin t=0;w=0;b=0;pb=0;L=0;vw=0;
path_len=0;proof_len=0;sig_len=0; case(profile)
5'd0: begin t=157;w=82;b=32;pb=112;L=127;vw=3;path_len=1312;proof_len=2624;sig_len=18432;end
5'd1: begin t=256;w=215;b=32;pb=112;L=127;vw=3;path_len=1728;proof_len=3456;sig_len=13152;end
5'd2: begin t=520;w=488;b=32;pb=112;L=127;vw=3;path_len=2064;proof_len=4128;sig_len=12432;end
5'd3: begin t=239;w=125;b=48;pb=164;L=187;vw=3;path_len=3000;proof_len=6000;sig_len=41406;end
5'd4: begin t=384;w=321;b=48;pb=164;L=187;vw=3;path_len=3960;proof_len=7920;sig_len=29853;end
5'd5: begin t=580;w=527;b=48;pb=164;L=187;vw=3;path_len=4416;proof_len=8832;sig_len=28391;end
5'd6: begin t=321;w=167;b=64;pb=220;L=251;vw=3;path_len=5344;proof_len=10688;sig_len=74590;end
5'd7: begin t=512;w=427;b=64;pb=220;L=251;vw=3;path_len=7040;proof_len=14080;sig_len=53527;end
5'd8: begin t=832;w=762;b=64;pb=220;L=251;vw=3;path_len=8032;proof_len=16064;sig_len=50818;end
5'd9: begin t=147;w=76;b=32;pb=62;L=25;vw=7;path_len=1216;proof_len=2432;sig_len=11980;end
5'd10: begin t=256;w=220;b=32;pb=62;L=25;vw=7;path_len=1616;proof_len=3232;sig_len=9120;end
5'd11: begin t=512;w=484;b=32;pb=62;L=25;vw=7;path_len=1872;proof_len=3744;sig_len=8960;end
5'd12: begin t=224;w=119;b=48;pb=89;L=40;vw=7;path_len=2856;proof_len=5712;sig_len=26772;end
5'd13: begin t=268;w=196;b=48;pb=89;L=40;vw=7;path_len=3312;proof_len=6624;sig_len=22464;end
5'd14: begin t=512;w=463;b=48;pb=89;L=40;vw=7;path_len=3960;proof_len=7920;sig_len=20452;end
5'd15: begin t=300;w=153;b=64;pb=120;L=48;vw=7;path_len=4896;proof_len=9792;sig_len=48102;end
5'd16: begin t=356;w=258;b=64;pb=120;L=48;vw=7;path_len=5920;proof_len=11840;sig_len=40100;end
5'd17: begin t=642;w=575;b=64;pb=120;L=48;vw=7;path_len=7040;proof_len=14080;sig_len=36454;end
default: begin end
endcase end endmodule
