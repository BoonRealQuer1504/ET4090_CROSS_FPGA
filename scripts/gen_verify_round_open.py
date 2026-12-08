import hashlib,json
from pathlib import Path
from gen_verify_reference import REV
R=Path(__file__).resolve().parents[1]
V=R/"results/verification";D=R/"tb/system/vectors"
def load(name):return json.loads((V/(name+"_summary.json")).read_text())
for name in ("verify_reference","verify_seed","sign_init","sign_chall1","sign_chall2"):
    assert load(name)["reference_revision"]==REV
ref=load("verify_reference")["jobs"]
tree=json.loads((R/"tb/tree/vectors/tree_disclosure_reference.json").read_text())
assert tree["reference_revision"]==REV
def sample(raw,n,p):
    w=(p-1).bit_length();bits=int.from_bytes(raw,"little");left=len(raw)*8;out=[]
    while len(out)<n:
        assert left>=w,"sampling budget exhausted"
        v=bits&((1<<w)-1);bits>>=w;left-=w
        if v<p:out.append(v)
    return out

# The only seed inputs in the generated RTL corpus are reconstructed leaves.
seeds={}
with (D/"verify_seed.txt").open() as f:
    for _ in range(int(f.readline())):
        cid,pid,var,pw,ni,no,err,pub,h=map(int,f.readline().split())
        inp=[int(x,16) for x in f.readline().split()]
        assert len(inp)==ni
        p=tree["profiles"][pid];t,b,*_=p["meta"]
        salt=b"".join(x.to_bytes(4,"little") for x in inp[:b//4])
        mask=inp[b//4:b//4+t]
        data={}
        for _ in range(no):
            node,i,v=f.readline().split();node,i=int(node),int(i)
            a=data.setdefault(node,bytearray())
            assert i==len(a)//4
            a.extend(int(v,16).to_bytes(4,"little"))
        if var==0:
            assert not err and sum(mask)==p["weight"]
            seeds[cid]=(salt,mask,{rid:bytes(data[node]) for rid,node in
                enumerate(p["leaf_order"]) if mask[rid]})
assert len(seeds)==36

# Public W matrix from previous C reference Sign initialization.
mat={}
with (D/"sign_init.txt").open() as f:
    assert int(f.readline())==36
    for cid in range(36):
        pid,ni,no=map(int,f.readline().split());assert pid==cid//2
        for _ in range(ni):next(f)
        a=[]
        for _ in range(no):
            k,i,v=next(f).split()
            if k=="1":
                assert int(i)==len(a);a.append(int(v,16))
        mat[cid]=a
# Commitment_1 reference from all previously traced Sign rounds.
cmts={}
with (D/"sign_chall1.txt").open() as f:
    assert int(f.readline())==36
    for cid in range(36):
        pid,ci,t,b,ml,ni,no=map(int,f.readline().split())
        assert cid==2*pid+ci
        for _ in range(no):next(f)
        inp=[int(next(f),16) for _ in range(ni)]
        cmts[cid]=bytes(inp[t*b//4:t*b//4+t*b])

rows=[];lines=[]
def rec(cid,rid,context,alpha,inp,out,error=0):
    lines.append(f"{cid} {cid//2} {rid} {context} {alpha} {len(inp)} {len(out)} {error}")
    lines.append(" ".join(f"{x:03x}" for x in inp))
    lines.extend(f"{k} {i} {v:03x}" for k,i,v in out)
    rows.append(dict(case=cid,profile=cid//2,round=rid,context=context,alpha=alpha,
                     inputs=len(inp),outputs=len(out),error=error))
with (D/"sign_chall2.txt").open() as f:
    assert int(f.readline())==36
    for cid in range(36):
        pid,ci,t,n,b,w,pb=map(int,f.readline().split())
        assert cid==2*pid+ci
        d1,d2,c2=[bytes.fromhex(f.readline()) for _ in range(3)]
        salt,mask,leaf=seeds[cid]
        assert bytes(mask)==c2 and d2.hex()==ref[cid]["digest_chall2"]
        assert d1.hex()==ref[cid]["digest_chall1"]
        assert len(cmts[cid])==t*b
        pg=pid>=9;z,prime,g=(127,509,16) if pg else (7,127,2)
        m=[25,40,48][(pid-9)//3] if pg else n
        eb=[90,134,179,43,68,85][pid//3]
        ub=[141,210,281,92,134,179][pid//3]
        W=mat[cid];assert len(W)==(m*(n-m) if pg else 0)
        if pg:
            assert all(0<=v<z for v in W)
            rec(cid,0,1,0,W,[])
        ids=list(leaf);selected={ids[0],ids[len(ids)//2],ids[-1]}
        shake=hashlib.shake_128 if b==32 else hashlib.shake_256
        for rid in range(t):
            a=int(f.readline(),16);e=[];u=[];y=[]
            assert a==ref[cid]["challenge1"][rid] and 0<a<prime
            for _ in range(n):
                v,h=f.readline().split();v=int(v,16)
                e.append(v&127);u.append(v>>7);y.append(int(h,16))
            next(f)
            if rid not in selected:continue
            msg=leaf[rid]+salt;assert len(msg)==3*b//2
            dsc=2*t-1+rid
            raw=shake(msg+dsc.to_bytes(2,"little")).digest(eb+ub)
            ep=sample(raw[:eb],m,z);up=sample(raw[eb:],n,prime)
            epn=([sum(ep[i]*W[i*(n-m)+j] for i in range(m))%z
                   for j in range(n-m)]+ep) if pg else ep
            assert (epn,up)==(e,u),(cid,rid,"sample or W mismatch")
            assert [(a*pow(g,x,prime)+v)%prime for x,v in zip(epn,up)]==y
            cmt=shake(msg+(0x8000+dsc).to_bytes(2,"little")).digest(b)
            assert cmt==cmts[cid][rid*b:(rid+1)*b],(cid,rid,"commitment mismatch")
            out=[(0,i,v) for i,v in enumerate(y)]+[(1,i,v) for i,v in enumerate(cmt)]
            rec(cid,rid,0,a,msg,out)
        print(f"PASS case={cid} profile={pid} disclosed rounds={sorted(selected)}",flush=True)
    assert not f.read().strip()
assert sum(not j["context"] for j in rows)==108
assert sum(j["context"] for j in rows)==18
(D/"verify_round_open.txt").write_text(str(len(rows))+"\n"+"\n".join(lines)+"\n")
(V/"verify_round_open_summary.json").write_text(json.dumps(
    dict(reference_revision=REV,jobs=rows),indent=2)+"\n")
sources=["rtl/keccak/cross_"+x+".v" for x in ("keccak_round","keccak_f1600","shake","shake_dsc")]
sources+=["rtl/sampling/cross_fixed_sampler.v","rtl/memory/cross_sdp_ram.v"]
sources+=["rtl/arithmetic/cross_"+x+".v" for x in ("mod7","mod127","mod509","arithmetic_unit","arithmetic_unit_timing")]
sources+=["rtl/system/cross_"+x+".v" for x in ("exp_lut","vector_profile","vector_engine","keygen_profile",
 "sign_round_profile","sample_unit_v22_client","verify_round_open")]
for s in sources:assert (R/s).is_file(),s
(R/"tb/system/verify_round_open_sources.txt").write_text("\n".join(sources+
 ["tb/system/tb_cross_verify_round_open.sv"])+"\n")
name="cross_verify_round_open_eval";base=R/"quartus/system/cross_verify_seed_rebuild_eval"
out=base.parent/name;out.mkdir(exist_ok=True)
qsf=[s.replace("cross_verify_seed_rebuild", "cross_verify_round_open")
     for s in (base/"cross_verify_seed_rebuild_eval.qsf").read_text().splitlines()
     if "VERILOG_FILE" not in s and "VIRTUAL_PIN" not in s]
qsf += [f'set_global_assignment -name VERILOG_FILE "../../../{s}"' for s in sources]
for pin,w in [("rst_n",1),("start",1),("load_context",1),("profile",5),("round_index",10),
    ("alpha",9),("in_data",9),("in_valid",1),("in_ready",1),("out_kind",1),("out_index",8),
    ("out_data",9),("out_valid",1),("out_ready",1),("busy",1),("done",1),("error",1),("context_valid",1)]:
    for p in ([pin] if w==1 else [f"{pin}[{i}]" for i in range(w)]):
        qsf.append(f"set_instance_assignment -name VIRTUAL_PIN ON -to {p}")
(out/(name+".qsf")).write_text("\n".join(qsf)+"\n")
(out/(name+".qpf")).write_text(f'QUARTUS_VERSION = "18.1"\nPROJECT_REVISION = "{name}"\n')
(out/(name+".sdc")).write_text("create_clock -name clk -period 20.000 [get_ports clk]\nderive_clock_uncertainty\n")
print("PASS: 108 disclosed round vectors and 18 public W contexts; Quartus project generated")
