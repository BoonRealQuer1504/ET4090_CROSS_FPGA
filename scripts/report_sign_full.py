from pathlib import Path
import json,re,sys

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"
S=R/"results/simulation"

d=json.loads((V/"sign_full_summary.json").read_text())
jobs=d["jobs"]

mode=sys.argv[1] if len(sys.argv)>1 else "full"

assert mode in ("quick","full","profiles")

plan=[("quick",[0,18])] if mode=="quick" else (
    [("full",list(range(36)))] if mode=="full" else [
        (f"profile{i}",[2*i,2*i+1]) for i in range(18)
    ]
)

rows={}

for label,ids in plan:
    log=(S/f"sign_full_{label}.log").read_text(errors="replace")

    marker="=== P5.4.8 SIGN FULL START ==="

    assert marker in log,label

    log=log.rsplit(marker,1)[1]

    assert "PASS invalid profile and oversized message rejected" in log
    assert "PASS reset during input load" in log

    assert not re.search(
        r"(?m)^#?\s*(?:\*\*\s*(?:Fatal|Error)|FAIL\b)",
        log
    ),label

    assert not any(
        int(n) for n in re.findall(r"Errors:\s*(\d+)",log)
    ),label

    pattern=(
        r"(?m)^#?\s*PASS case=(\d+) profile=(\d+)"
        r" in=(\d+) out=(\d+) cycles=(\d+)"
        r" reads=(\d+) writes=(\d+) stalls=(\d+)"
        r" mem_stalls=(\d+)\s*$"
    )

    found={}

    for m in re.finditer(pattern,log):
        cid,pid,ni,no,cycles,reads,writes,stalls,mem_stalls=map(
            int,m.groups()
        )

        j=jobs[cid]

        assert cid not in found and cid not in rows

        assert (pid,ni,no)==(
            j["profile"],j["inputs"],j["outputs"]
        )

        assert min(cycles,reads,writes,stalls,mem_stalls)>0

        found[cid]=(
            pid,j["case"],ni,no,cycles,reads,
            writes,stalls,mem_stalls
        )

    assert sorted(found)==ids,(label,sorted(found),ids)

    total=sum(row[3] for row in found.values())

    assert (
        f"PASS full-sign cases={len(ids)} signature_bytes={total}"
        in log
    )

    if mode=="full":
        assert (
            "PASS P5.4.8 CROSS full Sign integration regression"
            in log
        )

    rows.update(found)

full=mode!="quick"

assert len(rows)==(36 if full else 2)

total=sum(row[3] for row in rows.values())

if full:
    assert total==1094010

out=V/(
    "sign_full_validation.md" if full
    else "sign_full_quick_validation.md"
)

lines=[
    "# P5.4.8 CROSS full Sign integration",
    "",
    f"C reference revision: {d['reference_revision']}",
    f"Mode: {mode}; {len(rows)}/36 tested transactions; "
    f"{total} byte-exact signature bytes.",
    "Logical scratch memory model; no physical SRAM "
    "or integrated timing sign-off.",
    "Input: secret key, root seed, salt and message. "
    "Byte-exact final signature.",
    "",
    "| Profile | Case | In bytes | Signature bytes | Cycles | "
    "Reads | Writes | Output stalls | Memory stalls |",
    "|---:|---:|---:|---:|---:|---:|---:|---:|---:|"
]

for cid in sorted(rows):
    lines.append("| "+" | ".join(map(str,rows[cid]))+" |")

out.write_text("\n".join(lines)+"\n",encoding="utf-8")

print(
    f"PASS: {len(rows)} full Sign transactions, "
    f"{total} byte-exact signature bytes"
)
print(f"PASS: {out.relative_to(R)}")
