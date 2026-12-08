import json,re,shutil,sys
from pathlib import Path
R=Path(__file__).resolve().parents[1];V=R/"results/verification"
meta=json.loads((V/"verify_round_open_summary.json").read_text())
jobs=meta["jobs"];n=len(jobs)
assert n==126 and sum(j["context"] for j in jobs)==18
s=(R/"results/simulation/verify_round_open_simulation.log").read_text(errors="replace")
assert not re.search(r"^# (?:FAIL|\*\* (?:Fatal|Error):|Errors:\s*[1-9]\d*)",s,re.M)
pat=(r"^# PASS case=(\d+) profile=(\d+) round=(\d+) context=(\d+) in=(\d+) out=(\d+) "
     r"hashes=(\d+) cycles=(\d+) stalls=(\d+)\s*$")
all_rows=re.findall(pat,s,re.M)
copies,r=divmod(len(all_rows),n)
assert copies and not r,("Incomplete transcript",len(all_rows),n)
rows=all_rows[:n]
assert all(all_rows[n*i:n*(i+1)]==rows for i in range(copies))
for marker in ("PASS invalid profile, round, alpha and missing W context rejected",
    "PASS invalid seed byte rejected","PASS reset during seed load",
    "PASS wrong-profile W context rejected; busy start ignored; outputs stable under stalls",
    "PASS P5.5.4a CROSS Verify disclosed round regression"):
    assert len(re.findall(r"^# "+re.escape(marker)+r"\s*$",s,re.M))==copies,marker
rows=[list(map(int,x)) for x in rows]
for a,j in zip(rows,jobs):
    assert a[:6]==[j[k] for k in ("case","profile","round","context","inputs","outputs")],(a,j)
    assert a[6]==(0 if j["context"] else 2) and a[7]>0
    if not j["context"]:assert a[8]>0
ni,no,stalls=sum(a[4] for a in rows),sum(a[5] for a in rows),sum(a[8] for a in rows)
marker=f"PASS rounds=108 contexts=18 in={ni} out={no} stalls={stalls}"
assert len(re.findall(r"^# "+re.escape(marker)+r"\s*$",s,re.M))==copies
report=["# P5.5.4a CROSS Verify disclosed round reconstruction","",
    "RTL simulation: PASS",f"C reference revision: {meta['reference_revision']}",
    "18 profiles; 36 base signatures; 108 sampled disclosed rounds; 18 public W loads.",
    f"Input words: {ni}; output words: {no}; SHAKE calls: 216; output stalls: {stalls}.",
    f"Identical transcript copies counted once: {copies}.",
    "Outputs: reconstructed y and commitment_1. No secret key or root seed input.",
    "Public W is pre-expanded; does not include PK expansion or an acceptance decision.",""]
print("PASS: 108 ModelSim disclosed round transactions and 18 W loads validated")
if len(sys.argv)==1 or sys.argv[1]!="sim":
    name="cross_verify_round_open_eval"
    out=R/f"quartus/system/{name}/output_files"
    def read(ext):return (out/f"{name}.{ext}.rpt").read_text(errors="replace")
    flow,fit,sta=map(read,("flow","fit","sta"))
    assert re.search(r"Flow Status\s*;\s*Successful",flow)
    assert not any(re.search(r"(?m)^\s*(?:Critical Warning|Error)\s*\(",p.read_text(errors="replace")) for p in out.glob("*.rpt"))
    assert re.search(r";\s*clk\s*;\s*Base\s*;\s*20\.000\s*;\s*50\.0 MHz",sta)
    fmax=[float(x) for x in re.findall(r";\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz\s*;\s*clk\s*;",sta)]
    assert fmax and min(fmax)>=50,("Fmax",fmax)
    report+=["Quartus: PASS","## Resources and constrained timing",""]
    for label in ("Total logic elements","Total registers","Total memory bits","M9Ks","Embedded Multiplier 9-bit elements"):
        m=re.search(r";\s*"+re.escape(label)+r"\s*;\s*([^;]+);",fit)
        assert m,label
        report.append(f"- {label}: {m[1].strip()}")
    report.append(f"- Minimum Fmax: {min(fmax):.2f} MHz")
    for k in ("setup","hold","recovery","removal","minimum pulse width"):
        a=[float(x) for x in re.findall(rf"Worst-case {k} slack is\s+(-?[\d.]+)",sta)]
        if k in ("setup","hold"):assert len(a)>=3,(k,a)
        if a:
            assert min(a)>=0,(k,a)
            report.append(f"- Worst {k} slack: {min(a):.3f} ns")
    report+=["",f"Unconstrained paths notice: {'yes' if 'not fully constrained' in sta else 'no'}",
        "Virtual-pin evaluation only; not board timing sign-off.",""]
    dest=R/"results/evidence/verify_round_open";dest.mkdir(parents=True,exist_ok=True)
    for ext in ("flow","fit","sta"):shutil.copy2(out/f"{name}.{ext}.rpt",dest)
    filename="verify_round_open_validation.md"
    print("PASS: Quartus flow, resources and constrained timing")
else:
    report+=["Quartus: not evaluated in this report.",""]
    filename="verify_round_open_sim_validation.md"
report+=["| Case | Profile | Round | Context | In words | Out words | SHAKE calls | Cycles | Stalls |",
    "|---:|---:|---:|---:|---:|---:|---:|---:|---:|"]
report+=["| "+" | ".join(map(str,a))+" |" for a in rows]
(V/filename).write_text("\n".join(report)+"\n")
print(f"PASS: {V/filename}")
