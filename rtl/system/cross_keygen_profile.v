module cross_keygen_profile(input wire [4:0] profile,
output reg [7:0] seed_len,syn_len,
output reg [15:0] dsc_sk,v_budget,w_budget,e_budget);
always @* begin
seed_len=0; syn_len=0; dsc_sk=0; v_budget=0; w_budget=0; e_budget=0;
case(profile)
5'd0: begin seed_len=32; syn_len=45; dsc_sk=472; v_budget=3504; w_budget=0; e_budget=90; end
5'd1: begin seed_len=32; syn_len=45; dsc_sk=769; v_budget=3504; w_budget=0; e_budget=90; end
5'd2: begin seed_len=32; syn_len=45; dsc_sk=1561; v_budget=3504; w_budget=0; e_budget=90; end
5'd3: begin seed_len=48; syn_len=67; dsc_sk=718; v_budget=7589; w_budget=0; e_budget=134; end
5'd4: begin seed_len=48; syn_len=67; dsc_sk=1153; v_budget=7589; w_budget=0; e_budget=134; end
5'd5: begin seed_len=48; syn_len=67; dsc_sk=1741; v_budget=7589; w_budget=0; e_budget=134; end
5'd6: begin seed_len=64; syn_len=89; dsc_sk=964; v_budget=13587; w_budget=0; e_budget=179; end
5'd7: begin seed_len=64; syn_len=89; dsc_sk=1537; v_budget=13587; w_budget=0; e_budget=179; end
5'd8: begin seed_len=64; syn_len=89; dsc_sk=2497; v_budget=13587; w_budget=0; e_budget=179; end
5'd9: begin seed_len=32; syn_len=22; dsc_sk=442; v_budget=828; w_budget=710; e_budget=43; end
5'd10: begin seed_len=32; syn_len=22; dsc_sk=769; v_budget=828; w_budget=710; e_budget=43; end
5'd11: begin seed_len=32; syn_len=22; dsc_sk=1537; v_budget=828; w_budget=710; e_budget=43; end
5'd12: begin seed_len=48; syn_len=35; dsc_sk=673; v_budget=1777; w_budget=1457; e_budget=68; end
5'd13: begin seed_len=48; syn_len=35; dsc_sk=805; v_budget=1777; w_budget=1457; e_budget=68; end
5'd14: begin seed_len=48; syn_len=35; dsc_sk=1537; v_budget=1777; w_budget=1457; e_budget=68; end
5'd15: begin seed_len=64; syn_len=42; dsc_sk=901; v_budget=3024; w_budget=2575; e_budget=85; end
5'd16: begin seed_len=64; syn_len=42; dsc_sk=1069; v_budget=3024; w_budget=2575; e_budget=85; end
5'd17: begin seed_len=64; syn_len=42; dsc_sk=1927; v_budget=3024; w_budget=2575; e_budget=85; end
default: begin end
endcase end endmodule
