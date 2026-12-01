import hashlib
import json
import random
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VEC = ROOT / "tb/tree/vectors"

REV = "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"


def run(exe, raw=None):
    cmd = [str(exe)]

    if raw is None:
        cmd.append("--meta")

    p = subprocess.run(
        cmd,
        input=None if raw is None else raw.hex()+"\n",
        text=True,
        capture_output=True,
        check=True,
    )

    ans = {}

    for line in p.stdout.splitlines():
        k, *v = line.split()

        if k in ("META", "COUNTS", "BAD_PADDING"):
            ans[k] = list(map(int, v))
        else:
            ans[k] = bytes.fromhex(v[0])

    return ans


def build(ref, tmp, p):
    base = ref / "Reference_Implementation"
    exe = tmp / f'disclosure_{p["profile"]}.exe'

    cmd = [
        shutil.which("gcc") or "gcc",
        "-std=c11", "-O2",
        f'-D{p["family"]}=1',
        f'-DCATEGORY_{p["category"]}=1',
        f'-D{p["mode"]}=1',
        "-I", str(base / "include"),
        str(ROOT / "scripts/cross_tree_disclosure_probe.c"),
    ]

    for name in (
        "seedtree.c", "merkle.c", "csprng_hash.c",
        "fips202.c", "keccakf1600.c"
    ):
        cmd.append(str(base / "lib" / name))

    cmd += ["-o", str(exe)]

    if p["mode"] == "SPEED":
        cmd.insert(1, "-DNO_TREES=1")

    subprocess.run(cmd, check=True)
    return exe


def chunks(data, size):
    assert len(data) % size == 0
    return [
        data[i:i+size]
        for i in range(0, len(data), size)
    ]


def jobs(p):
    result = []

    for parent, count, child, fanout, desc in p["jobs"]:
        direction = -1 if desc else 1

        for i in range(count):
            result.append((
                parent + direction*i,
                child + direction*i*fanout,
                fanout,
            ))

    return result


def seed_model(p, root, salt, s):
    n = p["meta"][2]
    nodes = [None]*n
    nodes[0] = root

    for parent, child, k in reversed(jobs(p)):
        assert nodes[parent] is not None

        msg = (
            nodes[parent] + salt
            + parent.to_bytes(2, "little")
        )

        xof = (
            hashlib.shake_128(msg)
            if p["category"] == 1
            else hashlib.shake_256(msg)
        )

        nodes[child:child+k] = chunks(
            xof.digest(s*k), s
        )

    assert all(x is not None for x in nodes)
    return nodes


def select_nodes(p, challenge):
    t, d, n, fast, dsc = p["meta"]
    order = p["leaf_order"]

    if fast:
        ids = [
            node for node, bit in zip(order, challenge)
            if bit
        ]
        return ids, ids[:], 0, 5

    pairs = jobs(p)
    assert all(k == 2 for _, _, k in pairs)

    flags = [0]*n
    parent_of = [-1]*n

    for node, bit in zip(order, challenge):
        flags[node] = bit

    for parent, child, k in pairs:
        parent_of[child] = parent
        parent_of[child+1] = parent

        flags[parent] = flags[child] & flags[child+1]

    assert flags[0] == 0
    assert all(x >= 0 for x in parent_of[1:])

    path_ids = [
        x for x in range(1, n)
        if flags[x] and not flags[parent_of[x]]
    ]

    seed_calls = sum(
        flags[parent]
        for parent, child, k in pairs
        if parent != 0
    )

    known = [0]*n

    for node, bit in zip(order, challenge):
        known[node] = 1-bit

    proof_ids = []
    hash_calls = 0

    for parent, child, k in pairs:

        left = known[child]
        right = known[child+1]

        if left != right:
            proof_ids.append(
                child+1 if left else child
            )

        known[parent] = left | right
        hash_calls += known[parent]

    assert known[0] == 1

    return path_ids, proof_ids, seed_calls, hash_calls


def write_words(f, data):
    assert len(data) % 4 == 0

    for i in range(0, len(data), 4):
        f.write(
            f'{int.from_bytes(data[i:i+4], "little"):08x}\n'
        )


def generate_layout(profiles):
    v = [
        "module cross_disclosure_layout(",
        "    input wire [4:0] profile,",
        "    input wire [10:0] node_index, round_index,",
        "    output reg cfg_valid, cfg_fast,",
        "    output reg [10:0] cfg_t, cfg_nodes,",
        "    output reg [10:0] cfg_weight, cfg_slots,",
        "    output reg [5:0] cfg_seed_bytes,",
        "    output reg [15:0] cfg_seed_payload,",
        "    output reg [15:0] cfg_hash_payload,",
        "    output reg [10:0] leaf_addr, father_addr,",
        "    output reg [10:0] first_child,",
        "    output reg has_child,",
        "    output reg [10:0] fast_parent, fast_child,",
        "    output reg [15:0] fast_msg_len",
        ");",
        "always @* begin",
        "    cfg_valid=0; cfg_fast=0;",
        "    cfg_t=0; cfg_nodes=0;",
        "    cfg_weight=0; cfg_slots=0;",
        "    cfg_seed_bytes=0;",
        "    cfg_seed_payload=0; cfg_hash_payload=0;",
        "    leaf_addr=0; father_addr=0;",
        "    first_child=0; has_child=0;",
        "    fast_parent=0; fast_child=0; fast_msg_len=0;",
        "    case(profile)",
    ]

    for p in profiles:

        pid = p["profile"]
        t, d, n, fast, _ = p["meta"]
        w, s, cap = p["weight"], d//2, p["capacity"]

        v += [
            f"        5'd{pid}: begin",
            "            cfg_valid=1;",
            f"            cfg_fast=1'b{fast};",
            f"            cfg_t=11'd{t};",
            f"            cfg_nodes=11'd{n};",
            f"            cfg_weight=11'd{w};",
            f"            cfg_slots=11'd{cap};",
            f"            cfg_seed_bytes=6'd{s};",
            f"            cfg_seed_payload=16'd{cap*s//4};",
            f"            cfg_hash_payload=16'd{cap*d//4};",
        ]

        offset = 0

        for base, count in p["groups"]:
            v += [
                f"            if(round_index >= 11'd{offset} &&",
                f"               round_index < 11'd{offset+count})",
                f"                leaf_addr=11'd{base}"
                f"+(round_index-11'd{offset});",
            ]

            offset += count

        assert offset == t

        if fast:
            v.append("            case(node_index)")

            for i, (parent, child, k) in enumerate(jobs(p)):
                v += [
                    f"                11'd{i}: begin",
                    f"                    fast_parent=11'd{parent};",
                    f"                    fast_child=11'd{child};",
                    f"                    fast_msg_len=16'd{k*d};",
                    "                end",
                ]

            v += [
                "                default: ;",
                "            endcase",
            ]

        else:
            for parent, count, child, k, desc in p["jobs"]:
                assert k == 2

                plo = parent-(count-1) if desc else parent
                clo = child-2*(count-1) if desc else child

                v += [
                    f"            if(node_index >= 11'd{clo} &&",
                    f"               node_index < 11'd{clo+2*count})",
                    f"                father_addr=11'd{plo}"
                    f"+((node_index-11'd{clo})>>1);",
                    f"            if(node_index >= 11'd{plo} &&",
                    f"               node_index < 11'd{plo+count}) begin",
                    "                has_child=1;",
                    f"                first_child=11'd{clo}"
                    f"+((node_index-11'd{plo})<<1);",
                    "            end",
                ]

        v.append("        end")

    v += [
        "        default: ;",
        "    endcase",
        "end",
        "endmodule",
    ]

    path = ROOT / "rtl/tree/cross_disclosure_layout.v"
    path.write_text("\n".join(v)+"\n", encoding="utf-8")

    print("Created:", path)


def main():
    ref = Path(sys.argv[1]).resolve()

    rev = subprocess.check_output(
        ["git", "-C", str(ref), "rev-parse", "HEAD"],
        text=True,
    ).strip()

    assert rev == REV

    assert not subprocess.check_output(
        ["git", "-C", str(ref), "status",
         "--porcelain", "--", "Reference_Implementation"],
        text=True,
    ).strip()

    print("Reference revision:", rev)

    db = json.loads(
        (VEC / "merkle_tree_reference.json").read_text()
    )

    assert db["reference_revision"] == rev

    profiles = db["profiles"]

    mr = {
        (r["profile"], r["case"]): r
        for r in db["records"]
    }

    records = []
    padding_cases = 0

    with tempfile.TemporaryDirectory(
        prefix="cross_disclosure_"
    ) as tmp:

        for p in profiles:
            pid = p["profile"]
            t, d, n, fast, dsc = p["meta"]

            exe = build(ref, Path(tmp), p)

            meta = run(exe)["META"]
            mt, w, s, md, cap, mf = meta

            assert mt == t and md == d
            assert mf == fast and d == 2*s
            assert 0 < w < t

            p["weight"] = w
            p["capacity"] = cap

            for case in range(2):

                # Clustered and shuffled fixed-weight challenges
                challenge = [1]*w + [0]*(t-w)

                if case == 1:
                    random.Random(9000+pid).shuffle(challenge)

                challenge = bytes(challenge)

                rootseed = hashlib.shake_256(
                    f"PATH-ROOT-{pid}-{case}".encode()
                ).digest(s)

                salt = hashlib.shake_256(
                    f"PATH-SALT-{pid}-{case}".encode()
                ).digest(2*s)

                merkle = mr[pid, case]

                leaf_hashes = bytes.fromhex(merkle["leaves"])

                hn = chunks(
                    bytes.fromhex(merkle["nodes"]), d
                )

                sn = seed_model(p, rootseed, salt, s)

                c = run(
                    exe,
                    rootseed+salt+leaf_hashes+challenge
                )

                assert c["META"] == meta
                assert c["ROOT"] == hn[0]
                assert c["ROOT2"] == hn[0]

                expected_seeds = b"".join(
                    sn[i] for i in p["leaf_order"]
                )

                assert c["SEEDS"] == expected_seeds

                if not fast:
                    assert c["SEED_TREE"] == b"".join(sn)
                    assert c["HASH_TREE"] == b"".join(hn)

                path_ids, proof_ids, sc, hc = select_nodes(
                    p, challenge
                )

                pc, qc = c["COUNTS"]

                assert pc == len(path_ids) <= cap
                assert qc == len(proof_ids) <= cap

                path = (
                    b"".join(sn[i] for i in path_ids)
                    + bytes((cap-pc)*s)
                )

                proof = (
                    b"".join(hn[i] for i in proof_ids)
                    + bytes((cap-qc)*d)
                )

                assert path == c["PATH"]
                assert proof == c["PROOF"]

                rebuilt_expected = b"".join(
                    sn[node] if challenge[i] else bytes(s)
                    for i, node in enumerate(p["leaf_order"])
                )

                assert rebuilt_expected == c["REBUILT"]

                bs, bh = c["BAD_PADDING"]

                assert bs == (0 if not fast and pc < cap else -1)
                assert bh == (0 if not fast and qc < cap else -1)

                badmask = int(bs == 0) + 2*int(bh == 0)
                padding_cases += int(bs == 0) + int(bh == 0)

                records.append({
                    "profile": pid,
                    "case": case,
                    "t": t,
                    "s": s,
                    "n": n,
                    "cap": cap,
                    "w": w,
                    "pc": pc,
                    "qc": qc,
                    "sc": sc,
                    "hc": hc,
                    "badmask": badmask,
                    "challenge": list(challenge),
                    "leaf_order": p["leaf_order"],
                    "salt": salt.hex(),
                    "seed_nodes": b"".join(sn).hex(),
                    "hash_nodes": b"".join(hn).hex(),
                    "path": path.hex(),
                    "proof": proof.hex(),
                    "path_nodes": path_ids,
                    "proof_nodes": proof_ids,
                    "root": hn[0].hex(),
                })

                print(
                    f"PASS profile={pid:02d} case={case} "
                    f"t={t} w={w} capacity={cap} "
                    f"path={pc} proof={qc} "
                    f"rebuildSHAKE={sc} rootSHAKE={hc}"
                )

    assert len(profiles) == 18
    assert len(records) == 36
    assert padding_cases > 0

    generate_layout(profiles)

    out = VEC / "tree_disclosure_rtl_vectors.txt"

    with out.open("w", encoding="ascii") as f:
        f.write(f"{len(records)}\n")

        for r in records:
            keys = (
                "profile", "case", "t", "s", "n",
                "cap", "w", "pc", "qc",
                "sc", "hc", "badmask"
            )

            f.write(
                " ".join(str(r[k]) for k in keys)+"\n"
            )

            write_words(f, bytes.fromhex(r["salt"]))

            for bit, node in zip(
                r["challenge"], r["leaf_order"]
            ):
                f.write(f"{bit} {node}\n")

            for k in (
                "seed_nodes", "hash_nodes",
                "path", "proof"
            ):
                write_words(f, bytes.fromhex(r[k]))

    (VEC / "tree_disclosure_reference.json").write_text(
        json.dumps({
            "reference_revision": rev,
            "profiles": profiles,
            "records": records,
        }, indent=2),
        encoding="utf-8",
    )

    print("PASS: 18/18 CROSS parameter sets")
    print("PASS: 36/36 C-reference SeedPath")
    print("PASS: 36/36 C-reference RebuildLeaves")
    print("PASS: 36/36 C-reference TreeProof")
    print("PASS: 36/36 C-reference RecomputeRoot")
    print("Expected successful RTL transactions: 144")
    print("Expected padding rejection tests:", padding_cases)
    print("Created:", out)


if __name__ == "__main__":
    main()
