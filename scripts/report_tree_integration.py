from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

sim = (
    ROOT / "results/simulation/tree_integration_simulation.log"
).read_text(encoding="utf-8", errors="replace")

owner = (
    ROOT / "results/simulation/tree_owner_simulation.log"
).read_text(encoding="utf-8", errors="replace")

marker = "=== TREE INTEGRATION REGRESSION START ==="

if marker not in sim:
    raise RuntimeError("Integration regression missing")

sim = sim.rsplit(marker, 1)[-1]

required = [
    "PASS: Seed Tree Unit regression",
    "PASS: Merkle Tree Unit regression",
    "PASS: Tree Disclosure Unit regression",
    "PASS: 144 successful disclosure transactions",
    "PASS: 48 nonzero padding rejections",
]

for item in required:
    if item not in sim:
        raise RuntimeError("Missing result: " + item)

if "FAIL:" in sim:
    raise RuntimeError("Integration simulation failed")

owner_marker = "PASS: Tree Unit ownership regression"

if owner_marker not in owner:
    raise RuntimeError("Ownership regression incomplete")

reports = ROOT / "results/synthesis/tree_integration"

name = "cross_tree_unit_eval"

flow = (reports / (name + ".flow.rpt")).read_text(
    encoding="utf-8", errors="replace"
)

fit = (reports / (name + ".fit.rpt")).read_text(
    encoding="utf-8", errors="replace"
)

sta = (reports / (name + ".sta.rpt")).read_text(
    encoding="utf-8", errors="replace"
)

status = [
    line.strip()
    for line in flow.splitlines()
    if "Flow Status" in line
]

if not any("Successful" in line for line in status):
    raise RuntimeError("Quartus compilation not successful")

resource_lines = []

for line in fit.splitlines():
    if any(key in line for key in [
        "Total logic elements",
        "Total registers",
        "Total memory bits",
        "M9Ks",
        "Embedded Multiplier 9-bit elements",
    ]):
        clean = line.strip()

        if clean not in resource_lines:
            resource_lines.append(clean)

timing_lines = [
    line.strip()
    for line in sta.splitlines()
    if any(key in line for key in [
        "Analyzing Slow",
        "Analyzing Fast",
        "Worst-case setup slack",
        "Worst-case hold slack",
        "not fully constrained",
    ])
]

report = """# P4.EVAL - Integrated Tree Unit

## Architecture

- Seed Tree Controller
- Merkle Tree Controller
- Tree Disclosure Controller
- Transaction-level resource ownership
- One shared SHAKE/Keccak instance
- One dual-bank Memory Unit

## Functional regression

| Test | Result |
|---|---|
| Seed Tree regression | PASS |
| Merkle Tree regression | PASS |
| Tree Disclosure regression | PASS |
| Disclosure transactions | 144/144 PASS |
| Invalid padding tests | 48/48 PASS |
| Ownership switching | PASS |
| Invalid owner rejection | PASS |
| Ownership reset recovery | PASS |

## Quartus compilation

Device: EP4CE115F29C7
Target clock: 50 MHz

```text
"""

report += "\n".join(status)

report += "\n```\n\n## Resource usage\n\n```text\n"
report += "\n".join(resource_lines[:20])
report += "\n```\n\n## Timing analysis\n\n```text\n"
report += "\n".join(timing_lines)
report += "\n```\n"

report += """

## Evaluation scope

This is a standalone synthesis and place-and-route
evaluation of the integrated Tree Unit.

Virtual pins represent internal host interfaces.

The ownership test exercises controller selection,
invalid configuration handling and reset recovery.

Functional reference regressions are performed
through the shared resource fabric.

Physical-board operation and complete signing and
verification interoperability are not established
by this evaluation alone.
"""

out = ROOT / "results/synthesis/tree_integration_synthesis.md"

out.write_text(report, encoding="utf-8")

print("PASS: integrated Tree Unit report generated")
