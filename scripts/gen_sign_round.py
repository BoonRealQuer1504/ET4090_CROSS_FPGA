import json, re, subprocess, sys, tempfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
REF=Path(sys.argv[1]).resolve()
REV="7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

def read(p):
    return (ROOT/p).read_text(encoding="utf-8")

def write(p,s):
    p=ROOT/p
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(s,encoding="utf-8")

def run(args,data=None):
    p=subprocess.run(
        [str(x) for x in args],
        input=data,
        text=True,
        capture_output=True
    )
    if p.returncode:
        raise RuntimeError(f"{args}\n{p.stdout}\n{p.stderr}")
    return p.stdout

assert run(["git","-C",REF,"rev-parse","HEAD"]).strip()==REV

assert not run([
    "git","-C",REF,"status","--porcelain",
    "--untracked-files=no",
    "--","Reference_Implementation"
]).strip()

base=REF/"Reference_Implementation"

profiles=json.loads(
    read("tb/tree/vectors/seed_tree_reference.json")
)["profiles"]

source=(base/"lib/CROSS.c").read_text(encoding="utf-8")

anchor="hash(&cmt_1[i*HASH_DIGEST_LENGTH], cmt_1_i_input, sizeof(cmt_1_i_input), domain_sep_hash);"

assert source.count(anchor)==1

rows=[]
lines=["36"]
stats=[]

with tempfile.TemporaryDirectory() as td:
    td=Path(td)

    (td/"CROSS_round_trace.c").write_text(
        source.replace(
            anchor,
            anchor+"\n"+read("scripts/sign_round_trace.inc")
        ),
        encoding="utf-8"
    )

    for pid,prof in enumerate(profiles):
        exe=td/f"round_{pid}.exe"

        cmd=[
            "gcc","-std=c11","-O2",
            f'-D{prof["family"]}=1',
            f'-DCATEGORY_{prof["category"]}=1',
            f'-D{prof["mode"]}=1',
            "-I",base/"include",
            "-I",base/"lib",
            "-I",td,
            ROOT/"scripts/cross_sign_round_probe.c"
        ]

        if prof["mode"]=="SPEED":
            cmd+=["-DNO_TREES=1"]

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

        run(cmd+["-o",exe])

        for case in range(2):

            d=json.loads(read(
                f"results/verification/sign_reference/"
                f"profile_{pid:02d}/case_{case}.json"
            ))

            sk=bytes.fromhex(d["sk"])
            msg=bytes.fromhex(d["message"])

            root,salt=[
                bytes.fromhex(x["data"])
                for x in d["rng_trace"]["sign"]
            ]

            assert len(msg)==d["message_length"]

            result=run(
                [exe],
                f"{len(msg)}\n"+
                (sk+root+salt+msg).hex()+"\n"
            ).splitlines()

            assert result[0].startswith("META ")
            assert result[-1].startswith("SIG ")

            t,n,k,b,ub,m,eb=map(
                int,result[0].split()[1:]
            )

            assert t==prof["t"]
            assert b==len(sk)==len(salt)==2*len(root)

            assert bytes.fromhex(
                result[-1][4:]
            )==bytes.fromhex(
                d["signature"]
            ),(pid,case,"signature mismatch")

            if case==0:
                rows.append((pid,t,ub))

            pg=bool(m)

            counts=[
                m or n,
                n,
                n if pg else 0,
                m,
                n,
                n,
                n,
                n-k,
                ((n-k)*(9 if pg else 7)+7)//8
                +((m or n)*(7 if pg else 3)+7)//8,
                b,
                b
            ]

            expect=[
                (a,i)
                for a,c in enumerate(counts)
                for i in range(c)
            ]

            sections={}

            for line in result[1:-1]:
                if line.startswith("ROUND "):

                    rid=int(line.split()[1])
                    assert rid not in sections
                    sections[rid]=[]

                else:

                    a,i,v=line.split()

                    sections[rid].append((
                        int(a),int(i),int(v,16)
                    ))

            assert list(sections)==[0,t//2,t-1]

            lines.append(
                f"{pid} {case} {t} {n} {k} {m} {b} 3"
            )

            for rid,out in sections.items():

                assert [(a,i) for a,i,v in out]==expect
                assert all(0<=v<512 for a,i,v in out)

                lines.append(f"{rid} {len(out)}")

                lines.extend(
                    f"{a} {i} {v:03x}"
                    for a,i,v in out
                )

                stats.append(dict(
                    profile=pid,
                    case=case,
                    round=rid,
                    outputs=len(out)
                ))

        print(
            f"PASS profile={pid:02d} T={t} "
            f"round=0,{t//2},{t-1} x2 C signature match",
            flush=True
        )

assert len(stats)==108

write(
    "tb/system/vectors/sign_round.txt",
    "\n".join(lines)+"\n"
)

write(
    "results/verification/sign_round_summary.json",
    json.dumps(dict(
        reference_revision=REV,
        profiles=18,
        cases=36,
        rounds=108,
        output_words=sum(x["outputs"] for x in stats),
        jobs=stats
    ),indent=2)+"\n"
)

# Generate parameter ROM.

meta=[
    "module cross_sign_round_profile(input wire [4:0] profile,",
    "output reg [15:0] rounds,u_budget);",
    "always @* begin rounds=0; u_budget=0; case(profile)"
]

meta += [
    f"5'd{p}: begin rounds=16'd{t}; "
    f"u_budget=16'd{u}; end"
    for p,t,u in rows
]

meta += [
    "default: begin end",
    "endcase end endmodule"
]

write(
    "rtl/system/cross_sign_round_profile.v",
    "\n".join(meta)+"\n"
)

# Connect the existing computation datapath.

body=read("scripts/sign_round_top.vh")

header=read(
    "rtl/system/cross_system_datapath.v"
).split(
    "module cross_system_datapath (",1
)[1].split(");",1)[0]

mapping={
    "rst_n":"dp_rst_n",
    "raw_mode_shake256":"(b!=32)",
    "raw_out_len":"{8'd0,b}",
    "raw_dsc":"(16'h8000+round_dsc)",
    "sample_mode_shake256":"(b!=32)",
    "sample_msg_len":"{8'd0,seed_salt_len}",
    "sample_dsc":"round_dsc",
    "sample_field0":"fz",
    "sample_field1":"fp",
    "sample_count0":"{8'd0,short_n}",
    "sample_count1":"{8'd0,n}",
    "sample_budget0":"e_budget",
    "sample_budget1":"u_budget",
    "vec_profile":"active_profile"
}

connections=[]

for item in header.split(","):

    direction,width,name=re.fullmatch(
        r"\s*(input|output)\s+wire\s*"
        r"(\[\d+:\d+\])?\s*(\w+)\s*",
        item
    ).groups()

    value=mapping.get(name)

    if value is None:

        value=name if re.search(
            r"\b"+name+r"\b",body
        ) else (
            "" if direction=="output"
            else f"{int(width[1:].split(':')[0])+1 if width else 1}'d0"
        )

    connections.append(f"    .{name}({value})")

write(
    "rtl/system/cross_sign_round.v",
    body+
    "\ncross_system_datapath u_datapath (\n"+
    ",\n".join(connections)+
    "\n);\nendmodule\n"
)

# ModelSim source list.
# Sign Init is included only for the chained testbench.

src=[
    x for x in read(
        "tb/system/sign_init_sources.txt"
    ).splitlines()
    if x.startswith("rtl/")
]

src += [
    "rtl/system/cross_sign_round_profile.v",
    "rtl/system/cross_sign_round.v"
]

write(
    "tb/system/sign_round_sources.txt",
    "\n".join(
        src+["tb/system/tb_cross_sign_round.sv"]
    )+"\n"
)

# Generate Quartus evaluation project.

name="cross_sign_round_eval"
folder=f"quartus/system/{name}/"

qsf=read(
    "quartus/system/cross_sign_init_eval/"
    "cross_sign_init_eval.qsf"
)

qsf=qsf.replace(
    "TOP_LEVEL_ENTITY cross_sign_init",
    "TOP_LEVEL_ENTITY cross_sign_round"
).replace(
    "cross_sign_init_eval.sdc",
    name+".sdc"
)

qsf="\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l
    and "VERILOG_FILE" not in l
)+"\n"

for s in src:
    if not s.endswith("/cross_sign_init.v"):
        qsf+=(
            f'set_global_assignment -name VERILOG_FILE '
            f'"../../../{s}"\n'
        )

for pin,w in [
    ("rst_n",1),
    ("start",1),
    ("load_context",1),
    ("profile",5),
    ("round_index",10),
    ("in_data",9),
    ("in_valid",1),
    ("in_ready",1),
    ("out_data",9),
    ("out_kind",4),
    ("out_index",16),
    ("out_valid",1),
    ("out_ready",1),
    ("busy",1),
    ("done",1),
    ("error",1),
    ("context_valid",1)
]:

    for p in (
        [pin] if w==1
        else [f"{pin}[{i}]" for i in range(w)]
    ):

        qsf+=(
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
    read(
        "quartus/system/cross_sign_init_eval/"
        "cross_sign_init_eval.sdc"
    )
)

print(
    f"PASS: 36 exact signatures, 108 sampled rounds, "
    f"{sum(x['outputs'] for x in stats)} output records"
)

print(
    "PASS: generated round RTL, C trace vectors "
    "and Quartus project"
)
