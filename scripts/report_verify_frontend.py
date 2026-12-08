import json,re,shutil,sys
from pathlib import Path

R=Path(__file__).resolve().parents[1]
V=R/"results/verification"

meta=json.loads((V/"verify_frontend_summary.json").read_text())
jobs=meta["jobs"]
assert len(jobs)==46

log=(R/"results/simulation/verify_frontend_simulation.log").read_text(
    errors="replace")

assert not re.search(
    r"^# (?:FAIL|\*\* (?:Fatal|Error):|Errors:\s*[1-9]\d*)",
    log,re.M)

pat=(
    r"^# PASS case=(\d+) profile=(\d+) variant=(\d+) "
    r"in=(\d+) values=(\d+) weight=(\d+) cycles=(\d+) "
    r"field_stalls=(\d+) challenge_stalls=(\d+)\s*$"
)

all_rows=re.findall(pat,log,re.M)
copies,r=divmod(len(all_rows),46)
assert copies and not r,"Incomplete transcript"

rows=all_rows[:46]
assert all(
    all_rows[46*i:46*(i+1)]==rows
    for i in range(copies))

for marker in (
    "PASS malformed headers rejected",
    "PASS early last rejected",
    "PASS reset during field stall",
    "PASS missing final last rejected",
    "PASS busy start ignored; both output streams checked under backpressure",
    "PASS P5.5.2b CROSS Verify challenge frontend regression"
):
    assert len(re.findall(
        r"^# "+re.escape(marker)+r"\s*$",log,re.M))==copies,marker

rows=[list(map(int,x)) for x in rows]

for a,j in zip(rows,jobs):
    assert a[:6]==[j[k] for k in (
        "case","profile","variant",
        "input_bytes","challenge_values","weight")]
    assert a[6]>0 and a[7]>0 and a[8]>0

ni=sum(a[3] for a in rows)
no=sum(a[4] for a in rows)

marker=f"PASS transactions=46 bytes={ni} values={no}"
assert len(re.findall(
    r"^# "+re.escape(marker)+r"\s*$",log,re.M))==copies

report=[
    "# P5.5.2b CROSS Verify challenge frontend","",
    "RTL simulation: PASS",
    f"C reference revision: {meta['reference_revision']}",
    f"18 profiles; 36 base + 10 altered/empty-message cases; {ni} input bytes; {no} challenge values.",
    f"Identical transcript copies counted once: {copies}.",
    "Outputs: H(message), digest_chall_1, alpha and fixed-weight mask.",
    "No cryptographic acceptance decision.",""
]

print("PASS: 46 ModelSim frontend transactions validated")

if len(sys.argv)==1 or sys.argv[1]!="sim":
    name="cross_verify_frontend_eval"
    out=R/f"quartus/system/{name}/output_files"

    def read(ext):
        return (out/f"{name}.{ext}.rpt").read_text(errors="replace")

    flow,fit,sta=map(read,("flow","fit","sta"))

    assert re.search(
        r"Flow Status\s*;\s*Successful",flow),"Quartus flow"

    assert not any(
        re.search(r"(?m)^\s*(?:Critical Warning|Error)\s*\(",
                  p.read_text(errors="replace"))
        for p in out.glob("*.rpt"))

    assert re.search(
        r";\s*clk\s*;\s*Base\s*;\s*20\.000\s*;\s*50\.0 MHz",
        sta),"Clock"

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

    dest=R/"results/evidence/verify_frontend"
    dest.mkdir(parents=True,exist_ok=True)

    for ext in ("flow","fit","sta"):
        shutil.copy2(out/f"{name}.{ext}.rpt",dest)

    filename="verify_frontend_validation.md"
    print("PASS: Quartus flow, resources and constrained timing")

else:
    report+=["Quartus: not evaluated in this report.",""]
    filename="verify_frontend_sim_validation.md"

report+= [
    "| Case | Profile | Variant | Input bytes | Challenge values | Weight | Cycles | Field stalls | Challenge stalls |",
    "|---:|---:|---:|---:|---:|---:|---:|---:|---:|"
]

report+=["| "+" | ".join(map(str,a))+" |" for a in rows]

(V/filename).write_text("\n".join(report)+"\n")
print(f"PASS: {V/filename}")
