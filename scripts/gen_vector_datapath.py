from pathlib import Path
import json, random, re

ROOT = Path(__file__).resolve().parents[1]

def read(p):
    return (ROOT/p).read_text(encoding="utf-8")

def write(p,s):
    p=ROOT/p
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(s,encoding="utf-8")

revision="7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

ref=json.loads(
    read("tb/sampling/vectors/cross_reference_vectors.json")
)

tree=json.loads(
    read("tb/tree/vectors/seed_tree_reference.json")
)

assert ref["reference_revision"]==tree["reference_revision"]==revision

dims=[
    (127,76,0),
    (187,111,0),
    (251,150,0),
    (55,36,25),
    (79,48,40),
    (106,69,48)
]

profiles=tree["profiles"]
assert len(profiles)==18

cfg=[
    "module cross_vector_profile(input wire [4:0] profile,",
    "output reg valid, pg, output reg [7:0] n,k,m,",
    "output reg [14:0] v_words,w_words);",
    "always @* begin valid=1; pg=0; n=0; k=0; m=0; v_words=0; w_words=0;",
    "case(profile)"
]

lut=[
    "module cross_exp_lut(input wire pg, input wire [6:0] exponent,",
    "output reg [8:0] value);",
    "always @* begin value=0; case ({pg,exponent})"
]

for pg,g,p,z in [(0,2,127,7),(1,16,509,127)]:

    assert pow(g,z,p)==1

    assert len({
        pow(g,a,p) for a in range(z)
    })==z

    for a in range(z):
        lut.append(
            f"8'd{128*pg+a}: value=9'd{pow(g,a,p)};"
        )

lut += ["default: value=0; endcase end endmodule"]

write(
    "rtl/system/cross_exp_lut.v",
    "\n".join(lut)+"\n"
)

jobs=[]

def job(pid,cmd,field,length,pairs,expected,chain=0):
    pairs=list(pairs)
    expected=list(expected)

    jobs.append((
        [
            pid,cmd,field,length,
            len(pairs),len(expected),chain
        ],
        pairs,expected
    ))

for pid,prof in enumerate(profiles):

    pg=pid>=9
    n,k,m=dims[pid//3]

    p,z=(509,127) if pg else (127,7)
    fp,fz=(2,1) if pg else (1,0)

    assert prof["profile"]==pid

    assert prof["family"]==(
        "RSDPG" if pg else "RSDP"
    )

    assert prof["category"]==[1,3,5][pid//3%3]

    cases=[
        r for r in ref["records"]
        if (r["p"],r["z"],r["n"],r["t"],r["zlen"])
        == (p,z,n,prof["t"],m if pg else n)
    ]

    assert sorted(r["case"] for r in cases)==[0,1]

    cfg.append(
        f"5'd{pid}: begin pg={int(pg)}; "
        f"n={n}; k={k}; m={m}; "
        f"v_words={k*(n-k)}; "
        f"w_words={m*(n-m)}; end"
    )

    rng=random.Random(520000+pid)

    V=[
        [rng.randrange(p) for _ in range(n-k)]
        for _ in range(k)
    ]

    W=[
        [rng.randrange(z) for _ in range(n-m)]
        for _ in range(m)
    ]

    job(
        pid,0,fp,0,
        ((a,0) for row in V for a in row),
        []
    )

    if pg:
        job(
            pid,1,fz,0,
            ((a,0) for row in W for a in row),
            []
        )

    # Independent full systematic matrices.
    H=V+[
        [int(i==j) for j in range(n-k)]
        for i in range(n-k)
    ]

    M=[
        row+[int(i==j) for j in range(m)]
        for i,row in enumerate(W)
    ]

    for r in sorted(cases,key=lambda x:x["case"]):

        e=r["fz"]

        if pg:
            e_full=[
                sum(a*b for a,b in zip(e,col))%z
                for col in zip(*M)
            ]

            job(
                pid,3,fz,0,
                ((a,0) for a in e),
                e_full
            )

        else:
            e_full=e

        values=[
            pow(16 if pg else 2,a,p)
            for a in e_full
        ]

        job(
            pid,4,fz,0,
            ((a,0) for a in e_full),
            values,int(pg)
        )

        s=[
            sum(a*b for a,b in zip(values,col))%p
            for col in zip(*H)
        ]

        job(
            pid,2,fp,0,
            ((a,0) for a in values),
            s,1
        )

    print(
        f"PASS profile={pid:02d} "
        f"n={n} k={k} m={m} two arithmetic chains"
    )

cfg+=["default: valid=0; endcase end endmodule"]

write(
    "rtl/system/cross_vector_profile.v",
    "\n".join(cfg)+"\n"
)

for field,q in enumerate((7,127,509)):

    rng=random.Random(520100+q)

    pairs=[
        (0,0),
        (q-1,q-1),
        (0,q-1),
        (q-1,0)
    ]+[
        (rng.randrange(q),rng.randrange(q))
        for _ in range(247)
    ]

    for cmd,fn in [
        (5,lambda a,b:a+b),
        (6,lambda a,b:a-b),
        (7,lambda a,b:a*b)
    ]:
        job(
            0,cmd,field,len(pairs),pairs,
            [fn(a,b)%q for a,b in pairs]
        )

lines=[str(len(jobs))]

for h,pairs,expected in jobs:

    lines.append(" ".join(map(str,h)))
    lines.extend(f"{a} {b}" for a,b in pairs)
    lines.extend(map(str,expected))

write(
    "tb/system/vectors/vector_datapath.txt",
    "\n".join(lines)+"\n"
)

stats={
    "jobs":len(jobs),
    "inputs":sum(h[4] for h,_,_ in jobs),
    "outputs":sum(h[5] for h,_,_ in jobs),
    "chains":sum(h[6] for h,_,_ in jobs)
}

write(
    "tb/system/vectors/vector_datapath_summary.json",
    json.dumps(stats,indent=2)+"\n"
)

print("PASS: 18/18 profile dimensions and Python arithmetic vectors")
print(stats)

# Generate the integrated wrapper.
# Keep all non-arithmetic ports of P5.1.

core=read("rtl/system/cross_system_core.v")

header=core.split(
    "module cross_system_core (",1
)[1].split(");",1)[0]

ports=[]

for item in header.split(","):

    match=re.fullmatch(
        r"\s*(input|output)\s+wire\s*(\[\d+:\d+\])?\s*(\w+)\s*",
        item
    )

    assert match,item

    ports.append((
        match[1],match[2] or "",match[3]
    ))

assert len(ports)>100

base=[
    x for x in ports
    if not x[2].startswith("arith_")
]

arith=[
    x for x in ports
    if x[2].startswith("arith_")
]

assert {x[2] for x in arith}=={
    "arith_field_sel",
    "arith_opcode",
    "arith_a",
    "arith_b",
    "arith_result",
    "arith_valid"
}

vec_spec="""input 1 start
input 3 cmd
input 5 profile
input 2 field_sel
input 8 length
input 9 in_a
input 9 in_b
input 1 in_valid
output 1 in_ready
output 9 out_data
output 8 out_index
output 1 out_valid
input 1 out_ready
output 1 busy
output 1 done
output 1 error
output 1 v_loaded
output 1 w_loaded"""

vec=[]

for line in vec_spec.splitlines():

    direction,width,name=line.split()
    width=int(width)

    vec.append((
        direction,
        f"[{width-1}:0]" if width>1 else "",
        "vec_"+name
    ))

all_ports=base+vec

out=[
    "module cross_system_datapath (",

    ",\n".join(
        f"    {d} wire {w} {n}"
        for d,w,n in all_ports
    ),

    ");"
]

out.extend(
    f"wire {w} {n};" for _,w,n in arith
)

out += [
    "cross_system_core u_core (",

    ",\n".join(
        f"    .{n}({n})" for _,_,n in ports
    ),

    ");",

    "cross_vector_engine u_vector (",

    ",\n".join(
        ["    .clk(clk)", "    .rst_n(rst_n)"]+

        [f"    .{n[4:]}({n})" for _,_,n in vec]+

        [f"    .{n}({s})" for n,s in [
            ("arith_field","arith_field_sel"),
            ("arith_op","arith_opcode"),
            ("arith_a","arith_a"),
            ("arith_b","arith_b"),
            ("arith_result","arith_result"),
            ("arith_valid","arith_valid")
        ]]
    ),

    ");",
    "endmodule"
]

write(
    "rtl/system/cross_system_datapath.v",
    "\n".join(out)+"\n"
)

# Testbench connections.
# Unused P5.1 clients remain inactive.

connections=[]

for d,w,n in all_ports:

    if n in ("clk","rst_n") or n.startswith("vec_"):
        val=n

    elif d=="output":
        val=""

    else:
        val=f"{int(w[1:].split(':')[0])+1 if w else 1}'d0"

    connections.append(
        f"    .{n}({val})"
    )

write(
    "tb/system/vector_datapath_dut.svh",
    "cross_system_datapath dut (\n" +
    ",\n".join(connections) +
    "\n);\n"
)

src=[
    x for x in read(
        "tb/system/system_core_sources.txt"
    ).splitlines()
    if x.startswith("rtl/")
]

src+=["rtl/system/"+n+".v" for n in (
    "cross_vector_profile",
    "cross_exp_lut",
    "cross_vector_engine",
    "cross_system_datapath"
)]

write(
    "tb/system/vector_datapath_sources.txt",
    "\n".join(
        src+["tb/system/tb_cross_vector_datapath.sv"]
    )+"\n"
)

# Quartus evaluation project.

name="cross_system_datapath_eval"
folder=f"quartus/system/{name}/"

qsf=read(
    "quartus/system/cross_system_core_eval/"
    "cross_system_core_eval.qsf"
)

qsf=qsf.replace(
    "TOP_LEVEL_ENTITY cross_system_core",
    "TOP_LEVEL_ENTITY cross_system_datapath"
).replace(
    "cross_system_core_eval.sdc",
    name+".sdc"
)

qsf="\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l
    and "VERILOG_FILE" not in l
)+"\n"

for s in src:
    qsf+=(
        f'set_global_assignment -name '
        f'VERILOG_FILE "../../../{s}"\n'
    )

for _,w,n in all_ports:

    if n=="clk":
        continue

    names=[
        f"{n}[{i}]"
        for i in range(int(w[1:].split(":")[0])+1)
    ] if w else [n]

    for pin in names:
        qsf+=(
            f"set_instance_assignment -name "
            f"VIRTUAL_PIN ON -to {pin}\n"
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

print("PASS: generated system wrapper, one existing arithmetic pipeline, Quartus project")
