import json,re
from pathlib import Path

R=Path(__file__).resolve().parents[1]

meta=json.loads(
    (R/"results/verification/sign_disclosure_summary.json").read_text()
)

log=(R/"results/simulation/sign_disclosure_simulation.log").read_text(
    errors="replace"
)

log=log.rsplit(
    "=== P5.4.6 DISCLOSURE REGRESSION START ===",1
)[-1]

assert "FAIL case=" not in log

for marker in (
    "PASS invalid profile, challenge bit and weight rejected",
    "PASS reset during seed load",
    "PASS busy start ignored",
    "PASS 18/18 profiles, 36/36 disclosure transactions",
    "PASS P5.4.6 CROSS seed path and Merkle proof regression"
):
    assert marker in log,marker

pat=(
    r"PASS case=(\d+) profile=(\d+) rounds=(\d+) "
    r"path=(\d+) proof=(\d+) seed=(\d+) root=(\d+) "
    r"in=(\d+) out=(\d+) pad=(\d+) xof=(\d+) "
    r"cycles=(\d+) stalls=(\d+)"
)

rows=[list(map(int,x)) for x in re.findall(pat,log)]

assert len(rows)==len(meta["jobs"])==36

for vals,j in zip(rows,meta["jobs"]):
    assert vals[:11]==[
        2*j["profile"]+j["case"],
        j["profile"],
        j["t"],
        j["path_nodes"],
        j["proof_nodes"],
        j["seed_words"],
        j["root_words"],
        j["input_words"],
        j["output_words"],
        j["padding_words"],
        j["xof_calls"]
    ]

    assert vals[11]>0 and vals[12]>0

keys=(
    "t","seed_words","root_words","input_words",
    "output_words","padding_words","xof_calls"
)

tot=[
    sum(j[i] for j in rows)
    for i in (2,5,6,7,8,9,10,12)
]

assert tot[:7]==[meta[k] for k in keys]

a,b,c,d,e,f,g,h=tot

assert (
    f"PASS rounds={a} seed={b} root={c} "
    f"in={d} out={e} pad={f} xof={g} stalls={h}"
) in log

print("PASS: 36 ModelSim disclosure transactions validated")

name="cross_sign_disclosure_eval"
out=R/f"quartus/system/{name}/output_files"

def read(s):
    return (out/f"{name}.{s}.rpt").read_text(errors="replace")

flow,fit,sta=map(read,("flow","fit","sta"))

assert re.search(
    r"Flow Status\s*;\s*Successful",flow
)

assert not any(
    re.search(
        r"(?m)^\s*(?:Critical Warning|Error)\s*\(",
        p.read_text(errors="replace")
    )
    for p in out.glob("*.rpt")
)

assert re.search(
    r";\s*clk\s*;\s*Base\s*;\s*20\.000\s*;\s*50\.0 MHz",
    sta
)

fmax=[
    float(x) for x in re.findall(
        r";\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz\s*;\s*clk\s*;",
        sta
    )
]

assert fmax and min(fmax)>=50

slack={}

for k in (
    "setup","hold","recovery",
    "removal","minimum pulse width"
):
    v=[
        float(x) for x in re.findall(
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
    "# P5.4.6 Seed Path and Merkle Proof evaluation",
    "",
    f"C reference revision: {meta['reference_revision']}",
    "",
    f"18 profiles; 36 exact signature path/proof fields; {a} rounds.",
    f"{b} seed leaf words; {c} Merkle root words.",
    f"{d} input transfers; {e} output words including {f} zero-padding words.",
    f"{g} shared SHAKE transactions; {h} output stall cycles.",
    "Standalone evaluation; tree reuse across Sign stages remains pending.",
    "",
    "## Resources and constrained timing",
    ""
]

report += [
    f"- {k}: {v}" for k,v in usage.items()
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
    "| Profile | Case | Path nodes | Proof nodes | Padding words | Cycles | Stalls |",
    "|---:|---:|---:|---:|---:|---:|---:|"
]

report += [
    f"| {j[1]} | {j[0]%2} | {j[3]} | {j[4]} | {j[9]} | {j[11]} | {j[12]} |"
    for j in rows
]

(
    R/"results/verification/sign_disclosure_validation.md"
).write_text(
    "\n".join(report)+"\n",encoding="utf-8"
)

print("PASS: Quartus flow, resources and constrained timing validated")
print("PASS: P5.4.6 validation report generated")
