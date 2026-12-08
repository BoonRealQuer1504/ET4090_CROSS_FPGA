import json
from pathlib import Path

R = Path(__file__).resolve().parents[1]

REV = "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"


def load(name):
    return json.loads(
        (R / "results/verification" / name).read_text()
    )


pack = load("sign_pack_summary.json")
ref = load("verify_reference_summary.json")

assert (
    pack["reference_revision"]
    == ref["reference_revision"]
    == REV
)

assert len(pack["jobs"]) == len(ref["jobs"]) == 36

assert (
    ref["positive"],
    ref["negative"],
    ref["tests_total"]
) == (36, 360, 396)

rows = []

for i, (p, v) in enumerate(
    zip(pack["jobs"], ref["jobs"])
):
    pid, ci = divmod(i, 2)

    assert (
        p["profile"], p["case"]
    ) == (
        v["profile"], v["case"]
    ) == (pid, ci)

    b, t, w, pb, vp, pl, ql = (
        p[k] for k in (
            "b", "t", "w", "pb", "vp", "path", "proof"
        )
    )

    pk, sl = v["pk_bytes"], v["signature_bytes"]

    assert (
        sl
        == p["outputs"]
        == 3*b + pl + ql + (t-w)*(b+pb+vp)
    )

    assert vp == (
        p["L"]*(7 if pid >= 9 else 3)+7
    )//8

    assert pk > b and pl > 0 and ql > 0 and t > w

    row = (
        pid, pk, b, t, w, pb, vp, pl, ql, sl
    )

    if ci == 0:
        rows.append(row)
    else:
        assert row == rows[-1]

out = R / "tb/system/vectors/verify_parse_profiles.txt"

out.write_text(
    "18\n"
    + "\n".join(
        " ".join(map(str, row))
        for row in rows
    )
    + "\n"
)

print("PASS: 18 parser profiles; 36 reference layouts")
