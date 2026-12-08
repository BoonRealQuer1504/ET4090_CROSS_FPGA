import json,re,shutil,sys
from pathlib import Path

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"

meta=json.loads((V/"verify_seed_summary.json").read_text())
jobs=meta["jobs"]
n=len(jobs)

assert sum(j["variant"]==0 for j in jobs)==36
assert sum(j["variant"]==1 for j in jobs)==2
assert sum(j["variant"]==3 for j in jobs)==1
assert sum(j["variant"]==4 for j in jobs)==1

s=(R/"results/simulation/verify_seed_simulation.log").read_text(
    errors="replace")

assert not re.search(
    r"^# (?:FAIL|\*\* (?:Fatal|Error):|Errors:\s*[1-9]\d*)",
    s,re.M)

pat=(
    r"^# PASS case=(\d+) profile=(\d+) variant=(\d+) "
    r"in=(\d+) out=(\d+) error=(\d+) published=(\d+) "
    r"hashes=(\d+) cycles=(\d+) stalls=(\d+)\s*$"
)

all_rows=re.findall(pat,s,re.M)
copies,r=divmod(len(all_rows),n)
assert copies and not r,("Incomplete transcript",len(all_rows),n)

rows=all_rows[:n]
assert all(all_rows[n*i:n*(i+1)]==rows for i in range(copies))

for marker in (
    "PASS malformed headers rejected",
    "PASS reset during salt load",
    "PASS busy start ignored; seed order and backpressure checked",
    "PASS P5.5.3 CROSS Verify seed reconstruction regression"
):
    assert len(re.findall(
        r"^# "+re.escape(marker)+r"\s*$",s,re.M))==copies,marker

rows=[list(map(int,x)) for x in rows]

for a,j in zip(rows,jobs):
    assert a[:8]==[
        j[k] for k in (
            "case","profile","variant","input_words",
            "output_words","error","published","hash_calls")
    ],(a,j)

    assert a[8]>0
    if not j["error"]:
        assert a[9]>0

ni=sum(a[3] for a in rows)
no=sum(a[4] for a in rows)
h=sum(a[7] for a in rows)
bad=sum(a[5] for a in rows)
good=n-bad

marker=(
    f"PASS transactions={n} accepted_structural={good} "
    f"rejected_structural={bad} in={ni} out={no} hashes={h}"
)

assert len(re.findall(
    r"^# "+re.escape(marker)+r"\s*$",s,re.M))==copies

report=[
    "# P5.5.3 CROSS Verify Seed Reconstruction","",
    "RTL simulation: PASS",
    f"C reference revision: {meta['reference_revision']}",
    f"18 profiles; {n} transactions; 36 original + 2 altered path cases; {bad} structural rejects.",
    f"Input words: {ni}; reconstructed seed words: {no}; SHAKE calls: {h}.",
    f"Identical transcript copies counted once: {copies}.",
    "No secret key or root seed input; altered paths are not cryptographic acceptance.",""
]

print(f"PASS: {n} ModelSim seed reconstruction transactions validated")

if len(sys.argv)==1 or sys.argv[1]!="sim":
    name="cross_verify_seed_rebuild_eval"
    out=R/f"quartus/system/{name}/output_files"

    def read(ext):
        return (out/f"{name}.{ext}.rpt").read_text(errors="replace")

    flow,fit,sta=map(read,("flow","fit","sta"))

    assert re.search(r"Flow Status\s*;\s*Successful",flow)

    assert not any(
        re.search(r"(?m)^\s*(?:Critical Warning|Error)\s*\(",
                  p.read_text(errors="replace"))
        for p in out.glob("*.rpt"))

    assert re.search(
        r";\s*clk\s*;\s*Base\s*;\s*20\.000\s*;\s*50\.0 MHz",sta)

    fmax=[float(x) for x in re.findall(
        r";\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz\s*;\s*clk\s*;",
        sta)]

    assert fmax and min(fmax)>=50,("Fmax",fmax)

    report+=["Quartus: PASS",
             "## Resources and constrained timing",""]

    for label in (
        "Total logic elements","Total registers",
        "Total memory bits","M9Ks",
        "Embedded Multiplier 9-bit elements"
    ):
        m=re.search(
            r";\s*"+re.escape(label)+r"\s*;\s*([^;]+);",fit)
        assert m,label
        report.append(f"- {label}: {m[1].strip()}")

    report.append(f"- Minimum Fmax: {min(fmax):.2f} MHz")

    for k in (
        "setup","hold","recovery","removal","minimum pulse width"
    ):
        a=[float(x) for x in re.findall(
            rf"Worst-case {k} slack is\s+(-?[\d.]+)",sta)]

        if k in ("setup","hold"):
            assert len(a)>=3,(k,a)

        if a:
            assert min(a)>=0,(k,a)
            report.append(f"- Worst {k} slack: {min(a):.3f} ns")

    report+=["",
        f"Unconstrained paths notice: {'yes' if 'not fully constrained' in sta else 'no'}",
        "Virtual-pin evaluation only; not board timing sign-off.",""]

    dest=R/"results/evidence/verify_seed"
    dest.mkdir(parents=True,exist_ok=True)

    for ext in ("flow","fit","sta"):
        shutil.copy2(out/f"{name}.{ext}.rpt",dest)

    filename="verify_seed_validation.md"
    print("PASS: Quartus flow, resources and constrained timing")

else:
    report+=["Quartus: not evaluated in this report.",""]
    filename="verify_seed_sim_validation.md"

report+= [
    "| Case | Profile | Variant | In words | Out words | Error | Published | SHAKE calls | Cycles | Stalls |",
    "|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|"
]
report+=["| "+" | ".join(map(str,a))+" |" for a in rows]

(V/filename).write_text("\n".join(report)+"\n")
print(f"PASS: {V/filename}")
