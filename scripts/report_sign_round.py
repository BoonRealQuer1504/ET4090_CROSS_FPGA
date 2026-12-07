import json
import re
from pathlib import Path

R=Path(__file__).resolve().parents[1]

meta=json.loads(
    (R/"results/verification/sign_round_summary.json").read_text()
)

log=(
    R/"results/simulation/sign_round_simulation.log"
).read_text(errors="replace")

log=log.rsplit(
    "=== P5.4.3 ROUND REGRESSION START ===",1
)[-1]

assert "FAIL case=" not in log

for marker in (
    "PASS missing context and invalid profile rejected",
    "PASS out-of-range round and context profile mismatch rejected",
    "PASS reset during sampling invalidated context",
    "PASS 18/18 profiles, 36/36 actual RTL initializations, 108/108 sampled rounds",
    "PASS P5.4.3 CROSS round commitment regression"
):
    assert marker in log,marker

jobs=[
    list(map(int,x))
    for x in re.findall(
        r"PASS case=(\d+) profile=(\d+) "
        r"round=(\d+) out=(\d+) SHAKE=(\d+) "
        r"vec=(\d+) cycles=(\d+) stalls=(\d+)",
        log
    )
]

assert len(jobs)==len(meta["jobs"])==108

for j,e in zip(jobs,meta["jobs"]):

    assert j[:6]==[
        2*e["profile"]+e["case"],
        e["profile"],
        e["round"],
        e["outputs"],
        3,
        6 if e["profile"]>=9 else 4
    ]

    assert j[-2]>0 and j[-1]>0

assert sum(j[3] for j in jobs)==meta["output_words"]==103590

assert (
    f"PASS init_words=321326 context_words=229194 "
    f"round_outputs=103590 stalls={sum(j[-1] for j in jobs)}"
) in log

print("PASS: 108 ModelSim round transactions validated")

name="cross_sign_round_eval"

out=R/f"quartus/system/{name}/output_files"

def read(s):
    return (
        out/f"{name}.{s}.rpt"
    ).read_text(errors="replace")

flow,fit,sta=map(read,("flow","fit","sta"))

assert re.search(
    r"Flow Status\s*;\s*Successful",
    flow
)

assert not any(
    re.search(
        r"(?m)^\s*(?:Critical Warning|Error)\s*\(",
        p.read_text(errors="replace")
    )
    for p in out.glob("*.rpt")
)

fmax=[
    float(x)
    for x in re.findall(
        r";\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz"
        r"\s*;\s*clk\s*;",
        sta
    )
]

assert fmax and min(fmax)>=50

slack={}

for k in (
    "setup",
    "hold",
    "recovery",
    "removal",
    "minimum pulse width"
):

    a=[
        float(x)
        for x in re.findall(
            rf"Worst-case {k} slack is\s+(-?[\d.]+)",
            sta
        )
    ]

    assert len(a)>=3 and min(a)>=0,(k,a)

    slack[k]=min(a)

usage={}

for label in (
    "Total logic elements",
    "Total registers",
    "Total memory bits",
    "M9Ks",
    "Embedded Multiplier 9-bit elements"
):

    m=re.search(
        r";\s*"+re.escape(label)+r"\s*;\s*([^;]+);",
        fit
    )

    assert m,label

    usage[label]=m[1].strip()

report=[
    "# P5.4.3 round commitment evaluation",
    "",
    f"C reference revision: {meta['reference_revision']}",
    "",
    "36 exact reference signatures; 36 RTL initializations; 108 sampled RTL rounds.",
    "103590 compared round outputs; 321326 compared initialization words.",
    f"Output stall cycles: {sum(j[-1] for j in jobs)}.",
    "",
    "## Round-only resource and constrained timing evaluation",
    ""
]

report += [
    f"- {k}: {v}"
    for k,v in usage.items()
]

report += [
    f"- Minimum Fmax: {min(fmax):.2f} MHz"
]

report += [
    f"- Worst {k} slack: {v:.3f} ns"
    for k,v in slack.items()
]

report += [
    "",
    "Virtual-pin evaluation; not physical-board timing sign-off.",
    f"Unconstrained paths notice: {'yes' if 'not fully constrained' in sta else 'no'}",
    "RTL scope: first, middle and last round per case, not full Sign.",
    "",
    "| Profile | Case | Round | Cycles | Stalls |",
    "|---:|---:|---:|---:|---:|"
]

report += [
    f"| {j[1]} | {j[0]%2} | {j[2]} | {j[-2]} | {j[-1]} |"
    for j in jobs
]

(
    R/"results/verification/sign_round_validation.md"
).write_text(
    "\n".join(report)+"\n",
    encoding="utf-8"
)

print("PASS: Quartus flow, resources and constrained timing validated")
print("PASS: P5.4.3 validation report generated")
