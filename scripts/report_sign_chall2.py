import json,re
from pathlib import Path

R=Path(__file__).resolve().parents[1]

meta=json.loads(
    (R/"results/verification/sign_chall2_summary.json").read_text()
)

log=(
    R/"results/simulation/sign_chall2_simulation.log"
).read_text(errors="replace")

log=log.rsplit(
    "=== P5.4.5 CHALLENGE2 REGRESSION START ===",1
)[-1]

old=(
    R/"results/simulation/domain_separation_simulation.log"
).read_text(errors="replace")

assert "PASS: CROSS domain separation regression" in old
assert "FAIL case=" not in log

for marker in (
    "PASS invalid profile, alpha and exponent rejected",
    "PASS reset during response generation",
    "PASS busy start ignored",
    "PASS 18/18 profiles, 36/36 Challenge 2 transactions",
    "PASS P5.4.5 CROSS response and Challenge 2 regression"
):
    assert marker in log,marker

pattern=(
    r"PASS case=(\d+) profile=(\d+) rounds=(\d+) coeff=(\d+) packed=(\d+) "
    r"hash=(\d+) weight=(\d+) in=(\d+) out=(\d+) xof=(\d+) cycles=(\d+) stalls=(\d+)"
)

jobs=[
    list(map(int,x))
    for x in re.findall(pattern,log)
]

assert len(jobs)==len(meta["jobs"])==36

for j,e in zip(jobs,meta["jobs"]):
    assert j[:10]==[
        2*e["profile"]+e["case"],
        e["profile"],
        e["rounds"],
        e["coeff"],
        e["packed"],
        e["hash_bytes"],
        e["w"],
        e["inputs"],
        e["outputs"],
        2
    ]

    assert j[10]>0 and j[11]>0

totals=[
    sum(j[i] for j in jobs)
    for i in (2,3,4,7,8,11)
]

a,b,c,d,e,f=totals

assert totals[:5]==[
    meta[k] for k in (
        "rounds","coeff","packed","inputs","outputs"
    )
]

assert (
    f"PASS rounds={a} coeff={b} packed={c} "
    f"in={d} out={e} stalls={f}"
) in log

print("PASS: 16-bit SHAKE compatibility and 36 ModelSim Challenge 2 transactions")

name="cross_sign_chall2_eval"
out=R/f"quartus/system/{name}/output_files"

def read(s):
    return (out/f"{name}.{s}.rpt").read_text(errors="replace")

flow,fit,sta=map(read,("flow","fit","sta"))

assert re.search(r"Flow Status\s*;\s*Successful",flow)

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
        r";\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz\s*;\s*clk\s*;",
        sta
    )
]

assert fmax and min(fmax)>=50

slack={}

for k in (
    "setup","hold","recovery","removal","minimum pulse width"
):
    v=[
        float(x)
        for x in re.findall(
            rf"Worst-case {k} slack is\s+(-?[\d.]+)",
            sta
        )
    ]

    assert len(v)>=3 and min(v)>=0,(k,v)

    slack[k]=min(v)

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
    "# P5.4.5 response and Challenge 2 evaluation",
    "",
    f"C reference revision: {meta['reference_revision']}",
    "",
    f"36 exact C signatures; 18 profiles; {a} rounds.",
    f"{b} coefficients; {c} packed response bytes.",
    f"{d} input transfers; {e} output comparisons; {f} stalls.",
    "Two SHAKE transactions per case on a single engine.",
    "Response inputs from C; full Sign integration remains pending.",
    "Default 16-bit SHAKE domain-separation regression passed.",
    "",
    "## Resources and constrained timing",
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
    "",
    "| Profile | Case | Rounds | Hash bytes | Cycles | Stalls |",
    "|---:|---:|---:|---:|---:|---:|"
]

report += [
    f"| {j[1]} | {j[0]%2} | {j[2]} | {j[5]} | {j[10]} | {j[11]} |"
    for j in jobs
]

(
    R/"results/verification/sign_chall2_validation.md"
).write_text(
    "\n".join(report)+"\n",
    encoding="utf-8"
)

print("PASS: Quartus flow, resources and constrained timing validated")
print("PASS: P5.4.5 validation report generated")
