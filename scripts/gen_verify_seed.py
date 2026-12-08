import hashlib,json
from pathlib import Path
from gen_tree_disclosure_vectors import REV,select_nodes,jobs,chunks

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"
D=R/"tb/system/vectors"

def load(p):return json.loads(p.read_text())

ref=load(V/"verify_reference_summary.json")
disc=load(V/"sign_disclosure_summary.json")
tree=load(R/"tb/tree/vectors/tree_disclosure_reference.json")

assert ref["reference_revision"]==disc["reference_revision"]==tree["reference_revision"]==REV
assert len(ref["jobs"])==len(disc["jobs"])==36
assert len(tree["profiles"])==18

def words(x):
    return [int.from_bytes(z,"little") for z in chunks(x,4)]

prior=[]
with (D/"sign_init.txt").open() as f:
    assert int(f.readline())==36
    for cid in range(36):
        pid,ni,no=map(int,f.readline().split())
        assert pid==cid//2
        for _ in range(ni):
            assert f.readline()
        vals=[]
        for _ in range(no):
            k,i,v=f.readline().split()
            if int(k)==5:
                assert int(i)==len(vals)
                vals.append(int(v,16))
        prior.append(vals)
    assert not f.read().strip()

def rebuild(p,salt,path,mask,ids):
    t,b,n,fast,dsc=p["meta"]
    s=b//2
    nodes=[None]*n

    for j,node in enumerate(ids):
        nodes[node]=path[j*s:(j+1)*s]

    calls=0
    if not fast:
        shake=hashlib.shake_128 if b==32 else hashlib.shake_256
        for parent,child,k in reversed(jobs(p)):
            if nodes[parent] is None:
                continue
            assert all(x is None for x in nodes[child:child+k])
            nodes[child:child+k]=chunks(shake(
                nodes[parent]+salt+
                parent.to_bytes(2,"little")).digest(s*k),s)
            calls+=1

    result=[]
    for bit,node in zip(mask,p["leaf_order"]):
        assert (nodes[node] is not None)==bool(bit)
        if bit:
            result.extend(
                (node,i,v)
                for i,v in enumerate(words(nodes[node]))
            )
    return result,calls

tokens=iter((D/"verify_reference.txt").read_text().split())

def ints(n):
    return [int(next(tokens)) for _ in range(n)]

def data(n):
    return bytes(int(next(tokens),16) for _ in range(n))

assert ints(1)==[36]

lines=[]
rows=[]

def record(cid,pid,v,declared,inp,out,err,pub,calls):
    lines.append(
        f"{cid} {pid} {v} {declared} {len(inp)} "
        f"{len(out)} {err} {pub} {calls}")
    lines.append(" ".join(f"{x:08x}" for x in inp))
    lines.extend(
        f"{node} {idx} {val:08x}"
        for node,idx,val in out)
    rows.append(dict(
        case=cid,profile=pid,variant=v,
        payload_words=declared,input_words=len(inp),
        output_words=len(out),error=err,
        published=pub,hash_calls=calls))

for cid,(j,q) in enumerate(zip(ref["jobs"],disc["jobs"])):
    pid,ci,kl,ml,sg,nt=ints(6)
    assert (pid,ci)==(cid//2,cid%2)==(j["profile"],j["case"])==(q["profile"],q["case"])
    assert (kl,ml,sg)==(j["pk_bytes"],j["message_bytes"],j["signature_bytes"])
    assert nt==11

    pk,msg,sig=data(kl),data(ml),data(sg)

    for z in j["tests"]:
        assert ints(4)==[
            z[k] for k in ("target","offset","xor","expected")]

    p=tree["profiles"][pid]
    assert p["profile"]==pid

    t,b,n,fast,_=p["meta"]
    s=b//2
    w,cap=p["weight"],p["capacity"]

    mask=list(bytes.fromhex(j["challenge2"]))
    assert len(mask)==t and sum(mask)==w
    assert set(mask)<={0,1}
    assert sig[2*b:3*b].hex()==j["digest_chall2"]

    salt=sig[:b]
    path=sig[3*b:3*b+cap*s]

    ids,_,sc,_=select_nodes(p,mask)
    pc=len(ids)

    assert (t,b,w,cap,pc)==tuple(
        q[k] for k in ("t","b","w","cap","path_nodes"))
    assert len(path)==cap*s
    assert not any(path[pc*s:])

    expected,calls=rebuild(p,salt,path,mask,ids)
    assert calls==sc and len(expected)==w*s//4

    assert len(prior[cid])==t*s//4
    gold=[
        v for i,bit in enumerate(mask) if bit
        for v in prior[cid][i*(s//4):(i+1)*(s//4)]
    ]
    assert [a[2] for a in expected]==gold,(cid,"round seed mismatch")

    pre=words(salt)+mask
    pathw=words(path)

    record(cid,pid,0,len(pathw),pre+pathw,
           expected,0,pc,calls)

    if cid in (0,2):
        changed=bytearray(path)
        changed[0]^=1
        altered,calls2=rebuild(
            p,salt,bytes(changed),mask,ids)
        assert altered!=expected and calls2==calls
        record(cid,pid,1,len(pathw),
               pre+words(changed),altered,0,pc,calls)

    if pc<cap:
        bad=pathw[:]
        bad[pc*(s//4)]^=1
        record(cid,pid,2,len(pathw),
               pre+bad,[],1,pc,0)

    if cid==0:
        record(cid,pid,3,len(pathw),
               words(salt)+[0]*t,[],1,0,0)

    if cid==18:
        record(cid,pid,4,len(pathw),
               words(salt)+[2],[],1,0,0)

    print(f"PASS case={cid} profile={pid} path={pc}/{cap} disclosed={w} hashes={calls}",flush=True)

assert next(tokens,None) is None
assert sum(x["variant"]==0 for x in rows)==36
assert sum(x["variant"]==1 for x in rows)==2
assert sum(x["variant"]==3 for x in rows)==1
assert sum(x["variant"]==4 for x in rows)==1

(D/"verify_seed.txt").write_text(
    str(len(rows))+"\n"+"\n".join(lines)+"\n")

(V/"verify_seed_summary.json").write_text(
    json.dumps(dict(reference_revision=REV,jobs=rows),
               indent=2)+"\n")

sources=[
    "rtl/keccak/cross_"+x+".v"
    for x in ("keccak_round","keccak_f1600","shake","shake_dsc")
]
sources+= [
    "rtl/memory/cross_sdp_ram.v",
    "rtl/memory/cross_tree_memory.v",
    "rtl/tree/cross_disclosure_layout.v",
    "rtl/tree/cross_tree_disclosure_ctrl.v",
    "rtl/system/cross_verify_seed_rebuild.v"
]

for x in sources:
    assert (R/x).is_file(),x

(R/"tb/system/verify_seed_sources.txt").write_text(
    "\n".join(sources+["tb/system/tb_cross_verify_seed.sv"])+"\n")

name="cross_verify_seed_rebuild_eval"
base=R/"quartus/system/cross_sign_pack_eval"
out=base.parent/name
out.mkdir(exist_ok=True)

qsf=[
    x.replace("cross_sign_pack_eval",name).replace(
        "cross_sign_pack","cross_verify_seed_rebuild")
    for x in (base/"cross_sign_pack_eval.qsf").read_text().splitlines()
    if "VERILOG_FILE" not in x and "VIRTUAL_PIN" not in x
]

qsf+=[
    'set_global_assignment -name VERILOG_FILE "../../../'+x+'"'
    for x in sources
]

ports=dict(
    rst_n=1,start=1,profile=5,payload_words=16,
    in_data=32,in_valid=1,in_ready=1,
    out_data=32,out_node=11,out_word=4,
    out_valid=1,out_ready=1,published_count=11,
    busy=1,done=1,error=1)

for p,w in ports.items():
    qsf.extend(
        "set_instance_assignment -name VIRTUAL_PIN ON -to "+
        (p if w==1 else f"{p}[{i}]")
        for i in range(w))

(out/(name+".qsf")).write_text("\n".join(qsf)+"\n")

for ext in ("qpf","sdc"):
    (out/(name+"."+ext)).write_text(
        (base/("cross_sign_pack_eval."+ext)).read_text().replace(
            "cross_sign_pack_eval",name))

print("PASS 36 reconstructed seed sets cross-checked with Sign reference")
print(f"PASS {len(rows)} seed reconstruction transactions generated")
