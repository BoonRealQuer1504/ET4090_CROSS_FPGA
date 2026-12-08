import hashlib,json
from pathlib import Path
from gen_verify_reference import REV

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"
D=R/"tb/system/vectors"

def load(name):
    d=json.loads(
        (V/(name+"_summary.json")).read_text()
    )
    assert d["reference_revision"]==REV
    return d["jobs"]

ref=load("verify_reference")
pack=load("sign_pack")

for name in ("sign_init","sign_chall1","verify_unpack"):
    load(name)

assert len(ref)==len(pack)==36

dims=[
    (127,76,0),
    (187,111,0),
    (251,150,0),
    (55,36,25),
    (79,48,40),
    (106,69,48)
]

def unpack(raw,n,w,q):
    a=int.from_bytes(raw,"little")

    assert len(raw)==(n*w+7)//8
    assert not a>>(n*w)

    out=[
        (a>>(i*w))&((1<<w)-1)
        for i in range(n)
    ]

    assert all(x<q for x in out)
    return out

def packing(a,w):
    return sum(
        x<<(i*w) for i,x in enumerate(a)
    ).to_bytes((len(a)*w+7)//8,"little")

# =====================================================
# LOAD C-TRACED PUBLIC MATRICES
# =====================================================

mat=[]

with (D/"sign_init.txt").open() as f:

    assert int(next(f))==36

    for cid in range(36):

        pid,ni,no=map(int,next(f).split())
        assert pid==cid//2

        for _ in range(ni):
            next(f)

        W=[]
        Vm=[]

        for _ in range(no):

            kind,i,x=next(f).split()

            if kind in ("1","2"):

                dst=W if kind=="1" else Vm

                assert int(i)==len(dst)
                dst.append(int(x,16))

        mat.append((Vm,W))

# =====================================================
# LOAD C-TRACED ROUND COMMITMENTS
# =====================================================

cmts=[]

with (D/"sign_chall1.txt").open() as f:

    assert int(next(f))==36

    for cid in range(36):

        pid,ci,t,b,ml,ni,no=map(
            int,next(f).split()
        )

        assert cid==2*pid+ci

        for _ in range(no):
            next(f)

        data=[
            int(next(f),16) for _ in range(ni)
        ]

        nc=t*b//4

        c0=b"".join(
            x.to_bytes(4,"little")
            for x in data[:nc]
        )

        c1=bytes(data[nc:nc+t*b])

        assert len(c0)==len(c1)==t*b

        cmts.append((c0,c1))

# =====================================================
# VECTOR SERIALIZATION
# =====================================================

rows=[]
lines=[]

def rec(cid,rid,ctx,variant,alpha,inp,out,err=0):

    row=dict(
        case=cid,
        profile=cid//2,
        round=rid,
        context=ctx,
        variant=variant,
        alpha=alpha,
        inputs=len(inp),
        outputs=len(out),
        error=err
    )

    rows.append(row)
    lines.append(" ".join(map(str,row.values())))

    lines.append(
        " ".join(f"{x:03x}" for x in inp)
    )

    lines.extend(
        f"{kind} {i} {x:03x}"
        for kind,i,x in out
    )

# =====================================================
# HIDDEN ROUND RECONSTRUCTION
# =====================================================

for cid,(r,j) in enumerate(zip(ref,pack)):

    pid,ci=cid//2,cid%2

    assert (r["profile"],r["case"])==(pid,ci)
    assert (j["profile"],j["case"])==(pid,ci)

    t,w,b,pb,L,vp,path,proof=(
        j[x] for x in (
            "t","w","b","pb","L",
            "vp","path","proof"
        )
    )

    n,k,m=dims[pid//3]
    nc=n-k
    pg=pid>=9

    p,z,g,fw,ew=(
        (509,127,16,9,7)
        if pg else
        (127,7,2,7,3)
    )

    assert L==(m if pg else n)

    d=json.loads((
        V/f"sign_reference/profile_{pid:02d}/case_{ci}.json"
    ).read_text())

    pk,sig=[
        bytes.fromhex(d[x])
        for x in ("pk","signature")
    ]

    assert len(pk)==r["pk_bytes"]
    assert len(sig)==r["signature_bytes"]

    # Public syndrome.

    s=unpack(pk[b:],nc,fw,p)

    Vm,W=mat[cid]

    assert len(Vm)==k*nc
    assert len(W)==m*(n-m)

    assert all(0<=x<p for x in Vm)
    assert all(0<=x<z for x in W)

    # Public context transaction.

    rec(
        cid,0,1,0,0,
        Vm+W+list(pk[b:]),
        []
    )

    # Challenge 2.

    mask=bytes.fromhex(r["challenge2"])

    assert len(mask)==t
    assert set(mask)<={0,1}
    assert sum(mask)==w

    assert sig[2*b:3*b].hex()==r["digest_chall2"]

    ids=[
        i for i,v in enumerate(mask)
        if not v
    ]

    selected={
        ids[0],
        ids[len(ids)//2],
        ids[-1]
    }

    salt=sig[:b]

    co=3*b+path+proof
    ro=co+(t-w)*b

    assert ro+(t-w)*(pb+vp)==len(sig)

    c0ref,c1ref=cmts[cid]

    shake=(
        hashlib.shake_128
        if b==32 else
        hashlib.shake_256
    )

    neg=None

    for q,rid in enumerate(ids):

        if rid not in selected:
            continue

        off=ro+q*(pb+vp)

        py=sig[off:off+pb]
        pv=sig[off+pb:off+pb+vp]

        c1=sig[
            co+q*b:
            co+(q+1)*b
        ]

        assert c1==c1ref[rid*b:(rid+1)*b]

        # Decode y and restricted response.

        y=unpack(py,n,fw,p)
        e=unpack(pv,L,ew,z)

        # RSDPG expansion.

        if pg:

            e=[
                sum(
                    e[i]*W[i*(n-m)+h]
                    for i in range(m)
                )%z

                for h in range(n-m)

            ]+e

        a=r["challenge1"][rid]

        assert 0<a<p

        # Pointwise multiplication.

        yp=[
            pow(g,x,p)*v%p
            for x,v in zip(e,y)
        ]

        # Syndrome multiplication and subtraction.

        sp=[
            (
                yp[k+h]+sum(
                    yp[i]*Vm[i*nc+h]
                    for i in range(k)
                )-a*s[h]
            )%p

            for h in range(nc)
        ]

        # Reconstruct commitment_0.

        dsc=0x8000+2*t-1+rid

        msg=(
            packing(sp,fw)+
            pv+
            salt+
            dsc.to_bytes(2,"little")
        )

        c0=shake(msg).digest(b)

        assert c0==c0ref[rid*b:(rid+1)*b],(
            cid,rid,"C commitment_0 mismatch"
        )

        # Golden outputs:
        # y -> commitment_0 -> commitment_1.

        out=(
            [(0,i,x) for i,x in enumerate(y)]+
            [(2,i,x) for i,x in enumerate(c0)]+
            [(1,i,x) for i,x in enumerate(c1)]
        )

        rec(
            cid,rid,0,0,a,
            salt+py+pv+c1,out
        )

        # Negative transaction.
        # Incorrect first coefficient.
        # Stop stream at the rejected field.

        if ci==0:

            bad=(
                (
                    int.from_bytes(py,"little")
                    &~((1<<fw)-1)
                )|p
            ).to_bytes(pb,"little")

            neg=(
                cid,rid,0,1,a,
                salt+bad,[],1
            )

        else:

            bad=(
                (
                    int.from_bytes(pv,"little")
                    &~((1<<ew)-1)
                )|z
            ).to_bytes(vp,"little")

            neg=(
                cid,rid,0,2,a,
                salt+py+bad,[],1
            )

    assert neg is not None

    rec(*neg)

    print(
        f"PASS case={cid} profile={pid} "
        f"hidden rounds={sorted(selected)}",
        flush=True
    )

# =====================================================
# WRITE TEST VECTORS
# =====================================================

assert len(rows)==180
assert sum(x["context"] for x in rows)==36
assert sum(x["error"] for x in rows)==36

(D/"verify_round_hidden.txt").write_text(
    str(len(rows))+"\n"+"\n".join(lines)+"\n"
)

(V/"verify_round_hidden_summary.json").write_text(
    json.dumps(
        dict(reference_revision=REV,jobs=rows),
        indent=2
    )+"\n"
)

# =====================================================
# MODELSIM SOURCE LIST
# =====================================================

sources=[
    "rtl/keccak/cross_"+x+".v"
    for x in (
        "keccak_round",
        "keccak_f1600",
        "shake",
        "shake_dsc"
    )
]

sources+=["rtl/memory/cross_sdp_ram.v"]

sources+=[
    "rtl/arithmetic/cross_"+x+".v"
    for x in (
        "mod7",
        "mod127",
        "mod509",
        "arithmetic_unit",
        "arithmetic_unit_timing"
    )
]

sources+=[
    "rtl/system/cross_"+x+".v"
    for x in (
        "exp_lut",
        "vector_profile",
        "vector_engine",
        "keygen_profile",
        "sign_pack_profile",
        "verify_unpack",
        "verify_round_hidden"
    )
]

for s in sources:
    assert (R/s).is_file(),s

(R/"tb/system/verify_round_hidden_sources.txt").write_text(
    "\n".join(sources+[
        "tb/system/tb_cross_verify_round_hidden.sv"
    ])+"\n"
)

# =====================================================
# QUARTUS PROJECT GENERATION
# =====================================================

name="cross_verify_round_hidden_eval"

base=R/"quartus/system/cross_verify_round_open_eval"
out=base.parent/name

out.mkdir(parents=True,exist_ok=True)

qsf=[
    s.replace(
        "cross_verify_round_open",
        "cross_verify_round_hidden"
    )

    for s in (
        base/"cross_verify_round_open_eval.qsf"
    ).read_text().splitlines()

    if "VERILOG_FILE" not in s
    and "VIRTUAL_PIN" not in s
]

qsf += [
    f'set_global_assignment -name VERILOG_FILE "../../../{s}"'
    for s in sources
]

for pin,width in [
    ("rst_n",1),
    ("start",1),
    ("load_context",1),
    ("profile",5),
    ("round_index",10),
    ("alpha",9),
    ("in_data",9),
    ("in_valid",1),
    ("in_ready",1),
    ("out_kind",2),
    ("out_index",8),
    ("out_data",9),
    ("out_valid",1),
    ("out_ready",1),
    ("busy",1),
    ("done",1),
    ("error",1),
    ("context_valid",1)
]:

    pins=(
        [pin] if width==1 else
        [f"{pin}[{i}]" for i in range(width)]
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
    "PASS: 108 C-matched hidden rounds, "
    "36 contexts, 36 malformed responses"
)

print(
    "PASS: hidden round vectors and Quartus project generated"
)
