import hashlib,json,re,subprocess,sys,tempfile
from pathlib import Path

R=Path(__file__).resolve().parents[1]
REF=Path(sys.argv[1]).resolve()
REV="7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

def read(p):
    return (R/p).read_text(encoding="utf-8")

def write(p,s):
    p=R/p
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(s,encoding="utf-8")

def run(cmd,data=None):
    p=subprocess.run(list(map(str,cmd)),input=data,text=True,
                     capture_output=True,timeout=300)
    if p.returncode:
        raise RuntimeError(f"{cmd}\n{p.stdout}\n{p.stderr}")
    return p.stdout

assert run(["git","-C",REF,"rev-parse","HEAD"]).strip()==REV
assert not run(["git","-C",REF,"status","--porcelain","--untracked-files=no",
                "--","Reference_Implementation"]).strip()

base=REF/"Reference_Implementation"
profiles=json.loads(
    read("tb/tree/vectors/seed_tree_reference.json")
)["profiles"]

source=(base/"lib/CROSS.c").read_text(encoding="utf-8")

anchor="expand_digest_to_fixed_weight(chall_2,sig->digest_chall_2);"
assert source.count(anchor)==2

trace=r'''
    printf("PARAM %u %u %u\n",(unsigned)W,
        (unsigned)ROUND_UP(BITS_CWSTR_RNG,8)/8,
        (unsigned)DENSELY_PACKED_FP_VEC_SIZE);
    printf("A "); for(unsigned i=0;i<T;i++) printf("%04x",(unsigned)chall_1[i]); puts("");
    printf("E "); for(unsigned i=0;i<T;i++) for(unsigned j=0;j<N;j++) printf("%04x",(unsigned)e_bar_prime[i][j]); puts("");
    printf("U "); for(unsigned i=0;i<T;i++) for(unsigned j=0;j<N;j++) printf("%04x",(unsigned)u_prime[i][j]); puts("");
    printf("Y "); for(unsigned i=0;i<T;i++) for(unsigned j=0;j<N;j++) printf("%04x",(unsigned)y[i][j]); puts("");
    printf("PACK "); for(size_t j=0;j<T*DENSELY_PACKED_FP_VEC_SIZE;j++) printf("%02x",y_digest_chall_1[j]); puts("");
    printf("D1 "); for(unsigned j=0;j<HASH_DIGEST_LENGTH;j++) printf("%02x",digest_chall_1[j]); puts("");
    printf("D2 "); for(unsigned j=0;j<HASH_DIGEST_LENGTH;j++) printf("%02x",sig->digest_chall_2[j]); puts("");
    printf("C2 "); for(unsigned j=0;j<T;j++) printf("%02x",chall_2[j]); puts("");
'''

source=source.replace(anchor,anchor+"\n"+trace,1)

# P5.4.3: sampled e' and u'.
prev={}
it=iter(read("tb/system/vectors/sign_round.txt").splitlines())
assert int(next(it))==36

for _ in range(36):
    pid,ci,t,n,k,m,b,nr=map(int,next(it).split())
    for _ in range(nr):
        rid,count=map(int,next(it).split())
        ee=[]; uu=[]
        for _ in range(count):
            kind,idx,v=next(it).split()
            kind,idx,v=int(kind),int(idx),int(v,16)
            target=ee if kind==(2 if m else 0) else uu if kind==1 else None
            if target is not None:
                assert idx==len(target)
                target.append(v)
        assert len(ee)==len(uu)==n
        prev[pid,ci,rid]=(ee,uu)

# P5.4.4: digest_chall_1 and alpha.
prior={}
it=iter(read("tb/system/vectors/sign_chall1.txt").splitlines())
assert int(next(it))==36

for _ in range(36):
    pid,ci,t,b,ml,ni,no=map(int,next(it).split())
    dh=[]; aa=[]
    for _ in range(no):
        kind,idx,v=next(it).split()
        kind,idx,v=int(kind),int(idx),int(v,16)
        a=dh if kind==4 else aa if kind==5 else None
        if a is not None:
            assert idx==len(a)
            a.append(v)
    assert len(dh)==b and len(aa)==t
    prior[pid,ci]=(bytes(dh),aa)
    for _ in range(ni):
        next(it)

def vals(x):
    return [int(x[i:i+4],16) for i in range(0,len(x),4)]

def pack(v,width):
    x=sum(y<<(i*width) for i,y in enumerate(v))
    return x.to_bytes((len(v)*width+7)//8,"little")

def fixed_weight(shake,d,t,w,budget):
    rng=int.from_bytes(
        shake(d+(3*t).to_bytes(2,"little")).digest(budget),
        "little"
    )
    remaining=8*budget
    bits=[1]*w+[0]*(t-w)

    for i in range(t-1):
        width=(t-i-1).bit_length()
        while True:
            assert remaining>=width
            j=rng&((1<<width)-1)
            rng>>=width
            remaining-=width
            if j<t-i:
                break
        bits[i],bits[i+j]=bits[i+j],bits[i]

    return bits

jobs=[]
rows=[]
vec=R/"tb/system/vectors/sign_chall2.txt"
vec.parent.mkdir(parents=True,exist_ok=True)

with tempfile.TemporaryDirectory() as td, vec.open("w",encoding="ascii") as f:
    td=Path(td)
    (td/"CROSS_round_trace.c").write_text(source,encoding="utf-8")
    f.write("36\n")

    for pid,prof in enumerate(profiles):
        exe=td/f"chall2_{pid}.exe"

        cmd=[
            "gcc","-std=c11","-O2",
            f'-D{prof["family"]}=1',
            f'-DCATEGORY_{prof["category"]}=1',
            f'-D{prof["mode"]}=1',
            "-I",base/"include",
            "-I",base/"lib",
            "-I",td,
            R/"scripts/cross_sign_round_probe.c"
        ]

        if prof["mode"]=="SPEED":
            cmd+=["-DNO_TREES=1"]

        cmd += [
            base/"lib"/s for s in (
                "csprng_hash.c","pack_unpack.c",
                "fips202.c","keccakf1600.c",
                "seedtree.c","merkle.c"
            )
        ]

        run(cmd+["-o",exe])

        for ci in range(2):
            d=json.loads(read(
                f"results/verification/sign_reference/profile_{pid:02d}/case_{ci}.json"
            ))

            sk=bytes.fromhex(d["sk"])
            msg=bytes.fromhex(d["message"])

            root,salt=[
                bytes.fromhex(x["data"])
                for x in d["rng_trace"]["sign"]
            ]

            lines=run(
                [exe],
                f"{len(msg)}\n"+(sk+root+salt+msg).hex()+"\n"
            ).splitlines()

            assert lines[0].startswith("META ")
            assert lines[-1].startswith("SIG ")

            t,n,k,b,ub,m,eb=map(int,lines[0].split()[1:])

            q=dict(x.split(" ",1) for x in lines[1:-1])
            assert set(q)=={"PARAM","A","E","U","Y","PACK","D1","D2","C2"}

            w,budget,pb=map(int,q["PARAM"].split())

            a,e,u,y=map(vals,(q["A"],q["E"],q["U"],q["Y"]))

            packed,d1,d2,c2=[
                bytes.fromhex(q[s])
                for s in ("PACK","D1","D2","C2")
            ]

            p,z,g,width=(509,127,16,9) if m else (127,7,2,7)

            assert t==prof["t"] and len(a)==len(c2)==t
            assert len(e)==len(u)==len(y)==t*n
            assert len(d1)==len(d2)==b
            assert len(packed)==t*pb
            assert pb==(n*width+7)//8

            assert all(0<v<p for v in a)
            assert all(0<=v<z for v in e)
            assert all(0<=v<p for v in u)

            assert prior[pid,ci]==(d1,a)

            sig=bytes.fromhex(lines[-1][4:])
            assert sig==bytes.fromhex(d["signature"])
            assert sig[2*b:3*b]==d2

            for rid in (0,t//2,t-1):
                assert prev[pid,ci,rid]==(
                    e[rid*n:(rid+1)*n],
                    u[rid*n:(rid+1)*n]
                )

            # Independent Python verification.
            lut=[pow(g,i,p) for i in range(z)]

            ind=[
                (ui+a[j//n]*lut[ei])%p
                for j,(ei,ui) in enumerate(zip(e,u))
            ]

            assert ind==y

            assert b"".join(
                pack(y[i*n:(i+1)*n],width)
                for i in range(t)
            )==packed

            shake=hashlib.shake_128 if b==32 else hashlib.shake_256

            assert shake(
                packed+d1+b"\x00\x80"
            ).digest(b)==d2

            assert fixed_weight(
                shake,d2,t,w,budget
            )==list(c2)

            plen=t*pb+b

            if ci==0:
                rows.append((pid,t,n,b,w,budget,pb,plen))

            # Export vectors.
            f.write(f"{pid} {ci} {t} {n} {b} {w} {pb}\n")

            for x in (d1,d2,c2):
                f.write(" ".join(f"{v:02x}" for v in x)+"\n")

            for rid in range(t):
                f.write(f"{a[rid]:x}\n")

                for j in range(rid*n,(rid+1)*n):
                    f.write(f"{(u[j]<<7)|e[j]:04x} {y[j]:03x}\n")

                f.write(" ".join(
                    f"{v:02x}"
                    for v in packed[rid*pb:(rid+1)*pb]
                )+"\n")

            jobs.append(dict(
                profile=pid,case=ci,rounds=t,
                n=n,b=b,w=w,budget=budget,
                packed=t*pb,coeff=t*n,
                hash_bytes=plen,
                inputs=t*(n+1)+b,
                outputs=t*n+t*pb+b+t
            ))

        print(
            f"PASS profile={pid:02d} T={t} N={n} W={w} "
            f"packed={pb} hash={plen} x2",
            flush=True
        )

meta=dict(
    reference_revision=REV,
    profiles=18,cases=36,jobs=jobs
)

for k in ("rounds","coeff","packed","hash_bytes","inputs","outputs"):
    meta[k]=sum(j[k] for j in jobs)

write(
    "results/verification/sign_chall2_summary.json",
    json.dumps(meta,indent=2)+"\n"
)

# Profile ROM.
params=[
    "module cross_sign_chall2_profile(input wire [4:0] profile,",
    "output reg [9:0] t,w, output reg [7:0] n,b,",
    "output reg [15:0] budget, output reg [17:0] hash_len);",
    "always @* begin t=0; w=0; n=0; b=0; budget=0; hash_len=0; case(profile)"
]

for pid,t,n,b,w,budget,pb,plen in rows:
    params.append(
        f"5'd{pid}: begin t={t}; w={w}; n={n}; b={b}; "
        f"budget={budget}; hash_len={plen}; end"
    )

params+=["default: begin end","endcase end endmodule"]

write(
    "rtl/system/cross_sign_chall2_profile.v",
    "\n".join(params)+"\n"
)

# Parameterize SHAKE message length, leaving default at 16 bits.
for name in ("cross_shake","cross_shake_dsc"):
    path=f"rtl/keccak/{name}.v"
    s=read(path)

    if f"module {name} #(" not in s:
        s=s.replace(
            f"module {name} (",
            f"module {name} #(parameter MSG_W=16) (",
            1
        )

        s,nsub=re.subn(
            r"\[15:0\](\s+msg_len\b)",
            "[MSG_W-1:0]"+r"\1",s
        )
        assert nsub==1

        if name=="cross_shake":
            s,nsub=re.subn(
                r"\[15:0\](\s+msg_remaining\b)",
                "[MSG_W-1:0]"+r"\1",s
            )
            assert nsub==1

        else:
            for var in ("remaining","shake_msg_len"):
                s,nsub=re.subn(
                    r"\[15:0\](\s+"+var+r"\b)",
                    "[MSG_W-1:0]"+r"\1",s
                )
                assert nsub==1

            assert "msg_len > 16'd65533" in s
            assert "cross_shake u_shake" in s

            s=s.replace(
                "msg_len > 16'd65533",
                "msg_len > ({MSG_W{1'b1}} - 2)"
            )

            s=s.replace(
                "cross_shake u_shake",
                "cross_shake #(.MSG_W(MSG_W)) u_shake"
            )

        write(path,s)

# ModelSim and Quartus source lists.
src=["rtl/keccak/"+s+".v" for s in (
    "cross_keccak_round",
    "cross_keccak_f1600",
    "cross_shake",
    "cross_shake_dsc"
)]

src += [
    "rtl/arithmetic/cross_mod127.v",
    "rtl/arithmetic/cross_mod509.v",
    "rtl/system/cross_exp_lut.v",
    "rtl/sampling/cross_fixed_weight_sampler.v",
    "rtl/system/cross_challenge2_unit_client.v",
    "rtl/system/cross_sign_chall2_profile.v",
    "rtl/system/cross_sign_chall2.v"
]

write(
    "tb/system/sign_chall2_sources.txt",
    "\n".join(src+["tb/system/tb_cross_sign_chall2.sv"])+"\n"
)

name="cross_sign_chall2_eval"
folder=f"quartus/system/{name}/"

qsf=read(
    "quartus/system/cross_sign_chall1_eval/cross_sign_chall1_eval.qsf"
)

qsf=qsf.replace("cross_sign_chall1","cross_sign_chall2")

qsf="\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l and "VERILOG_FILE" not in l
)+"\n"

for s in src:
    qsf+=f'set_global_assignment -name VERILOG_FILE "../../../{s}"\n'

for pin,w in [
    ("rst_n",1),("start",1),("profile",5),
    ("in_data",16),("in_valid",1),("in_ready",1),
    ("out_data",9),("out_kind",2),("out_index",18),
    ("out_valid",1),("out_ready",1),
    ("busy",1),("done",1),("error",1)
]:
    for p in ([pin] if w==1 else [f"{pin}[{i}]" for i in range(w)]):
        qsf+=f"set_instance_assignment -name VIRTUAL_PIN ON -to {p}\n"

write(folder+name+".qsf",qsf)

write(
    folder+name+".qpf",
    f'QUARTUS_VERSION = "18.1"\nPROJECT_REVISION = "{name}"\n'
)

write(
    folder+name+".sdc",
    read("quartus/system/cross_sign_chall1_eval/cross_sign_chall1_eval.sdc")
)

print("PASS: 36 exact C signatures, 108 previous rounds, 36 previous Challenge 1 transcripts")
print("PASS: Python response, packing, long hash and fixed-weight sampling")
print("PASS", {
    k:meta[k] for k in (
        "rounds","coeff","packed","hash_bytes","inputs","outputs"
    )
})
print("PASS: generated Challenge 2 vectors and Quartus project")
