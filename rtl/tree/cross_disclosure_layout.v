module cross_disclosure_layout(
    input wire [4:0] profile,
    input wire [10:0] node_index, round_index,
    output reg cfg_valid, cfg_fast,
    output reg [10:0] cfg_t, cfg_nodes,
    output reg [10:0] cfg_weight, cfg_slots,
    output reg [5:0] cfg_seed_bytes,
    output reg [15:0] cfg_seed_payload,
    output reg [15:0] cfg_hash_payload,
    output reg [10:0] leaf_addr, father_addr,
    output reg [10:0] first_child,
    output reg has_child,
    output reg [10:0] fast_parent, fast_child,
    output reg [15:0] fast_msg_len
);
always @* begin
    cfg_valid=0; cfg_fast=0;
    cfg_t=0; cfg_nodes=0;
    cfg_weight=0; cfg_slots=0;
    cfg_seed_bytes=0;
    cfg_seed_payload=0; cfg_hash_payload=0;
    leaf_addr=0; father_addr=0;
    first_child=0; has_child=0;
    fast_parent=0; fast_child=0; fast_msg_len=0;
    case(profile)
        5'd0: begin
            cfg_valid=1;
            cfg_fast=1'b1;
            cfg_t=11'd157;
            cfg_nodes=11'd162;
            cfg_weight=11'd82;
            cfg_slots=11'd82;
            cfg_seed_bytes=6'd16;
            cfg_seed_payload=16'd328;
            cfg_hash_payload=16'd656;
            if(round_index >= 11'd0 &&
               round_index < 11'd157)
                leaf_addr=11'd5+(round_index-11'd0);
            case(node_index)
                11'd0: begin
                    fast_parent=11'd1;
                    fast_child=11'd5;
                    fast_msg_len=16'd1280;
                end
                11'd1: begin
                    fast_parent=11'd2;
                    fast_child=11'd45;
                    fast_msg_len=16'd1248;
                end
                11'd2: begin
                    fast_parent=11'd3;
                    fast_child=11'd84;
                    fast_msg_len=16'd1248;
                end
                11'd3: begin
                    fast_parent=11'd4;
                    fast_child=11'd123;
                    fast_msg_len=16'd1248;
                end
                11'd4: begin
                    fast_parent=11'd0;
                    fast_child=11'd1;
                    fast_msg_len=16'd128;
                end
                default: ;
            endcase
        end
        5'd1: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd256;
            cfg_nodes=11'd511;
            cfg_weight=11'd215;
            cfg_slots=11'd108;
            cfg_seed_bytes=6'd16;
            cfg_seed_payload=16'd432;
            cfg_hash_payload=16'd864;
            if(round_index >= 11'd0 &&
               round_index < 11'd256)
                leaf_addr=11'd255+(round_index-11'd0);
            if(node_index >= 11'd255 &&
               node_index < 11'd511)
                father_addr=11'd127+((node_index-11'd255)>>1);
            if(node_index >= 11'd127 &&
               node_index < 11'd255) begin
                has_child=1;
                first_child=11'd255+((node_index-11'd127)<<1);
            end
            if(node_index >= 11'd127 &&
               node_index < 11'd255)
                father_addr=11'd63+((node_index-11'd127)>>1);
            if(node_index >= 11'd63 &&
               node_index < 11'd127) begin
                has_child=1;
                first_child=11'd127+((node_index-11'd63)<<1);
            end
            if(node_index >= 11'd63 &&
               node_index < 11'd127)
                father_addr=11'd31+((node_index-11'd63)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd63) begin
                has_child=1;
                first_child=11'd63+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd63)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd31) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd2: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd520;
            cfg_nodes=11'd1039;
            cfg_weight=11'd488;
            cfg_slots=11'd129;
            cfg_seed_bytes=6'd16;
            cfg_seed_payload=16'd516;
            cfg_hash_payload=16'd1032;
            if(round_index >= 11'd0 &&
               round_index < 11'd512)
                leaf_addr=11'd527+(round_index-11'd0);
            if(round_index >= 11'd512 &&
               round_index < 11'd520)
                leaf_addr=11'd23+(round_index-11'd512);
            if(node_index >= 11'd527 &&
               node_index < 11'd1039)
                father_addr=11'd271+((node_index-11'd527)>>1);
            if(node_index >= 11'd271 &&
               node_index < 11'd527) begin
                has_child=1;
                first_child=11'd527+((node_index-11'd271)<<1);
            end
            if(node_index >= 11'd271 &&
               node_index < 11'd527)
                father_addr=11'd143+((node_index-11'd271)>>1);
            if(node_index >= 11'd143 &&
               node_index < 11'd271) begin
                has_child=1;
                first_child=11'd271+((node_index-11'd143)<<1);
            end
            if(node_index >= 11'd143 &&
               node_index < 11'd271)
                father_addr=11'd79+((node_index-11'd143)>>1);
            if(node_index >= 11'd79 &&
               node_index < 11'd143) begin
                has_child=1;
                first_child=11'd143+((node_index-11'd79)<<1);
            end
            if(node_index >= 11'd79 &&
               node_index < 11'd143)
                father_addr=11'd47+((node_index-11'd79)>>1);
            if(node_index >= 11'd47 &&
               node_index < 11'd79) begin
                has_child=1;
                first_child=11'd79+((node_index-11'd47)<<1);
            end
            if(node_index >= 11'd47 &&
               node_index < 11'd79)
                father_addr=11'd31+((node_index-11'd47)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd47) begin
                has_child=1;
                first_child=11'd47+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd47)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd23) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd3: begin
            cfg_valid=1;
            cfg_fast=1'b1;
            cfg_t=11'd239;
            cfg_nodes=11'd244;
            cfg_weight=11'd125;
            cfg_slots=11'd125;
            cfg_seed_bytes=6'd24;
            cfg_seed_payload=16'd750;
            cfg_hash_payload=16'd1500;
            if(round_index >= 11'd0 &&
               round_index < 11'd239)
                leaf_addr=11'd5+(round_index-11'd0);
            case(node_index)
                11'd0: begin
                    fast_parent=11'd1;
                    fast_child=11'd5;
                    fast_msg_len=16'd2880;
                end
                11'd1: begin
                    fast_parent=11'd2;
                    fast_child=11'd65;
                    fast_msg_len=16'd2880;
                end
                11'd2: begin
                    fast_parent=11'd3;
                    fast_child=11'd125;
                    fast_msg_len=16'd2880;
                end
                11'd3: begin
                    fast_parent=11'd4;
                    fast_child=11'd185;
                    fast_msg_len=16'd2832;
                end
                11'd4: begin
                    fast_parent=11'd0;
                    fast_child=11'd1;
                    fast_msg_len=16'd192;
                end
                default: ;
            endcase
        end
        5'd4: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd384;
            cfg_nodes=11'd767;
            cfg_weight=11'd321;
            cfg_slots=11'd165;
            cfg_seed_bytes=6'd24;
            cfg_seed_payload=16'd990;
            cfg_hash_payload=16'd1980;
            if(round_index >= 11'd0 &&
               round_index < 11'd256)
                leaf_addr=11'd511+(round_index-11'd0);
            if(round_index >= 11'd256 &&
               round_index < 11'd384)
                leaf_addr=11'd383+(round_index-11'd256);
            if(node_index >= 11'd511 &&
               node_index < 11'd767)
                father_addr=11'd255+((node_index-11'd511)>>1);
            if(node_index >= 11'd255 &&
               node_index < 11'd383) begin
                has_child=1;
                first_child=11'd511+((node_index-11'd255)<<1);
            end
            if(node_index >= 11'd255 &&
               node_index < 11'd511)
                father_addr=11'd127+((node_index-11'd255)>>1);
            if(node_index >= 11'd127 &&
               node_index < 11'd255) begin
                has_child=1;
                first_child=11'd255+((node_index-11'd127)<<1);
            end
            if(node_index >= 11'd127 &&
               node_index < 11'd255)
                father_addr=11'd63+((node_index-11'd127)>>1);
            if(node_index >= 11'd63 &&
               node_index < 11'd127) begin
                has_child=1;
                first_child=11'd127+((node_index-11'd63)<<1);
            end
            if(node_index >= 11'd63 &&
               node_index < 11'd127)
                father_addr=11'd31+((node_index-11'd63)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd63) begin
                has_child=1;
                first_child=11'd63+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd63)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd31) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd5: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd580;
            cfg_nodes=11'd1159;
            cfg_weight=11'd527;
            cfg_slots=11'd184;
            cfg_seed_bytes=6'd24;
            cfg_seed_payload=16'd1104;
            cfg_hash_payload=16'd2208;
            if(round_index >= 11'd0 &&
               round_index < 11'd512)
                leaf_addr=11'd647+(round_index-11'd0);
            if(round_index >= 11'd512 &&
               round_index < 11'd576)
                leaf_addr=11'd327+(round_index-11'd512);
            if(round_index >= 11'd576 &&
               round_index < 11'd580)
                leaf_addr=11'd27+(round_index-11'd576);
            if(node_index >= 11'd647 &&
               node_index < 11'd1159)
                father_addr=11'd391+((node_index-11'd647)>>1);
            if(node_index >= 11'd391 &&
               node_index < 11'd647) begin
                has_child=1;
                first_child=11'd647+((node_index-11'd391)<<1);
            end
            if(node_index >= 11'd391 &&
               node_index < 11'd647)
                father_addr=11'd199+((node_index-11'd391)>>1);
            if(node_index >= 11'd199 &&
               node_index < 11'd327) begin
                has_child=1;
                first_child=11'd391+((node_index-11'd199)<<1);
            end
            if(node_index >= 11'd199 &&
               node_index < 11'd391)
                father_addr=11'd103+((node_index-11'd199)>>1);
            if(node_index >= 11'd103 &&
               node_index < 11'd199) begin
                has_child=1;
                first_child=11'd199+((node_index-11'd103)<<1);
            end
            if(node_index >= 11'd103 &&
               node_index < 11'd199)
                father_addr=11'd55+((node_index-11'd103)>>1);
            if(node_index >= 11'd55 &&
               node_index < 11'd103) begin
                has_child=1;
                first_child=11'd103+((node_index-11'd55)<<1);
            end
            if(node_index >= 11'd55 &&
               node_index < 11'd103)
                father_addr=11'd31+((node_index-11'd55)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd55) begin
                has_child=1;
                first_child=11'd55+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd55)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd27) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd6: begin
            cfg_valid=1;
            cfg_fast=1'b1;
            cfg_t=11'd321;
            cfg_nodes=11'd326;
            cfg_weight=11'd167;
            cfg_slots=11'd167;
            cfg_seed_bytes=6'd32;
            cfg_seed_payload=16'd1336;
            cfg_hash_payload=16'd2672;
            if(round_index >= 11'd0 &&
               round_index < 11'd321)
                leaf_addr=11'd5+(round_index-11'd0);
            case(node_index)
                11'd0: begin
                    fast_parent=11'd1;
                    fast_child=11'd5;
                    fast_msg_len=16'd5184;
                end
                11'd1: begin
                    fast_parent=11'd2;
                    fast_child=11'd86;
                    fast_msg_len=16'd5120;
                end
                11'd2: begin
                    fast_parent=11'd3;
                    fast_child=11'd166;
                    fast_msg_len=16'd5120;
                end
                11'd3: begin
                    fast_parent=11'd4;
                    fast_child=11'd246;
                    fast_msg_len=16'd5120;
                end
                11'd4: begin
                    fast_parent=11'd0;
                    fast_child=11'd1;
                    fast_msg_len=16'd256;
                end
                default: ;
            endcase
        end
        5'd7: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd512;
            cfg_nodes=11'd1023;
            cfg_weight=11'd427;
            cfg_slots=11'd220;
            cfg_seed_bytes=6'd32;
            cfg_seed_payload=16'd1760;
            cfg_hash_payload=16'd3520;
            if(round_index >= 11'd0 &&
               round_index < 11'd512)
                leaf_addr=11'd511+(round_index-11'd0);
            if(node_index >= 11'd511 &&
               node_index < 11'd1023)
                father_addr=11'd255+((node_index-11'd511)>>1);
            if(node_index >= 11'd255 &&
               node_index < 11'd511) begin
                has_child=1;
                first_child=11'd511+((node_index-11'd255)<<1);
            end
            if(node_index >= 11'd255 &&
               node_index < 11'd511)
                father_addr=11'd127+((node_index-11'd255)>>1);
            if(node_index >= 11'd127 &&
               node_index < 11'd255) begin
                has_child=1;
                first_child=11'd255+((node_index-11'd127)<<1);
            end
            if(node_index >= 11'd127 &&
               node_index < 11'd255)
                father_addr=11'd63+((node_index-11'd127)>>1);
            if(node_index >= 11'd63 &&
               node_index < 11'd127) begin
                has_child=1;
                first_child=11'd127+((node_index-11'd63)<<1);
            end
            if(node_index >= 11'd63 &&
               node_index < 11'd127)
                father_addr=11'd31+((node_index-11'd63)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd63) begin
                has_child=1;
                first_child=11'd63+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd63)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd31) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd8: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd832;
            cfg_nodes=11'd1663;
            cfg_weight=11'd762;
            cfg_slots=11'd251;
            cfg_seed_bytes=6'd32;
            cfg_seed_payload=16'd2008;
            cfg_hash_payload=16'd4016;
            if(round_index >= 11'd0 &&
               round_index < 11'd768)
                leaf_addr=11'd895+(round_index-11'd0);
            if(round_index >= 11'd768 &&
               round_index < 11'd832)
                leaf_addr=11'd447+(round_index-11'd768);
            if(node_index >= 11'd895 &&
               node_index < 11'd1663)
                father_addr=11'd511+((node_index-11'd895)>>1);
            if(node_index >= 11'd511 &&
               node_index < 11'd895) begin
                has_child=1;
                first_child=11'd895+((node_index-11'd511)<<1);
            end
            if(node_index >= 11'd511 &&
               node_index < 11'd895)
                father_addr=11'd255+((node_index-11'd511)>>1);
            if(node_index >= 11'd255 &&
               node_index < 11'd447) begin
                has_child=1;
                first_child=11'd511+((node_index-11'd255)<<1);
            end
            if(node_index >= 11'd255 &&
               node_index < 11'd511)
                father_addr=11'd127+((node_index-11'd255)>>1);
            if(node_index >= 11'd127 &&
               node_index < 11'd255) begin
                has_child=1;
                first_child=11'd255+((node_index-11'd127)<<1);
            end
            if(node_index >= 11'd127 &&
               node_index < 11'd255)
                father_addr=11'd63+((node_index-11'd127)>>1);
            if(node_index >= 11'd63 &&
               node_index < 11'd127) begin
                has_child=1;
                first_child=11'd127+((node_index-11'd63)<<1);
            end
            if(node_index >= 11'd63 &&
               node_index < 11'd127)
                father_addr=11'd31+((node_index-11'd63)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd63) begin
                has_child=1;
                first_child=11'd63+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd63)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd31) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd9: begin
            cfg_valid=1;
            cfg_fast=1'b1;
            cfg_t=11'd147;
            cfg_nodes=11'd152;
            cfg_weight=11'd76;
            cfg_slots=11'd76;
            cfg_seed_bytes=6'd16;
            cfg_seed_payload=16'd304;
            cfg_hash_payload=16'd608;
            if(round_index >= 11'd0 &&
               round_index < 11'd147)
                leaf_addr=11'd5+(round_index-11'd0);
            case(node_index)
                11'd0: begin
                    fast_parent=11'd1;
                    fast_child=11'd5;
                    fast_msg_len=16'd1184;
                end
                11'd1: begin
                    fast_parent=11'd2;
                    fast_child=11'd42;
                    fast_msg_len=16'd1184;
                end
                11'd2: begin
                    fast_parent=11'd3;
                    fast_child=11'd79;
                    fast_msg_len=16'd1184;
                end
                11'd3: begin
                    fast_parent=11'd4;
                    fast_child=11'd116;
                    fast_msg_len=16'd1152;
                end
                11'd4: begin
                    fast_parent=11'd0;
                    fast_child=11'd1;
                    fast_msg_len=16'd128;
                end
                default: ;
            endcase
        end
        5'd10: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd256;
            cfg_nodes=11'd511;
            cfg_weight=11'd220;
            cfg_slots=11'd101;
            cfg_seed_bytes=6'd16;
            cfg_seed_payload=16'd404;
            cfg_hash_payload=16'd808;
            if(round_index >= 11'd0 &&
               round_index < 11'd256)
                leaf_addr=11'd255+(round_index-11'd0);
            if(node_index >= 11'd255 &&
               node_index < 11'd511)
                father_addr=11'd127+((node_index-11'd255)>>1);
            if(node_index >= 11'd127 &&
               node_index < 11'd255) begin
                has_child=1;
                first_child=11'd255+((node_index-11'd127)<<1);
            end
            if(node_index >= 11'd127 &&
               node_index < 11'd255)
                father_addr=11'd63+((node_index-11'd127)>>1);
            if(node_index >= 11'd63 &&
               node_index < 11'd127) begin
                has_child=1;
                first_child=11'd127+((node_index-11'd63)<<1);
            end
            if(node_index >= 11'd63 &&
               node_index < 11'd127)
                father_addr=11'd31+((node_index-11'd63)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd63) begin
                has_child=1;
                first_child=11'd63+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd63)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd31) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd11: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd512;
            cfg_nodes=11'd1023;
            cfg_weight=11'd484;
            cfg_slots=11'd117;
            cfg_seed_bytes=6'd16;
            cfg_seed_payload=16'd468;
            cfg_hash_payload=16'd936;
            if(round_index >= 11'd0 &&
               round_index < 11'd512)
                leaf_addr=11'd511+(round_index-11'd0);
            if(node_index >= 11'd511 &&
               node_index < 11'd1023)
                father_addr=11'd255+((node_index-11'd511)>>1);
            if(node_index >= 11'd255 &&
               node_index < 11'd511) begin
                has_child=1;
                first_child=11'd511+((node_index-11'd255)<<1);
            end
            if(node_index >= 11'd255 &&
               node_index < 11'd511)
                father_addr=11'd127+((node_index-11'd255)>>1);
            if(node_index >= 11'd127 &&
               node_index < 11'd255) begin
                has_child=1;
                first_child=11'd255+((node_index-11'd127)<<1);
            end
            if(node_index >= 11'd127 &&
               node_index < 11'd255)
                father_addr=11'd63+((node_index-11'd127)>>1);
            if(node_index >= 11'd63 &&
               node_index < 11'd127) begin
                has_child=1;
                first_child=11'd127+((node_index-11'd63)<<1);
            end
            if(node_index >= 11'd63 &&
               node_index < 11'd127)
                father_addr=11'd31+((node_index-11'd63)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd63) begin
                has_child=1;
                first_child=11'd63+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd63)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd31) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd12: begin
            cfg_valid=1;
            cfg_fast=1'b1;
            cfg_t=11'd224;
            cfg_nodes=11'd229;
            cfg_weight=11'd119;
            cfg_slots=11'd119;
            cfg_seed_bytes=6'd24;
            cfg_seed_payload=16'd714;
            cfg_hash_payload=16'd1428;
            if(round_index >= 11'd0 &&
               round_index < 11'd224)
                leaf_addr=11'd5+(round_index-11'd0);
            case(node_index)
                11'd0: begin
                    fast_parent=11'd1;
                    fast_child=11'd5;
                    fast_msg_len=16'd2688;
                end
                11'd1: begin
                    fast_parent=11'd2;
                    fast_child=11'd61;
                    fast_msg_len=16'd2688;
                end
                11'd2: begin
                    fast_parent=11'd3;
                    fast_child=11'd117;
                    fast_msg_len=16'd2688;
                end
                11'd3: begin
                    fast_parent=11'd4;
                    fast_child=11'd173;
                    fast_msg_len=16'd2688;
                end
                11'd4: begin
                    fast_parent=11'd0;
                    fast_child=11'd1;
                    fast_msg_len=16'd192;
                end
                default: ;
            endcase
        end
        5'd13: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd268;
            cfg_nodes=11'd535;
            cfg_weight=11'd196;
            cfg_slots=11'd138;
            cfg_seed_bytes=6'd24;
            cfg_seed_payload=16'd828;
            cfg_hash_payload=16'd1656;
            if(round_index >= 11'd0 &&
               round_index < 11'd256)
                leaf_addr=11'd279+(round_index-11'd0);
            if(round_index >= 11'd256 &&
               round_index < 11'd264)
                leaf_addr=11'd47+(round_index-11'd256);
            if(round_index >= 11'd264 &&
               round_index < 11'd268)
                leaf_addr=11'd27+(round_index-11'd264);
            if(node_index >= 11'd279 &&
               node_index < 11'd535)
                father_addr=11'd151+((node_index-11'd279)>>1);
            if(node_index >= 11'd151 &&
               node_index < 11'd279) begin
                has_child=1;
                first_child=11'd279+((node_index-11'd151)<<1);
            end
            if(node_index >= 11'd151 &&
               node_index < 11'd279)
                father_addr=11'd87+((node_index-11'd151)>>1);
            if(node_index >= 11'd87 &&
               node_index < 11'd151) begin
                has_child=1;
                first_child=11'd151+((node_index-11'd87)<<1);
            end
            if(node_index >= 11'd87 &&
               node_index < 11'd151)
                father_addr=11'd55+((node_index-11'd87)>>1);
            if(node_index >= 11'd55 &&
               node_index < 11'd87) begin
                has_child=1;
                first_child=11'd87+((node_index-11'd55)<<1);
            end
            if(node_index >= 11'd55 &&
               node_index < 11'd87)
                father_addr=11'd31+((node_index-11'd55)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd47) begin
                has_child=1;
                first_child=11'd55+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd55)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd27) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd14: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd512;
            cfg_nodes=11'd1023;
            cfg_weight=11'd463;
            cfg_slots=11'd165;
            cfg_seed_bytes=6'd24;
            cfg_seed_payload=16'd990;
            cfg_hash_payload=16'd1980;
            if(round_index >= 11'd0 &&
               round_index < 11'd512)
                leaf_addr=11'd511+(round_index-11'd0);
            if(node_index >= 11'd511 &&
               node_index < 11'd1023)
                father_addr=11'd255+((node_index-11'd511)>>1);
            if(node_index >= 11'd255 &&
               node_index < 11'd511) begin
                has_child=1;
                first_child=11'd511+((node_index-11'd255)<<1);
            end
            if(node_index >= 11'd255 &&
               node_index < 11'd511)
                father_addr=11'd127+((node_index-11'd255)>>1);
            if(node_index >= 11'd127 &&
               node_index < 11'd255) begin
                has_child=1;
                first_child=11'd255+((node_index-11'd127)<<1);
            end
            if(node_index >= 11'd127 &&
               node_index < 11'd255)
                father_addr=11'd63+((node_index-11'd127)>>1);
            if(node_index >= 11'd63 &&
               node_index < 11'd127) begin
                has_child=1;
                first_child=11'd127+((node_index-11'd63)<<1);
            end
            if(node_index >= 11'd63 &&
               node_index < 11'd127)
                father_addr=11'd31+((node_index-11'd63)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd63) begin
                has_child=1;
                first_child=11'd63+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd63)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd31) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd15: begin
            cfg_valid=1;
            cfg_fast=1'b1;
            cfg_t=11'd300;
            cfg_nodes=11'd305;
            cfg_weight=11'd153;
            cfg_slots=11'd153;
            cfg_seed_bytes=6'd32;
            cfg_seed_payload=16'd1224;
            cfg_hash_payload=16'd2448;
            if(round_index >= 11'd0 &&
               round_index < 11'd300)
                leaf_addr=11'd5+(round_index-11'd0);
            case(node_index)
                11'd0: begin
                    fast_parent=11'd1;
                    fast_child=11'd5;
                    fast_msg_len=16'd4800;
                end
                11'd1: begin
                    fast_parent=11'd2;
                    fast_child=11'd80;
                    fast_msg_len=16'd4800;
                end
                11'd2: begin
                    fast_parent=11'd3;
                    fast_child=11'd155;
                    fast_msg_len=16'd4800;
                end
                11'd3: begin
                    fast_parent=11'd4;
                    fast_child=11'd230;
                    fast_msg_len=16'd4800;
                end
                11'd4: begin
                    fast_parent=11'd0;
                    fast_child=11'd1;
                    fast_msg_len=16'd256;
                end
                default: ;
            endcase
        end
        5'd16: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd356;
            cfg_nodes=11'd711;
            cfg_weight=11'd258;
            cfg_slots=11'd185;
            cfg_seed_bytes=6'd32;
            cfg_seed_payload=16'd1480;
            cfg_hash_payload=16'd2960;
            if(round_index >= 11'd0 &&
               round_index < 11'd256)
                leaf_addr=11'd455+(round_index-11'd0);
            if(round_index >= 11'd256 &&
               round_index < 11'd352)
                leaf_addr=11'd359+(round_index-11'd256);
            if(round_index >= 11'd352 &&
               round_index < 11'd356)
                leaf_addr=11'd59+(round_index-11'd352);
            if(node_index >= 11'd455 &&
               node_index < 11'd711)
                father_addr=11'd231+((node_index-11'd455)>>1);
            if(node_index >= 11'd231 &&
               node_index < 11'd359) begin
                has_child=1;
                first_child=11'd455+((node_index-11'd231)<<1);
            end
            if(node_index >= 11'd231 &&
               node_index < 11'd455)
                father_addr=11'd119+((node_index-11'd231)>>1);
            if(node_index >= 11'd119 &&
               node_index < 11'd231) begin
                has_child=1;
                first_child=11'd231+((node_index-11'd119)<<1);
            end
            if(node_index >= 11'd119 &&
               node_index < 11'd231)
                father_addr=11'd63+((node_index-11'd119)>>1);
            if(node_index >= 11'd63 &&
               node_index < 11'd119) begin
                has_child=1;
                first_child=11'd119+((node_index-11'd63)<<1);
            end
            if(node_index >= 11'd63 &&
               node_index < 11'd119)
                father_addr=11'd31+((node_index-11'd63)>>1);
            if(node_index >= 11'd31 &&
               node_index < 11'd59) begin
                has_child=1;
                first_child=11'd63+((node_index-11'd31)<<1);
            end
            if(node_index >= 11'd31 &&
               node_index < 11'd63)
                father_addr=11'd15+((node_index-11'd31)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd31) begin
                has_child=1;
                first_child=11'd31+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd31)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd15) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        5'd17: begin
            cfg_valid=1;
            cfg_fast=1'b0;
            cfg_t=11'd642;
            cfg_nodes=11'd1283;
            cfg_weight=11'd575;
            cfg_slots=11'd220;
            cfg_seed_bytes=6'd32;
            cfg_seed_payload=16'd1760;
            cfg_hash_payload=16'd3520;
            if(round_index >= 11'd0 &&
               round_index < 11'd512)
                leaf_addr=11'd771+(round_index-11'd0);
            if(round_index >= 11'd512 &&
               round_index < 11'd640)
                leaf_addr=11'd643+(round_index-11'd512);
            if(round_index >= 11'd640 &&
               round_index < 11'd642)
                leaf_addr=11'd13+(round_index-11'd640);
            if(node_index >= 11'd771 &&
               node_index < 11'd1283)
                father_addr=11'd387+((node_index-11'd771)>>1);
            if(node_index >= 11'd387 &&
               node_index < 11'd643) begin
                has_child=1;
                first_child=11'd771+((node_index-11'd387)<<1);
            end
            if(node_index >= 11'd387 &&
               node_index < 11'd771)
                father_addr=11'd195+((node_index-11'd387)>>1);
            if(node_index >= 11'd195 &&
               node_index < 11'd387) begin
                has_child=1;
                first_child=11'd387+((node_index-11'd195)<<1);
            end
            if(node_index >= 11'd195 &&
               node_index < 11'd387)
                father_addr=11'd99+((node_index-11'd195)>>1);
            if(node_index >= 11'd99 &&
               node_index < 11'd195) begin
                has_child=1;
                first_child=11'd195+((node_index-11'd99)<<1);
            end
            if(node_index >= 11'd99 &&
               node_index < 11'd195)
                father_addr=11'd51+((node_index-11'd99)>>1);
            if(node_index >= 11'd51 &&
               node_index < 11'd99) begin
                has_child=1;
                first_child=11'd99+((node_index-11'd51)<<1);
            end
            if(node_index >= 11'd51 &&
               node_index < 11'd99)
                father_addr=11'd27+((node_index-11'd51)>>1);
            if(node_index >= 11'd27 &&
               node_index < 11'd51) begin
                has_child=1;
                first_child=11'd51+((node_index-11'd27)<<1);
            end
            if(node_index >= 11'd27 &&
               node_index < 11'd51)
                father_addr=11'd15+((node_index-11'd27)>>1);
            if(node_index >= 11'd15 &&
               node_index < 11'd27) begin
                has_child=1;
                first_child=11'd27+((node_index-11'd15)<<1);
            end
            if(node_index >= 11'd15 &&
               node_index < 11'd27)
                father_addr=11'd7+((node_index-11'd15)>>1);
            if(node_index >= 11'd7 &&
               node_index < 11'd13) begin
                has_child=1;
                first_child=11'd15+((node_index-11'd7)<<1);
            end
            if(node_index >= 11'd7 &&
               node_index < 11'd15)
                father_addr=11'd3+((node_index-11'd7)>>1);
            if(node_index >= 11'd3 &&
               node_index < 11'd7) begin
                has_child=1;
                first_child=11'd7+((node_index-11'd3)<<1);
            end
            if(node_index >= 11'd3 &&
               node_index < 11'd7)
                father_addr=11'd1+((node_index-11'd3)>>1);
            if(node_index >= 11'd1 &&
               node_index < 11'd3) begin
                has_child=1;
                first_child=11'd3+((node_index-11'd1)<<1);
            end
            if(node_index >= 11'd1 &&
               node_index < 11'd3)
                father_addr=11'd0+((node_index-11'd1)>>1);
            if(node_index >= 11'd0 &&
               node_index < 11'd1) begin
                has_child=1;
                first_child=11'd1+((node_index-11'd0)<<1);
            end
        end
        default: ;
    endcase
end
endmodule
