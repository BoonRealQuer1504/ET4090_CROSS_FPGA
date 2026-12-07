import hashlib,json,subprocess,sys,tempfile
from pathlib import Path
from gen_tree_disclosure_vectors import (
    REV,build,run,chunks,jobs,seed_model,select_nodes
)

R=Path(__file__).resolve().parents[1]
REF=Path(sys.argv[1]).resolve()

def read(p):
    return (R/p).read_text(encoding="utf-8")

def write(p,s):
    p=R/p
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(s,encoding="utf-8")

def git(*a):
    return subprocess.check_output(
        ["git","-C",str(REF),*a],text=True
    ).strip()

assert git("rev-parse","HEAD")==REV
assert not git("status","--porcelain",
    "--untracked-files=no","--","Reference_Implementation")

db=json.loads(read("tb/tree/vectors/tree_disclosure_reference.json"))
assert db["reference_revision"]==REV
profiles=db["profiles"]
assert len(profiles)==18

def words(x):
    return [int.from_bytes(v,"little") for v in chunks(x,4)]

# P5.4.2: every leaf seed in round order.
prior_seed={}
it=iter(read("tb/system/vectors/sign_init.txt").splitlines())
assert int(next(it))==36

for case_id in range(36):
    pid,ni,no=map(int,next(it).split())
    assert pid==case_id//2
    for _ in range(ni):
        next(it)
    vals=[]
    for _ in range(no):
        k,i,v=next(it).split()
        if int(k)==5:
            assert int(i)==len(vals)
            vals.append(int(v,16))
    prior_seed[pid,case_id%2]=vals

# P5.4.4: Merkle root and c0 leaf words.
prior_cmt={}
it=iter(read("tb/system/vectors/sign_chall1.txt").splitlines())
assert int(next(it))==36

for _ in range(36):
    pid,ci,t,b,ml,ni,no=map(int,next(it).split())
    root=[]; dc=[]
    for _ in range(no):
        k,i,v=next(it).split()
        if int(k) in (0,2):
            x=root if int(k)==0 else dc
            assert int(i)==len(x)
            x.append(int(v,16))
    raw=[int(next(it),16) for _ in range(ni)]
    assert len(root)==b//4 and len(dc)==b
    c0=b"".join(x.to_bytes(4,"little") for x in raw[:t*b//4])
    prior_cmt[pid,ci]=(root,bytes(dc),c0)

# P5.4.5: actual Challenge 2.
prior_c2={}
with (R/"tb/system/vectors/sign_chall2.txt").open() as f:
    assert int(f.readline())==36
    for _ in range(36):
        pid,ci,t,n,b,w,pb=map(int,f.readline().split())
        d1,d2,c2=[bytes.fromhex(f.readline()) for _ in range(3)]
        assert len(d1)==len(d2)==b and len(c2)==t
        assert set(c2)<={0,1} and sum(c2)==w
        prior_c2[pid,ci]=(d2,c2)
        for _ in range(t*(n+2)):
            assert f.readline()

rows=[]
vec=R/"tb/system/vectors/sign_disclosure.txt"

with tempfile.TemporaryDirectory() as td, \
     vec.open("w",encoding="ascii") as f:

    f.write("36\n")

    for p in profiles:
        pid=p["profile"]
        t,b,n,fast,dsc=p["meta"]
        s=b//2
        cap=p["capacity"]
        w=p["weight"]

        exe=build(REF,Path(td),p)
        assert run(exe)["META"]==[t,w,s,b,cap,fast]

        for ci in range(2):
            d=json.loads(read(
                f"results/verification/sign_reference/"
                f"profile_{pid:02d}/case_{ci}.json"))

            root,salt=[
                bytes.fromhex(x["data"])
                for x in d["rng_trace"]["sign"]
            ]

            sig=bytes.fromhex(d["signature"])
            prev_root,dc,c0=prior_cmt[pid,ci]
            d2,c2=prior_c2[pid,ci]

            assert len(root)==s and len(salt)==b
            assert len(c0)==t*b
            assert sig[:3*b]==salt+dc+d2
            assert sum(c2)==w

            c=run(exe,root+salt+c0+c2)

            assert c["ROOT"]==c["ROOT2"]
            assert words(c["ROOT"])==prev_root
            assert words(c["SEEDS"])==prior_seed[pid,ci]

            # Independent Python seed/Merkle trees.
            sn=seed_model(p,root,salt,s)
            hn=[None]*n

            for node,leaf in zip(p["leaf_order"],chunks(c0,b)):
                hn[node]=leaf

            shake=hashlib.shake_128 if b==32 else hashlib.shake_256

            for parent,child,k in jobs(p):
                hn[parent]=shake(
                    b"".join(hn[child:child+k])
                    +dsc.to_bytes(2,"little")
                ).digest(b)

            assert hn[0]==c["ROOT"]
            assert b"".join(sn[i] for i in p["leaf_order"])==c["SEEDS"]

            path_ids,proof_ids,_,_=select_nodes(p,c2)
            pc,qc=c["COUNTS"]

            assert (pc,qc)==(len(path_ids),len(proof_ids))
            assert pc<=cap and qc<=cap

            path=b"".join(sn[i] for i in path_ids)+bytes((cap-pc)*s)
            proof=b"".join(hn[i] for i in proof_ids)+bytes((cap-qc)*b)

            assert path==c["PATH"]==sig[3*b:3*b+cap*s]
            assert proof==c["PROOF"]==sig[3*b+cap*s:3*b+cap*(s+b)]

            assert c["REBUILT"]==b"".join(
                sn[node] if bit else bytes(s)
                for node,bit in zip(p["leaf_order"],c2)
            )

            if not fast:
                assert c["SEED_TREE"]==b"".join(sn)
                assert c["HASH_TREE"]==b"".join(hn)
                assert c["BAD_PADDING"]==[
                    0 if x<cap else -1 for x in (pc,qc)
                ]

            inp=list(c2)+list(root+salt)+words(c0)
            seed=words(c["SEEDS"])
            digest=words(c["ROOT"])
            expected=[]

            for kind,ids,nodes,size in (
                (0,path_ids,sn,s),
                (1,proof_ids,hn,b)
            ):
                for node in ids:
                    expected += [
                        (kind,node,j,v)
                        for j,v in enumerate(words(nodes[node]))
                    ]

                expected += [(kind,2047,0,0)]*(
                    (cap-len(ids))*(size//4)
                )

            row=dict(
                profile=pid,case=ci,t=t,b=b,w=w,cap=cap,fast=fast,
                path_nodes=pc,proof_nodes=qc,
                seed_words=len(seed),root_words=len(digest),
                input_words=len(inp),output_words=len(expected),
                padding_words=(cap-pc)*(s//4)+(cap-qc)*(b//4),
                xof_calls=2*len(jobs(p))
            )

            rows.append(row)

            f.write(" ".join(str(row[k]) for k in (
                "profile","case","t","b","w","cap",
                "path_nodes","proof_nodes",
                "seed_words","root_words","input_words",
                "output_words","padding_words","xof_calls"
            ))+"\n")

            for x in inp+seed+digest:
                f.write(f"{x:08x}\n")

            for k,node,j,v in expected:
                f.write(f"{k} {node} {j} {v:08x}\n")

            print(
                f"PASS profile={pid:02d} case={ci} "
                f"T={t} W={w} cap={cap} path={pc} proof={qc}",
                flush=True
            )

meta=dict(reference_revision=REV,profiles=18,cases=36,jobs=rows)

for k in (
    "t","seed_words","root_words","input_words",
    "output_words","padding_words","xof_calls"
):
    meta[k]=sum(r[k] for r in rows)

write("results/verification/sign_disclosure_summary.json",
      json.dumps(meta,indent=2)+"\n")

# Reuse the existing tree client, SHAKE and memory.
src=[
    x for x in read("tb/system/sign_chall1_sources.txt").splitlines()
    if x.startswith(("rtl/keccak/","rtl/memory/","rtl/tree/"))
]

src += [
    "rtl/system/cross_tree_unit_client.v",
    "rtl/system/cross_sign_disclosure.v"
]

write("tb/system/sign_disclosure_sources.txt",
      "\n".join(src+["tb/system/tb_cross_sign_disclosure.sv"])+"\n")

name="cross_sign_disclosure_eval"
folder=f"quartus/system/{name}/"

qsf=read("quartus/system/cross_sign_chall1_eval/cross_sign_chall1_eval.qsf")
qsf=qsf.replace("cross_sign_chall1","cross_sign_disclosure")
qsf="\n".join(
    l for l in qsf.splitlines()
    if "VIRTUAL_PIN" not in l and "VERILOG_FILE" not in l
)+"\n"

for x in src:
    qsf+=f'set_global_assignment -name VERILOG_FILE "../../../{x}"\n'

for pin,width in [
    ("rst_n",1),("start",1),("profile",5),("in_data",32),
    ("in_valid",1),("in_ready",1),("out_data",32),("out_kind",1),
    ("out_index",16),("out_valid",1),("out_ready",1),
    ("busy",1),("done",1),("error",1)
]:
    for a in ([pin] if width==1 else
              [f"{pin}[{i}]" for i in range(width)]):
        qsf+=f"set_instance_assignment -name VIRTUAL_PIN ON -to {a}\n"

write(folder+name+".qsf",qsf)
write(folder+name+".qpf",
      f'QUARTUS_VERSION = "18.1"\nPROJECT_REVISION = "{name}"\n')

write(folder+name+".sdc",
      read("quartus/system/cross_sign_chall1_eval/cross_sign_chall1_eval.sdc"))

print("PASS: 36 exact C signature path/proof fields and independent Python trees")
print("PASS: 36 prior seed, commitment and Challenge 2 transcripts")

print("PASS", {
    k:meta[k] for k in (
        "t","seed_words","root_words","input_words",
        "output_words","padding_words","xof_calls"
    )
})

print("PASS: generated disclosure vectors and Quartus project")
