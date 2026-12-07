import hashlib
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REF = Path(sys.argv[1]).resolve()

REV = "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"


def read(p):
    return (ROOT / p).read_text(encoding="utf-8")


def write(p, s):
    p = ROOT / p
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(s, encoding="utf-8")


def run(args, data=None):
    p = subprocess.run(
        [str(x) for x in args],
        input=data,
        text=True,
        capture_output=True,
        timeout=300
    )

    if p.returncode:
        raise RuntimeError(f"{args}\n{p.stdout}\n{p.stderr}")

    return p.stdout


assert run([
    "git", "-C", REF, "rev-parse", "HEAD"
]).strip() == REV

assert not run([
    "git", "-C", REF, "status",
    "--porcelain", "--untracked-files=no",
    "--", "Reference_Implementation"
]).strip()

base = REF / "Reference_Implementation"

profiles = json.loads(
    read("tb/tree/vectors/seed_tree_reference.json")
)["profiles"]

source = (base / "lib/CROSS.c").read_text(
    encoding="utf-8"
)

anchor = "csprng_fp_vec_chall_1(chall_1, &csprng_state);"

assert source.count(anchor) == 2

trace = source.replace(
    anchor,
    anchor + "\n" + read("scripts/sign_chall1_trace.inc"),
    1
)


# Check all 108 sampled commitment pairs from P5.4.3.

rr = iter(
    read("tb/system/vectors/sign_round.txt").splitlines()
)

assert int(next(rr)) == 36

previous = {}

for _ in range(36):

    pid, ci, t, n, k, m, b, nr = map(
        int, next(rr).split()
    )

    for _ in range(nr):

        rid, olen = map(int, next(rr).split())

        pair = [bytearray(), bytearray()]

        for _ in range(olen):

            kind, i, v = next(rr).split()
            kind, i, v = int(kind), int(i), int(v, 16)

            if kind in (9, 10):
                assert i == len(pair[kind - 9])
                pair[kind - 9].append(v)

        assert all(len(x) == b for x in pair)

        previous[pid, ci, rid] = tuple(map(bytes, pair))


def words(data):

    assert len(data) % 4 == 0

    return [
        int.from_bytes(data[i:i+4], "little")
        for i in range(0, len(data), 4)
    ]


stats = []
rows = []
lines = ["36"]

with tempfile.TemporaryDirectory() as td:

    td = Path(td)

    (td / "CROSS_round_trace.c").write_text(
        trace,
        encoding="utf-8"
    )

    for pid, prof in enumerate(profiles):

        exe = td / f"chall1_{pid}.exe"

        cmd = [
            "gcc", "-std=c11", "-O2",
            f'-D{prof["family"]}=1',
            f'-DCATEGORY_{prof["category"]}=1',
            f'-D{prof["mode"]}=1',
            "-I", base / "include",
            "-I", base / "lib",
            "-I", td,
            ROOT / "scripts/cross_sign_round_probe.c"
        ]

        if prof["mode"] == "SPEED":
            cmd += ["-DNO_TREES=1"]

        cmd += [
            base / "lib" / s
            for s in (
                "csprng_hash.c",
                "pack_unpack.c",
                "fips202.c",
                "keccakf1600.c",
                "seedtree.c",
                "merkle.c"
            )
        ]

        run(cmd + ["-o", exe])

        for ci in range(2):

            d = json.loads(
                read(
                    "results/verification/sign_reference/"
                    f"profile_{pid:02d}/case_{ci}.json"
                )
            )

            sk = bytes.fromhex(d["sk"])
            msg = bytes.fromhex(d["message"])

            root, salt = [
                bytes.fromhex(x["data"])
                for x in d["rng_trace"]["sign"]
            ]

            assert len(msg) == d["message_length"] <= 65533

            result = run(
                [exe],
                f"{len(msg)}\n"
                + (sk + root + salt + msg).hex()
                + "\n"
            ).splitlines()

            assert result[0].startswith("META ")
            assert result[-1].startswith("SIG ")

            t, n, k, b, ub, m, eb = map(
                int,
                result[0].split()[1:]
            )

            kv = dict(
                line.split(" ", 1)
                for line in result[1:-1]
            )

            assert set(kv) == {
                "BUDGET", "C0", "C1",
                "D0", "D1", "DC", "DM", "DH", "CH"
            }

            budget = int(kv["BUDGET"])

            c0, c1, d0, d1, dc, dm, dh = [
                bytes.fromhex(kv[key])
                for key in (
                    "C0", "C1", "D0",
                    "D1", "DC", "DM", "DH"
                )
            ]

            ch = [
                int(kv["CH"][i:i+4], 16)
                for i in range(0, len(kv["CH"]), 4)
            ]

            p = 509 if m else 127

            assert len(ch) == t
            assert all(0 < x < p for x in ch)

            assert t == prof["t"]
            assert b == len(sk) == len(salt) == 2 * len(root)
            assert len(c0) == len(c1) == t * b

            assert all(
                len(x) == b
                for x in (d0, d1, dc, dm, dh)
            )

            sig = bytes.fromhex(result[-1][4:])

            assert sig == bytes.fromhex(d["signature"])
            assert sig[:b] == salt
            assert sig[b:2*b] == dc

            for rid in (0, t//2, t-1):

                assert previous[pid, ci, rid] == (
                    c0[rid*b:(rid+1)*b],
                    c1[rid*b:(rid+1)*b]
                )

            # Independent Python hash model.

            shake = (
                hashlib.shake_128
                if b == 32
                else hashlib.shake_256
            )

            H = lambda data: shake(
                data + b"\x00\x80"
            ).digest(b)

            assert (
                H(c1),
                H(d0 + d1),
                H(msg),
                H(dm + dc + salt)
            ) == (d1, dc, dm, dh)

            # Independent nonzero rejection sampling.

            stream = shake(
                dh + (3*t-1).to_bytes(2, "little")
            ).digest(budget)

            bits = int.from_bytes(stream, "little")
            width = 7 if p == 127 else 9

            indep = []

            for i in range(0, 8*budget-width+1, width):

                v = (
                    (bits >> i) & ((1 << width)-1)
                ) + 1

                if v < p:
                    indep.append(v)

                if len(indep) == t:
                    break

            assert indep == ch

            if ci == 0:
                rows.append((
                    pid, t, b,
                    2 if m else 1,
                    budget, t*b
                ))

            outputs = [
                (kind, i, v)
                for kind, a in enumerate(
                    (words(d0), d1, dc, dm, dh, ch)
                )
                for i, v in enumerate(a)
            ]

            inputs = (
                words(c0)
                + list(c1)
                + list(msg)
                + list(salt)
            )

            lines.append(
                f"{pid} {ci} {t} {b} {len(msg)} "
                f"{len(inputs)} {len(outputs)}"
            )

            lines.extend(
                f"{a} {i} {v:08x}"
                for a, i, v in outputs
            )

            lines.extend(
                f"{v:08x}" for v in inputs
            )

            stats.append(dict(
                profile=pid,
                case=ci,
                rounds=t,
                digest_bytes=b,
                message_len=len(msg),
                inputs=len(inputs),
                outputs=len(outputs)
            ))

        print(
            f"PASS profile={pid:02d} T={t} B={b} "
            f"budget={budget} x2",
            flush=True
        )


meta = dict(
    reference_revision=REV,
    profiles=18,
    cases=36,
    commitment_pairs=sum(j["rounds"] for j in stats),
    input_words=sum(j["inputs"] for j in stats),
    output_words=sum(j["outputs"] for j in stats),
    jobs=stats
)

write(
    "tb/system/vectors/sign_chall1.txt",
    "\n".join(lines) + "\n"
)

write(
    "results/verification/sign_chall1_summary.json",
    json.dumps(meta, indent=2) + "\n"
)


# Generate profile ROM.

params = [
    "module cross_sign_chall1_profile(input wire [4:0] profile,",
    "output reg [15:0] rounds,budget,cmt_bytes,",
    "output reg [7:0] digest_bytes, output reg [1:0] field_sel);",
    "always @* begin rounds=0; budget=0; cmt_bytes=0; "
    "digest_bytes=0; field_sel=0; case(profile)"
]

for pid, t, b, fp, budget, cbytes in rows:

    params.append(
        f"5'd{pid}: begin rounds={t}; digest_bytes={b}; "
        f"field_sel={fp}; budget={budget}; "
        f"cmt_bytes={cbytes}; end"
    )

params += [
    "default: begin end",
    "endcase end endmodule"
]

write(
    "rtl/system/cross_sign_chall1_profile.v",
    "\n".join(params) + "\n"
)


# Connect the existing system datapath.

body = read("scripts/sign_chall1_top.vh")

header = read(
    "rtl/system/cross_system_datapath.v"
).split(
    "module cross_system_datapath (", 1
)[1].split(");", 1)[0]

mapping = {
    "rst_n": "dp_rst_n",
    "tree_request_owner": "2'd1",
    "merkle_profile": "active_profile",
    "merkle_in_data": "in_data",

    "raw_mode_shake256": "(b!=32)",
    "raw_out_len": "b16",
    "raw_dsc": "16'h8000",

    "sample_mode_shake256": "(b!=32)",
    "sample_msg_len": "b16",
    "sample_dsc": "challenge_dsc",
    "sample_field0": "fp",
    "sample_nonzero0": "1'b1",
    "sample_count0": "t",
    "sample_budget0": "budget"
}

connections = []

for item in header.split(","):

    direction, width, name = re.fullmatch(
        r"\s*(input|output)\s+wire\s*"
        r"(\[\d+:\d+\])?\s*(\w+)\s*",
        item
    ).groups()

    value = mapping.get(name)

    if value is None:

        value = name if re.search(
            r"\b" + name + r"\b", body
        ) else (
            "" if direction == "output" else
            f"{int(width[1:].split(':')[0])+1 if width else 1}'d0"
        )

    connections.append(f"    .{name}({value})")

write(
    "rtl/system/cross_sign_chall1.v",
    body
    + "\ncross_system_datapath u_datapath (\n"
    + ",\n".join(connections)
    + "\n);\nendmodule\n"
)


# ModelSim source list.

src = [
    x for x in read(
        "tb/system/sign_init_sources.txt"
    ).splitlines()
    if x.startswith("rtl/")
    and not x.endswith("/cross_sign_init.v")
]

src += [
    "rtl/system/cross_sign_chall1_profile.v",
    "rtl/system/cross_sign_chall1.v"
]

write(
    "tb/system/sign_chall1_sources.txt",
    "\n".join(
        src + ["tb/system/tb_cross_sign_chall1.sv"]
    ) + "\n"
)


# Quartus evaluation project.

name = "cross_sign_chall1_eval"
folder = f"quartus/system/{name}/"

qsf = read(
    "quartus/system/cross_sign_round_eval/"
    "cross_sign_round_eval.qsf"
)

qsf = qsf.replace(
    "TOP_LEVEL_ENTITY cross_sign_round",
    "TOP_LEVEL_ENTITY cross_sign_chall1"
).replace(
    "cross_sign_round_eval.sdc",
    name + ".sdc"
)

qsf = "\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l
    and "VERILOG_FILE" not in l
) + "\n"

for s in src:
    qsf += (
        f'set_global_assignment -name VERILOG_FILE '
        f'"../../../{s}"\n'
    )

for pin, w in [
    ("rst_n", 1),
    ("start", 1),
    ("profile", 5),
    ("message_len", 16),
    ("in_data", 32),
    ("in_valid", 1),
    ("in_ready", 1),
    ("out_data", 32),
    ("out_kind", 3),
    ("out_index", 16),
    ("out_valid", 1),
    ("out_ready", 1),
    ("busy", 1),
    ("done", 1),
    ("error", 1)
]:

    for p in (
        [pin] if w == 1
        else [f"{pin}[{i}]" for i in range(w)]
    ):

        qsf += (
            "set_instance_assignment "
            f"-name VIRTUAL_PIN ON -to {p}\n"
        )

write(folder + name + ".qsf", qsf)

write(
    folder + name + ".qpf",
    f'QUARTUS_VERSION = "18.1"\n'
    f'PROJECT_REVISION = "{name}"\n'
)

write(
    folder + name + ".sdc",
    read(
        "quartus/system/cross_sign_round_eval/"
        "cross_sign_round_eval.sdc"
    )
)

print(
    "PASS: 36 exact C signatures, "
    "108 previous commitment pairs, "
    "independent Python hash/sampling"
)

print(
    f"PASS: 18/18 profiles, 36 cases, "
    f"{meta['commitment_pairs']} commitment pairs"
)

print(
    f"PASS input_words={meta['input_words']} "
    f"output_words={meta['output_words']}"
)

print(
    "PASS: generated Challenge 1 RTL, "
    "vectors and Quartus project"
)
