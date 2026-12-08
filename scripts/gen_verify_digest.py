import hashlib
import json
from pathlib import Path

R = Path(__file__).resolve().parents[1]
V = R / "results/verification"
D = R / "tb/system/vectors"

REV = "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

a, b, ref, merkle = [
    json.loads((V / (x + "_summary.json")).read_text())
    for x in (
        "sign_chall1",
        "sign_chall2",
        "verify_reference",
        "verify_merkle"
    )
]

assert all(
    x["reference_revision"] == REV
    for x in (a, b, ref, merkle)
)

assert len(a["jobs"]) == len(b["jobs"]) == len(ref["jobs"]) == 36


def readn(f, n):
    return [
        int(f.readline(), 16)
        for _ in range(n)
    ]


def pack(y, n, width):

    return b"".join(
        sum(
            v << (i*width)
            for i, v in enumerate(y[k:k+n])
        ).to_bytes(
            (n*width+7)//8,
            "little"
        )
        for k in range(0, len(y), n)
    )


def flip(x):

    return bytes([x[0] ^ 1]) + x[1:]


# Cross-check previous Merkle reconstruction vectors.

roots = {}

with (D / "verify_merkle.txt").open() as f:

    assert int(f.readline()) == len(merkle["jobs"])

    for j in merkle["jobs"]:

        cid, pid, v, pw, ni, no, err, pub, hc = map(
            int, f.readline().split()
        )

        assert len(f.readline().split()) == ni

        out = []

        for i in range(no):

            node, word, val = f.readline().split()

            assert int(node) == 0
            assert int(word) == i

            out.append(int(val, 16))

        if v == 0:

            roots[cid] = b"".join(
                x.to_bytes(4, "little")
                for x in out
            )

    assert not f.read().strip()

assert len(roots) == 36


# Generate digest recomputation transactions.

rows = []

with (D / "sign_chall1.txt").open() as f1, \
     (D / "sign_chall2.txt").open() as f2, \
     (D / "verify_digest.txt").open(
         "w", encoding="ascii"
     ) as out:

    assert int(f1.readline()) == int(f2.readline()) == 36

    out.write("56\n")

    for cid in range(36):

        pid, ci, t, n, B, w, pb = map(
            int, f2.readline().split()
        )

        assert (pid, ci) == (cid//2, cid%2)

        p, c, tt, bb, ml, ni, no = map(
            int, f1.readline().split()
        )

        assert (p, c, tt, bb) == (pid, ci, t, B)

        d0 = []
        h1 = []
        dc = []
        dh = []
        alpha = []

        for _ in range(no):

            kind, i, v = f1.readline().split()

            targets = {
                0: d0,
                1: h1,
                2: dc,
                4: dh,
                5: alpha
            }

            dst = targets.get(int(kind))

            if dst is not None:

                assert int(i) == len(dst)

                dst.append(int(v, 16))

        root = b"".join(
            x.to_bytes(4, "little")
            for x in d0
        )

        assert root == roots[cid]

        cmt = bytes(dc)
        d1 = bytes(dh)

        # Skip commitment_0 words.

        for _ in range(t*B//4):
            f1.readline()

        # Extract commitment_1 bytes.

        c1 = bytes(readn(f1, t*B))

        for _ in range(ni-t*B//4-t*B):
            f1.readline()

        dd1, d2, mask = [
            bytes.fromhex(f2.readline())
            for _ in range(3)
        ]

        assert dd1 == d1
        assert len(mask) == t
        assert sum(mask) == w

        y = []
        packed = []

        for rid in range(t):

            assert int(
                f2.readline(), 16
            ) == alpha[rid]

            for _ in range(n):

                _, v = f2.readline().split()

                y.append(int(v, 16))

            packed.append(
                bytes.fromhex(f2.readline())
            )

        prime, width = (
            (509, 9) if pid >= 9
            else (127, 7)
        )

        assert len(y) == t*n

        assert all(
            0 <= v < prime
            for v in y
        )

        assert pb == (n*width+7)//8

        assert all(len(z) == pb for z in packed)

        assert (
            pack(y, n, width)
            == b"".join(packed)
        )

        shake = (
            hashlib.shake_128 if B == 32
            else hashlib.shake_256
        )

        H = lambda x: shake(
            x + b"\x00\x80"
        ).digest(B)

        assert len(root) == len(cmt) == len(d1) == len(d2) == B

        assert H(c1) == bytes(h1)

        assert H(root + H(c1)) == cmt

        assert H(b"".join(packed) + d1) == d2

        j = ref["jobs"][cid]

        assert (j["profile"], j["case"]) == (pid, ci)

        assert (
            j["digest_chall1"],
            j["digest_chall2"]
        ) == (d1.hex(), d2.hex())

        data = json.loads(
            (
                V /
                f"sign_reference/profile_{pid:02d}/case_{ci}.json"
            ).read_text()
        )

        sig = bytes.fromhex(data["signature"])

        assert sig[B:3*B] == cmt+d2


        def record(v, prior, ec, ed, r, d, cs, ys):

            h = H(cs)
            dc2 = H(r+h)
            dd2 = H(pack(ys, n, width)+d)

            inp = list(ec+ed+r+d+cs) + ys

            err = 0
            hc = 3

            output = h + dc2 + dd2

            mc = int(dc2 == ec)
            md = int(dd2 == ed)

            # Invalid finite-field coefficient.

            if v == 8:

                inp = inp[:4*B+t*B] + [prime]

                err = 1
                hc = 3

                output = h + dc2

                mc = md = 0

            # Invalid header byte.

            elif v == 9:

                inp = [256]

                err = 1
                hc = 0

                output = b""

                mc = md = 0

            # Invalid commitment_1 byte.

            elif v == 10:

                inp = inp[:4*B] + [256]

                err = 1
                hc = 1

                output = b""

                mc = md = 0

            verified = int(
                prior and mc and md and not err
            )

            assert verified == (v == 0)

            row = dict(
                case=cid,
                profile=pid,
                variant=v,
                prior=prior,
                b=B,
                inputs=len(inp),
                outputs=len(output),
                error=err,
                verified=verified,
                match_cmt=mc,
                match_chall2=md,
                hashes=hc
            )

            out.write(
                " ".join(map(str, row.values()))
                + "\n"
            )

            for k in range(0, len(inp), 64):

                out.write(
                    " ".join(
                        f"{x:04x}"
                        for x in inp[k:k+64]
                    ) + "\n"
                )

            out.write(
                " ".join(f"{x:02x}" for x in output)
                + "\n"
            )

            rows.append(row)


        # Variant 0: valid original transcript.

        record(0, 1, cmt, d2, root, d1, c1, y)

        # Negative tests for both CROSS families.

        if cid in (0, 18):

            changed = y[:]
            changed[0] = (changed[0]+1) % prime

            # Altered Merkle root.
            record(1, 1, cmt, d2, flip(root), d1, c1, y)

            # Altered commitment_1.
            record(2, 1, cmt, d2, root, d1, flip(c1), y)

            # Altered canonical y.
            record(3, 1, cmt, d2, root, d1, c1, changed)

            # Altered expected commitment digest.
            record(4, 1, flip(cmt), d2, root, d1, c1, y)

            # Altered expected Challenge 2 digest.
            record(5, 1, cmt, flip(d2), root, d1, c1, y)

            # Altered Challenge 1 digest.
            record(6, 1, cmt, d2, root, flip(d1), c1, y)

            # Previous structural check failed.
            record(7, 0, cmt, d2, root, d1, c1, y)

            # Malformed inputs.
            for v in (8, 9, 10):

                record(v, 1, cmt, d2, root, d1, c1, y)

        print(
            f"PASS case={cid} profile={pid} "
            f"T={t} N={n} B={B} y={t*n}"
        )

    assert not f1.read().strip()
    assert not f2.read().strip()


assert len(rows) == 56

(V / "verify_digest_summary.json").write_text(
    json.dumps(
        dict(reference_revision=REV, jobs=rows),
        indent=2
    ) + "\n"
)


# Generate RTL source list.

src = [
    "rtl/keccak/" + x + ".v"
    for x in (
        "cross_keccak_round",
        "cross_keccak_f1600",
        "cross_shake",
        "cross_shake_dsc"
    )
]

src += [
    "rtl/system/" + x + ".v"
    for x in (
        "cross_sign_chall2_profile",
        "cross_verify_digest_client",
        "cross_verify_digest"
    )
]

for x in src:

    assert (R/x).is_file(), x

(D.parent / "verify_digest_sources.txt").write_text(
    "\n".join(
        src + ["tb/system/tb_cross_verify_digest.sv"]
    ) + "\n"
)


# Generate Quartus evaluation project.

name = "cross_verify_digest_eval"

base = R / "quartus/system/cross_verify_merkle_eval"

dest = base.parent / name
dest.mkdir(exist_ok=True)

qsf = (
    base / (base.name + ".qsf")
).read_text().replace(
    "cross_verify_merkle",
    "cross_verify_digest"
)

qsf = "\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l
    and "VERILOG_FILE" not in l
) + "\n"

for x in src:

    qsf += (
        f'set_global_assignment -name VERILOG_FILE "../../../{x}"\n'
    )

for pin, w in (
    ("rst_n",1),
    ("start",1),
    ("profile",5),
    ("checks_ok",1),
    ("in_data",16),
    ("in_valid",1),
    ("in_ready",1),
    ("out_kind",2),
    ("out_index",8),
    ("out_data",8),
    ("out_valid",1),
    ("out_ready",1),
    ("busy",1),
    ("done",1),
    ("error",1),
    ("verified",1),
    ("match_cmt",1),
    ("match_chall2",1)
):

    pins = (
        [pin] if w == 1
        else [f"{pin}[{i}]" for i in range(w)]
    )

    for x in pins:

        qsf += (
            f"set_instance_assignment -name VIRTUAL_PIN ON -to {x}\n"
        )

(dest / (name + ".qsf")).write_text(qsf)

for ext in ("qpf", "sdc"):

    src_file = base / (base.name + "." + ext)

    (dest / (name + "." + ext)).write_text(
        src_file.read_text().replace(base.name, name)
    )

print(
    "PASS: 36 valid + 14 digest/flag rejects + "
    "6 malformed; Quartus project generated"
)
