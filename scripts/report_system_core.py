from pathlib import Path
import argparse
import re
import shutil

ROOT = Path(__file__).resolve().parent.parent

NAME = "cross_system_core_eval"
OUT = ROOT/"quartus/system"/NAME/"output_files"
REPORTS = ROOT/"results/synthesis/system_core"
SIM = ROOT/"results/simulation/system_core_simulation.log"

MARKER = "=== P5.1 SYSTEM REGRESSION START ==="

REQUIRED = [
    "PASS: shared-memory disclosure op=0 words=328",
    "PASS: shared-memory disclosure op=2 words=656",
    "PASS: shared-memory disclosure op=1 words=328",
    "PASS: shared-memory disclosure op=3 words=8",
    "PASS: independent raw SHAKE128 + DSC, 32 bytes",
    "PASS: 5 rejected competing starts under active lock",
    "PASS: 10 valid cross-subsystem transactions without reset",
    "PASS: P5.1 integrated computation subsystem",
]

NAMES = [
    "Sampling (SHAKE128)",
    "Challenge2",
    "Seed Tree Expansion",
    "Merkle Tree Construction",
    "SeedPath",
    "TreeProof",
    "RebuildLeaves",
    "RecomputeRoot",
    "Raw SHAKE128 + DSC",
    "Sampling (SHAKE256)"
]

EXPECTED = [
    (0,32,254,1,0),
    (1,32,157,1,0),
    (2,48,628,5,648),
    (2,1256,8,5,1296),
    (2,0,328,0,0),
    (2,0,656,0,0),
    (2,328,328,0,328),
    (2,656,8,5,696),
    (3,28,32,1,0),
    (0,32,374,1,0)
]

def read(p):
    return p.read_text(
        encoding="utf-8",
        errors="replace"
    )

def req(cond,msg):
    if not cond:
        raise RuntimeError(msg)

def save(p,s):
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(s,encoding="utf-8",newline="\n")
    print("Created:",p.relative_to(ROOT))

def simulation():
    log=read(SIM)

    req(
        MARKER in log,
        "Latest P5.1 run marker missing"
    )

    log=log.rsplit(MARKER,1)[-1]

    req(
        not re.search(
            r"\bFAIL:|\*\*\s+(?:Error|Fatal):",
            log
        ),
        "Latest ModelSim run contains failures"
    )

    for m in REQUIRED:
        req(m in log,"Missing: "+m)

    jobs=[
        tuple(map(int,row))
        for row in re.findall(
            r"PASS: job=(\d+) owner=(\d+) in=(\d+) out=(\d+) SHAKE=(\d+) RAM=(\d+) cycles=(\d+)",
            log
        )
    ]

    req(
        len(jobs)==10,
        "Expected exactly ten completed jobs"
    )

    for i,row in enumerate(jobs):
        req(
            row[0]==i and
            row[1:6]==EXPECTED[i] and
            row[6]>0,
            f"Job {i} totals differ: {row}"
        )

    ar=re.search(
        r"PASS: (\d+) concurrent arithmetic equivalence checks",
        log
    )

    stalls=re.search(
        r"PASS: (\d+) output stall cycles",
        log
    )

    req(
        ar and int(ar[1])>0 and
        stalls and int(stalls[1])>0,
        "Concurrent arithmetic/backpressure evidence missing"
    )

    md=[
        "# P5.1 - Integrated computation subsystem simulation",
        "",
        "Baseline: P4 commit `5d36821`.",
        "",
        "Reference revision: `7e9a4d93ab072b7c59f89589d0eb2d90751330fb`.",
        "",
        "| Job | Operation | Owner | Input transfers | Output transfers | SHAKE calls | RAM writes | Cycles |",
        "|---:|---|---:|---:|---:|---:|---:|---:|"
    ]

    for row in jobs:
        i,owner,nin,nout,sha,ram,cy=row

        md.append(
            f"| {i} | {NAMES[i]} | {owner} | {nin} | "
            f"{nout} | {sha} | {ram} | {cy} |"
        )

    md += [
        "",
        "- PASS: 10/10 valid transactions without reset.",
        "- PASS: 5 competing starts rejected.",
        f"- PASS: {ar[1]} concurrent arithmetic comparisons.",
        f"- PASS: {stalls[1]} output stall cycles.",
        "- Sample tail bytes checked separately.",
        "- RAM write data, bank and address checked.",
        "- RecomputeRoot rewrites the root and executes five SHAKE calls.",
        "- No testbench RAM preload.",
        "- Reconstruction consumes the actual captured path/proof.",
        "- Recomputed root matches both captured root and reference.",
        "",
        "Scope: transaction integration, not complete KeyGen/Sign/Verify.",
        "",
        "Tree profile 0/case 0 is tested.",
        "Disclosure and Challenge2 use independently verified challenge vectors."
    ]

    save(
        ROOT/"results/simulation/system_core_simulation.md",
        "\n".join(md)+"\n"
    )

    print("PASS: latest ModelSim P5.1 log validated")

def synthesis():
    flow=read(OUT/(NAME+".flow.rpt"))
    fit=read(OUT/(NAME+".fit.rpt"))
    sta=read(OUT/(NAME+".sta.rpt"))

    req(
        re.search(r"Flow Status[^\n]*Successful",flow),
        "Quartus flow is not successful"
    )

    def resource(pattern,cap,label):
        m=re.search(pattern,fit,re.M)

        req(m,f"Missing {label} usage")

        val=int(m[1].replace(",",""))
        avail=int(m[2].replace(",",""))

        req(
            avail==cap and 0<=val<=avail,
            f"Unexpected {label}: {val}/{avail}"
        )

        return val,avail

    le=resource(
        r";\s*Total logic elements\s*;\s*([\d,]+)\s*/\s*([\d,]+)",
        114480,
        "LE"
    )

    m9=resource(
        r";\s*M9Ks\s*;\s*([\d,]+)\s*/\s*([\d,]+)",
        432,
        "M9K"
    )

    fmax=[
        (float(x),float(y))
        for x,y in re.findall(
            r";\s*([\d.]+)\s*MHz\s*;\s*([\d.]+)\s*MHz\s*;\s*clk\s*;",
            sta
        )
    ]

    req(fmax,"Fmax row for clk missing")

    fmin=min(min(x,y) for x,y in fmax)

    setup=[
        float(x)
        for x in re.findall(
            r"Worst-case setup slack is\s+(-?[\d.]+)",
            sta
        )
    ]

    hold=[
        float(x)
        for x in re.findall(
            r"Worst-case hold slack is\s+(-?[\d.]+)",
            sta
        )
    ]

    req(
        setup and hold,
        "Timing slack values missing"
    )

    REPORTS.mkdir(parents=True,exist_ok=True)

    for ext in ("flow","map","fit","sta"):
        shutil.copy2(
            OUT/f"{NAME}.{ext}.rpt",
            REPORTS/f"{NAME}.{ext}.rpt"
        )

    lines=[
        "# P5.1 - System Core Quartus evaluation",
        "",
        "Device: EP4CE115F29C7.",
        "Target clock: 50 MHz, period 20 ns.",
        "Host interfaces use virtual pins.",
        "",
        "| Metric | Actual result | Requirement |",
        "|---|---:|---|",
        f"| Logic Elements | {le[0]:,}/{le[1]:,} | Fits |",
        f"| M9Ks | {m9[0]}/{m9[1]} | Fits |",
        f"| Minimum reported Fmax / Restricted Fmax | {fmin:.2f} MHz | >= 50 MHz |",
        f"| Worst setup slack | {min(setup):.3f} ns | >= 0 ns |",
        f"| Worst hold slack | {min(hold):.3f} ns | >= 0 ns |",
        "",
        "## Actual report excerpts",
        "",
        "```text"
    ]

    res=[
        l.strip()
        for l in fit.splitlines()
        if re.match(
            r"\s*;\s*(Total registers\*?|Total memory bits|Total block memory bits|Embedded Multiplier 9-bit elements|Total logic elements|M9Ks)\s*;",
            l
        )
    ]

    tim=[
        l.strip()
        for l in sta.splitlines()
        if re.search(
            r"Analyzing .*Model|Worst-case .*slack|not fully constrained",
            l
        )
    ]

    warn=sorted({
        l.strip()
        for ext in ("flow","map","fit","sta")
        for l in read(OUT/f"{NAME}.{ext}.rpt").splitlines()
        if "Critical Warning" in l
    })

    lines += list(dict.fromkeys(res))[:25]+tim+warn

    lines += [
        "```",
        "",
        "## Open checks",
        "- Verify one physical SHAKE/Keccak instance.",
        "- Verify one Tree Memory Unit.",
        "- Review critical warnings and unconstrained paths.",
        "- Positive slack is not complete board-level timing sign-off.",
        "- This is a subsystem evaluation."
    ]

    timing_ok=(
        fmin>=50 and
        min(setup)>=0 and
        min(hold)>=0
    )

    lines += [
        "",
        f"Numerical timing gate: {'PASS' if timing_ok else 'FAIL'}."
    ]

    save(
        ROOT/"results/synthesis/system_core_synthesis.md",
        "\n".join(lines)+"\n"
    )

    req(
        timing_ok,
        "Numerical timing gate failed; do not mark G5.1 pass"
    )

    print(
        "PASS: compilation, resource and numerical timing gates; "
        "review warnings and hierarchy manually"
    )

if __name__=="__main__":
    ap=argparse.ArgumentParser()
    ap.add_argument("--simulation-only",action="store_true")
    args=ap.parse_args()

    simulation()

    if not args.simulation_only:
        synthesis()
