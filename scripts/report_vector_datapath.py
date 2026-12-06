from pathlib import Path
import json
import re
import shutil

ROOT=Path(__file__).resolve().parents[1]

def read(path):
    return (ROOT/path).read_text(
        encoding="utf-8",errors="replace"
    )

stats=json.loads(
    read("tb/system/vectors/vector_datapath_summary.json")
)

ref=read(
    "results/verification/vector_datapath_reference.log"
)

assert "PASS: 18/18 profile dimensions" in ref

log=read(
    "results/simulation/vector_datapath_simulation.log"
)

marker="=== P5.2 VECTOR REGRESSION START ==="

assert marker in log

log=log.rsplit(marker,1)[1]

required=[
    "PASS: invalid profile, missing matrix, unsupported op, invalid field/length",
    "PASS: invalid operands rejected",
    "PASS: busy-start ignored",
    "PASS: matrix profile mismatch rejected",
    "PASS: failed matrix reload invalidated V only",
    "PASS: reset during matrix load",
    "PASS: 18/18 CROSS parameter sets",
    f"PASS: {stats['jobs']} vector datapath transactions",
    f"PASS: {stats['inputs']} input transfers",
    f"PASS: {stats['outputs']} output comparisons",
    f"PASS: {stats['chains']} chained transactions using actual RTL outputs",
    "PASS: P5.2 vector and matrix arithmetic regression"
]

for item in required:
    assert item in log, item

assert not re.search(
    r"^\s*(?:#\s*)?FAIL:",
    log,re.MULTILINE
)

stall=re.search(
    r"PASS: (\d+) output stall cycles",
    log
)

assert stall and int(stall.group(1))>0

name="cross_system_datapath_eval"

q=ROOT/(
    f"quartus/system/{name}/output_files"
)

flow=(q/f"{name}.flow.rpt").read_text(
    errors="replace"
)

sta=(q/f"{name}.sta.rpt").read_text(
    errors="replace"
)

fit=(q/f"{name}.fit.rpt").read_text(
    errors="replace"
)

assert re.search(
    r"Flow Status[^\n]*Successful",flow
)

setup=[
    float(x) for x in re.findall(
        r"Worst-case setup slack is ([-+]?\d+(?:\.\d+)?)",
        sta
    )
]

hold=[
    float(x) for x in re.findall(
        r"Worst-case hold slack is ([-+]?\d+(?:\.\d+)?)",
        sta
    )
]

assert setup and hold

assert min(setup)>=0,setup
assert min(hold)>=0,hold

fmax=re.findall(
    r";\s*(\d+(?:\.\d+)?) MHz\s*;\s*"
    r"\d+(?:\.\d+)? MHz\s*;\s*clk\s*;",
    sta
)

assert fmax,fmax

worst_fmax=min(map(float,fmax))

assert worst_fmax>=50,worst_fmax

warnings=[]

for path in q.glob("*.rpt"):
    txt=path.read_text(errors="replace")

    for line in txt.splitlines():
        if re.search(
            r"Critical Warning \(|Error \(",
            line
        ):
            warnings.append(line.strip())

assert not warnings, "\n".join(warnings)

resources=[]

for label in [
    "Total logic elements",
    "Total registers",
    "Total memory bits",
    "M9Ks",
    "Embedded Multiplier 9-bit elements"
]:
    match=re.search(
        rf";\s*{re.escape(label)}\s*;\s*([^;\n]+)",
        fit
    )

    assert match,label

    resources.append(
        f"| {label} | {match.group(1).strip()} |"
    )

dst=ROOT/"results/synthesis/vector_datapath"
dst.mkdir(parents=True,exist_ok=True)

for suffix in ["flow","fit","map","sta"]:
    path=q/f"{name}.{suffix}.rpt"
    shutil.copy2(path,dst/path.name)

report=f"""
# P5.2 - Vector and Matrix Arithmetic Datapath

## Objective

Integrate vector operations, exponentiation,
systematic matrix multiplication and retained
matrix memory with the existing P5.1 System Core.

## Functional verification

- CROSS profiles: 18/18
- Successful transactions: {stats['jobs']}
- Input transfers: {stats['inputs']}
- Output comparisons: {stats['outputs']}
- Chained transactions: {stats['chains']}
- Output stall cycles: {stall.group(1)}
- Invalid commands and operands: PASS
- Busy-start handling: PASS
- Matrix profile validation: PASS
- Failed matrix reload: PASS
- Reset during matrix load: PASS

## Quartus evaluation

Device: EP4CE115F29C7

Target clock: 50 MHz

| Resource | Usage |
|---|---|
{chr(10).join(resources)}

- Restricted evaluation Fmax: {worst_fmax} MHz
- Worst setup slack: {min(setup)} ns
- Worst hold slack: {min(hold)} ns

## Scope and limitations

The arithmetic model uses synthetic matrices
and previously verified sampling vectors.

The result is not an end-to-end CROSS KeyGen,
Sign or Verify implementation.

Matrix and vector calculations reuse one
existing arithmetic pipeline sequentially.

The virtual-pin evaluation is not final board
timing sign-off.

Reset invalidates matrix metadata but does
not securely erase matrix RAM.

Status of unconstrained-path notices:
{"Present" if "not fully constrained" in sta else "Not reported by this check"}.

## Conclusion

PASS: functional regression and constrained
50 MHz Quartus evaluation.
"""

(ROOT/"results/verification/vector_datapath_validation.md").write_text(
    report.strip()+"\n",
    encoding="utf-8"
)

print("PASS: ModelSim regression log validated")
print("PASS: Quartus evaluation reports validated")
print("PASS: P5.2 validation report generated")
