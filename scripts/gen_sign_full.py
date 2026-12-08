import json,re
from pathlib import Path
R=Path(__file__).resolve().parents[1]
REV="7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

def read(p):
    return (R/p).read_text(encoding="utf-8")

def write(p,s):
    p=R/p
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(s,encoding="utf-8")

def ports(s,module):
    h=s.split("module "+module,1)[1].split("(",1)[1].split(");",1)[0]
    return {
        m[3]:(m[1],m[2] or "")
        for x in h.split(",")
        for m in [
            re.fullmatch(
                r"\s*(input|output)\s+wire\s*(\[[^\]]+\])?\s*(\w+)\s*",x
            )
        ]
    }

dp=read("rtl/system/cross_system_datapath.v")
bus=ports(dp,"cross_system_datapath")

def conns(s,instance):
    return dict(re.findall(
        r"\.(\w+)\s*\((.*?)\)\s*(?:,|$)",
        s.split(instance+" (",1)[1].split(");",1)[0],
        re.S
    ))

all_maps=[]
labels=["init","round","chall1","disclosure"]

for name in labels:
    old="cross_sign_"+name
    s=read(f"rtl/system/{old}.v")

    if name!="disclosure":
        instance="cross_system_datapath u_datapath"
        d=conns(s,instance)
        assert set(d)==set(bus),(name,set(bus)-set(d))
    else:
        instance="cross_tree_unit_client u_tree"
        a=conns(s,instance)
        d={k:v for k,v in a.items() if k in bus}
        d["request_owner"]="2'd2"
        d["tree_request_owner"]=a["request_owner"]
        d["tree_resource_owner"]=a["resource_owner"]
        d["locked"]=a["locked"]
        d["resource_owner"]=""

    m={}
    extra=[]
    assigns=[]

    for k,(direction,width) in bus.items():
        if k=="clk":
            continue
        v=d.get(k,"")
        if not v:
            continue

        pin="bus_"+k
        extra.append(
            f"{'output' if direction=='input' else 'input'} wire {width} {pin}"
        )
        assigns.append(
            f"assign {pin}={v};" if direction=="input"
            else f"assign {v}={pin};"
        )
        m[k]=pin

    body=s.split(instance+" (",1)[0]
    body=body.replace(
        "module "+old+"(","module "+old+"_client("
    ).replace(
        "module "+old+" (","module "+old+"_client ("
    )

    i=body.index(");")
    body=body[:i]+",\n"+",\n".join(extra)+body[i:]

    write(
        f"rtl/system/{old}_client.v",
        body+"\n"+"\n".join(assigns)+"\nendmodule\n"
    )
    all_maps.append(m)

common={"clk":"clk","rst_n":"core_rst_n"}
wires=[]
instances=[]

for k,(direction,width) in bus.items():
    if k not in common:
        wires.append(f"wire {width} dp_{k};")

    for name,m in zip(labels,all_maps):
        if k in m and direction=="input":
            wires.append(f"wire {width} {name}_dp_{k};")

    if k=="clk":
        continue

    if direction=="input":
        terms=[
            f"(owner==2'd{i}) ? {name}_dp_{k} : "
            for i,(name,m) in enumerate(zip(labels,all_maps))
            if k in m
        ]
        default="core_rst_n" if k=="rst_n" else "0"
        dest="shared_rst_n" if k=="rst_n" else "dp_"+k

        if k=="rst_n":
            wires.append("wire shared_rst_n;")

        wires.append(
            "assign "+dest+"="+ "".join(terms)+default+";"
        )

for name,m in zip(labels,all_maps):
    old="cross_sign_"+name

    mapping=dict(
        clk="clk",
        rst_n="core_rst_n",
        start=f"{name}_start",
        profile="active_profile",
        in_data="feed_data"+(
            "[7:0]" if name=="init"
            else "[8:0]" if name=="round"
            else ""
        ),
        in_valid=f"{name}_iv",
        in_ready=f"{name}_ir",
        out_data=f"{name}_od",
        out_kind=f"{name}_ok",
        out_index=f"{name}_oi",
        out_valid=f"{name}_ov",
        out_ready=f"{name}_or",
        busy="",
        done=f"{name}_done",
        error=f"{name}_error"
    )

    if name=="round":
        mapping.update(
            load_context="stage==CTX",
            round_index="round_id",
            context_valid="round_context"
        )

    if name=="chall1":
        mapping["message_len"]="active_message_len"

    for k,pin in m.items():
        mapping[pin]=(
            f"{name}_dp_{k}"
            if bus[k][0]=="input"
            else "dp_"+k
        )

    instances.append(
        f"{old}_client u_{name}(\n"+
        ",\n".join(f".{k}({v})" for k,v in mapping.items())+
        "\n);"
    )

instances.append(
    "cross_system_datapath u_shared(\n"+
    ",\n".join(
        f".{k}({"clk" if k=='clk' else "shared_rst_n" if k=='rst_n' else "dp_"+k})"
        for k in bus
    )+"\n);"
)

write(
    "rtl/system/cross_sign_full_shared.vh",
    "\n".join(wires+instances)+"\n"
)

# Golden vectors: external inputs and final C signature only.
pack=json.loads(read("results/verification/sign_pack_summary.json"))
assert pack["reference_revision"]==REV
assert len(pack["jobs"])==36

jobs=[]

with (R/"tb/system/vectors/sign_full.txt").open(
    "w",encoding="ascii"
) as f:
    f.write("36\n")

    for pid in range(18):
        for ci in range(2):
            d=json.loads(read(
                f"results/verification/sign_reference/profile_{pid:02d}/case_{ci}.json"
            ))

            sk=bytes.fromhex(d["sk"])
            root,salt=[
                bytes.fromhex(x["data"])
                for x in d["rng_trace"]["sign"]
            ]
            msg=bytes.fromhex(d["message"])
            sig=bytes.fromhex(d["signature"])

            prior=pack["jobs"][2*pid+ci]

            assert (
                prior["profile"],prior["case"],prior["outputs"]
            )==(pid,ci,len(sig))

            assert len(sk)==len(salt)==prior["b"]
            assert len(root)*2==prior["b"]
            assert len(msg)<=65533

            inp=sk+root+salt+msg

            f.write(
                f"{pid} {ci} {len(msg)} {len(inp)} {len(sig)}\n"
            )

            for seq in (inp,sig):
                for j in range(0,len(seq),64):
                    f.write(
                        " ".join(f"{x:02x}" for x in seq[j:j+64])+"\n"
                    )

            jobs.append(dict(
                profile=pid,
                case=ci,
                message_bytes=len(msg),
                inputs=len(inp),
                outputs=len(sig)
            ))

write(
    "results/verification/sign_full_summary.json",
    json.dumps(dict(
        reference_revision=REV,
        profiles=18,
        cases=36,
        jobs=jobs
    ),indent=2)+"\n"
)

src=[]

for stage in (
    "sign_init","sign_round","sign_chall1",
    "sign_chall2","sign_disclosure","sign_pack"
):
    for p in read(f"tb/system/{stage}_sources.txt").splitlines():
        if (
            p.startswith("rtl/")
            and not p.endswith(tuple(
                f"cross_sign_{n}.v" for n in labels
            ))
            and p not in src
        ):
            src.append(p)

src += [
    f"rtl/system/cross_sign_{n}_client.v"
    for n in labels
]
src += ["rtl/system/cross_sign_full.v"]

write(
    "tb/system/sign_full_sources.txt",
    "\n".join(src+["tb/system/tb_cross_sign_full.sv"])+"\n"
)

name="cross_sign_full_eval"
folder=f"quartus/system/{name}/"

qsf=read(
    "quartus/system/cross_sign_pack_eval/cross_sign_pack_eval.qsf"
).replace("cross_sign_pack","cross_sign_full")

qsf="\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l and "VERILOG_FILE" not in l
)+"\n"

for p in src:
    qsf+=f'set_global_assignment -name VERILOG_FILE "../../../{p}"\n'

qsf+='set_global_assignment -name SEARCH_PATH "../../../rtl/system"\n'

for pin,width in [
    ("rst_n",1),("start",1),("profile",5),
    ("message_len",16),("in_data",8),
    ("in_valid",1),("in_ready",1),
    ("out_data",8),("out_kind",3),("out_index",17),
    ("out_valid",1),("out_ready",1),
    ("busy",1),("done",1),("error",1),
    ("mem_valid",1),("mem_ready",1),("mem_addr",19),
    ("mem_wdata",32),("mem_wstrb",4),
    ("mem_rvalid",1),("mem_rready",1),("mem_rdata",32)
]:
    for p in (
        [pin] if width==1
        else [f"{pin}[{i}]" for i in range(width)]
    ):
        qsf+=f"set_instance_assignment -name VIRTUAL_PIN ON -to {p}\n"

write(folder+name+".qsf",qsf)
write(
    folder+name+".qpf",
    f'QUARTUS_VERSION = "18.1"\nPROJECT_REVISION = "{name}"\n'
)
write(
    folder+name+".sdc",
    "create_clock -name clk -period 20.000 [get_ports clk]\n"
    "derive_clock_uncertainty\n"
)

print("PASS: shared datapath clients and 36 end-to-end C-reference vectors generated")
