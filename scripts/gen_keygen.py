import hashlib
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]

REV="7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

REF=Path(sys.argv[1]).resolve()

def read(p):
    return (ROOT/p).read_text(encoding="utf-8")

def write(p,s):
    p=ROOT/p
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(s,encoding="utf-8")

def run(args,data=None):
    return subprocess.run(
        [str(x) for x in args],
        input=data,
        text=True,
        capture_output=True,
        check=True
    ).stdout

assert run([
    "git","-C",REF,"rev-parse","HEAD"
]).strip()==REV

assert not run([
    "git","-C",REF,"status","--porcelain",
    "--untracked-files=no",
    "--","Reference_Implementation"
]).strip()

base=REF/"Reference_Implementation"

profs=json.loads(
    read("tb/tree/vectors/seed_tree_reference.json")
)["profiles"]

dims=[
    (127,76,0),
    (187,111,0),
    (251,150,0),
    (55,36,25),
    (79,48,40),
    (106,69,48)
]

def xof(data,dsc,length,b):
    shake=hashlib.shake_128 if b==32 else hashlib.shake_256

    return shake(
        data+dsc.to_bytes(2,"little")
    ).digest(length)

def sample(data,q,count):
    w=(q-1).bit_length()
    bits=int.from_bytes(data,"little")
    result=[]

    for i in range(len(data)*8//w):
        a=(bits>>(i*w))&((1<<w)-1)

        if a<q:
            result.append(a)

        if len(result)==count:
            return result

    raise RuntimeError("Randomness exhausted")

def pack(arr,p):
    w=(p-1).bit_length()

    return sum(
        a<<(i*w)
        for i,a in enumerate(arr)
    ).to_bytes(
        (len(arr)*w+7)//8,
        "little"
    )

rows=[]
cases=[]

with tempfile.TemporaryDirectory() as td:

    for pid,prof in enumerate(profs):

        exe=Path(td)/f"keygen_{pid}.exe"

        cmd=[
            "gcc","-std=c11","-O2",
            f'-D{prof["family"]}=1',
            f'-DCATEGORY_{prof["category"]}=1',
            f'-D{prof["mode"]}=1',
            "-I",base/"include",
            ROOT/"scripts/cross_keygen_probe.c"
        ]

        if prof["mode"]=="SPEED":
            cmd+=["-DNO_TREES=1"]

        cmd += [
            base/"lib"/s for s in (
                "CROSS.c",
                "csprng_hash.c",
                "pack_unpack.c",
                "fips202.c",
                "keccakf1600.c",
                "seedtree.c",
                "merkle.c"
            )
        ]

        subprocess.run(
            [str(x) for x in cmd+["-o",exe]],
            check=True
        )

        p,z,n,k,m,t,b,domain,vb,wb,eb,sb=map(
            int,run([exe,"--meta"]).split()
        )

        assert prof["profile"]==pid
        assert (n,k,m)==dims[pid//3]

        assert t==prof["t"]
        assert b==2*prof["seed_bytes"]
        assert domain==0

        assert (p,z)==(
            (509,127) if m else (127,7)
        )

        assert sb==(
            (n-k)*(p-1).bit_length()+7
        )//8

        dsc=3*t+1+domain

        rows.append(
            (pid,b,sb,dsc,vb,wb,eb)
        )

        for case in range(2):

            sk=hashlib.shake_256(
                f"P5.3/{pid}/{case}".encode()
            ).digest(b)

            # Actual CROSS_keygen output.
            s1,s2,s3=map(
                bytes.fromhex,
                run([exe],sk.hex()+"\n").splitlines()
            )

            # Independent Python model.
            pair=xof(sk,dsc,2*b,b)

            se,pkseed=pair[:b],pair[b:]

            assert s1==sk and s2==pkseed

            mat=xof(
                pkseed,dsc+1,wb+vb,b
            )

            v=sample(
                mat[wb:],p,k*(n-k)
            )

            ebar=sample(
                xof(se,dsc+2,eb,b),
                z,m or n
            )

            if m:
                w=sample(
                    mat[:wb],z,m*(n-m)
                )

                ebar=[
                    sum(
                        ebar[i]*w[i*(n-m)+j]
                        for i in range(m)
                    )%z
                    for j in range(n-m)
                ]+ebar

            e=[
                pow(16 if m else 2,a,p)
                for a in ebar
            ]

            syn=[
                (
                    e[k+j]+sum(
                        e[i]*v[i*(n-k)+j]
                        for i in range(k)
                    )
                )%p
                for j in range(n-k)
            ]

            packed=pack(syn,p)

            assert s3==packed,(
                pid,case,s3.hex(),packed.hex()
            )

            # RTL oracle comes from actual C, not Python.
            cases.append(
                (pid,b,b+sb,s1,s2+s3)
            )

        print(
            f"PASS profile={pid:02d} "
            f"2 C/Python keypairs "
            f"SK={b} PK={b+sb} "
            f"V={vb} W={wb} E={eb}",
            flush=True
        )

assert len(cases)==36

# ============================================================
# Generate profile configuration ROM
# ============================================================

write(
    "rtl/system/cross_keygen_profile.v",

    "module cross_keygen_profile("
    "input wire [4:0] profile,\n"

    "output reg [7:0] seed_len,syn_len,\n"

    "output reg [15:0] "
    "dsc_sk,v_budget,w_budget,e_budget);\n"

    "always @* begin\n"

    "seed_len=0; syn_len=0; dsc_sk=0; "
    "v_budget=0; w_budget=0; e_budget=0;\n"

    "case(profile)\n"+

    "\n".join(
        f"5'd{i}: begin "
        f"seed_len={b}; syn_len={s}; "
        f"dsc_sk={d}; v_budget={v}; "
        f"w_budget={w}; e_budget={e}; end"

        for i,b,s,d,v,w,e in rows
    )+

    "\ndefault: begin end\n"
    "endcase end endmodule\n"
)

# ============================================================
# Reference keypairs
# ============================================================

lines=[str(len(cases))]

for pid,b,pklen,sk,pk in cases:
    lines.append(f"{pid} {b} {pklen}")
    lines+=list(f"{x:02x}" for x in sk+pk)

write(
    "tb/system/vectors/keygen.txt",
    "\n".join(lines)+"\n"
)

stats={
    "reference_revision":REV,
    "profiles":18,
    "keypairs":len(cases),

    "input_bytes":sum(
        x[1] for x in cases
    ),

    "output_bytes":sum(
        x[1]+x[2] for x in cases
    ),

    "metadata":rows
}

write(
    "tb/system/vectors/keygen_summary.json",
    json.dumps(stats,indent=2)+"\n"
)

# ============================================================
# Connect existing P5.2 system datapath
# ============================================================

header=read(
    "rtl/system/cross_system_datapath.v"
).split(
    "module cross_system_datapath (",1
)[1].split(");",1)[0]

portlist=[]

for item in header.split(","):

    match=re.fullmatch(
        r"\s*(input|output)\s+wire\s*"
        r"(\[\d+:\d+\])?\s*(\w+)\s*",
        item
    )

    assert match,item

    portlist.append(
        (match[1],match[2],match[3])
    )

body=read("scripts/keygen_top.vh")

map_to={
    "rst_n":"dp_rst_n",

    "raw_mode_shake256":"(seed_len!=32)",
    "raw_msg_len":"{8'd0,seed_len}",
    "raw_out_len":"{8'd0,both_seeds}",
    "raw_dsc":"dsc_sk",

    "sample_mode_shake256":"(seed_len!=32)",
    "sample_msg_len":"{8'd0,seed_len}",

    "vec_profile":"active_profile",
    "vec_field_sel":"2'd0",
    "vec_length":"8'd0"
}

connections=[]

for direction,width,name in portlist:

    if name in map_to:
        value=map_to[name]

    elif re.search(r"\b"+name+r"\b",body):
        value=name

    elif direction=="output":
        value=""

    else:
        w=int(width[1:].split(":")[0])+1 if width else 1
        value=f"{w}'d0"

    connections.append(
        f"    .{name}({value})"
    )

write(
    "rtl/system/cross_keygen.v",

    body+
    "\ncross_system_datapath u_datapath (\n"+

    ",\n".join(connections)+

    "\n);\nendmodule\n"
)

# ============================================================
# ModelSim source list
# ============================================================

src=[
    x for x in read(
        "tb/system/vector_datapath_sources.txt"
    ).splitlines()
    if x.startswith("rtl/")
]

src+= [
    "rtl/system/cross_keygen_profile.v",
    "rtl/system/cross_keygen.v"
]

write(
    "tb/system/keygen_sources.txt",
    "\n".join(
        src+["tb/system/tb_cross_keygen.sv"]
    )+"\n"
)

# ============================================================
# Quartus evaluation project
# ============================================================

name="cross_keygen_eval"

folder=f"quartus/system/{name}/"

qsf=read(
    "quartus/system/cross_system_datapath_eval/"
    "cross_system_datapath_eval.qsf"
)

qsf=qsf.replace(
    "TOP_LEVEL_ENTITY cross_system_datapath",
    "TOP_LEVEL_ENTITY cross_keygen"
).replace(
    "cross_system_datapath_eval.sdc",
    name+".sdc"
)

qsf="\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l
    and "VERILOG_FILE" not in l
)+"\n"

for s in src:
    qsf+=(
        'set_global_assignment '
        f'-name VERILOG_FILE "../../../{s}"\n'
    )

for pin,w in [
    ("rst_n",1),
    ("start",1),
    ("profile",5),
    ("in_data",8),
    ("in_valid",1),
    ("in_ready",1),
    ("out_data",8),
    ("out_valid",1),
    ("out_ready",1),
    ("out_is_pk",1),
    ("out_index",8),
    ("out_last",1),
    ("busy",1),
    ("done",1),
    ("error",1)
]:

    for p in (
        [pin] if w==1
        else [f"{pin}[{i}]" for i in range(w)]
    ):
        qsf+=(
            "set_instance_assignment "
            f"-name VIRTUAL_PIN ON -to {p}\n"
        )

write(folder+name+".qsf",qsf)

write(
    folder+name+".qpf",
    'QUARTUS_VERSION = "18.1"\n'
    f'PROJECT_REVISION = "{name}"\n'
)

write(
    folder+name+".sdc",
    "create_clock -name clk "
    "-period 20.000 [get_ports clk]\n"
    "derive_clock_uncertainty\n"
)

print(
    "PASS: 18/18 profiles, "
    "36 actual C-reference keypairs "
    "and independent Python keypairs"
)

print(
    "PASS: generated KeyGen RTL "
    "and evaluation project"
)

print({
    k:v for k,v in stats.items()
    if k!="metadata"
})
