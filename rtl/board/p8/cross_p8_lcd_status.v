// P8A.4.3: read-only CROSS status to two 16-character LCD lines.
// All inputs are synchronous to clk; finished is sticky in the R01 controller.
// A pending frame is immutable until accepted; later changes coalesce.
module cross_p8_lcd_status (
    input wire clk, rst_n,
    input wire start,
    input wire [1:0] opcode,
    input wire [4:0] profile,
    input wire finished, failed, accepted,
    input wire frame_ready,
    output reg frame_valid,
    output reg [127:0] line1, line2
);
    localparam [2:0] READY=0, RUNNING=1, DONE=2,
                     VALID=3, INVALID=4, ERROR=5;
    reg [2:0] status;
    reg [1:0] op_snapshot;
    reg [4:0] profile_snapshot;
    reg pending, have_frame;
    reg [127:0] desired1, desired2;
    reg [47:0] op_text;
    reg [7:0] tens, ones;

    // Capture only a real start; ignore later configuration and sticky done.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            status <= READY;
            op_snapshot <= 0;
            profile_snapshot <= 0;
            pending <= 0;
        end else if (start) begin
            op_snapshot <= opcode;
            profile_snapshot <= profile;
            pending <= 1;
            status <= RUNNING;
        end else if (pending && finished) begin
            pending <= 0;
            if (failed || op_snapshot == 2'b11) status <= ERROR;
            else if (op_snapshot == 2'b10)
                status <= accepted ? VALID : INVALID;
            else status <= DONE;
        end
    end

    // Profile is 0..31; decimal ASCII without division.
    always @* begin
        if (profile_snapshot >= 30) begin
            tens = 8'h33; ones = 8'h30 + (profile_snapshot - 5'd30);
        end else if (profile_snapshot >= 20) begin
            tens = 8'h32; ones = 8'h30 + (profile_snapshot - 5'd20);
        end else if (profile_snapshot >= 10) begin
            tens = 8'h31; ones = 8'h30 + (profile_snapshot - 5'd10);
        end else begin
            tens = 8'h30; ones = 8'h30 + profile_snapshot;
        end
        case (op_snapshot)
            2'b00: op_text = "KEYGEN";
            2'b01: op_text = "SIGN  ";
            2'b10: op_text = "VERIFY";
            default: op_text = "OP ERR";
        endcase
        desired1 = {"CROSS P", tens, ones, " ", op_text};
        case (status)
            READY: begin
                desired1 = "CROSS R02 READY ";
                desired2 = "Waiting for Host";
            end
            RUNNING: desired2 = "Processing...   ";
            DONE:    desired2 = "DONE            ";
            VALID:   desired2 = "SIGNATURE VALID ";
            INVALID: desired2 = "SIG INVALID     ";
            ERROR:   desired2 = "CONTROLLER ERROR";
            default: desired2 = "CONTROLLER ERROR";
        endcase
    end

    // Standard valid/ready source: never change a stalled frame.
    // On accepting it, queue the newest desired frame if different.
    // Identical text is not retransmitted, even if a new operation repeats it.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            frame_valid <= 0;
            have_frame <= 0;
            line1 <= 0;
            line2 <= 0;
        end else if (!frame_valid || frame_ready) begin
            if (!have_frame || line1 != desired1 || line2 != desired2) begin
                line1 <= desired1;
                line2 <= desired2;
                frame_valid <= 1;
                have_frame <= 1;
            end else frame_valid <= 0;
        end
    end
endmodule
