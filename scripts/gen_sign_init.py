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
    return (ROOT/p).read_text(encoding="utf-8")

def write(p, s):
    p = ROOT/p
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(s, encoding="utf-8")

def run(args, data=None):
    return subprocess.run(
        [str(x) for x in args],
        input=data,
        text=True,
        capture_output=True,
        check=True
    ).stdout

assert run([
    "git", "-C", REF, "rev-parse", "HEAD"
]).strip() == REV

assert not run([
    "git", "-C", REF, "status", "--porcelain",
    "--untracked-files=no", "--",
    "Reference_Implementation"
]).strip()

base = REF/"Reference_Implementation"

profiles = json.loads(
    read("tb/tree/vectors/seed_tree_reference.json")
)["profiles"]

assert len(profiles) == 18

cases = []
stats = []

with tempfile.TemporaryDirectory() as td:

    for pid, prof in enumerate(profiles):

        exe = Path(td)/f"init_{pid}.exe"

        cmd = [
            "gcc",
            "-std=c11",
            "-O2",
            f'-D{prof["family"]}=1',
            f'-DCATEGORY_{prof["category"]}=1',
            f'-D{prof["mode"]}=1',
            "-I", base/"include",
            "-I", base/"lib",
            ROOT/"scripts/cross_sign_init_probe.c"
        ]

        if prof["mode"] == "SPEED":
            cmd += ["-DNO_TREES=1"]

        cmd += [
            base/"lib"/s for s in (
                "csprng_hash.c",
                "pack_unpack.c",
                "fips202.c",
                "keccakf1600.c",
                "seedtree.c",
                "merkle.c"
            )
        ]

        subprocess.run(
            [str(x) for x in cmd+["-o", exe]],
            check=True
        )

        for case in range(2):

            path = (
                "results/verification/sign_reference/"
                f"profile_{pid:02d}/case_{case}.json"
            )

            d = json.loads(read(path))

            sk = bytes.fromhex(d["sk"])
            pk = bytes.fromhex(d["pk"])

            trace = d["rng_trace"]["sign"]

            assert len(trace) == 2
            assert trace[0]["offset"] == 0

            root, salt = [
                bytes.fromhex(x["data"])
                for x in trace
            ]

            assert len(root) == trace[0]["length"]
            assert len(salt) == trace[1]["length"]
            assert trace[1]["offset"] == len(root)

            sig = bytes.fromhex(d["signature"])

            assert sig[:len(salt)] == salt, (
                pid, case, "signature salt mismatch"
            )

            inp = sk + root + salt

            lines = run(
                [exe], inp.hex()+"\n"
            ).splitlines()

            b, r, s, n, k, m, t = map(
                int, lines[0].split()
            )

            assert (b,r,s) == (
                len(sk), len(root), len(salt)
            )

            assert (r,t) == (
                prof["seed_bytes"], prof["t"]
            )

            counts = [
                2*b,
                m*(n-m),
                k*(n-k),
                m or n,
                n if m else 0,
                t*r//4
            ]

            out = [
                (int(a), int(j), int(v,16))
                for a,j,v in (
                    l.split() for l in lines[1:]
                )
            ]

            assert [
                (a,j) for a,j,v in out
            ] == [
                (a,j)
                for a,c in enumerate(counts)
                for j in range(c)
            ]

            assert bytes(
                v for a,j,v in out if a==0
            )[b:] == pk[:b]

            cases.append((pid,inp,out))

            stats.append(dict(
                profile=pid,
                case=case,
                input_bytes=len(inp),
                output_words=len(out),
                rounds=t,
                seed_words=r//4,
                counts=counts
            ))

        print(
            f"PASS profile={pid:02d} "
            f"V={counts[2]} W={counts[1]} "
            f"rounds={t} output={sum(counts)} x2",
            flush=True
        )

lines = [str(len(cases))]

for pid,inp,out in cases:

    lines.append(f"{pid} {len(inp)} {len(out)}")

    lines.extend(
        f"{v:02x}" for v in inp
    )

    lines.extend(
        f"{a} {j} {v:08x}"
        for a,j,v in out
    )

write(
    "tb/system/vectors/sign_init.txt",
    "\n".join(lines)+"\n"
)

write(
    "results/verification/sign_init_summary.json",
    json.dumps({
        "reference_revision": REV,
        "profiles": 18,
        "cases": len(cases),
        "input_bytes": sum(
            x["input_bytes"] for x in stats
        ),
        "output_words": sum(
            x["output_words"] for x in stats
        ),
        "jobs": stats
    }, indent=2)+"\n"
)

# Generate RTL wrapper reusing the P5.2 datapath.
body = read("scripts/sign_init_top.vh")

header = read(
    "rtl/system/cross_system_datapath.v"
).split(
    "module cross_system_datapath (",1
)[1].split(");",1)[0]

mapping = {
    "rst_n": "dp_rst_n",
    "raw_mode_shake256": "(seed_len!=32)",
    "raw_msg_len": "{8'd0,seed_len}",
    "raw_out_len": "{8'd0,both_seeds}",
    "raw_dsc": "dsc_sk",
    "sample_mode_shake256": "(seed_len!=32)",
    "sample_msg_len": "{8'd0,seed_len}",
    "vec_profile": "active_profile",
    "seed_profile": "active_profile"
}

connections = []

for item in header.split(","):

    m = re.fullmatch(
        r"\s*(input|output)\s+wire\s*(\[\d+:\d+\])?\s*(\w+)\s*",
        item
    )

    assert m, item

    direction,width,name = m.groups()

    if name in mapping:
        value = mapping[name]

    elif re.search(r"\b"+name+r"\b",body):
        value = name

    elif direction == "output":
        value = ""

    else:
        w = int(width[1:].split(":")[0])+1 if width else 1
        value = f"{w}'d0"

    connections.append(
        f"    .{name}({value})"
    )

write(
    "rtl/system/cross_sign_init.v",
    body
    + "\ncross_system_datapath u_datapath (\n"
    + ",\n".join(connections)
    + "\n);\nendmodule\n"
)

src = [
    x for x in read(
        "tb/system/keygen_sources.txt"
    ).splitlines()
    if x.startswith("rtl/")
    and x!="rtl/system/cross_keygen.v"
]

src += ["rtl/system/cross_sign_init.v"]

write(
    "tb/system/sign_init_sources.txt",
    "\n".join(
        src+["tb/system/tb_cross_sign_init.sv"]
    )+"\n"
)

# Generate Quartus evaluation project.
name = "cross_sign_init_eval"
folder = f"quartus/system/{name}/"

qsf = read(
    "quartus/system/cross_keygen_eval/"
    "cross_keygen_eval.qsf"
)

qsf = qsf.replace(
    "TOP_LEVEL_ENTITY cross_keygen",
    "TOP_LEVEL_ENTITY cross_sign_init"
).replace(
    "cross_keygen_eval.sdc",
    name+".sdc"
)

qsf = "\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l
    and "VERILOG_FILE" not in l
)+"\n"

for s in src:
    qsf += (
        f'set_global_assignment -name '
        f'VERILOG_FILE "../../../{s}"\n'
    )

for pin,w in [
    ("rst_n",1),
    ("start",1),
    ("profile",5),
    ("in_data",8),
    ("in_valid",1),
    ("in_ready",1),
    ("out_data",32),
    ("out_kind",3),
    ("out_index",16),
    ("out_valid",1),
    ("out_ready",1),
    ("busy",1),
    ("done",1),
    ("error",1)
]:
    for p in (
        [pin] if w==1
        else [f"{pin}[{i}]" for i in range(w)]
    ):
        qsf += (
            f"set_instance_assignment "
            f"-name VIRTUAL_PIN ON -to {p}\n"
        )

write(folder+name+".qsf",qsf)

write(
    folder+name+".qpf",
    f'QUARTUS_VERSION = "18.1"\n'
    f'PROJECT_REVISION = "{name}"\n'
)

write(
    folder+name+".sdc",
    "create_clock -name clk -period 20.000 [get_ports clk]\n"
    "derive_clock_uncertainty\n"
)

print("PASS: 18/18 profiles, 36 C-reference Sign initialization cases")

print("PASS: generated Sign Init RTL, vectors and evaluation project")
