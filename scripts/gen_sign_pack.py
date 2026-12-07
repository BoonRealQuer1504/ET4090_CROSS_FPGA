import hashlib, json
from pathlib import Path

R=Path(__file__).resolve().parents[1]
REV="7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

def read(p):
    return (R/p).read_text(encoding="utf-8")

def write(p,s):
    p=R/p
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(s,encoding="utf-8")

def lines(p):
    return iter(read("tb/system/vectors/"+p+".txt").splitlines())

def pack(a,width):
    x=sum(v<<(i*width) for i,v in enumerate(a))
    return x.to_bytes((len(a)*width+7)//8,"little")

def sample(raw,count,z):
    width=(z-1).bit_length()
    x=int.from_bytes(raw,"little")
    left=len(raw)*8
    out=[]
    while len(out)<count:
        assert left>=width
        v=x&((1<<width)-1)
        x>>=width
        left-=width
        if v<z:
            out.append(v)
    return out

db=json.loads(read("tb/tree/vectors/tree_disclosure_reference.json"))
assert db["reference_revision"]==REV
assert len(db["profiles"])==18

for stage in ("sign_init","sign_round","sign_chall1",
              "sign_chall2","sign_disclosure"):
    meta=json.loads(read(
        "results/verification/"+stage+"_summary.json"))
    assert meta["reference_revision"]==REV

# P5.4.2: secret exponent vector and per-round seeds.

init={}
it=lines("sign_init")
assert int(next(it))==36

for cid in range(36):
    pid,ni,no=map(int,next(it).split())
    assert pid==cid//2

    for _ in range(ni):
        next(it)

    e=[]
    seeds=bytearray()

    for _ in range(no):
        k,j,x=next(it).split()

        if k=="3":
            e.append(int(x,16))

        if k=="5":
            seeds.extend(int(x,16).to_bytes(4,"little"))

    init[pid,cid%2]=(e,bytes(seeds))

# P5.4.3: three previously verified rounds.

rounds={}
it=lines("sign_round")
assert int(next(it))==36

for _ in range(36):
    pid,ci,t,n,k,m,b,nr=map(int,next(it).split())

    for _ in range(nr):
        rid,nn=map(int,next(it).split())
        short=[]
        v=[]
        c1=[]

        for _ in range(nn):
            k,j,x=next(it).split()
            x=int(x,16)

            if k=="0":
                short.append(x)

            if k==("3" if m else "4"):
                v.append(x)

            if k=="10":
                c1.append(x)

        rounds[pid,ci,rid]=(short,v,bytes(c1))

# P5.4.4: digest_cmt and commitment_1.

cmt={}
it=lines("sign_chall1")
assert int(next(it))==36

for _ in range(36):
    pid,ci,t,b,ml,ni,no=map(int,next(it).split())
    dc=[]

    for _ in range(no):
        k,j,x=next(it).split()
        if k=="2":
            dc.append(int(x,16))

    raw=[int(next(it),16) for _ in range(ni)]

    cmt[pid,ci]=(
        bytes(dc),
        bytes(raw[t*b//4:t*b//4+t*b])
    )

# P5.4.6: path and proof with zero padding.

disc={}
it=lines("sign_disclosure")
assert int(next(it))==36

for _ in range(36):
    pid,ci,t,b,w,cap,pc,qc,ns,nr,ni,no,npad,nx=map(
        int,next(it).split())

    for _ in range(ni+ns+nr):
        next(it)

    part=[bytearray(),bytearray()]

    for _ in range(no):
        k,node,j,x=next(it).split()
        part[int(k)].extend(int(x,16).to_bytes(4,"little"))

    assert [len(a) for a in part]==[cap*b//2,cap*b]
    assert not any(part[0][pc*b//2:])
    assert not any(part[1][qc*b:])

    disc[pid,ci]=(cap,*map(bytes,part))

# P5.4.5: packed y and Challenge 2.

jobs=[]
params=[]
path=R/"tb/system/vectors/sign_pack.txt"

with (R/"tb/system/vectors/sign_chall2.txt").open() as f, \
     path.open("w",encoding="ascii") as out:

    assert int(f.readline())==36
    out.write("36\n")

    for cid in range(36):

        pid,ci,t,n,b,w,pb=map(int,f.readline().split())
        assert cid==2*pid+ci

        d1,d2,c2=[
            bytes.fromhex(f.readline()) for _ in range(3)
        ]

        assert len(c2)==t
        assert set(c2)<={0,1}
        assert sum(c2)==w

        p=db["profiles"][pid]
        assert p["profile"]==pid

        pg=p["family"]=="RSDPG"
        width=7 if pg else 3
        z=127 if pg else 7

        e,seeds=init[pid,ci]
        L=len(e)
        S=b//2

        assert L==([25,40,48][(pid-9)//3] if pg else n)
        assert len(seeds)==t*S

        cap,pth,proof=disc[pid,ci]
        dc,c1=cmt[pid,ci]

        d=json.loads(read(
            f"results/verification/sign_reference/"
            f"profile_{pid:02d}/case_{ci}.json"
        ))

        salt=bytes.fromhex(d["rng_trace"]["sign"][1]["data"])
        golden=bytes.fromhex(d["signature"])

        assert len(salt)==len(dc)==len(d2)==b
        assert len(c1)==t*b

        prefix=salt+dc+d2+pth+proof

        shake=hashlib.shake_128 if b==32 else hashlib.shake_256
        budget=[90,134,179,43,68,85][pid//3]

        assert all(0<=x<z for x in e)

        resp1=bytearray()
        resp0=bytearray()
        body=bytearray()

        vp=(L*width+7)//8

        for i in range(t):

            int(f.readline(),16)

            ee=[]
            yy=[]

            for _ in range(n):
                a,y=f.readline().split()
                ee.append(int(a,16)&127)
                yy.append(int(y,16))

            py=bytes.fromhex(f.readline())

            assert len(py)==pb
            assert py==pack(yy,9 if pg else 7)

            seed=seeds[i*S:(i+1)*S]

            ep=sample(
                shake(
                    seed+salt+(2*t-1+i).to_bytes(2,"little")
                ).digest(budget),
                L,z
            )

            v=[(x-y)%z for x,y in zip(e,ep)]

            if not pg:
                assert ep==ee

            c=c1[i*b:(i+1)*b]

            if i in (0,t//2,t-1):
                assert rounds[pid,ci,i]==(ep,v,c)

            body.extend(py)
            body.extend(v)

            if c2[i]==0:
                resp1.extend(c)
                resp0.extend(py)
                resp0.extend(pack(v,width))

        expected=prefix+resp1+resp0

        assert expected==golden,(
            pid,ci,"full signature mismatch"
        )

        assert len(expected)==(
            3*b+cap*(S+b)+(t-w)*(b+pb+vp)
        )

        inp=c2+prefix+c1+body

        row=dict(
            profile=pid,
            case=ci,
            t=t,w=w,b=b,pb=pb,L=L,vp=vp,
            path=len(pth),
            proof=len(proof),
            inputs=len(inp),
            outputs=len(golden)
        )

        jobs.append(row)

        if ci==0:
            params.append((
                pid,t,w,b,pb,L,width,
                len(pth),len(proof),len(golden)
            ))

        out.write(
            f"{pid} {ci} {t} {w} {b} {pb} {vp} "
            f"{len(pth)} {len(proof)} "
            f"{len(inp)} {len(golden)}\n"
        )

        for seq in (inp,golden):
            for j in range(0,len(seq),64):
                out.write(
                    " ".join(f"{x:02x}" for x in seq[j:j+64])
                    +"\n"
                )

        print(
            f"PASS profile={pid:02d} case={ci} "
            f"T={t} W={w} responses={t-w} "
            f"signature={len(golden)}",
            flush=True
        )

    assert not f.read().strip()

meta=dict(
    reference_revision=REV,
    profiles=18,
    cases=36,
    jobs=jobs
)

for key in ("t","inputs","outputs"):
    meta[key]=sum(j[key] for j in jobs)

write(
    "results/verification/sign_pack_summary.json",
    json.dumps(meta,indent=2)+"\n"
)

# Generate profile ROM.

a=[
    "module cross_sign_pack_profile(input wire [4:0] profile,",
    "output reg [9:0] t,w, output reg [7:0] b,pb,L,",
    "output reg [3:0] vw,",
    "output reg [15:0] path_len,proof_len,",
    "output reg [16:0] sig_len);",
    "always @* begin t=0;w=0;b=0;pb=0;L=0;vw=0;",
    "path_len=0;proof_len=0;sig_len=0; case(profile)"
]

for pid,t,w,b,pb,L,vw,pl,ql,sl in params:
    a.append(
        f"5'd{pid}: begin t={t};w={w};b={b};"
        f"pb={pb};L={L};vw={vw};"
        f"path_len={pl};proof_len={ql};"
        f"sig_len={sl};end"
    )

a+=["default: begin end","endcase end endmodule"]

write(
    "rtl/system/cross_sign_pack_profile.v",
    "\n".join(a)+"\n"
)

# Generate ModelSim source list.

src=[
    "rtl/memory/cross_sdp_ram.v",
    "rtl/system/cross_sign_pack_profile.v",
    "rtl/system/cross_sign_pack.v"
]

write(
    "tb/system/sign_pack_sources.txt",
    "\n".join(src+["tb/system/tb_cross_sign_pack.sv"])+"\n"
)

# Generate Quartus evaluation project.

name="cross_sign_pack_eval"
folder=f"quartus/system/{name}/"

qsf=read(
    "quartus/system/cross_sign_disclosure_eval/"
    "cross_sign_disclosure_eval.qsf"
).replace("cross_sign_disclosure","cross_sign_pack")

qsf="\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l and "VERILOG_FILE" not in l
)+"\n"

for s in src:
    qsf+=f'set_global_assignment -name VERILOG_FILE "../../../{s}"\n'

for pin,width in [
    ("rst_n",1),("start",1),("profile",5),
    ("in_data",8),("in_valid",1),("in_ready",1),
    ("out_data",8),("out_kind",3),("out_index",17),
    ("out_valid",1),("out_ready",1),
    ("busy",1),("done",1),("error",1)
]:

    pins=[pin] if width==1 else [
        f"{pin}[{i}]" for i in range(width)
    ]

    for p in pins:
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

print("PASS: 36 byte-exact C reference signatures; 108 previous round cross-checks")
print("PASS:",{k:meta[k] for k in ("t","inputs","outputs")})
