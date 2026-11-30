import hashlib
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "tb/tree/vectors"

REV = "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

T_EXPECTED = [
    157, 256, 520,
    239, 384, 580,
    321, 512, 832,
    147, 256, 512,
    224, 268, 512,
    300, 356, 642,
]


def build_probe(ref, temp, family, cat, mode):
    base = ref / "Reference_Implementation"
    exe = temp / f"merkle_{family}_{cat}_{mode}.exe"

    cmd = [
        shutil.which("gcc") or "gcc",
        "-std=c11", "-O2",
        f"-D{family}=1",
        f"-DCATEGORY_{cat}=1",
        f"-D{mode}=1",
        "-I", str(base / "include"),
        str(ROOT / "scripts/cross_merkle_probe.c"),
        str(base / "lib/merkle.c"),
        str(base / "lib/csprng_hash.c"),
        str(base / "lib/fips202.c"),
        str(base / "lib/keccakf1600.c"),
        "-o", str(exe),
    ]

    if mode == "SPEED":
        cmd.insert(1, "-DNO_TREES=1")

    subprocess.run(cmd, check=True)
    return exe


def run_probe(exe, raw):
    p = subprocess.run(
        [str(exe)],
        input=raw.hex() + "\n",
        text=True,
        capture_output=True,
        check=True,
    )

    result = {"groups": [], "jobs": []}

    for line in p.stdout.splitlines():
        key, *args = line.split()

        if key == "META":
            result["meta"] = list(map(int, args))
        elif key == "LEAF":
            result["groups"].append(list(map(int, args)))
        elif key == "JOB":
            result["jobs"].append(list(map(int, args)))
        elif key == "ROOT":
            result["root"] = bytes.fromhex(args[0])
        elif key == "TREE":
            result["tree"] = bytes.fromhex(args[0])
        else:
            raise RuntimeError(f"Unexpected output: {line}")

    return result


def model(raw, ref, cat):
    t, d, n, fast, dsc = ref["meta"]

    assert len(raw) == t * d
    assert dsc == 0x8000

    nodes = [None] * n
    leaf_order = []

    for base, count in ref["groups"]:
        leaf_order.extend(range(base, base + count))

    assert len(leaf_order) == t
    assert len(set(leaf_order)) == t

    for i, node in enumerate(leaf_order):
        assert 0 <= node < n
        nodes[node] = raw[i*d:(i+1)*d]

    calls = []

    for parent, count, child, fanout, descending in ref["jobs"]:
        direction = -1 if descending else 1

        for i in range(count):
            p = parent + direction * i
            c = child + direction * i * fanout

            assert 0 <= p < n
            assert 0 <= c and c + fanout <= n
            assert nodes[p] is None
            assert all(x is not None
                       for x in nodes[c:c+fanout])

            message = b"".join(nodes[c:c+fanout])
            payload = message + b"\x00\x80"

            h = (
                hashlib.shake_128(payload)
                if cat == 1
                else hashlib.shake_256(payload)
            )

            nodes[p] = h.digest(d)
            calls.append([p, c, len(message)])

    assert all(x is not None for x in nodes)
    assert nodes[0] == ref["root"]
    assert len(calls) == (5 if fast else t - 1)

    if not fast:
        assert b"".join(nodes) == ref["tree"]

    return nodes, calls, leaf_order


def write_words(f, data):
    assert len(data) % 4 == 0

    for i in range(0, len(data), 4):
        word = int.from_bytes(data[i:i+4], "little")
        f.write(f"{word:08x}\n")


def write_layout(profiles):
    lines = [
        "module cross_merkle_layout(",
        "    input wire [4:0] profile,",
        "    input wire [3:0] leaf_step, job_step,",
        "    output reg cfg_valid,",
        "    output reg [9:0] cfg_t,",
        "    output reg [10:0] cfg_nodes,",
        "    output reg [6:0] cfg_digest_bytes,",
        "    output reg leaf_valid,",
        "    output reg [10:0] leaf_base, leaf_count,",
        "    output reg job_valid,",
        "    output reg [10:0] parent_base, parent_count,",
        "    output reg [10:0] child_base, fanout,",
        "    output reg descending,",
        "    output reg [15:0] job_msg_len",
        ");",
        "always @* begin",
        "    cfg_valid = 0;",
        "    cfg_t = 0; cfg_nodes = 0;",
        "    cfg_digest_bytes = 0;",
        "    leaf_valid = 0;",
        "    leaf_base = 0; leaf_count = 0;",
        "    job_valid = 0; parent_base = 0;",
        "    parent_count = 0; child_base = 0;",
        "    fanout = 0; descending = 0;",
        "    job_msg_len = 0;",
        "    case (profile)",
    ]

    for p in profiles:
        pid = p["profile"]
        t, d, n, fast, dsc = p["meta"]

        assert len(p["groups"]) < 16
        assert len(p["jobs"]) < 16

        lines += [
            f"        5'd{pid}: begin",
            "            cfg_valid = 1;",
            f"            cfg_t = 10'd{t};",
            f"            cfg_nodes = 11'd{n};",
            f"            cfg_digest_bytes = 7'd{d};",
            "            case (leaf_step)",
        ]

        for i, (base, count) in enumerate(p["groups"]):
            lines += [
                f"                4'd{i}: begin",
                "                    leaf_valid = 1;",
                f"                    leaf_base = 11'd{base};",
                f"                    leaf_count = 11'd{count};",
                "                end",
            ]

        lines += [
            "                default: ;",
            "            endcase",
            "            case (job_step)",
        ]

        for i, (parent, count, child, k, desc) in enumerate(p["jobs"]):
            lines += [
                f"                4'd{i}: begin",
                "                    job_valid = 1;",
                f"                    parent_base = 11'd{parent};",
                f"                    parent_count = 11'd{count};",
                f"                    child_base = 11'd{child};",
                f"                    fanout = 11'd{k};",
                f"                    descending = 1'b{desc};",
                f"                    job_msg_len = 16'd{k*d};",
                "                end",
            ]

        lines += [
            "                default: ;",
            "            endcase",
            "        end",
        ]

    lines += [
        "        default: ;",
        "    endcase",
        "end",
        "endmodule",
    ]

    path = ROOT / "rtl/tree/cross_merkle_layout.v"
    path.write_text("\n".join(lines) + "\n",
                    encoding="utf-8")
    print("Created:", path)


def main():
    ref = Path(sys.argv[1]).resolve()

    rev = subprocess.check_output(
        ["git", "-C", str(ref), "rev-parse", "HEAD"],
        text=True,
    ).strip()

    if rev != REV:
        raise RuntimeError(f"Wrong reference revision: {rev}")

    dirty = subprocess.check_output(
        ["git", "-C", str(ref), "status",
         "--porcelain", "--", "Reference_Implementation"],
        text=True,
    ).strip()

    if dirty:
        raise RuntimeError("C reference source is modified")

    print("Reference revision:", rev)

    profiles = []
    records = []

    total_ram = 0
    total_input = 0
    total_root = 0
    total_calls = 0
    total_absorb = 0
    total_squeeze = 0
    binary_cases = 0

    OUT.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(
        prefix="cross_merkle_"
    ) as tmp:

        pid = 0

        for family in ("RSDP", "RSDPG"):
            for cat in (1, 3, 5):
                for mode in ("SPEED", "BALANCED", "SIG_SIZE"):

                    exe = build_probe(
                        ref, Path(tmp), family, cat, mode
                    )

                    t = T_EXPECTED[pid]
                    d = {1: 32, 3: 48, 5: 64}[cat]

                    for case in range(2):
                        raw = hashlib.shake_256(
                            f"CROSS-MERKLE-{pid}-{case}".encode()
                        ).digest(t * d)

                        ref_result = run_probe(exe, raw)

                        mt, md, n, fast, dsc = ref_result["meta"]

                        assert mt == t and md == d
                        assert fast == int(mode == "SPEED")
                        assert n == (t+5 if fast else 2*t-1)

                        nodes, calls, leaf_order = model(
                            raw, ref_result, cat
                        )

                        profile = {
                            "profile": pid,
                            "family": family,
                            "category": cat,
                            "mode": mode,
                            "meta": ref_result["meta"],
                            "groups": ref_result["groups"],
                            "jobs": ref_result["jobs"],
                            "leaf_order": leaf_order,
                        }

                        if case == 0:
                            profiles.append(profile)
                        else:
                            assert profile == profiles[-1]

                        records.append({
                            "profile": pid,
                            "case": case,
                            "leaves": raw.hex(),
                            "nodes": b"".join(nodes).hex(),
                            "root": nodes[0].hex(),
                            "calls": calls,
                        })

                        total_ram += n*d // 4
                        total_input += t*d // 4
                        total_root += d // 4
                        total_calls += len(calls)
                        total_absorb += sum(x[2] for x in calls)
                        total_squeeze += len(calls)*d
                        binary_cases += not fast

                        print(
                            f"PASS profile={pid:02d} "
                            f"{family} CAT{cat} {mode} "
                            f"case={case} t={t} "
                            f"nodes={n} SHAKE={len(calls)}"
                        )

                    pid += 1

    assert len(profiles) == 18
    assert len(records) == 36
    assert binary_cases == 24
    assert total_ram == 319288
    assert total_input == 177352
    assert total_root == 432
    assert total_calls == 11296
    assert total_absorb == 1275424
    assert total_squeeze == 567744

    ref_path = OUT / "merkle_tree_reference.json"
    ref_path.write_text(json.dumps({
        "reference_revision": rev,
        "profiles": profiles,
        "records": records,
    }, indent=2), encoding="utf-8")

    vec_path = OUT / "merkle_tree_rtl_vectors.txt"

    with vec_path.open("w", encoding="ascii") as f:
        f.write(f"{len(records)}\n")

        for r in records:
            p = profiles[r["profile"]]
            t, d, n, fast, dsc = p["meta"]

            f.write(
                f'{r["profile"]} {r["case"]} '
                f'{t} {d} {n} {len(r["calls"])}\n'
            )

            write_words(f, bytes.fromhex(r["leaves"]))
            write_words(f, bytes.fromhex(r["nodes"]))

            for call in r["calls"]:
                f.write(" ".join(map(str, call)) + "\n")

    write_layout(profiles)

    print("PASS: 18/18 parameter sets")
    print("PASS: 36/36 Python/C-reference roots")
    print("PASS: 24/24 complete C-reference binary trees")
    print("Expected RAM word comparisons:", total_ram)
    print("Expected commitment input words:", total_input)
    print("Expected root word comparisons:", total_root)
    print("Expected SHAKE invocations:", total_calls)
    print("Expected SHAKE message bytes:", total_absorb)
    print("Expected SHAKE digest bytes:", total_squeeze)
    print("Created:", ref_path)
    print("Created:", vec_path)


if __name__ == "__main__":
    main()
