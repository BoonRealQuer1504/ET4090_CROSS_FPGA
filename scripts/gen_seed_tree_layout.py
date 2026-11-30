import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SRC = ROOT / "tb/tree/vectors/seed_tree_reference.json"
OUT = ROOT / "rtl/tree/cross_seed_layout.v"

data = json.loads(SRC.read_text(encoding="utf-8"))
profiles = data["profiles"]

assert len(profiles) == 18
assert data["reference_revision"] == (
    "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"
)


def leaf_groups(leaves):
    groups = []

    for node in leaves:
        if groups and node == sum(groups[-1]):
            groups[-1][1] += 1
        else:
            groups.append([node, 1])

    return groups


lines = [
    "// Generated from verified CROSS v2.2 vectors",
    "module cross_seed_layout (",
    "    input wire [4:0] profile,",
    "    input wire [3:0] step,",
    "    output reg cfg_valid,",
    "    output reg [5:0] cfg_seed_bytes,",
    "    output reg [9:0] cfg_t,",
    "    output reg [10:0] cfg_nodes,",
    "    output reg job_valid,",
    "    output reg [10:0] parent_base,",
    "    output reg [10:0] parent_count,",
    "    output reg [10:0] child_base,",
    "    output reg [9:0] fanout,",
    "    output reg [15:0] job_out_len,",
    "    output reg leaf_valid,",
    "    output reg [10:0] leaf_base,",
    "    output reg [10:0] leaf_count",
    ");",
    "",
    "always @(*) begin",
    "    cfg_valid = 0;",
    "    cfg_seed_bytes = 0;",
    "    cfg_t = 0;",
    "    cfg_nodes = 0;",
    "    job_valid = 0;",
    "    parent_base = 0;",
    "    parent_count = 0;",
    "    child_base = 0;",
    "    fanout = 0;",
    "    job_out_len = 0;",
    "    leaf_valid = 0;",
    "    leaf_base = 0;",
    "    leaf_count = 0;",
    "",
    "    case (profile)"
]

total_jobs = 0
total_groups = 0

for pid, p in enumerate(profiles):

    assert p["profile"] == pid
    assert p["seed_bytes"] in (16, 24, 32)
    assert p["nodes"] <= 1663
    assert len(p["leaf_order"]) == p["t"]

    written = {0}
    internal = set()

    for parent, count, child, fanout in p["jobs"]:

        for j in range(count):

            assert parent + j in written
            assert parent + j not in internal

            internal.add(parent + j)

            for k in range(fanout):

                node = child + j * fanout + k

                assert node not in written

                written.add(node)

    assert written == set(range(p["nodes"]))
    assert set(p["leaf_order"]) == written - internal

    lines.extend([
        f"        5'd{pid}: begin",
        "            cfg_valid = 1;",
        f"            cfg_seed_bytes = 6'd{p['seed_bytes']};",
        f"            cfg_t = 10'd{p['t']};",
        f"            cfg_nodes = 11'd{p['nodes']};",
        "        end"
    ])

lines.extend([
    "        default: begin end",
    "    endcase",
    "",
    "    case ({profile, step})"
])

for p in profiles:

    assert len(p["jobs"]) <= 15

    for step, job in enumerate(p["jobs"]):

        parent, count, child, fanout = job

        key = p["profile"] * 16 + step
        out_len = fanout * p["seed_bytes"]

        lines.extend([
            f"        9'd{key}: begin",
            "            job_valid = 1;",
            f"            parent_base = 11'd{parent};",
            f"            parent_count = 11'd{count};",
            f"            child_base = 11'd{child};",
            f"            fanout = 10'd{fanout};",
            f"            job_out_len = 16'd{out_len};",
            "        end"
        ])

        total_jobs += 1

lines.extend([
    "        default: begin end",
    "    endcase",
    "",
    "    case ({profile, step})"
])

for p in profiles:

    groups = leaf_groups(p["leaf_order"])

    assert len(groups) <= 15

    for step, (base, count) in enumerate(groups):

        key = p["profile"] * 16 + step

        lines.extend([
            f"        9'd{key}: begin",
            "            leaf_valid = 1;",
            f"            leaf_base = 11'd{base};",
            f"            leaf_count = 11'd{count};",
            "        end"
        ])

        total_groups += 1

lines.extend([
    "        default: begin end",
    "    endcase",
    "end",
    "endmodule",
    ""
])

assert total_jobs == 140
assert total_groups == 29

OUT.write_text("\n".join(lines), encoding="utf-8")

print("PASS: 18 profiles validated")
print(f"PASS: {total_jobs} expansion descriptors")
print(f"PASS: {total_groups} leaf groups")
print(f"Created: {OUT}")
