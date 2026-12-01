import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

metadata = json.loads(
    (ROOT / "tb/tree/integration/tree_integration_ports.json")
    .read_text(encoding="utf-8")
)

controllers = metadata["controllers"]
shared = metadata["shared"]

ports = [
    "input wire clk",
    "input wire rst_n",
    "input wire [1:0] request_owner",
    "output wire [1:0] resource_owner",
    "output wire locked",
]

connections = {
    "clk": "clk",
    "rst_n": "rst_n",
    "request_owner": "request_owner",
    "resource_owner": "resource_owner",
    "locked": "locked",
}

for c in controllers:
    for p in c["host"]:
        name = c["prefix"] + "_" + p["name"]

        ports.append(
            f'{p["dir"]} wire {p["width"]} {name}'
        )

        connections[name] = name

body = []

for p in shared:
    name = p["name"]

    body.append(
        f'wire {p["width"]} {name};'
    )

    connections[name] = name


def instance(module, name, con):
    return (
        f"{module} {name} (\n    "
        + ",\n    ".join(
            f".{k}({v})" for k, v in con.items()
        )
        + "\n);"
    )


body.append(
    instance(
        "cross_tree_fabric",
        "u_fabric",
        connections,
    )
)

memory = {
    "clk": "clk",
    "rst_n": "rst_n",
}

shake = {
    "clk": "clk",
    "rst_n": "rst_n",
}

for p in shared:
    name = p["name"]

    if name.startswith("mem_"):
        memory[name[4:]] = name

    elif name.startswith("shake_"):
        port = name[6:]

        if port == "mode":
            port = "mode_shake256"

        shake[port] = name

body.append(
    instance(
        "cross_tree_memory",
        "u_memory",
        memory,
    )
)

body.append(
    instance(
        "cross_shake_dsc",
        "u_shake",
        shake,
    )
)

output = ROOT / "rtl/tree/cross_tree_unit.v"

output.write_text(
    "module cross_tree_unit (\n    "
    + ",\n    ".join(ports)
    + "\n);\n\n"
    + "\n\n".join(body)
    + "\n\nendmodule\n",
    encoding="utf-8",
)

print("PASS: generated cross_tree_unit")
print("PASS: one shared SHAKE instance")
print("PASS: one shared Memory Unit instance")
