#!/usr/bin/env python3
"""Audit existing direct Tcl logs. No JTAG access, no RTL changes."""
import argparse, csv, hashlib, json, re, shutil
from pathlib import Path
from p6_today import inventory, verify_log, identity, BASE, P, NAME

HW=Path('results/hardware/p6')
E=Path('results/evidence/p6')
ROW=re.compile(r'^RESULT (\S+) profile=(\d+) in=(\d+) out=(\d+) verified=(\d+) cycles=(\d+) core_ms=([\d.]+) host_ms=(\d+)\s*$',re.M)

def audit():
    cases=inventory(); by={c['case']:c for c in cases}; fit={c['case'] for c in cases if c['fit']}
    runs=[]; measurements=[]; unique=set(); good=set(); smoke=False; neg=set()
    for p in sorted(HW.glob('*.log')):
        m=re.fullmatch(r'case(\d+)_(valid|quick|all)(?:_.*)?\.log',p.name)
        is_smoke=p.name.startswith('smoke')
        if not m and not is_smoke: continue
        s=p.read_text(encoding='utf-8',errors='replace'); cid=int(m[1]) if m else None; mode=m[2] if m else 'smoke'
        if m and cid not in by: continue
        ok,reason=verify_log(s,'smoke' if is_smoke else 'case',cid,mode,by.get(cid))
        if m and 'PASS Virtual JTAG P6_ID' not in s: ok=False;reason='missing P6_ID'
        if m and cid not in fit: ok=False;reason='case exceeds R01 limits'
        if m and ok:
            for op,n in [('KEYGEN',by[cid]['output_bytes'][0]),('SIGN',by[cid]['output_bytes'][1])]:
                if f'PASS {op} byte-exact ({n} bytes)' not in s: ok=False;reason='missing exact byte count'
        if re.search(r'^\s*(?:Error \(|Exit status: [1-9]\d*|INTERRUPTED BY USER)',s,re.M): ok=False;reason='error/interrupt marker'
        # tee normally does not capture the shell exit status; never infer it from marker.
        rc=re.findall(r'^Exit status: (\d+)\s*$',s,re.M)
        runs.append(dict(log=p.name,case=cid,mode=mode,marker_pass=ok,reason=reason,exit_status=int(rc[-1]) if rc else None,sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
        if is_smoke: smoke|=ok;continue
        if ok: good.add(cid)
        for label,pid,ni,no,v,cy,cm,hm in ROW.findall(s):
            if ok:
                unique.add((cid,label))
                if cid==18 and label.startswith('VERIFY_MUTATION_'):neg.add(label)
            measurements.append(dict(log=p.name,case=cid,mode=mode,marker_pass=ok,operation=label,profile=int(pid),input_bytes=int(ni),output_bytes=int(no),verified=int(v),cycles=int(cy),core_ms=float(cm),host_ms=int(hm),host_review=int(hm)>120000))
    profiles=sorted({by[i]['profile'] for i in good}); passed_rows=sum(r['marker_pass'] for r in measurements)
    faults=Path('results/simulation/p6_faults.log'); ftext=faults.read_text(errors='replace') if faults.exists() else ''
    fault_ids=set(re.findall(r'^#?\s*PASS (F\d\d)\b',ftext,re.M))
    fault_pass='PASS P6 FAULT SUITE 12/12' in ftext and len(fault_ids)==12 and not re.search(r'^#?\s*(FAIL|\*\* (Fatal|Error))',ftext,re.M)
    data=dict(baseline=BASE,artifact_identity_current=identity(),smoke_marker_pass=smoke,passed_cases=sorted(good),compatible_cases=sorted(fit),profiles=profiles,case18_mutations=len(neg),unique_transactions=len(unique),successful_result_rows=passed_rows,extended_mock_faults_pass=fault_pass,extended_mock_fault_ids=sorted(fault_ids),runs=runs)
    lines=['# P6 R01 — Hardware closeout (direct Tcl logs)','',f'- Smoke markers: {"PASS" if smoke else "NOT PASS"}',f'- Cases: {len(good)}/{len(fit)} compatible; {len(good)}/36 full corpus',f'- Profiles: {len(profiles)}/18 ({profiles})',f'- Case 18 negative mutations: {len(neg)}/10',f'- Distinct cryptographic transactions: {len(unique)}; successful result rows incl. repeats: {passed_rows}',f'- Extended mock-controller fault suite: {"PASS" if fault_pass else "PENDING / incomplete"}',f'- Missing compatible cases: {sorted(fit-good)}','- Marker validation is not a captured shell exit code. Current file hashes do not prove historical programming identity. Review original run receipts.','- Host latency >120000 ms flagged for review, not discarded.','- External SRAM timing, CDC physical sign-off, full 18-profile hardware coverage, live GUI evidence and ASIC implementation are separate open items.','','| Log | Marker audit | Exit status in log |','|---|---|---|']
    for r in runs:lines.append(f'| {r["log"]} | {"PASS" if r["marker_pass"] else "NOT PASS"} | {r["exit_status"] if r["exit_status"] is not None else "not captured"} |')
    lines+=['','## Valid operation measurements (all-mode Case 18)','', '| Operation | Cycles | Core ms | Host ms |','|---|---:|---:|---:|']
    for r in measurements:
        if r['case']==18 and r['mode']=='all' and r['marker_pass'] and not r['operation'].startswith('VERIFY_MUTATION'):
            lines.append(f'| {r["operation"]} | {r["cycles"]} | {r["core_ms"]:.6f} | {r["host_ms"]} |')
    E.mkdir(parents=True,exist_ok=True)
    (E/'p6_closeout.json').write_text(json.dumps(data,indent=2)+'\n',encoding='utf-8')
    (E/'p6_closeout.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
    keys=['log','case','mode','marker_pass','operation','profile','input_bytes','output_bytes','verified','cycles','core_ms','host_ms','host_review']
    with (E/'p6_measurements.csv').open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=keys);w.writeheader();w.writerows(measurements)
    print('\n'.join(lines))
    return smoke and 18 in good and len(neg)==10

def collect():
    E.mkdir(parents=True,exist_ok=True); out=P/'output_files'
    paths=[*(out/f'{NAME}.{x}.rpt' for x in ('flow','map','fit','sta')),out/f'{NAME}.pin',P/'timing_diagnostics.rpt',P/'unconstrained_paths.rpt',P/f'{NAME}.qsf',P/f'{NAME}.sdc']
    for p in paths:
        if not p.is_file(): print('MISSING:',p);continue
        shutil.copy2(p,E/p.name)
    sof=out/f'{NAME}.sof'; dst=Path('build/p6_lab_r01')/sof.name;dst.parent.mkdir(parents=True,exist_ok=True)
    if dst.exists() and dst.read_bytes()!=sof.read_bytes(): raise SystemExit('FAIL: existing archived SOF differs; preserve separately')
    shutil.copy2(sof,dst)
    (E/'bitstream_sha256.txt').write_text(f'{hashlib.sha256(sof.read_bytes()).hexdigest()}  {dst.as_posix()}\n')

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('--collect',action='store_true');a=ap.parse_args()
    if a.collect:collect()
    raise SystemExit(0 if audit() else 1)
