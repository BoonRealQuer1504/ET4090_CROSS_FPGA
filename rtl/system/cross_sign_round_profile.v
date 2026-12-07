module cross_sign_round_profile(input wire [4:0] profile,
output reg [15:0] rounds,u_budget);
always @* begin rounds=0; u_budget=0; case(profile)
5'd0: begin rounds=16'd157; u_budget=16'd141; end
5'd1: begin rounds=16'd256; u_budget=16'd141; end
5'd2: begin rounds=16'd520; u_budget=16'd141; end
5'd3: begin rounds=16'd239; u_budget=16'd210; end
5'd4: begin rounds=16'd384; u_budget=16'd210; end
5'd5: begin rounds=16'd580; u_budget=16'd210; end
5'd6: begin rounds=16'd321; u_budget=16'd281; end
5'd7: begin rounds=16'd512; u_budget=16'd281; end
5'd8: begin rounds=16'd832; u_budget=16'd281; end
5'd9: begin rounds=16'd147; u_budget=16'd92; end
5'd10: begin rounds=16'd256; u_budget=16'd92; end
5'd11: begin rounds=16'd512; u_budget=16'd92; end
5'd12: begin rounds=16'd224; u_budget=16'd134; end
5'd13: begin rounds=16'd268; u_budget=16'd134; end
5'd14: begin rounds=16'd512; u_budget=16'd134; end
5'd15: begin rounds=16'd300; u_budget=16'd179; end
5'd16: begin rounds=16'd356; u_budget=16'd179; end
5'd17: begin rounds=16'd642; u_budget=16'd179; end
default: begin end
endcase end endmodule
