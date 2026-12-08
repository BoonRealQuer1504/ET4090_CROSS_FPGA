import json
import re
import shutil
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[1]
V = R / "results/verification"

meta = json.loads(
    (V / "verify_digest_summary.json").read_text()
)

j = meta["jobs"]
n = len(j)

assert n == 56

assert sum(x["verified"] for x in j) == 36

assert sum(x["error"] for x in j) == 6

assert len({
    x["profile"] for x in j
    if x["verified"]
}) == 18

s = (
    R / "results/simulation/verify_digest_simulation.log"
).read_text(errors="replace")

assert not re.search(
    r"^# (?:FAIL|\*\* (?:Fatal|Error):|Errors:\s*[1-9]\d*)",
    s, re.M
)

labels = (
    "case", "profile", "variant",
    "prior", "b", "in", "out",
    "error", "verified", "mc", "md",
    "hashes", "cycles", "stalls"
)

pat = (
    r"^# PASS "
    + " ".join(k+r"=(\d+)" for k in labels)
    + r"\s*$"
)

all_rows = re.findall(pat, s, re.M)

copies, rem = divmod(len(all_rows), n)

assert copies and not rem

rows = all_rows[:n]

assert all(
    all_rows[n*i:n*(i+1)] == rows
    for i in range(copies)
)

rows = [list(map(int, a)) for a in rows]

keys = (
    "case", "profile", "variant",
    "prior", "b", "inputs", "outputs",
    "error", "verified",
    "match_cmt", "match_chall2", "hashes"
)

for a, x in zip(rows, j):

    assert a[:12] == [
        x[k] for k in keys
    ], (a, x)

    assert a[12] > 0

    if x["outputs"]:
        assert a[13] > 0

ni, no, err, ok, h = [
    sum(a[k] for a in rows)
    for k in (5, 6, 7, 8, 11)
]

bad = n-err-ok

markers = (

    "PASS invalid profile rejected",

    "PASS reset during header",

    "PASS busy start ignored; digest order and backpressure checked",

    f"PASS transactions={n} verified={ok} "
    f"rejected={bad} malformed={err} "
    f"in={ni} out={no} hashes={h}",

    "PASS P5.5.6 CROSS Verify digest recomputation regression"
)

for marker in markers:

    assert len(re.findall(
        r"^# " + re.escape(marker) + r"\s*$",
        s, re.M
    )) == copies, marker

report = [

    "# P5.5.6 CROSS Verify Digest Recomputation and Comparison",
    "",

    "RTL simulation: PASS",

    f"C reference revision: {meta['reference_revision']}",

    f"18 profiles; {n} transactions; {ok} accepted; "
    f"{bad} digest/flag rejects; {err} malformed.",

    f"Inputs: {ni}; digest bytes: {no}; "
    f"SHAKE calls: {h}; "
    f"output stalls: {sum(a[13] for a in rows)}.",

    f"Identical transcript copies counted once: {copies}.",

    "Standalone digest decision with supplied reconstructed data; "
    "not Full Verify.",

    ""
]

print(
    f"PASS: {n} ModelSim digest transactions validated"
)

if len(sys.argv)==1 or sys.argv[1]!="sim":

    name = "cross_verify_digest_eval"

    out = R / f"quartus/system/{name}/output_files"

    def read(ext):

        return (
            out / f"{name}.{ext}.rpt"
        ).read_text(errors="replace")

    flow, fit, sta = map(
        read, ("flow","fit","sta")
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

    fmax = [
        float(x) for x in re.findall(
            r";\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz\s*;\s*clk\s*;",
            sta
        )
    ]

    assert fmax and min(fmax)>=50, ("Fmax",fmax)

    report += [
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

        m = re.search(
            r";\s*" + re.escape(label) + r"\s*;\s*([^;]+);",
            fit
        )

        assert m, label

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

        a = [
            float(x) for x in re.findall(
                rf"Worst-case {k} slack is\s+(-?[\d.]+)",
                sta
            )
        ]

        if k in ("setup","hold"):
            assert len(a)>=3, (k,a)

        if a:

            assert min(a)>=0, (k,a)

            report.append(
                f"- Worst {k} slack: {min(a):.3f} ns"
            )

    report += [

        "",

        "Unconstrained paths notice: "
        + ("yes" if "not fully constrained" in sta else "no"),

        "Virtual-pin evaluation only; not board timing sign-off.",

        ""
    ]

    dest = R / "results/evidence/verify_digest"

    dest.mkdir(parents=True,exist_ok=True)

    for ext in ("flow","fit","sta"):

        shutil.copy2(
            out / f"{name}.{ext}.rpt",
            dest
        )

    filename = "verify_digest_validation.md"

    print(
        "PASS: Quartus flow, resources and constrained timing"
    )

else:

    report += [
        "Quartus: not evaluated in this report.",
        ""
    ]

    filename = "verify_digest_sim_validation.md"

report += [

    "| " + " | ".join(labels) + " |",

    "|" + "---:|"*len(labels)
]

report += [
    "| " + " | ".join(map(str,a)) + " |"
    for a in rows
]

(V / filename).write_text(
    "\n".join(report) + "\n"
)

print(f"PASS: {V/filename}")
