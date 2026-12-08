import json
from pathlib import Path
from gen_verify_reference import REV

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"
D=R/"tb/system/vectors"

def load(name):
    d=json.loads((V/(name+"_summary.json")).read_text())
    assert d["reference_revision"]==REV
    return d["jobs"]

ref=load("verify_reference")
pack=load("sign_pack")

assert len(ref)==len(pack)==36

dims=[
    (127,76),(187,111),(251,150),
    (55,36),(79,48),(106,69)
]

def decode(raw,count,width,mod):
    x=int.from_bytes(raw,"little")

    assert len(raw)==(count*width+7)//8

    a=[
        (x>>(i*width))&((1<<width)-1)
        for i in range(count)
    ]

    assert all(v<mod for v in a), \
        "Noncanonical positive field"

    assert not x>>(count*width), \
        "Nonzero padding in positive field"

    return a

rows=[]
data=[]
seen=set()

def emit(cid,rid,kind,variant,raw,expected):
    err=int(variant!=0)

    row=dict(
        case=cid,
        profile=cid//2,
        round=rid,
        kind=kind,
        variant=variant,
        inputs=len(raw),
        outputs=len(expected),
        error=err
    )

    rows.append(row)

    data.append(" ".join(map(str,row.values())))
    data.append(" ".join(f"{x:02x}" for x in raw))
    data.append(" ".join(f"{x:03x}" for x in expected))

def field(cid,rid,kind,raw,n,width,mod,expected=None):

    a=decode(raw,n,width,mod)

    if expected is not None:
        assert a==expected,(cid,rid,kind)

    emit(cid,rid,kind,0,raw,a)

    key=(cid//2,kind)

    if key in seen:
        return

    seen.add(key)

    # Negative case 1:
    # First coefficient equals the modulus.

    mask=(1<<width)-1
    x=int.from_bytes(raw,"little")

    bad=((x&~mask)|mod).to_bytes(
        len(raw),"little"
    )

    emit(cid,rid,kind,1,bad,[])

    # Negative case 2:
    # Nonzero unused padding bit.

    if n*width%8:

        bad=(x|(1<<(n*width))).to_bytes(
            len(raw),"little"
        )

        emit(cid,rid,kind,2,bad,[])

with (D/"sign_pack.txt").open() as f:

    words=(x for line in f for x in line.split())

    assert int(next(words))==36

    for cid,(r,j) in enumerate(zip(ref,pack)):

        pid,ci,t,w,b,pb,vp,path,proof,ni,no=[
            int(next(words)) for _ in range(11)
        ]

        assert cid==pid*2+ci

        assert (
            pid,ci,t,w,b,pb,vp,path,proof,ni,no
        )==tuple(j[k] for k in (
            "profile","case","t","w","b","pb",
            "vp","path","proof","inputs","outputs"
        ))

        assert (r["profile"],r["case"])==(pid,ci)

        src=bytes(
            int(next(words),16) for _ in range(ni)
        )

        sig=bytes(
            int(next(words),16) for _ in range(no)
        )

        d=json.loads((
            V/f"sign_reference/profile_{pid:02d}/case_{ci}.json"
        ).read_text())

        pk=bytes.fromhex(d["pk"])

        assert sig==bytes.fromhex(d["signature"])

        assert len(pk)==r["pk_bytes"]
        assert len(sig)==r["signature_bytes"]

        bits=bytes.fromhex(r["challenge2"])

        assert len(bits)==t
        assert set(bits)<={0,1}
        assert sum(bits)==w
        assert src[:t]==bits

        n,k=dims[pid//3]
        L=j["L"]

        fw,p,ew,z=(
            (9,509,7,127)
            if pid>=9 else
            (7,127,3,7)
        )

        # Public key syndrome.

        field(cid,0,2,pk[b:],n-k,fw,p)

        # Select three hidden rounds.

        hidden=[
            i for i,bit in enumerate(bits)
            if bit==0
        ]

        selected={
            hidden[0],
            hidden[len(hidden)//2],
            hidden[-1]
        }

        body=t+3*b+path+proof+t*b
        resp=3*b+path+proof+(t-w)*b

        assert len(src)==body+t*(pb+L)
        assert len(sig)==resp+(t-w)*(pb+vp)

        for q,rid in enumerate(hidden):

            if rid not in selected:
                continue

            off=resp+q*(pb+vp)
            a=body+rid*(pb+L)

            py=sig[off:off+pb]

            assert py==src[a:a+pb]

            field(
                cid,rid,0,py,n,fw,p
            )

            field(
                cid,rid,1,
                sig[off+pb:off+pb+vp],
                L,ew,z,
                list(src[a+pb:a+pb+L])
            )

        print(
            f"PASS case={cid} profile={pid} "
            f"hidden rounds={sorted(selected)}"
        )

    assert next(words,None) is None

positive=sum(not j["error"] for j in rows)
negative=len(rows)-positive

assert positive==36+2*108
assert len(seen)==54

(D/"verify_unpack.txt").write_text(
    str(len(rows))+"\n"+"\n".join(data)+"\n"
)

(V/"verify_unpack_summary.json").write_text(
    json.dumps(dict(
        reference_revision=REV,
        positive=positive,
        negative=negative,
        jobs=rows
    ),indent=2)+"\n"
)

# ModelSim source list.

sources=["rtl/memory/cross_sdp_ram.v"]+[
    f"rtl/system/{x}.v" for x in (
        "cross_vector_profile",
        "cross_sign_pack_profile",
        "cross_keygen_profile",
        "cross_verify_unpack"
    )
]

for s in sources:
    assert (R/s).is_file(),s

(R/"tb/system/verify_unpack_sources.txt").write_text(
    "\n".join(sources+[
        "tb/system/tb_cross_verify_unpack.sv"
    ])+"\n"
)

# Quartus standalone evaluation project.

name="cross_verify_unpack_eval"
out=R/"quartus/system"/name

out.mkdir(parents=True,exist_ok=True)

qsf=[
    'set_global_assignment -name FAMILY "Cyclone IV E"',
    'set_global_assignment -name DEVICE EP4CE115F29C7',
    'set_global_assignment -name TOP_LEVEL_ENTITY cross_verify_unpack',
    'set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files',
    'set_location_assignment PIN_Y2 -to clk',
    'set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk',
    f'set_global_assignment -name SDC_FILE {name}.sdc'
]

qsf += [
    f'set_global_assignment -name VERILOG_FILE "../../../{s}"'
    for s in sources
]

for pin,w in [
    ("rst_n",1),("start",1),
    ("profile",5),("field_kind",2),
    ("in_data",8),("in_valid",1),
    ("in_ready",1),("out_data",9),
    ("out_index",8),("out_valid",1),
    ("out_ready",1),("busy",1),
    ("done",1),("error",1)
]:

    pins=(
        [pin] if w==1 else
        [f"{pin}[{i}]" for i in range(w)]
    )

    for p in pins:
        qsf.append(
            f"set_instance_assignment -name VIRTUAL_PIN ON -to {p}"
        )

(out/(name+".qsf")).write_text(
    "\n".join(qsf)+"\n"
)

(out/(name+".qpf")).write_text(
    f'QUARTUS_VERSION = "18.1"\n'
    f'PROJECT_REVISION = "{name}"\n'
)

(out/(name+".sdc")).write_text(
    "create_clock -name clk -period 20.000 [get_ports clk]\n"
    "derive_clock_uncertainty\n"
)

print(
    f"PASS: {positive} canonical fields, "
    f"{negative} malformed fields; "
    "Quartus project generated"
)
