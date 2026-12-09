import json
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[1]
V = R/"results/verification"

mode = sys.argv[1] if len(sys.argv) > 1 else "full"

assert mode in ("quick", "full", "all")

meta = json.loads(
    (V/"verify_reference_summary.json").read_text()
)

assert meta["reference_revision"] == (
    "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"
)

assert len(meta["jobs"]) == 36

expected = {}

for cid, j in enumerate(meta["jobs"]):

    for v, t in enumerate(j["tests"]):

        if mode == "quick" and not (
            cid in (0, 18) and v in (0, 1, 7)
        ):
            continue

        if mode == "full" and not (
            v == 0 or cid in (0, 18)
        ):
            continue

        expected[cid, v] = (
            j["profile"],
            t["expected"],
            j["pk_bytes"]
            + j["message_bytes"]
            + j["signature_bytes"]
        )

s = (
    R/f"results/simulation/verify_full_{mode}.log"
).read_text(errors="replace")

assert not re.search(
    r"^#\s*(?:FAIL|\*\* (?:Fatal|Error):|Errors:\s*[1-9]\d*)",
    s,
    re.M
)

labels = (
    "case profile variant expected verified error "
    "in cycles reads writes stalls"
).split()

pat = (
    r"^# PASS "
    + " ".join(k + r"=(\d+)" for k in labels)
    + r"\s*$"
)

rows = [
    tuple(map(int, x))
    for x in re.findall(pat, s, re.M)
]

n = len(expected)

copies, rem = divmod(len(rows), n)

assert copies >= 1 and rem == 0, (len(rows), n)

base = rows[:n]

assert all(
    rows[i*n:(i+1)*n] == base
    for i in range(copies)
)

assert len({
    (r[0], r[2])
    for r in base
}) == n

for cid, pid, v, e, ok, err, ni, cy, rd, wr, st in base:

    assert (pid, e, ni) == expected[cid, v]

    assert ok == e
    assert err in (0, 1)
    assert not e or not err

    assert cy > 0
    assert wr > 0
    assert st > 0

    if e:
        assert rd > 0


acc = sum(r[4] for r in base)
rej = n - acc

for marker in (
    "PASS invalid profile and framing lengths rejected",
    "PASS early last rejected",
    "PASS reset during transaction",
    f"PASS transactions={n} accepted={acc} rejected={rej}",
    "PASS P5.5.7 CROSS Full Verify integration regression"
):
    assert len(
        re.findall(
            r"^# " + re.escape(marker) + r"\s*$",
            s,
            re.M
        )
    ) == copies, marker


report = [
    "# P5.5.7 CROSS Full Verify integration",
    "",
    "Status: PASS",
    f"C reference revision: {meta['reference_revision']}",
    f"Mode: {mode}; {n} unique transactions; "
    f"{acc} accepted; {rej} rejected.",
    f"Transcript copies: {copies}; counted once.",
    "Inputs: packed public key, message and signature.",
    "No pre-expanded matrices or reconstructed values.",
    "Logical scratch memory; no physical SRAM "
    "or integrated timing sign-off.",
    "",
    f"Total RTL cycles: {sum(r[7] for r in base)}",
    f"Internal structural/error rejects: {sum(r[5] for r in base)}",
    "",
    "| " + " | ".join(
        labels + ["Estimated ms at 50 MHz"]
    ) + " |",
    "|" + "---:|"*(len(labels)+1)
]

report += [
    "| " + " | ".join(map(str, r))
    + f" | {r[7]/50000:.3f} |"
    for r in base
]

name = (
    "verify_full_validation.md"
    if mode == "full"
    else f"verify_full_{mode}_validation.md"
)

(V/name).write_text(
    "\n".join(report) + "\n"
)

(V/name.replace(".md", ".json")).write_text(
    json.dumps(
        dict(
            mode=mode,
            cases=n,
            accepted=acc,
            rejected=rej,
            reference_revision=meta["reference_revision"],
            rows=[
                dict(zip(labels, r))
                for r in base
            ]
        ),
        indent=2
    ) + "\n"
)

print(
    f"PASS: {n} Full Verify transactions: "
    f"{acc} accepted, {rej} rejected"
)

print(f"PASS: {V/name}")
