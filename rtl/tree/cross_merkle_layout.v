module cross_merkle_layout(
    input wire [4:0] profile,
    input wire [3:0] leaf_step, job_step,
    output reg cfg_valid,
    output reg [9:0] cfg_t,
    output reg [10:0] cfg_nodes,
    output reg [6:0] cfg_digest_bytes,
    output reg leaf_valid,
    output reg [10:0] leaf_base, leaf_count,
    output reg job_valid,
    output reg [10:0] parent_base, parent_count,
    output reg [10:0] child_base, fanout,
    output reg descending,
    output reg [15:0] job_msg_len
);
always @* begin
    cfg_valid = 0;
    cfg_t = 0; cfg_nodes = 0;
    cfg_digest_bytes = 0;
    leaf_valid = 0;
    leaf_base = 0; leaf_count = 0;
    job_valid = 0; parent_base = 0;
    parent_count = 0; child_base = 0;
    fanout = 0; descending = 0;
    job_msg_len = 0;
    case (profile)
        5'd0: begin
            cfg_valid = 1;
            cfg_t = 10'd157;
            cfg_nodes = 11'd162;
            cfg_digest_bytes = 7'd32;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd5;
                    leaf_count = 11'd157;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd1;
                    parent_count = 11'd1;
                    child_base = 11'd5;
                    fanout = 11'd40;
                    descending = 1'b0;
                    job_msg_len = 16'd1280;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd1;
                    child_base = 11'd45;
                    fanout = 11'd39;
                    descending = 1'b0;
                    job_msg_len = 16'd1248;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd3;
                    parent_count = 11'd1;
                    child_base = 11'd84;
                    fanout = 11'd39;
                    descending = 1'b0;
                    job_msg_len = 16'd1248;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd4;
                    parent_count = 11'd1;
                    child_base = 11'd123;
                    fanout = 11'd39;
                    descending = 1'b0;
                    job_msg_len = 16'd1248;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd4;
                    descending = 1'b0;
                    job_msg_len = 16'd128;
                end
                default: ;
            endcase
        end
        5'd1: begin
            cfg_valid = 1;
            cfg_t = 10'd256;
            cfg_nodes = 11'd511;
            cfg_digest_bytes = 7'd32;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd255;
                    leaf_count = 11'd256;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd254;
                    parent_count = 11'd128;
                    child_base = 11'd509;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd126;
                    parent_count = 11'd64;
                    child_base = 11'd253;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd62;
                    parent_count = 11'd32;
                    child_base = 11'd125;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd30;
                    parent_count = 11'd16;
                    child_base = 11'd61;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                default: ;
            endcase
        end
        5'd2: begin
            cfg_valid = 1;
            cfg_t = 10'd520;
            cfg_nodes = 11'd1039;
            cfg_digest_bytes = 7'd32;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd527;
                    leaf_count = 11'd512;
                end
                4'd1: begin
                    leaf_valid = 1;
                    leaf_base = 11'd23;
                    leaf_count = 11'd8;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd526;
                    parent_count = 11'd256;
                    child_base = 11'd1037;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd270;
                    parent_count = 11'd128;
                    child_base = 11'd525;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd142;
                    parent_count = 11'd64;
                    child_base = 11'd269;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd78;
                    parent_count = 11'd32;
                    child_base = 11'd141;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd46;
                    parent_count = 11'd16;
                    child_base = 11'd77;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd22;
                    parent_count = 11'd8;
                    child_base = 11'd45;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd9: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                default: ;
            endcase
        end
        5'd3: begin
            cfg_valid = 1;
            cfg_t = 10'd239;
            cfg_nodes = 11'd244;
            cfg_digest_bytes = 7'd48;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd5;
                    leaf_count = 11'd239;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd1;
                    parent_count = 11'd1;
                    child_base = 11'd5;
                    fanout = 11'd60;
                    descending = 1'b0;
                    job_msg_len = 16'd2880;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd1;
                    child_base = 11'd65;
                    fanout = 11'd60;
                    descending = 1'b0;
                    job_msg_len = 16'd2880;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd3;
                    parent_count = 11'd1;
                    child_base = 11'd125;
                    fanout = 11'd60;
                    descending = 1'b0;
                    job_msg_len = 16'd2880;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd4;
                    parent_count = 11'd1;
                    child_base = 11'd185;
                    fanout = 11'd59;
                    descending = 1'b0;
                    job_msg_len = 16'd2832;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd4;
                    descending = 1'b0;
                    job_msg_len = 16'd192;
                end
                default: ;
            endcase
        end
        5'd4: begin
            cfg_valid = 1;
            cfg_t = 10'd384;
            cfg_nodes = 11'd767;
            cfg_digest_bytes = 7'd48;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd511;
                    leaf_count = 11'd256;
                end
                4'd1: begin
                    leaf_valid = 1;
                    leaf_base = 11'd383;
                    leaf_count = 11'd128;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd382;
                    parent_count = 11'd128;
                    child_base = 11'd765;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd254;
                    parent_count = 11'd128;
                    child_base = 11'd509;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd126;
                    parent_count = 11'd64;
                    child_base = 11'd253;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd62;
                    parent_count = 11'd32;
                    child_base = 11'd125;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd30;
                    parent_count = 11'd16;
                    child_base = 11'd61;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                default: ;
            endcase
        end
        5'd5: begin
            cfg_valid = 1;
            cfg_t = 10'd580;
            cfg_nodes = 11'd1159;
            cfg_digest_bytes = 7'd48;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd647;
                    leaf_count = 11'd512;
                end
                4'd1: begin
                    leaf_valid = 1;
                    leaf_base = 11'd327;
                    leaf_count = 11'd64;
                end
                4'd2: begin
                    leaf_valid = 1;
                    leaf_base = 11'd27;
                    leaf_count = 11'd4;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd646;
                    parent_count = 11'd256;
                    child_base = 11'd1157;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd326;
                    parent_count = 11'd128;
                    child_base = 11'd645;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd198;
                    parent_count = 11'd96;
                    child_base = 11'd389;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd102;
                    parent_count = 11'd48;
                    child_base = 11'd197;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd54;
                    parent_count = 11'd24;
                    child_base = 11'd101;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd26;
                    parent_count = 11'd12;
                    child_base = 11'd53;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd9: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                default: ;
            endcase
        end
        5'd6: begin
            cfg_valid = 1;
            cfg_t = 10'd321;
            cfg_nodes = 11'd326;
            cfg_digest_bytes = 7'd64;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd5;
                    leaf_count = 11'd321;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd1;
                    parent_count = 11'd1;
                    child_base = 11'd5;
                    fanout = 11'd81;
                    descending = 1'b0;
                    job_msg_len = 16'd5184;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd1;
                    child_base = 11'd86;
                    fanout = 11'd80;
                    descending = 1'b0;
                    job_msg_len = 16'd5120;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd3;
                    parent_count = 11'd1;
                    child_base = 11'd166;
                    fanout = 11'd80;
                    descending = 1'b0;
                    job_msg_len = 16'd5120;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd4;
                    parent_count = 11'd1;
                    child_base = 11'd246;
                    fanout = 11'd80;
                    descending = 1'b0;
                    job_msg_len = 16'd5120;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd4;
                    descending = 1'b0;
                    job_msg_len = 16'd256;
                end
                default: ;
            endcase
        end
        5'd7: begin
            cfg_valid = 1;
            cfg_t = 10'd512;
            cfg_nodes = 11'd1023;
            cfg_digest_bytes = 7'd64;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd511;
                    leaf_count = 11'd512;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd510;
                    parent_count = 11'd256;
                    child_base = 11'd1021;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd254;
                    parent_count = 11'd128;
                    child_base = 11'd509;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd126;
                    parent_count = 11'd64;
                    child_base = 11'd253;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd62;
                    parent_count = 11'd32;
                    child_base = 11'd125;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd30;
                    parent_count = 11'd16;
                    child_base = 11'd61;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                default: ;
            endcase
        end
        5'd8: begin
            cfg_valid = 1;
            cfg_t = 10'd832;
            cfg_nodes = 11'd1663;
            cfg_digest_bytes = 7'd64;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd895;
                    leaf_count = 11'd768;
                end
                4'd1: begin
                    leaf_valid = 1;
                    leaf_base = 11'd447;
                    leaf_count = 11'd64;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd894;
                    parent_count = 11'd384;
                    child_base = 11'd1661;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd446;
                    parent_count = 11'd192;
                    child_base = 11'd893;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd254;
                    parent_count = 11'd128;
                    child_base = 11'd509;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd126;
                    parent_count = 11'd64;
                    child_base = 11'd253;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd62;
                    parent_count = 11'd32;
                    child_base = 11'd125;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd30;
                    parent_count = 11'd16;
                    child_base = 11'd61;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd9: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                default: ;
            endcase
        end
        5'd9: begin
            cfg_valid = 1;
            cfg_t = 10'd147;
            cfg_nodes = 11'd152;
            cfg_digest_bytes = 7'd32;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd5;
                    leaf_count = 11'd147;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd1;
                    parent_count = 11'd1;
                    child_base = 11'd5;
                    fanout = 11'd37;
                    descending = 1'b0;
                    job_msg_len = 16'd1184;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd1;
                    child_base = 11'd42;
                    fanout = 11'd37;
                    descending = 1'b0;
                    job_msg_len = 16'd1184;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd3;
                    parent_count = 11'd1;
                    child_base = 11'd79;
                    fanout = 11'd37;
                    descending = 1'b0;
                    job_msg_len = 16'd1184;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd4;
                    parent_count = 11'd1;
                    child_base = 11'd116;
                    fanout = 11'd36;
                    descending = 1'b0;
                    job_msg_len = 16'd1152;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd4;
                    descending = 1'b0;
                    job_msg_len = 16'd128;
                end
                default: ;
            endcase
        end
        5'd10: begin
            cfg_valid = 1;
            cfg_t = 10'd256;
            cfg_nodes = 11'd511;
            cfg_digest_bytes = 7'd32;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd255;
                    leaf_count = 11'd256;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd254;
                    parent_count = 11'd128;
                    child_base = 11'd509;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd126;
                    parent_count = 11'd64;
                    child_base = 11'd253;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd62;
                    parent_count = 11'd32;
                    child_base = 11'd125;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd30;
                    parent_count = 11'd16;
                    child_base = 11'd61;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                default: ;
            endcase
        end
        5'd11: begin
            cfg_valid = 1;
            cfg_t = 10'd512;
            cfg_nodes = 11'd1023;
            cfg_digest_bytes = 7'd32;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd511;
                    leaf_count = 11'd512;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd510;
                    parent_count = 11'd256;
                    child_base = 11'd1021;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd254;
                    parent_count = 11'd128;
                    child_base = 11'd509;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd126;
                    parent_count = 11'd64;
                    child_base = 11'd253;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd62;
                    parent_count = 11'd32;
                    child_base = 11'd125;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd30;
                    parent_count = 11'd16;
                    child_base = 11'd61;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd64;
                end
                default: ;
            endcase
        end
        5'd12: begin
            cfg_valid = 1;
            cfg_t = 10'd224;
            cfg_nodes = 11'd229;
            cfg_digest_bytes = 7'd48;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd5;
                    leaf_count = 11'd224;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd1;
                    parent_count = 11'd1;
                    child_base = 11'd5;
                    fanout = 11'd56;
                    descending = 1'b0;
                    job_msg_len = 16'd2688;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd1;
                    child_base = 11'd61;
                    fanout = 11'd56;
                    descending = 1'b0;
                    job_msg_len = 16'd2688;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd3;
                    parent_count = 11'd1;
                    child_base = 11'd117;
                    fanout = 11'd56;
                    descending = 1'b0;
                    job_msg_len = 16'd2688;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd4;
                    parent_count = 11'd1;
                    child_base = 11'd173;
                    fanout = 11'd56;
                    descending = 1'b0;
                    job_msg_len = 16'd2688;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd4;
                    descending = 1'b0;
                    job_msg_len = 16'd192;
                end
                default: ;
            endcase
        end
        5'd13: begin
            cfg_valid = 1;
            cfg_t = 10'd268;
            cfg_nodes = 11'd535;
            cfg_digest_bytes = 7'd48;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd279;
                    leaf_count = 11'd256;
                end
                4'd1: begin
                    leaf_valid = 1;
                    leaf_base = 11'd47;
                    leaf_count = 11'd8;
                end
                4'd2: begin
                    leaf_valid = 1;
                    leaf_base = 11'd27;
                    leaf_count = 11'd4;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd278;
                    parent_count = 11'd128;
                    child_base = 11'd533;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd150;
                    parent_count = 11'd64;
                    child_base = 11'd277;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd86;
                    parent_count = 11'd32;
                    child_base = 11'd149;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd46;
                    parent_count = 11'd16;
                    child_base = 11'd85;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd26;
                    parent_count = 11'd12;
                    child_base = 11'd53;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                default: ;
            endcase
        end
        5'd14: begin
            cfg_valid = 1;
            cfg_t = 10'd512;
            cfg_nodes = 11'd1023;
            cfg_digest_bytes = 7'd48;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd511;
                    leaf_count = 11'd512;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd510;
                    parent_count = 11'd256;
                    child_base = 11'd1021;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd254;
                    parent_count = 11'd128;
                    child_base = 11'd509;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd126;
                    parent_count = 11'd64;
                    child_base = 11'd253;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd62;
                    parent_count = 11'd32;
                    child_base = 11'd125;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd30;
                    parent_count = 11'd16;
                    child_base = 11'd61;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd96;
                end
                default: ;
            endcase
        end
        5'd15: begin
            cfg_valid = 1;
            cfg_t = 10'd300;
            cfg_nodes = 11'd305;
            cfg_digest_bytes = 7'd64;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd5;
                    leaf_count = 11'd300;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd1;
                    parent_count = 11'd1;
                    child_base = 11'd5;
                    fanout = 11'd75;
                    descending = 1'b0;
                    job_msg_len = 16'd4800;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd1;
                    child_base = 11'd80;
                    fanout = 11'd75;
                    descending = 1'b0;
                    job_msg_len = 16'd4800;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd3;
                    parent_count = 11'd1;
                    child_base = 11'd155;
                    fanout = 11'd75;
                    descending = 1'b0;
                    job_msg_len = 16'd4800;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd4;
                    parent_count = 11'd1;
                    child_base = 11'd230;
                    fanout = 11'd75;
                    descending = 1'b0;
                    job_msg_len = 16'd4800;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd4;
                    descending = 1'b0;
                    job_msg_len = 16'd256;
                end
                default: ;
            endcase
        end
        5'd16: begin
            cfg_valid = 1;
            cfg_t = 10'd356;
            cfg_nodes = 11'd711;
            cfg_digest_bytes = 7'd64;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd455;
                    leaf_count = 11'd256;
                end
                4'd1: begin
                    leaf_valid = 1;
                    leaf_base = 11'd359;
                    leaf_count = 11'd96;
                end
                4'd2: begin
                    leaf_valid = 1;
                    leaf_base = 11'd59;
                    leaf_count = 11'd4;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd358;
                    parent_count = 11'd128;
                    child_base = 11'd709;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd230;
                    parent_count = 11'd112;
                    child_base = 11'd453;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd118;
                    parent_count = 11'd56;
                    child_base = 11'd229;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd58;
                    parent_count = 11'd28;
                    child_base = 11'd117;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd30;
                    parent_count = 11'd16;
                    child_base = 11'd61;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd14;
                    parent_count = 11'd8;
                    child_base = 11'd29;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                default: ;
            endcase
        end
        5'd17: begin
            cfg_valid = 1;
            cfg_t = 10'd642;
            cfg_nodes = 11'd1283;
            cfg_digest_bytes = 7'd64;
            case (leaf_step)
                4'd0: begin
                    leaf_valid = 1;
                    leaf_base = 11'd771;
                    leaf_count = 11'd512;
                end
                4'd1: begin
                    leaf_valid = 1;
                    leaf_base = 11'd643;
                    leaf_count = 11'd128;
                end
                4'd2: begin
                    leaf_valid = 1;
                    leaf_base = 11'd13;
                    leaf_count = 11'd2;
                end
                default: ;
            endcase
            case (job_step)
                4'd0: begin
                    job_valid = 1;
                    parent_base = 11'd642;
                    parent_count = 11'd256;
                    child_base = 11'd1281;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd1: begin
                    job_valid = 1;
                    parent_base = 11'd386;
                    parent_count = 11'd192;
                    child_base = 11'd769;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd2: begin
                    job_valid = 1;
                    parent_base = 11'd194;
                    parent_count = 11'd96;
                    child_base = 11'd385;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd3: begin
                    job_valid = 1;
                    parent_base = 11'd98;
                    parent_count = 11'd48;
                    child_base = 11'd193;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd4: begin
                    job_valid = 1;
                    parent_base = 11'd50;
                    parent_count = 11'd24;
                    child_base = 11'd97;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd5: begin
                    job_valid = 1;
                    parent_base = 11'd26;
                    parent_count = 11'd12;
                    child_base = 11'd49;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd6: begin
                    job_valid = 1;
                    parent_base = 11'd12;
                    parent_count = 11'd6;
                    child_base = 11'd25;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd7: begin
                    job_valid = 1;
                    parent_base = 11'd6;
                    parent_count = 11'd4;
                    child_base = 11'd13;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd8: begin
                    job_valid = 1;
                    parent_base = 11'd2;
                    parent_count = 11'd2;
                    child_base = 11'd5;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                4'd9: begin
                    job_valid = 1;
                    parent_base = 11'd0;
                    parent_count = 11'd1;
                    child_base = 11'd1;
                    fanout = 11'd2;
                    descending = 1'b1;
                    job_msg_len = 16'd128;
                end
                default: ;
            endcase
        end
        default: ;
    endcase
end
endmodule
