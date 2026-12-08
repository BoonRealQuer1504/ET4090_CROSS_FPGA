import hashlib
import json
from pathlib import Path

from gen_tree_disclosure_vectors import (
    REV, select_nodes, jobs, chunks
)

R = Path(__file__).resolve().parents[1]
V = R / "results/verification"
D = R / "tb/system/vectors"


def load(p):
    return json.loads(p.read_text())


ref = load(V / "verify_reference_summary.json")
disc = load(V / "sign_disclosure_summary.json")
ch = load(V / "sign_chall1_summary.json")

tree = load(
    R / "tb/tree/vectors/tree_disclosure_reference.json"
)

assert all(
    x["reference_revision"] == REV
    for x in (ref, disc, ch, tree)
)

assert len(ref["jobs"]) == len(disc["jobs"]) == 36


def words(x):
    return [
        int.from_bytes(z, "little")
        for z in chunks(x, 4)
    ]


def raw(x):
    return b"".join(
        z.to_bytes(4, "little") for z in x
    )


def root(p, mask, hidden, proof, ids):

    t, b, n, fast, dsc = p["meta"]

    nodes = [None] * n

    hidden_ids = [
        i for i, m in zip(p["leaf_order"], mask)
        if not m
    ]

    assert len(hidden_ids) == len(hidden)

    for node, val in zip(hidden_ids, hidden):
        nodes[node] = val

    for node, val in zip(
        ids, chunks(proof[:len(ids)*b], b)
    ):
        assert nodes[node] is None
        nodes[node] = val

    shake = (
        hashlib.shake_128 if b == 32
        else hashlib.shake_256
    )

    calls = 0

    for parent, child, k in jobs(p):

        group = nodes[child:child+k]

        if nodes[parent] is not None:
            continue

        if all(v is not None for v in group):

            nodes[parent] = shake(
                b"".join(group)
                + dsc.to_bytes(2, "little")
            ).digest(b)

            calls += 1

    assert nodes[0] is not None

    return nodes[0], calls


lines = []
rows = []


def record(cid, pid, v, pw, inp, out, err, pub, hc):

    lines.append(
        f"{cid} {pid} {v} {pw} "
        f"{len(inp)} {len(out)} {err} {pub} {hc}"
    )

    lines.append(
        " ".join(f"{x:08x}" for x in inp)
    )

    lines.extend(
        f"0 {i} {x:08x}"
        for i, x in enumerate(out)
    )

    rows.append(dict(
        case=cid,
        profile=pid,
        variant=v,
        payload_words=pw,
        input_words=len(inp),
        output_words=len(out),
        error=err,
        published=pub,
        hash_calls=hc
    ))


# Read C-traced commitments and Merkle roots
# from the previously validated Sign corpus.

prior = {}

with (D / "sign_chall1.txt").open() as f:

    assert int(f.readline()) == 36

    for cid in range(36):

        pid, ci, t, b, ml, ni, no = map(
            int, f.readline().split()
        )

        assert (pid, ci) == (cid//2, cid%2)

        d0 = []

        for _ in range(no):

            k, i, v = f.readline().split()

            if int(k) == 0:
                assert int(i) == len(d0)
                d0.append(int(v, 16))

        inp = [
            int(f.readline(), 16)
            for _ in range(ni)
        ]

        prior[cid] = (
            raw(d0),
            chunks(raw(inp[:t*b//4]), b)
        )

    assert not f.read().strip()


# Generate positive and negative transactions.

for cid, (j, q) in enumerate(
    zip(ref["jobs"], disc["jobs"])
):

    pid, ci = cid//2, cid%2

    assert (
        (j["profile"], j["case"])
        == (q["profile"], q["case"])
        == (pid, ci)
    )

    p = tree["profiles"][pid]

    t, b, n, fast, dsc = p["meta"]

    w, cap = p["weight"], p["capacity"]

    mask = list(bytes.fromhex(j["challenge2"]))

    assert len(mask) == t
    assert sum(mask) == w
    assert set(mask) <= {0, 1}

    d = load(
        V / f"sign_reference/profile_{pid:02d}/case_{ci}.json"
    )

    sig = bytes.fromhex(d["signature"])

    assert len(sig) == j["signature_bytes"]

    assert (
        sig[2*b:3*b].hex()
        == j["digest_chall2"]
    )

    proof_offset = 3*b + cap*(b//2)

    proof = sig[
        proof_offset:proof_offset+cap*b
    ]

    _, ids, _, hc = select_nodes(p, mask)

    pc = len(ids)

    assert (t, b, w, cap, pc) == tuple(
        q[k] for k in (
            "t", "b", "w", "cap", "proof_nodes"
        )
    )

    assert len(proof) == cap*b
    assert not any(proof[pc*b:])

    gold, c0 = prior[cid]

    assert len(c0) == t

    hidden = [
        v for v, m in zip(c0, mask)
        if not m
    ]

    result, calls = root(
        p, mask, hidden, proof, ids
    )

    assert result == gold, (cid, "root mismatch")
    assert calls == hc

    pre = mask + words(b"".join(hidden))
    pw = cap*b//4

    # Variant 0: original valid proof.

    record(
        cid, pid, 0, pw,
        pre + words(proof),
        words(result),
        0, pc, hc
    )

    if cid in (0, 2):

        # Variant 1: altered proof.
        # A different root must be generated.

        changed = bytearray(proof)
        changed[0] ^= 1

        altered, h = root(
            p, mask, hidden, bytes(changed), ids
        )

        assert altered != gold
        assert h == hc

        record(
            cid, pid, 1, pw,
            pre + words(changed),
            words(altered),
            0, pc, hc
        )

        # Variant 2: altered hidden commitment.

        bad_leaf = hidden[:]

        bad_leaf[0] = (
            bytes([hidden[0][0] ^ 1])
            + hidden[0][1:]
        )

        altered, h = root(
            p, mask, bad_leaf, proof, ids
        )

        assert altered != gold
        assert h == hc

        record(
            cid, pid, 2, pw,
            mask + words(b"".join(bad_leaf))
            + words(proof),
            words(altered),
            0, pc, hc
        )

    # Variant 3: nonzero Merkle padding.

    if pc < cap:

        bad = words(proof)
        bad[pc*b//4] = 1

        record(
            cid, pid, 3, pw,
            pre + bad,
            [],
            1, pc, hc
        )

    # Variant 4: incorrect challenge weight.

    if cid == 0:

        record(
            cid, pid, 4, pw,
            [0]*t,
            [],
            1, 0, 0
        )

    # Variant 5: noncanonical challenge bit.

    if cid == 18:

        record(
            cid, pid, 5, pw,
            [2],
            [],
            1, 0, 0
        )

    print(
        f"PASS case={cid} profile={pid} "
        f"proof={pc}/{cap} hidden={t-w} hashes={hc}"
    )


assert sum(x["variant"] == 0 for x in rows) == 36
assert sum(x["variant"] == 1 for x in rows) == 2
assert sum(x["variant"] == 2 for x in rows) == 2

(D / "verify_merkle.txt").write_text(
    str(len(rows)) + "\n"
    + "\n".join(lines) + "\n"
)

(V / "verify_merkle_summary.json").write_text(
    json.dumps(
        dict(reference_revision=REV, jobs=rows),
        indent=2
    ) + "\n"
)


# Source list.

sources = [
    x for x in
    (R / "tb/system/verify_seed_sources.txt")
    .read_text().splitlines()
    if x.startswith("rtl/")
    and not x.endswith("cross_verify_seed_rebuild.v")
]

sources += [
    "rtl/system/cross_verify_merkle.v"
]

for x in sources:
    assert (R/x).is_file(), x

(R / "tb/system/verify_merkle_sources.txt").write_text(
    "\n".join(
        sources + ["tb/system/tb_cross_verify_merkle.sv"]
    ) + "\n"
)


# Quartus project, same device and timing constraint
# as the existing seed reconstruction evaluation.

base = (
    R / "quartus/system/cross_verify_seed_rebuild_eval"
)

old = base.name
name = "cross_verify_merkle_eval"

out = base.parent / name
out.mkdir(exist_ok=True)

for ext in ("qpf", "qsf", "sdc"):

    src = base / (old + "." + ext)

    text = src.read_text().replace(
        "cross_verify_seed_rebuild",
        "cross_verify_merkle"
    )

    (out / (name + "." + ext)).write_text(text)

print(
    f"PASS: 36 C-traced roots; "
    f"{len(rows)} transactions; "
    "Quartus project generated"
)
