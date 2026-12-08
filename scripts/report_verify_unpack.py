import json,re,shutil,sys
from pathlib import Path

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"

meta=json.loads(
    (V/"verify_unpack_summary.json").read_text()
)

jobs=meta["jobs"]
n=len(jobs)

assert (
    n,meta["positive"],meta["negative"]
)==(354,252,102)

s=(
    R/"results/simulation/verify_unpack_simulation.log"
).read_text(errors="replace")

assert not re.search(
    r"^# (?:FAIL|\*\* (?:Fatal|Error):|Errors:\s*[1-9]\d*)",
    s,re.M
)

keys=("case","profile","round","kind","variant")

pat=r"^# PASS "+" ".join(
    k+r"=(\d+)" for k in keys
)

pat+=(
    r" in=(\d+) out=(\d+) error=(\d+)"
    r" cycles=(\d+) stalls=(\d+)\s*$"
)

all_rows=re.findall(pat,s,re.M)

copies,r=divmod(len(all_rows),n)

assert copies and not r,(
    "Incomplete transcript",len(all_rows),n
)

rows=all_rows[:n]

assert all(
    all_rows[n*i:n*(i+1)]==rows
    for i in range(copies)
)

rows=[list(map(int,x)) for x in rows]

for a,j in zip(rows,jobs):

    assert a[:8]==[
        j[k] for k in keys+(
            "inputs","outputs","error"
        )
    ],(a,j)

    assert a[8]>0

    assert (
        a[9]>0 if not j["error"]
        else a[9]==0
    )

ni,no,stalls=(
    sum(a[i] for a in rows)
    for i in (5,6,9)
)

for marker in (
    "PASS invalid headers rejected",
    "PASS reset during load",
    "PASS reset during output stall",
    "PASS busy start ignored; atomic rejection and backpressure checked",
    f"PASS accepted=252 rejected=102 in={ni} out={no} stalls={stalls}",
    "PASS P5.5.4b1 CROSS Verify unpack regression"
):

    assert len(re.findall(
        r"^# "+re.escape(marker)+r"\s*$",
        s,re.M
    ))==copies,marker

report=[
    "# P5.5.4b1 CROSS Verify packed field decoding",
    "",
    "RTL simulation: PASS",
    f"C reference revision: {meta['reference_revision']}",
    "18 profiles; 36 public syndromes; 108 hidden rounds (y and restricted response).",
    "252 valid fields and 102 malformed fields rejected (range or padding).",
    f"Input bytes: {ni}; output coefficients: {no}; output stalls: {stalls}.",
    f"Identical transcript copies counted once: {copies}.",
    "Atomic canonical-field decoder; not full cryptographic Verify.",
    ""
]

print("PASS: 354 ModelSim packed-field transactions")

if len(sys.argv)==1 or sys.argv[1]!="sim":

    name="cross_verify_unpack_eval"

    out=R/f"quartus/system/{name}/output_files"

    def read(ext):
        return (out/f"{name}.{ext}.rpt").read_text(
            errors="replace"
        )

    flow,fit,sta=map(
        read,("flow","fit","sta")
    )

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

    assert fmax and min(fmax)>=50,("Fmax",fmax)

    report+=[
        "Quartus: PASS",
        "## Resources and constrained timing",
        ""
    ]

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

        report.append(
            f"- {label}: {m[1].strip()}"
        )

    report.append(
        f"- Minimum Fmax: {min(fmax):.2f} MHz"
    )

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

            report.append(
                f"- Worst {k} slack: {min(a):.3f} ns"
            )

    report += [
        "",
        f"Unconstrained paths notice: {'yes' if 'not fully constrained' in sta else 'no'}",
        "Virtual-pin evaluation only; not board timing sign-off.",
        ""
    ]

    dest=R/"results/evidence/verify_unpack"

    dest.mkdir(parents=True,exist_ok=True)

    for ext in ("flow","fit","sta"):
        shutil.copy2(
            out/f"{name}.{ext}.rpt",
            dest
        )

    filename="verify_unpack_validation.md"

    print(
        "PASS: Quartus flow, resources and constrained timing"
    )

else:

    report += [
        "Quartus: not evaluated in this report.",
        ""
    ]

    filename="verify_unpack_sim_validation.md"

report += [
    "| Case | Profile | Round | Kind | Variant | Input | Output | Error | Cycles | Stalls |",
    "|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|"
]

report += [
    "| "+" | ".join(map(str,a))+" |"
    for a in rows
]

(V/filename).write_text(
    "\n".join(report)+"\n"
)

print(f"PASS: {V/filename}")
