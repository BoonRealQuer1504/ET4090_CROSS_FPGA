import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

meta = json.loads(
    (ROOT / "tb/tree/integration/tree_integration_ports.json")
    .read_text(encoding="utf-8")
)

declarations = []
connections = [
    ".clk(clk)",
    ".rst_n(rst_n)",
    ".request_owner(request_owner)",
    ".resource_owner(resource_owner)",
    ".locked(locked)",
]

for c in meta["controllers"]:
    prefix = c["prefix"]

    for p in c["host"]:
        name = prefix + "_" + p["name"]

        if p["name"] == "start":
            declarations.append(f"reg {name} = 0;")
            connections.append(f".{name}({name})")

        elif p["name"] == "profile":
            connections.append(f".{name}(5'd31)")

        elif p["dir"] == "input":
            connections.append(f".{name}(0)")

        else:
            declarations.append(
                f'wire {p["width"]} {name};'
            )
            connections.append(f".{name}({name})")

header = """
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
"""

logic = """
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
"""

path = ROOT / "tb/tree/tb_cross_tree_owner.v"

path.write_text(
    header
    + "\n".join(declarations)
    + "\n\ncross_tree_unit dut (\n    "
    + ",\n    ".join(connections)
    + "\n);\n"
    + logic,
    encoding="utf-8",
)

print("PASS: ownership testbench generated")
