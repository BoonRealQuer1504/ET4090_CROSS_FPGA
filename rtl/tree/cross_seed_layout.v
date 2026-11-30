// Generated from verified CROSS v2.2 vectors
module cross_seed_layout (
    input wire [4:0] profile,
    input wire [3:0] step,
    output reg cfg_valid,
    output reg [5:0] cfg_seed_bytes,
    output reg [9:0] cfg_t,
    output reg [10:0] cfg_nodes,
    output reg job_valid,
    output reg [10:0] parent_base,
    output reg [10:0] parent_count,
    output reg [10:0] child_base,
    output reg [9:0] fanout,
    output reg [15:0] job_out_len,
    output reg leaf_valid,
    output reg [10:0] leaf_base,
    output reg [10:0] leaf_count
);

always @(*) begin
    cfg_valid = 0;
    cfg_seed_bytes = 0;
    cfg_t = 0;
    cfg_nodes = 0;
    job_valid = 0;
    parent_base = 0;
    parent_count = 0;
    child_base = 0;
    fanout = 0;
    job_out_len = 0;
    leaf_valid = 0;
    leaf_base = 0;
    leaf_count = 0;

    case (profile)
        5'd0: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd16;
            cfg_t = 10'd157;
            cfg_nodes = 11'd162;
        end
        5'd1: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd16;
            cfg_t = 10'd256;
            cfg_nodes = 11'd511;
        end
        5'd2: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd16;
            cfg_t = 10'd520;
            cfg_nodes = 11'd1039;
        end
        5'd3: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd24;
            cfg_t = 10'd239;
            cfg_nodes = 11'd244;
        end
        5'd4: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd24;
            cfg_t = 10'd384;
            cfg_nodes = 11'd767;
        end
        5'd5: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd24;
            cfg_t = 10'd580;
            cfg_nodes = 11'd1159;
        end
        5'd6: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd32;
            cfg_t = 10'd321;
            cfg_nodes = 11'd326;
        end
        5'd7: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd32;
            cfg_t = 10'd512;
            cfg_nodes = 11'd1023;
        end
        5'd8: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd32;
            cfg_t = 10'd832;
            cfg_nodes = 11'd1663;
        end
        5'd9: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd16;
            cfg_t = 10'd147;
            cfg_nodes = 11'd152;
        end
        5'd10: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd16;
            cfg_t = 10'd256;
            cfg_nodes = 11'd511;
        end
        5'd11: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd16;
            cfg_t = 10'd512;
            cfg_nodes = 11'd1023;
        end
        5'd12: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd24;
            cfg_t = 10'd224;
            cfg_nodes = 11'd229;
        end
        5'd13: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd24;
            cfg_t = 10'd268;
            cfg_nodes = 11'd535;
        end
        5'd14: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd24;
            cfg_t = 10'd512;
            cfg_nodes = 11'd1023;
        end
        5'd15: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd32;
            cfg_t = 10'd300;
            cfg_nodes = 11'd305;
        end
        5'd16: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd32;
            cfg_t = 10'd356;
            cfg_nodes = 11'd711;
        end
        5'd17: begin
            cfg_valid = 1;
            cfg_seed_bytes = 6'd32;
            cfg_t = 10'd642;
            cfg_nodes = 11'd1283;
        end
        default: begin end
    endcase

    case ({profile, step})
        9'd0: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd4;
            job_out_len = 16'd64;
        end
        9'd1: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd1;
            child_base = 11'd5;
            fanout = 10'd40;
            job_out_len = 16'd640;
        end
        9'd2: begin
            job_valid = 1;
            parent_base = 11'd2;
            parent_count = 11'd1;
            child_base = 11'd45;
            fanout = 10'd39;
            job_out_len = 16'd624;
        end
        9'd3: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd1;
            child_base = 11'd84;
            fanout = 10'd39;
            job_out_len = 16'd624;
        end
        9'd4: begin
            job_valid = 1;
            parent_base = 11'd4;
            parent_count = 11'd1;
            child_base = 11'd123;
            fanout = 10'd39;
            job_out_len = 16'd624;
        end
        9'd16: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd17: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd18: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd19: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd20: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd16;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd21: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd32;
            child_base = 11'd63;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd22: begin
            job_valid = 1;
            parent_base = 11'd63;
            parent_count = 11'd64;
            child_base = 11'd127;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd23: begin
            job_valid = 1;
            parent_base = 11'd127;
            parent_count = 11'd128;
            child_base = 11'd255;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd32: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd33: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd34: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd35: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd36: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd8;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd37: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd16;
            child_base = 11'd47;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd38: begin
            job_valid = 1;
            parent_base = 11'd47;
            parent_count = 11'd32;
            child_base = 11'd79;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd39: begin
            job_valid = 1;
            parent_base = 11'd79;
            parent_count = 11'd64;
            child_base = 11'd143;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd40: begin
            job_valid = 1;
            parent_base = 11'd143;
            parent_count = 11'd128;
            child_base = 11'd271;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd41: begin
            job_valid = 1;
            parent_base = 11'd271;
            parent_count = 11'd256;
            child_base = 11'd527;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd48: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd4;
            job_out_len = 16'd96;
        end
        9'd49: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd1;
            child_base = 11'd5;
            fanout = 10'd60;
            job_out_len = 16'd1440;
        end
        9'd50: begin
            job_valid = 1;
            parent_base = 11'd2;
            parent_count = 11'd1;
            child_base = 11'd65;
            fanout = 10'd60;
            job_out_len = 16'd1440;
        end
        9'd51: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd1;
            child_base = 11'd125;
            fanout = 10'd60;
            job_out_len = 16'd1440;
        end
        9'd52: begin
            job_valid = 1;
            parent_base = 11'd4;
            parent_count = 11'd1;
            child_base = 11'd185;
            fanout = 10'd59;
            job_out_len = 16'd1416;
        end
        9'd64: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd65: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd66: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd67: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd68: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd16;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd69: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd32;
            child_base = 11'd63;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd70: begin
            job_valid = 1;
            parent_base = 11'd63;
            parent_count = 11'd64;
            child_base = 11'd127;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd71: begin
            job_valid = 1;
            parent_base = 11'd127;
            parent_count = 11'd128;
            child_base = 11'd255;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd72: begin
            job_valid = 1;
            parent_base = 11'd255;
            parent_count = 11'd128;
            child_base = 11'd511;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd80: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd81: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd82: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd83: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd84: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd12;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd85: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd24;
            child_base = 11'd55;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd86: begin
            job_valid = 1;
            parent_base = 11'd55;
            parent_count = 11'd48;
            child_base = 11'd103;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd87: begin
            job_valid = 1;
            parent_base = 11'd103;
            parent_count = 11'd96;
            child_base = 11'd199;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd88: begin
            job_valid = 1;
            parent_base = 11'd199;
            parent_count = 11'd128;
            child_base = 11'd391;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd89: begin
            job_valid = 1;
            parent_base = 11'd391;
            parent_count = 11'd256;
            child_base = 11'd647;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd96: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd4;
            job_out_len = 16'd128;
        end
        9'd97: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd1;
            child_base = 11'd5;
            fanout = 10'd81;
            job_out_len = 16'd2592;
        end
        9'd98: begin
            job_valid = 1;
            parent_base = 11'd2;
            parent_count = 11'd1;
            child_base = 11'd86;
            fanout = 10'd80;
            job_out_len = 16'd2560;
        end
        9'd99: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd1;
            child_base = 11'd166;
            fanout = 10'd80;
            job_out_len = 16'd2560;
        end
        9'd100: begin
            job_valid = 1;
            parent_base = 11'd4;
            parent_count = 11'd1;
            child_base = 11'd246;
            fanout = 10'd80;
            job_out_len = 16'd2560;
        end
        9'd112: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd113: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd114: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd115: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd116: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd16;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd117: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd32;
            child_base = 11'd63;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd118: begin
            job_valid = 1;
            parent_base = 11'd63;
            parent_count = 11'd64;
            child_base = 11'd127;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd119: begin
            job_valid = 1;
            parent_base = 11'd127;
            parent_count = 11'd128;
            child_base = 11'd255;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd120: begin
            job_valid = 1;
            parent_base = 11'd255;
            parent_count = 11'd256;
            child_base = 11'd511;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd128: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd129: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd130: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd131: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd132: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd16;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd133: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd32;
            child_base = 11'd63;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd134: begin
            job_valid = 1;
            parent_base = 11'd63;
            parent_count = 11'd64;
            child_base = 11'd127;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd135: begin
            job_valid = 1;
            parent_base = 11'd127;
            parent_count = 11'd128;
            child_base = 11'd255;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd136: begin
            job_valid = 1;
            parent_base = 11'd255;
            parent_count = 11'd192;
            child_base = 11'd511;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd137: begin
            job_valid = 1;
            parent_base = 11'd511;
            parent_count = 11'd384;
            child_base = 11'd895;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd144: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd4;
            job_out_len = 16'd64;
        end
        9'd145: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd1;
            child_base = 11'd5;
            fanout = 10'd37;
            job_out_len = 16'd592;
        end
        9'd146: begin
            job_valid = 1;
            parent_base = 11'd2;
            parent_count = 11'd1;
            child_base = 11'd42;
            fanout = 10'd37;
            job_out_len = 16'd592;
        end
        9'd147: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd1;
            child_base = 11'd79;
            fanout = 10'd37;
            job_out_len = 16'd592;
        end
        9'd148: begin
            job_valid = 1;
            parent_base = 11'd4;
            parent_count = 11'd1;
            child_base = 11'd116;
            fanout = 10'd36;
            job_out_len = 16'd576;
        end
        9'd160: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd161: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd162: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd163: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd164: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd16;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd165: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd32;
            child_base = 11'd63;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd166: begin
            job_valid = 1;
            parent_base = 11'd63;
            parent_count = 11'd64;
            child_base = 11'd127;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd167: begin
            job_valid = 1;
            parent_base = 11'd127;
            parent_count = 11'd128;
            child_base = 11'd255;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd176: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd177: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd178: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd179: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd180: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd16;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd181: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd32;
            child_base = 11'd63;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd182: begin
            job_valid = 1;
            parent_base = 11'd63;
            parent_count = 11'd64;
            child_base = 11'd127;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd183: begin
            job_valid = 1;
            parent_base = 11'd127;
            parent_count = 11'd128;
            child_base = 11'd255;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd184: begin
            job_valid = 1;
            parent_base = 11'd255;
            parent_count = 11'd256;
            child_base = 11'd511;
            fanout = 10'd2;
            job_out_len = 16'd32;
        end
        9'd192: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd4;
            job_out_len = 16'd96;
        end
        9'd193: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd1;
            child_base = 11'd5;
            fanout = 10'd56;
            job_out_len = 16'd1344;
        end
        9'd194: begin
            job_valid = 1;
            parent_base = 11'd2;
            parent_count = 11'd1;
            child_base = 11'd61;
            fanout = 10'd56;
            job_out_len = 16'd1344;
        end
        9'd195: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd1;
            child_base = 11'd117;
            fanout = 10'd56;
            job_out_len = 16'd1344;
        end
        9'd196: begin
            job_valid = 1;
            parent_base = 11'd4;
            parent_count = 11'd1;
            child_base = 11'd173;
            fanout = 10'd56;
            job_out_len = 16'd1344;
        end
        9'd208: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd209: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd210: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd211: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd212: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd12;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd213: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd16;
            child_base = 11'd55;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd214: begin
            job_valid = 1;
            parent_base = 11'd55;
            parent_count = 11'd32;
            child_base = 11'd87;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd215: begin
            job_valid = 1;
            parent_base = 11'd87;
            parent_count = 11'd64;
            child_base = 11'd151;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd216: begin
            job_valid = 1;
            parent_base = 11'd151;
            parent_count = 11'd128;
            child_base = 11'd279;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd224: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd225: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd226: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd227: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd228: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd16;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd229: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd32;
            child_base = 11'd63;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd230: begin
            job_valid = 1;
            parent_base = 11'd63;
            parent_count = 11'd64;
            child_base = 11'd127;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd231: begin
            job_valid = 1;
            parent_base = 11'd127;
            parent_count = 11'd128;
            child_base = 11'd255;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd232: begin
            job_valid = 1;
            parent_base = 11'd255;
            parent_count = 11'd256;
            child_base = 11'd511;
            fanout = 10'd2;
            job_out_len = 16'd48;
        end
        9'd240: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd4;
            job_out_len = 16'd128;
        end
        9'd241: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd1;
            child_base = 11'd5;
            fanout = 10'd75;
            job_out_len = 16'd2400;
        end
        9'd242: begin
            job_valid = 1;
            parent_base = 11'd2;
            parent_count = 11'd1;
            child_base = 11'd80;
            fanout = 10'd75;
            job_out_len = 16'd2400;
        end
        9'd243: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd1;
            child_base = 11'd155;
            fanout = 10'd75;
            job_out_len = 16'd2400;
        end
        9'd244: begin
            job_valid = 1;
            parent_base = 11'd4;
            parent_count = 11'd1;
            child_base = 11'd230;
            fanout = 10'd75;
            job_out_len = 16'd2400;
        end
        9'd256: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd257: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd258: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd259: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd8;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd260: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd16;
            child_base = 11'd31;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd261: begin
            job_valid = 1;
            parent_base = 11'd31;
            parent_count = 11'd28;
            child_base = 11'd63;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd262: begin
            job_valid = 1;
            parent_base = 11'd63;
            parent_count = 11'd56;
            child_base = 11'd119;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd263: begin
            job_valid = 1;
            parent_base = 11'd119;
            parent_count = 11'd112;
            child_base = 11'd231;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd264: begin
            job_valid = 1;
            parent_base = 11'd231;
            parent_count = 11'd128;
            child_base = 11'd455;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd272: begin
            job_valid = 1;
            parent_base = 11'd0;
            parent_count = 11'd1;
            child_base = 11'd1;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd273: begin
            job_valid = 1;
            parent_base = 11'd1;
            parent_count = 11'd2;
            child_base = 11'd3;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd274: begin
            job_valid = 1;
            parent_base = 11'd3;
            parent_count = 11'd4;
            child_base = 11'd7;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd275: begin
            job_valid = 1;
            parent_base = 11'd7;
            parent_count = 11'd6;
            child_base = 11'd15;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd276: begin
            job_valid = 1;
            parent_base = 11'd15;
            parent_count = 11'd12;
            child_base = 11'd27;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd277: begin
            job_valid = 1;
            parent_base = 11'd27;
            parent_count = 11'd24;
            child_base = 11'd51;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd278: begin
            job_valid = 1;
            parent_base = 11'd51;
            parent_count = 11'd48;
            child_base = 11'd99;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd279: begin
            job_valid = 1;
            parent_base = 11'd99;
            parent_count = 11'd96;
            child_base = 11'd195;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd280: begin
            job_valid = 1;
            parent_base = 11'd195;
            parent_count = 11'd192;
            child_base = 11'd387;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        9'd281: begin
            job_valid = 1;
            parent_base = 11'd387;
            parent_count = 11'd256;
            child_base = 11'd771;
            fanout = 10'd2;
            job_out_len = 16'd64;
        end
        default: begin end
    endcase

    case ({profile, step})
        9'd0: begin
            leaf_valid = 1;
            leaf_base = 11'd5;
            leaf_count = 11'd157;
        end
        9'd16: begin
            leaf_valid = 1;
            leaf_base = 11'd255;
            leaf_count = 11'd256;
        end
        9'd32: begin
            leaf_valid = 1;
            leaf_base = 11'd527;
            leaf_count = 11'd512;
        end
        9'd33: begin
            leaf_valid = 1;
            leaf_base = 11'd23;
            leaf_count = 11'd8;
        end
        9'd48: begin
            leaf_valid = 1;
            leaf_base = 11'd5;
            leaf_count = 11'd239;
        end
        9'd64: begin
            leaf_valid = 1;
            leaf_base = 11'd511;
            leaf_count = 11'd256;
        end
        9'd65: begin
            leaf_valid = 1;
            leaf_base = 11'd383;
            leaf_count = 11'd128;
        end
        9'd80: begin
            leaf_valid = 1;
            leaf_base = 11'd647;
            leaf_count = 11'd512;
        end
        9'd81: begin
            leaf_valid = 1;
            leaf_base = 11'd327;
            leaf_count = 11'd64;
        end
        9'd82: begin
            leaf_valid = 1;
            leaf_base = 11'd27;
            leaf_count = 11'd4;
        end
        9'd96: begin
            leaf_valid = 1;
            leaf_base = 11'd5;
            leaf_count = 11'd321;
        end
        9'd112: begin
            leaf_valid = 1;
            leaf_base = 11'd511;
            leaf_count = 11'd512;
        end
        9'd128: begin
            leaf_valid = 1;
            leaf_base = 11'd895;
            leaf_count = 11'd768;
        end
        9'd129: begin
            leaf_valid = 1;
            leaf_base = 11'd447;
            leaf_count = 11'd64;
        end
        9'd144: begin
            leaf_valid = 1;
            leaf_base = 11'd5;
            leaf_count = 11'd147;
        end
        9'd160: begin
            leaf_valid = 1;
            leaf_base = 11'd255;
            leaf_count = 11'd256;
        end
        9'd176: begin
            leaf_valid = 1;
            leaf_base = 11'd511;
            leaf_count = 11'd512;
        end
        9'd192: begin
            leaf_valid = 1;
            leaf_base = 11'd5;
            leaf_count = 11'd224;
        end
        9'd208: begin
            leaf_valid = 1;
            leaf_base = 11'd279;
            leaf_count = 11'd256;
        end
        9'd209: begin
            leaf_valid = 1;
            leaf_base = 11'd47;
            leaf_count = 11'd8;
        end
        9'd210: begin
            leaf_valid = 1;
            leaf_base = 11'd27;
            leaf_count = 11'd4;
        end
        9'd224: begin
            leaf_valid = 1;
            leaf_base = 11'd511;
            leaf_count = 11'd512;
        end
        9'd240: begin
            leaf_valid = 1;
            leaf_base = 11'd5;
            leaf_count = 11'd300;
        end
        9'd256: begin
            leaf_valid = 1;
            leaf_base = 11'd455;
            leaf_count = 11'd256;
        end
        9'd257: begin
            leaf_valid = 1;
            leaf_base = 11'd359;
            leaf_count = 11'd96;
        end
        9'd258: begin
            leaf_valid = 1;
            leaf_base = 11'd59;
            leaf_count = 11'd4;
        end
        9'd272: begin
            leaf_valid = 1;
            leaf_base = 11'd771;
            leaf_count = 11'd512;
        end
        9'd273: begin
            leaf_valid = 1;
            leaf_base = 11'd643;
            leaf_count = 11'd128;
        end
        9'd274: begin
            leaf_valid = 1;
            leaf_base = 11'd13;
            leaf_count = 11'd2;
        end
        default: begin end
    endcase
end
endmodule
