
`timescale 1ns/1ps

module tb_cross_tree_owner;

reg clk = 0;
always #10 clk = ~clk;

reg rst_n = 0;
reg [1:0] request_owner = 0;

wire [1:0] resource_owner;
wire locked;

integer i;
integer timeout;
reg seed_start = 0;
wire  seed_in_ready;
wire [31:0] seed_out_data;
wire [9:0] seed_out_leaf;
wire [3:0] seed_out_word;
wire  seed_out_valid;
wire  seed_busy;
wire  seed_done;
wire  seed_error;
reg merkle_start = 0;
wire  merkle_in_ready;
wire [31:0] merkle_out_data;
wire [3:0] merkle_out_word;
wire  merkle_out_valid;
wire  merkle_busy;
wire  merkle_done;
wire  merkle_error;
reg disclosure_start = 0;
wire  disclosure_challenge_ready;
wire  disclosure_in_ready;
wire [31:0] disclosure_out_data;
wire  disclosure_out_valid;
wire [10:0] disclosure_out_node;
wire [3:0] disclosure_out_word;
wire  disclosure_busy;
wire  disclosure_done;
wire  disclosure_error;
wire [10:0] disclosure_published_count;

cross_tree_unit dut (
    .clk(clk),
    .rst_n(rst_n),
    .request_owner(request_owner),
    .resource_owner(resource_owner),
    .locked(locked),
    .seed_start(seed_start),
    .seed_profile(5'd31),
    .seed_in_data(0),
    .seed_in_valid(0),
    .seed_in_ready(seed_in_ready),
    .seed_out_data(seed_out_data),
    .seed_out_leaf(seed_out_leaf),
    .seed_out_word(seed_out_word),
    .seed_out_valid(seed_out_valid),
    .seed_out_ready(0),
    .seed_busy(seed_busy),
    .seed_done(seed_done),
    .seed_error(seed_error),
    .merkle_start(merkle_start),
    .merkle_profile(5'd31),
    .merkle_in_data(0),
    .merkle_in_valid(0),
    .merkle_in_ready(merkle_in_ready),
    .merkle_out_data(merkle_out_data),
    .merkle_out_word(merkle_out_word),
    .merkle_out_valid(merkle_out_valid),
    .merkle_out_ready(0),
    .merkle_busy(merkle_busy),
    .merkle_done(merkle_done),
    .merkle_error(merkle_error),
    .disclosure_start(disclosure_start),
    .disclosure_op(0),
    .disclosure_profile(5'd31),
    .disclosure_salt(0),
    .disclosure_payload_words(0),
    .disclosure_challenge_bit(0),
    .disclosure_challenge_valid(0),
    .disclosure_challenge_ready(disclosure_challenge_ready),
    .disclosure_in_data(0),
    .disclosure_in_valid(0),
    .disclosure_in_ready(disclosure_in_ready),
    .disclosure_out_data(disclosure_out_data),
    .disclosure_out_valid(disclosure_out_valid),
    .disclosure_out_ready(0),
    .disclosure_out_node(disclosure_out_node),
    .disclosure_out_word(disclosure_out_word),
    .disclosure_busy(disclosure_busy),
    .disclosure_done(disclosure_done),
    .disclosure_error(disclosure_error),
    .disclosure_published_count(disclosure_published_count)
);

task fail;
    input [8*100-1:0] message;
    begin
        $display("FAIL: %0s", message);
        $finish;
    end
endtask

task clear_start;
    begin
        seed_start = 0;
        merkle_start = 0;
        disclosure_start = 0;
    end
endtask

task wait_unlock;
    begin
        timeout = 0;

        while (locked) begin
            @(negedge clk);
            timeout = timeout + 1;

            if (timeout > 100)
                fail("Owner lock timeout");
        end
    end
endtask

task run_owner;
    input [1:0] selected;
    begin
        @(negedge clk);

        request_owner = selected;

        case (selected)
            0: seed_start = 1;
            1: merkle_start = 1;
            2: disclosure_start = 1;
        endcase

        @(negedge clk);

        clear_start;

        if (!locked)
            fail("Transaction did not lock owner");

        if (resource_owner != selected)
            fail("Incorrect owner");

        // Attempt to change owner while locked.
        request_owner = (selected == 2) ? 0 : selected + 1;

        #1;

        if (resource_owner != selected)
            fail("Owner changed during lock");

        wait_unlock;

        case (selected)
            0: if (!seed_error)
                   fail("Seed invalid profile not rejected");

            1: if (!merkle_error)
                   fail("Merkle invalid profile not rejected");

            2: if (!disclosure_error)
                   fail("Disclosure invalid profile not rejected");
        endcase

        $display(
            "PASS: owner=%0d, lock and invalid-profile handling",
            selected
        );
    end
endtask

initial begin
    repeat (4) @(negedge clk);
    rst_n = 1;

    run_owner(0);
    run_owner(1);
    run_owner(2);

    // Invalid owner.
    @(negedge clk);
    request_owner = 3;

    seed_start = 1;
    merkle_start = 1;
    disclosure_start = 1;

    @(negedge clk);
    clear_start;

    if (locked)
        fail("Invalid owner accepted");

    $display("PASS: invalid owner rejected");

    // Lock and immediately reset.
    @(negedge clk);
    request_owner = 0;
    seed_start = 1;

    @(negedge clk);
    clear_start;
    rst_n = 0;

    repeat (3) @(negedge clk);

    if (locked)
        fail("Reset did not clear owner");

    rst_n = 1;

    run_owner(2);

    $display("PASS: reset releases resource ownership");
    $display("PASS: Tree Unit ownership regression");

    $finish;
end

initial begin
    #100000;
    fail("Global watchdog timeout");
end

endmodule
