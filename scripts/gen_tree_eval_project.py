import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

name = "cross_tree_unit_eval"

project = ROOT / "quartus/tree" / name

project.mkdir(parents=True, exist_ok=True)

meta = json.loads(
    (ROOT / "tb/tree/integration/tree_integration_ports.json")
    .read_text(encoding="utf-8")
)

sources = [
    "rtl/keccak/cross_keccak_round.v",
    "rtl/keccak/cross_keccak_f1600.v",
    "rtl/keccak/cross_shake.v",
    "rtl/keccak/cross_shake_dsc.v",
    "rtl/memory/cross_sdp_ram.v",
    "rtl/memory/cross_tree_memory.v",
    "rtl/tree/cross_seed_layout.v",
    "rtl/tree/cross_merkle_layout.v",
    "rtl/tree/cross_disclosure_layout.v",
    "rtl/tree/cross_seed_tree_ctrl.v",
    "rtl/tree/cross_merkle_tree_ctrl.v",
    "rtl/tree/cross_tree_disclosure_ctrl.v",
    "rtl/tree/cross_tree_fabric.v",
    "rtl/tree/cross_tree_unit.v",
]

qsf = [
    'set_global_assignment -name FAMILY "Cyclone IV E"',
    'set_global_assignment -name DEVICE EP4CE115F29C7',
    'set_global_assignment -name TOP_LEVEL_ENTITY cross_tree_unit',
    'set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files',
    'set_global_assignment -name FITTER_EFFORT "STANDARD FIT"',
    'set_global_assignment -name NUM_PARALLEL_PROCESSORS 4',
    'set_location_assignment PIN_Y2 -to clk',
    'set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk',
]

for source in sources:
    if not (ROOT / source).is_file():
        raise FileNotFoundError(source)

    qsf.append(
        f'set_global_assignment -name VERILOG_FILE "../../../{source}"'
    )

qsf.append(
    f'set_global_assignment -name SDC_FILE {name}.sdc'
)

pins = [
    ("rst_n", ""),
    ("request_owner", "[1:0]"),
    ("resource_owner", "[1:0]"),
    ("locked", ""),
]

for c in meta["controllers"]:
    for p in c["host"]:
        pins.append(
            (
                c["prefix"] + "_" + p["name"],
                p["width"],
            )
        )

for pin, width in pins:
    if width:
        msb, lsb = map(
            int,
            width.strip("[]").split(":"),
        )

        for i in range(lsb, msb + 1):
            qsf.append(
                "set_instance_assignment "
                f"-name VIRTUAL_PIN ON -to {pin}[{i}]"
            )
    else:
        qsf.append(
            "set_instance_assignment "
            f"-name VIRTUAL_PIN ON -to {pin}"
        )

(project / (name + ".qpf")).write_text(
    f'PROJECT_REVISION = "{name}"\n',
    encoding="utf-8",
)

(project / (name + ".qsf")).write_text(
    "\n".join(qsf) + "\n",
    encoding="utf-8",
)

(project / (name + ".sdc")).write_text(
    "create_clock -name clk -period 20.000 [get_ports clk]\nderive_clock_uncertainty\n",
    encoding="utf-8",
)

print("PASS: Quartus Tree Unit evaluation project generated")
print(project)
