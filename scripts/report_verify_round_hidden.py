import json,re,shutil,sys
from pathlib import Path

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"

meta=json.loads(
    (V/"verify_round_hidden_summary.json").read_text()
)

jobs=meta["jobs"]
n=len(jobs)

assert n==180
assert sum(j["context"] for j in jobs)==36
assert sum(j["error"] for j in jobs)==36

s=(
    R/"results/simulation/verify_round_hidden_simulation.log"
).read_text(errors="replace")

assert not re.search(
    r"^# (?:FAIL|\*\* (?:Fatal|Error):|Errors:\s*[1-9]\d*)",
    s,re.M
)

keys=("case","profile","round","context","variant")

pat=r"^# PASS "+" ".join(
    k+r"=(\d+)" for k in keys
)

pat+=(
    r" in=(\d+) out=(\d+) error=(\d+)"
    r" hashes=(\d+) cycles=(\d+) stalls=(\d+)\s*$"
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

    assert a[8]==(
        0 if j["context"] or j["error"] else 1
    )

    assert a[9]>0

    assert (
        a[10]>0 if a[8] else a[10]==0
    )

ni,no,h,stalls=(
    sum(a[i] for a in rows)
    for i in (5,6,8,10)
)

for marker in (

    "PASS invalid profile and missing context rejected",

    "PASS illegal matrix coefficient rejected",

    "PASS reset during context load",

    "PASS wrong context, invalid round and alpha rejected; busy start ignored",

    f"PASS rounds=108 contexts=36 rejects=36 in={ni} out={no} hashes={h} stalls={stalls}",

    "PASS P5.5.4 CROSS Verify hidden round regression"

):

    assert len(re.findall(
        r"^# "+re.escape(marker)+r"\s*$",
        s,re.M
    ))==copies,marker

report=[

    "# P5.5.4 CROSS Verify hidden round reconstruction",

    "",

    "RTL simulation: PASS",

    f"C reference revision: {meta['reference_revision']}",

    "18 profiles; 36 public contexts; 108 C-matched hidden rounds; 36 malformed responses.",

    f"Input words: {ni}; output words: {no}; SHAKE calls: {h}; output stalls: {stalls}.",

    f"Identical transcript copies counted once: {copies}.",

    "Outputs: y, reconstructed commitment_0 and supplied commitment_1.",

    "Pre-expanded public V/W matrices; no secret key input or final Verify decision.",

    ""
]

print(
    "PASS: 108 hidden rounds, 36 contexts and 36 malformed responses validated"
)

# =====================================================
# QUARTUS VALIDATION
# =====================================================

if len(sys.argv)==1 or sys.argv[1]!="sim":

    name="cross_verify_round_hidden_eval"

    out=R/f"quartus/system/{name}/output_files"

    def read(ext):
        return (out/f"{name}.{ext}.rpt").read_text(
            errors="replace"
        )

    flow,fit,sta=map(
        read,("flow","fit","sta")
    )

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

    assert fmax and min(fmax)>=50,(
        "Fmax",fmax
    )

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

        "setup",
        "hold",
        "recovery",
        "removal",
        "minimum pulse width"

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

    report+=[

        "",

        f"Unconstrained paths notice: {'yes' if 'not fully constrained' in sta else 'no'}",

        "Virtual-pin evaluation only; not board timing sign-off.",

        ""
    ]

    dest=R/"results/evidence/verify_round_hidden"

    dest.mkdir(parents=True,exist_ok=True)

    for ext in ("flow","fit","sta"):

        shutil.copy2(
            out/f"{name}.{ext}.rpt",
            dest
        )

    filename="verify_round_hidden_validation.md"

    print(
        "PASS: Quartus flow, resources and constrained timing"
    )

else:

    report+=[
        "Quartus: not evaluated in this report.",
        ""
    ]

    filename="verify_round_hidden_sim_validation.md"

# =====================================================
# FINAL REPORT
# =====================================================

report+=[

    "| Case | Profile | Round | Context | Variant | In words | Out words | Error | SHAKE calls | Cycles | Stalls |",

    "|"+"|".join(["---:"]*11)+"|"

]

report+=[
    "| "+" | ".join(map(str,a))+" |"
    for a in rows
]

(V/filename).write_text(
    "\n".join(report)+"\n"
)

print(f"PASS: {V/filename}")
