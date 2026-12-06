module cross_vector_profile(input wire [4:0] profile,
output reg valid, pg, output reg [7:0] n,k,m,
output reg [14:0] v_words,w_words);
always @* begin valid=1; pg=0; n=0; k=0; m=0; v_words=0; w_words=0;
case(profile)
5'd0: begin pg=0; n=127; k=76; m=0; v_words=3876; w_words=0; end
5'd1: begin pg=0; n=127; k=76; m=0; v_words=3876; w_words=0; end
5'd2: begin pg=0; n=127; k=76; m=0; v_words=3876; w_words=0; end
5'd3: begin pg=0; n=187; k=111; m=0; v_words=8436; w_words=0; end
5'd4: begin pg=0; n=187; k=111; m=0; v_words=8436; w_words=0; end
5'd5: begin pg=0; n=187; k=111; m=0; v_words=8436; w_words=0; end
5'd6: begin pg=0; n=251; k=150; m=0; v_words=15150; w_words=0; end
5'd7: begin pg=0; n=251; k=150; m=0; v_words=15150; w_words=0; end
5'd8: begin pg=0; n=251; k=150; m=0; v_words=15150; w_words=0; end
5'd9: begin pg=1; n=55; k=36; m=25; v_words=684; w_words=750; end
5'd10: begin pg=1; n=55; k=36; m=25; v_words=684; w_words=750; end
5'd11: begin pg=1; n=55; k=36; m=25; v_words=684; w_words=750; end
5'd12: begin pg=1; n=79; k=48; m=40; v_words=1488; w_words=1560; end
5'd13: begin pg=1; n=79; k=48; m=40; v_words=1488; w_words=1560; end
5'd14: begin pg=1; n=79; k=48; m=40; v_words=1488; w_words=1560; end
5'd15: begin pg=1; n=106; k=69; m=48; v_words=2553; w_words=2784; end
5'd16: begin pg=1; n=106; k=69; m=48; v_words=2553; w_words=2784; end
5'd17: begin pg=1; n=106; k=69; m=48; v_words=2553; w_words=2784; end
default: valid=0; endcase end endmodule
