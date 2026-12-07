import json,re,shutil
from pathlib import Path

R=Path(__file__).resolve().parents[1]
v=R/"results/verification"

meta=json.loads(
    (v/"sign_pack_summary.json").read_text()
)

log=(
    R/"results/simulation/sign_pack_simulation.log"
).read_text(errors="replace")

log=log.rsplit(
    "=== P5.4.7 SIGN PACK REGRESSION START ===",1
)[-1]

assert not re.search(r"(?m)^\s*#?\s*FAIL\b",log)

for marker in (
    "PASS invalid profile, challenge bit and weight rejected",
    "PASS reset during mask load",
    "PASS invalid exponent rejected",
    "PASS busy start ignored",
    "PASS 18/18 profiles, 36/36 full signature transactions",
    "PASS P5.4.7 CROSS signature packing regression"
):
    assert marker in log,marker

pat=(
    r"PASS case=(\d+) profile=(\d+) rounds=(\d+) "
    r"responses=(\d+) in=(\d+) out=(\d+) "
    r"cycles=(\d+) stalls=(\d+)"
)

rows=[
    list(map(int,x)) for x in re.findall(pat,log)
]

assert len(rows)==len(meta["jobs"])==36

for a,j in zip(rows,meta["jobs"]):

    assert a[:6]==[
        2*j["profile"]+j["case"],
        j["profile"],
        j["t"],
        j["t"]-j["w"],
        j["inputs"],
        j["outputs"]
    ]

    assert a[6]>0
    assert a[7]>0

t,ni,no,stalls=[
    sum(r[i] for r in rows) for i in (2,4,5,7)
]

assert (t,ni,no)==tuple(
    meta[k] for k in ("t","inputs","outputs")
)

assert (
    f"PASS rounds={t} inputs={ni} "
    f"signature_bytes={no} stalls={stalls}"
) in log

print("PASS: 36 ModelSim byte-exact signature transactions validated")

name="cross_sign_pack_eval"

out=R/f"quartus/system/{name}/output_files"

def read(s):
    return (out/f"{name}.{s}.rpt").read_text(
        errors="replace"
    )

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

    a=[
        float(x) for x in re.findall(
            rf"Worst-case {k} slack is\s+(-?[\d.]+)",
            sta
        )
    ]

    if k in ("setup","hold"):
        assert len(a)>=3,(k,a)

    if a:
        assert min(a)>=0,(k,a)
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
    "# P5.4.7 CROSS signature packing evaluation",
    "",
    f"C reference revision: {meta['reference_revision']}",
    f"18 profiles; 36 full signatures; {t} rounds.",
    f"{ni} input bytes; {no} byte-exact signature bytes.",
    f"{stalls} stalled output cycles.",
    "Standalone serializer, not integrated Sign.",
    "",
    "## Quartus resources and constrained timing",
    ""
]

report += [
    f"- {k}: {x}" for k,x in usage.items()
]

report += [
    f"- Minimum Fmax: {min(fmax):.2f} MHz"
]

report += [
    f"- Worst {k} slack: {x:.3f} ns"
    for k,x in slack.items()
]

report += [
    "",
    "Virtual-pin evaluation; not physical-board timing sign-off.",
    f"Unconstrained paths notice: {'yes' if 'not fully constrained' in sta else 'no'}",
    "",
    "| Profile | Case | Rounds | Responses | Signature bytes | Cycles | Stalls |",
    "|---:|---:|---:|---:|---:|---:|---:|"
]

report += [
    f"| {a[1]} | {a[0]%2} | {a[2]} | {a[3]} | "
    f"{a[5]} | {a[6]} | {a[7]} |"
    for a in rows
]

(v/"sign_pack_validation.md").write_text(
    "\n".join(report)+"\n",
    encoding="utf-8"
)

dest=R/"results/evidence/sign_pack"
dest.mkdir(parents=True,exist_ok=True)

for ext in ("flow","fit","sta"):
    shutil.copy2(
        out/f"{name}.{ext}.rpt",
        dest
    )

print("PASS: Quartus flow, resources and constrained timing validated")
print("PASS: P5.4.7 validation report and automatic report evidence generated")
