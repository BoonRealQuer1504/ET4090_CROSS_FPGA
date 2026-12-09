import re
from pathlib import Path

R = Path(__file__).resolve().parents[1]

NAME = "cross_verify_full_eval"
TOP = "cross_verify_full"

P = R / "quartus/system" / NAME
P.mkdir(parents=True, exist_ok=True)

# --------------------------------------------------
# 1. Reuse the verified RTL source manifest
# --------------------------------------------------

manifest = R / "tb/system/verify_full_sources.txt"

sources = []

for line in manifest.read_text().splitlines():

    line = line.strip().replace("\\", "/")

    if not line.startswith("rtl/"):
        continue

    if line in sources:
        continue

    assert (R / line).is_file(), (
        "Missing source: " + line
    )

    assert Path(line).suffix in (".v", ".sv")

    sources.append(line)

assert "rtl/system/cross_verify_full.v" in sources

print("PASS: RTL source files =", len(sources))

# --------------------------------------------------
# 2. Extract actual top-level ports
# --------------------------------------------------

src = (
    R / "rtl/system/cross_verify_full.v"
).read_text()

src = re.sub(
    r"/\*.*?\*/|//[^\n]*",
    "",
    src,
    flags=re.S
)

header = re.search(
    r"\bmodule\s+cross_verify_full\s*\((.*?)\)\s*;",
    src,
    re.S
)

assert header, "Cannot parse Full Verify module"

parts = re.split(
    r"\b(input|output|inout)\b",
    header.group(1)
)

pins = {}

for i in range(1, len(parts), 2):

    direction = parts[i]
    declaration = parts[i+1].strip()

    declaration = re.sub(
        r"\b(wire|reg|logic|signed|unsigned)\b",
        "",
        declaration
    ).strip()

    width = re.match(
        r"\[\s*(\d+)\s*:\s*(\d+)\s*\]",
        declaration
    )

    if width:
        msb = int(width.group(1))
        lsb = int(width.group(2))

        declaration = declaration[width.end():]

        indices = list(
            range(min(msb, lsb), max(msb, lsb)+1)
        )
    else:
        indices = None

    names = [
        x.strip()
        for x in declaration.split(",")
        if x.strip()
    ]

    for pin in names:

        assert re.fullmatch(
            r"[A-Za-z_]\w*",
            pin
        ), ("Invalid port declaration", pin)

        assert pin not in pins

        pins[pin] = indices

assert pins.get("clk", "missing") is None
assert "rst_n" in pins
assert "verified" in pins

print("PASS: top-level ports =", len(pins))

# --------------------------------------------------
# 3. Quartus settings
# --------------------------------------------------

qsf = [
    'set_global_assignment -name FAMILY "Cyclone IV E"',
    'set_global_assignment -name DEVICE EP4CE115F29C7',
    f'set_global_assignment -name TOP_LEVEL_ENTITY {TOP}',
    'set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files',
    'set_global_assignment -name FITTER_EFFORT "STANDARD FIT"',
    'set_global_assignment -name NUM_PARALLEL_PROCESSORS 4',
    'set_global_assignment -name SEED 1',

    'set_location_assignment PIN_Y2 -to clk',
    'set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk',

    'set_global_assignment -name SEARCH_PATH "../../../rtl/system"',
]

for source in sources:

    assignment = (
        "SYSTEMVERILOG_FILE"
        if source.endswith(".sv")
        else "VERILOG_FILE"
    )

    qsf.append(
        f'set_global_assignment -name {assignment} "../../../{source}"'
    )

qsf.append(
    f"set_global_assignment -name SDC_FILE {NAME}.sdc"
)

# --------------------------------------------------
# 4. Virtual pins
# --------------------------------------------------

virtual_count = 0

for pin, indices in pins.items():

    if pin == "clk":
        continue

    if indices is None:

        qsf.append(
            f"set_instance_assignment -name VIRTUAL_PIN ON -to {pin}"
        )

        virtual_count += 1

    else:

        for index in indices:

            qsf.append(
                f"set_instance_assignment -name VIRTUAL_PIN ON -to {pin}[{index}]"
            )

            virtual_count += 1

# --------------------------------------------------
# 5. Generate Quartus project
# --------------------------------------------------

(P / f"{NAME}.qpf").write_text(
    f'PROJECT_REVISION = "{NAME}"\n',
    encoding="utf-8"
)

(P / f"{NAME}.qsf").write_text(
    "\n".join(qsf) + "\n",
    encoding="utf-8"
)

(P / f"{NAME}.sdc").write_text(
    "create_clock -name clk -period 20.000 [get_ports clk]\n"
    "derive_clock_uncertainty\n",
    encoding="utf-8"
)

# --------------------------------------------------
# 6. Timing diagnostics
# --------------------------------------------------

(P / "timing_diagnostics.tcl").write_text(
    f"project_open {NAME}\n"
    "create_timing_netlist\n"
    "read_sdc\n"
    "update_timing_netlist\n"
    "report_ucp -summary -file unconstrained_paths.rpt\n"
    "check_timing -file timing_diagnostics.rpt\n"
    "delete_timing_netlist\n"
    "project_close\n",
    encoding="utf-8"
)

print("PASS: virtual pins =", virtual_count)
print("PASS: clock = 50 MHz, period = 20 ns")
print("PASS: Full Verify Quartus project generated")
print(P)
