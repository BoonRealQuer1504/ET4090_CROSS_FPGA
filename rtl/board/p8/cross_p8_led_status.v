`timescale 1ns/1ps
// Read-only dashboard. All inputs are in the CLOCK_50 domain.
module cross_p8_led_status #(
    parameter integer HEARTBEAT_HALF_CYCLES = 25000000,
    parameter integer OP_HOLD_CYCLES = 12500000
)(
    input wire clk,
    input wire rst_n,
    input wire start,
    input wire [1:0] opcode,
    input wire active,
    input wire finished,
    input wire failed,
    input wire accepted,
    output wire [8:0] ledg
);
    reg [31:0] hb_count, hold_count;
    reg heartbeat;
    reg [1:0] op_snapshot;
    reg pending, done_latched, valid_latched, invalid_latched, error_latched;

    wire completion = pending && finished;
    wire op_visible = rst_n && (hold_count != 0);

    // Toggle every 0.5 s at 50 MHz: one complete period per second.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hb_count <= 0;
            heartbeat <= 0;
        end else if (hb_count == HEARTBEAT_HALF_CYCLES - 1) begin
            hb_count <= 0;
            heartbeat <= ~heartbeat;
        end else begin
            hb_count <= hb_count + 1'b1;
        end
    end

    // A real start opens exactly one display transaction.
    // Completion is sampled from controller status, not raw core done.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hold_count <= 0;
            op_snapshot <= 0;
            pending <= 0;
            done_latched <= 0;
            valid_latched <= 0;
            invalid_latched <= 0;
            error_latched <= 0;
        end else begin
            if (start || (pending && active) || completion)
                hold_count <= OP_HOLD_CYCLES;
            else if (hold_count != 0)
                hold_count <= hold_count - 1'b1;

            if (start) begin
                op_snapshot <= opcode;
                pending <= 1;
                done_latched <= 0;
                valid_latched <= 0;
                invalid_latched <= 0;
                error_latched <= 0;
            end else if (completion) begin
                pending <= 0;
                done_latched <= 1;
                error_latched <= failed || (op_snapshot == 2'b11);
                valid_latched <= !failed && (op_snapshot == 2'b10) && accepted;
                invalid_latched <= !failed && (op_snapshot == 2'b10) && !accepted;
            end
        end
    end

    assign ledg[0] = heartbeat;
    assign ledg[1] = op_visible && (op_snapshot == 2'b00);
    assign ledg[2] = op_visible && (op_snapshot == 2'b01);
    assign ledg[3] = op_visible && (op_snapshot == 2'b10);
    assign ledg[4] = done_latched;
    assign ledg[5] = valid_latched;
    assign ledg[6] = invalid_latched;
    assign ledg[7] = error_latched;
    assign ledg[8] = rst_n;
endmodule
