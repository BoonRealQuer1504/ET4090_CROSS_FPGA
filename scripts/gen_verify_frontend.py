import hashlib,json,re
from pathlib import Path
from gen_verify_reference import REV,fixed_weight

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"
D=R/"tb/system/vectors"
ref=json.loads((V/"verify_reference_summary.json").read_text())
assert ref["reference_revision"]==REV and len(ref["jobs"])==36
pack=json.loads((V/"sign_pack_summary.json").read_text())
ch=json.loads((V/"sign_chall2_summary.json").read_text())
assert pack["reference_revision"]==ch["reference_revision"]==REV

budgets={int(p):int(n) for p,n in re.findall(
    r"5'd(\d+):.*?budget=(\d+);",
    (R/"rtl/system/cross_sign_chall1_profile.v").read_text())}
assert len(budgets)==18

def alpha(shake,d,t,budget,pid):
    width,prime=(7,127) if pid<9 else (9,509)
    raw=shake(d+(3*t-1).to_bytes(2,"little")).digest(budget)
    bits=int.from_bytes(raw,"little")
    a=[]
    for _ in range(len(raw)*8//width):
        x=(bits&((1<<width)-1))+1
        bits>>=width
        if x<prime: a.append(x)
        if len(a)==t:return a
    raise ValueError("Challenge 1 budget exhausted")

def hx(seq):return " ".join(f"{x:x}" for x in seq)

tokens=iter((D/"verify_reference.txt").read_text().split())
def ints(n):return [int(next(tokens)) for _ in range(n)]
def data(n):return bytes(int(next(tokens),16) for _ in range(n))

assert ints(1)==[36]
lines=["36"]; jobs=[]
for cid,(j,p,q) in enumerate(zip(ref["jobs"],pack["jobs"],ch["jobs"])):
    pid,ci,kl,ml,sg,nt=ints(6)
    assert (pid,ci)==(cid//2,cid%2)==(j["profile"],j["case"])
    assert (kl,ml,sg,nt)==(j["pk_bytes"],j["message_bytes"],j["signature_bytes"],11)
    pk,msg,sig=data(kl),data(ml),data(sg)
    for a in j["tests"]:
        assert ints(4)==[a[k] for k in ("target","offset","xor","expected")]
    b,t,w=p["b"],p["t"],p["w"]
    assert (pid,ci,b,t,w)==(q["profile"],q["case"],q["b"],q["rounds"],q["w"])
    variants=range(6) if cid in (0,18) else range(1)
    lines.append(f"{pid} {ci} {len(variants)} {b} {t} {w}")
    shake=hashlib.shake_128 if b==32 else hashlib.shake_256
    H=lambda x:shake(x+b"\x00\x80").digest(b)
    for v in variants:
        m=bytearray(msg); s=bytearray(sig)
        if v==1:m[0]^=1
        if v in (2,3,4):s[(v-2)*b]^=1
        if v==5:m=bytearray()
        hm=H(m); d1=H(hm+s[b:2*b]+s[:b])
        a=alpha(shake,d1,t,budgets[pid],pid)
        c=fixed_weight(shake,s[2*b:3*b],t,w,q["budget"])
        assert len(c)==t and sum(c)==w
        if v==0:
            assert d1.hex()==j["digest_chall1"]
            assert s[2*b:3*b].hex()==j["digest_chall2"]
            assert a==j["challenge1"] and c.hex()==j["challenge2"]
        lines.extend([f"{v} {len(m)}",hx(hm),hx(d1),hx(a),hx(c)])
        jobs.append(dict(case=cid,profile=pid,variant=v,
                         input_bytes=kl+len(m)+sg,
                         challenge_values=2*b+2*t,rounds=t,weight=w))
assert next(tokens,None) is None and len(jobs)==46

(D/"verify_frontend.txt").write_text("\n".join(lines)+"\n")
(V/"verify_frontend_summary.json").write_text(json.dumps(
    dict(reference_revision=REV,jobs=jobs),indent=2)+"\n")

sources=[
    "rtl/keccak/cross_"+x+".v" for x in
    ("keccak_round","keccak_f1600","shake","shake_dsc")]
sources+=["rtl/sampling/cross_"+x+".v" for x in
    ("fixed_sampler","fixed_weight_sampler")]
sources+=["rtl/system/cross_"+x+".v" for x in
    ("sample_unit_v22_client","challenge2_unit_client","keygen_profile",
    "sign_pack_profile","sign_chall1_profile","sign_chall2_profile",
    "verify_parse","verify_frontend")]

for s in sources:assert (R/s).is_file(),s
(R/"tb/system/verify_frontend_sources.txt").write_text("\n".join(
    sources+["tb/system/tb_cross_verify_frontend.sv"])+"\n")

name="cross_verify_frontend_eval"
base=R/"quartus/system/cross_sign_pack_eval"
out=base.parent/name
out.mkdir(exist_ok=True)

qsf=[
    x.replace("cross_sign_pack_eval",name).replace(
        "cross_sign_pack","cross_verify_frontend")
    for x in (base/"cross_sign_pack_eval.qsf").read_text().splitlines()
    if "VERILOG_FILE" not in x and "VIRTUAL_PIN" not in x
]

qsf+=['set_global_assignment -name VERILOG_FILE "../../../'+x+'"'
      for x in sources]

ports=dict(rst_n=1,start=1,profile=5,pk_len=16,
    message_len=16,signature_len=17,
    in_data=8,in_valid=1,in_last=1,in_ready=1,
    field_data=8,field_kind=4,field_index=16,field_response=10,
    field_valid=1,field_last=1,field_ready=1,
    out_data=9,out_kind=2,out_index=16,out_valid=1,
    out_ready=1,busy=1,done=1,error=1)

for p,n in ports.items():
    for i in range(n):
        qsf.append("set_instance_assignment -name VIRTUAL_PIN ON -to "+
                   (p if n==1 else f"{p}[{i}]"))

(out/(name+".qsf")).write_text("\n".join(qsf)+"\n")
for ext in ("sdc","qpf"):
    (out/(name+"."+ext)).write_text(
        (base/("cross_sign_pack_eval."+ext)).read_text().replace(
        "cross_sign_pack_eval",name))

print("PASS: 36 reference challenge pairs + 10 altered/empty-message frontend vectors")
print("PASS: integrated frontend Quartus project generated")
