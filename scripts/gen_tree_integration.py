import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RTL = ROOT / "rtl/tree"
TB = ROOT / "tb/tree/integration"

TB.mkdir(parents=True, exist_ok=True)

MODULES = [
    ("seed", "cross_seed_tree_ctrl"),
    ("merkle", "cross_merkle_tree_ctrl"),
    ("disclosure", "cross_tree_disclosure_ctrl"),
]


def strip_comments(s):
    s = re.sub(r"/\*.*?\*/", "", s, flags=re.S)
    return re.sub(r"//[^\n]*", "", s)


def read_ports(path, module):
    source = strip_comments(path.read_text(encoding="utf-8"))

    match = re.search(
        r"\bmodule\s+" + re.escape(module)
        + r"\s*\((.*?)\)\s*;",
        source,
        re.S,
    )

    if not match:
        raise RuntimeError(
            f"Cannot locate ANSI port declaration: {module}"
        )

    ports = []
    direction = None
    width = ""

    for item in match.group(1).split(","):
        item = " ".join(item.split())

        m = re.fullmatch(
            r"(input|output)\s+"
            r"(?:(?:wire|reg|logic)\s+)?"
            r"(\[\s*\d+\s*:\s*\d+\s*\])?\s*"
            r"([A-Za-z_]\w*)",
            item,
        )

        if m:
            direction, width, name = m.groups()
            width = re.sub(r"\s+", "", width or "")
        elif direction and re.fullmatch(r"[A-Za-z_]\w*", item):
            name = item
        else:
            raise RuntimeError(
                f"Unsupported declaration in {module}: {item}"
            )

        ports.append({
            "name": name,
            "dir": direction,
            "width": width,
        })

    return ports


def resource(name):
    return name.startswith(("mem_", "shake_"))


def canonical(name):
    if name == "shake_mode_shake256":
        return "shake_mode"
    return name


def declaration(port, name=None):
    return (
        f'{port["dir"]} wire '
        f'{port["width"]} '
        f'{name or port["name"]}'
    )


def wire(port, name):
    return f'wire {port["width"]} {name};'


def write_module(path, name, ports, body):
    text = (
        f"module {name} (\n    "
        + ",\n    ".join(ports)
        + "\n);\n\n"
        + "\n".join(body)
        + "\n\nendmodule\n"
    )
    path.write_text(text, encoding="utf-8")


def instance(module, name, connections):
    return (
        f"{module} {name} (\n    "
        + ",\n    ".join(
            f".{p}({v})" for p, v in connections.items()
        )
        + "\n);"
    )


controllers = []
shared = {}

for prefix, module in MODULES:
    ports = read_ports(RTL / (module + ".v"), module)

    names = {p["name"] for p in ports}

    for required in (
        "clk", "rst_n", "start",
        "busy", "done", "error"
    ):
        if required not in names:
            raise RuntimeError(
                f"{module}: missing {required}"
            )

    host = [
        p for p in ports
        if p["name"] not in ("clk", "rst_n")
        and not resource(p["name"])
    ]

    resources = {}

    for p in ports:
        if not resource(p["name"]):
            continue

        name = canonical(p["name"])

        normalized = {
            **p,
            "name": name,
        }

        if name in shared:
            old = shared[name]

            if (
                old["dir"] != normalized["dir"]
                or old["width"] != normalized["width"]
            ):
                raise RuntimeError(
                    f"Incompatible shared port: {name}"
                )

        shared[name] = normalized
        resources[name] = p

    controllers.append({
        "prefix": prefix,
        "module": module,
        "ports": ports,
        "host": host,
        "resources": resources,
    })

    print(f"PASS: parsed {module}: {len(ports)} ports")


fabric_ports = [
    "input wire clk",
    "input wire rst_n",
    "input wire [1:0] request_owner",
    "output wire [1:0] resource_owner",
    "output reg locked",
]

for c in controllers:
    prefix = c["prefix"]

    for p in c["host"]:
        fabric_ports.append(
            declaration(p, prefix + "_" + p["name"])
        )

for p in shared.values():
    fabric_ports.append(declaration(p))


body = [
    "reg [1:0] owner_reg;",
    "assign resource_owner = locked ? owner_reg : request_owner;",
    "",
    "wire selected_done;",
    "wire requested_start;",
    "wire accept_start;",
    "",
    "assign selected_done =",
    "    (owner_reg == 2'd0) ? seed_done :",
    "    (owner_reg == 2'd1) ? merkle_done :",
    "    (owner_reg == 2'd2) ? disclosure_done : 1'b0;",
    "",
    "assign requested_start =",
    "    (request_owner == 2'd0) ? seed_start :",
    "    (request_owner == 2'd1) ? merkle_start :",
    "    (request_owner == 2'd2) ? disclosure_start : 1'b0;",
    "",
    "assign accept_start = requested_start",
    "    && (request_owner != 2'd3)",
    "    && (!locked ||",
    "        (selected_done && owner_reg == request_owner));",
    "",
    "always @(posedge clk or negedge rst_n) begin",
    "    if (!rst_n) begin",
    "        owner_reg <= 2'd0;",
    "        locked <= 1'b0;",
    "    end else begin",
    "        if (locked && selected_done)",
    "            locked <= 1'b0;",
    "",
    "        if (accept_start) begin",
    "            owner_reg <= request_owner;",
    "            locked <= 1'b1;",
    "        end",
    "    end",
    "end",
    "",
]

for index, c in enumerate(controllers):
    prefix = c["prefix"]
    con = {}

    for p in c["ports"]:
        name = p["name"]

        if name in ("clk", "rst_n"):
            con[name] = name

        elif name == "start":
            con[name] = (
                f"accept_start && "
                f"(request_owner == 2'd{index})"
            )

        elif resource(name):
            shared_name = canonical(name)
            internal = prefix + "_" + shared_name

            if p["dir"] == "output":
                body.append(wire(p, internal))
                con[name] = internal
            else:
                con[name] = (
                    f"(resource_owner == 2'd{index})"
                    f" ? {shared_name} : 0"
                )

        else:
            con[name] = prefix + "_" + name

    body.append("")
    body.append(
        instance(c["module"], "u_" + prefix, con)
    )
    body.append("")


for name, p in shared.items():
    if p["dir"] != "output":
        continue

    terms = []

    for i, c in enumerate(controllers):
        if name in c["resources"]:
            terms.append(
                f"(resource_owner == 2'd{i}) ? "
                f'{c["prefix"]}_{name} :'
            )

    body.append(
        f"assign {name} = "
        + " ".join(terms)
        + " 0;"
    )


write_module(
    RTL / "cross_tree_fabric.v",
    "cross_tree_fabric",
    fabric_ports,
    body,
)

print("PASS: generated shared resource fabric")


for index, selected in enumerate(controllers):
    original = selected["module"]
    adapter = original + "_shared"

    ports = [
        declaration(p) for p in selected["ports"]
    ]

    con = {
        "clk": "clk",
        "rst_n": "rst_n",
        "request_owner": f"2'd{index}",
        "locked": "",
        "resource_owner": "",
    }

    for c in controllers:
        prefix = c["prefix"]

        for p in c["host"]:
            name = prefix + "_" + p["name"]

            if c is selected:
                con[name] = p["name"]
            elif p["dir"] == "input":
                con[name] = "0"
            else:
                con[name] = ""

    for name, p in shared.items():
        if name in selected["resources"]:
            con[name] = selected["resources"][name]["name"]
        elif p["dir"] == "input":
            con[name] = "0"
        else:
            con[name] = ""

    write_module(
        TB / (adapter + ".v"),
        adapter,
        ports,
        [
            instance(
                "cross_tree_fabric",
                "u_fabric",
                con,
            )
        ],
    )

    source_tb = "tb_" + original

    candidates = [
        ROOT / "tb/tree" / (source_tb + ".v"),
        ROOT / "tb/tree" / (source_tb + ".sv"),
    ]

    source_path = next(
        (p for p in candidates if p.is_file()),
        None,
    )

    if source_path is None:
        raise FileNotFoundError(source_tb)

    tb_source = source_path.read_text(encoding="utf-8")

    tb_source = re.sub(
        r"\b" + re.escape(original) + r"\b",
        adapter,
        tb_source,
    )

    tb_source = re.sub(
        r"\b" + re.escape(source_tb) + r"\b",
        source_tb + "_shared",
        tb_source,
    )

    tb_source = re.sub(
        r"\bdut\.",
        f'dut.u_fabric.u_{selected["prefix"]}.',
        tb_source,
    )

    out_path = TB / (
        source_tb + "_shared" + source_path.suffix
    )

    out_path.write_text(tb_source, encoding="utf-8")

    selected["testbench"] = out_path.relative_to(ROOT).as_posix()

    print(f"PASS: generated {out_path.name}")


metadata = {
    "controllers": controllers,
    "shared": list(shared.values()),
}

(TB / "tree_integration_ports.json").write_text(
    json.dumps(metadata, indent=2),
    encoding="utf-8",
)

print("PASS: Tree Unit integration generation")
