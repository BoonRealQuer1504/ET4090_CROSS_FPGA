#!/usr/bin/env python3
"""P6 R01 lab campaign. Uses existing Host Tcl; never modifies RTL/QSF/vectors."""
import argparse, hashlib, json, os, re, shutil, subprocess, sys, time
from pathlib import Path

BASE = '6ff7ab5f52d2a7c6684fea3ac81eab94ffe9e6e3'
P = Path('quartus/board/cross_p6_board_top')
NAME = 'cross_p6_board_top'
HOST = Path('scripts/p6/p6_host.tcl')
VEC = Path('tb/system/vectors/pqc_system.txt')
SOF = P/'output_files'/f'{NAME}.sof'

def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def die(s): raise SystemExit('FAIL: '+s)

def save(p,obj):
    tmp=p.with_suffix(p.suffix+'.tmp'); tmp.write_text(json.dumps(obj,indent=2,ensure_ascii=False)+'\n',encoding='utf-8');tmp.replace(p)

def inventory():
    tok=VEC.read_text().split(); pos=1; cases=[]
    if int(tok[0])!=36: die('expected 36 vectors')
    for i in range(36):
        cid,pid,b,np,nm,ns=map(int,tok[pos:pos+6]);pos+=6
        if cid!=i or pid!=i//2: die('unexpected vector order')
        size=b+np+b+b//2+nm+ns
        if min(b,np,nm,ns)<0 or pos+size+44>len(tok):die('truncated/malformed vector')
        pos+=size
        muts=[list(map(int,tok[pos+4*j:pos+4*j+4])) for j in range(11)];pos+=44
        if muts[0][3]!=1 or any(x[3]!=0 for x in muts[1:]):die('unexpected mutation expectation')
        ni=[b,b+b+b//2+nm,np+nm+ns];no=[b+np,ns,0]
        cases.append(dict(case=cid,profile=pid,input_bytes=ni,output_bytes=no,fit=max(ni+no)<=16384,quick_count=len(set(m[0] for m in muts[1:])),mutations=muts))
    if pos!=len(tok):die('extra tokens in vector corpus')
    return cases

def identity():
    files=[HOST,VEC,SOF,P/f'{NAME}.qsf',P/f'{NAME}.sdc',*sorted(Path('rtl/board/p6').glob('*.v'))]
    if not all(p.is_file() for p in files):die('missing P6 source/vector/SOF')
    return {p.as_posix():sha(p) for p in files}

def verify_log(log,mode,cid=None,how=None,case=None):
    if re.search(r'^\s*FAIL\b',log,re.M):return False,'FAIL marker'
    if mode=='smoke':
        marks=['PASS Virtual JTAG P6_ID','PASS SRAM read/write, byte enable, high address, alias checks','PASS missing input word rejected by wrapper','PASS duplicate input word rejected by wrapper','PASS invalid opcode/profile rejected','PASS P6 SMOKE']
        return (all(m in log for m in marks),'smoke markers')
    marks=['PASS KEYGEN byte-exact','PASS SIGN byte-exact','PASS VERIFY_VALID',f'PASS P6 CASE {cid} chained KeyGen Sign Verify']
    if not all(m in log for m in marks):return False,'missing case markers'
    rows=re.findall(r'^RESULT (\S+) profile=(\d+) in=(\d+) out=(\d+) verified=(\d+) cycles=(\d+) core_ms=([\d.]+) host_ms=(\d+)\s*$',log,re.M)
    exp={'KEYGEN':(case['input_bytes'][0],case['output_bytes'][0],0),'SIGN':(case['input_bytes'][1],case['output_bytes'][1],0),'VERIFY_VALID':(case['input_bytes'][2],0,1)}
    seen=set()
    for j,m in enumerate(case['mutations'][1:],1):
        if how=='valid' or (how=='quick' and m[0] in seen):continue
        seen.add(m[0]);exp[f'VERIFY_MUTATION_{j}']=(case['input_bytes'][2],0,0)
        if f'PASS VERIFY_MUTATION_{j} target={m[0]} offset={m[1]}' not in log:return False,'missing mutation marker'
    if len(rows)!=len(exp) or set(r[0] for r in rows)!=set(exp):return False,'unexpected result rows'
    for label,pid,ni,no,v,cy,cm,hm in rows:
        if int(pid)!=case['profile'] or (int(ni),int(no),int(v))!=exp[label] or int(cy)<=0 or abs(float(cm)-int(cy)/50000)>0.0000011:return False,'invalid result fields'
    return True,'case markers and result rows'

def run_job(session,meta,case_by_id,mode,cid=None,how=None):
    tag='smoke' if mode=='smoke' else f'case{cid:02d}_{how}'
    if any(r['tag']==tag and r['pass'] for r in meta['runs']):print('SKIP already PASS in this session:',tag);return True
    stp=shutil.which('quartus_stp') or shutil.which('quartus_stp.exe')
    if not stp:die('quartus_stp not found; set Quartus PATH')
    attempt=1+sum(r['tag']==tag for r in meta['runs']); lp=session/f'{tag}_{attempt:02d}.log'
    args=[stp,'-t',str(HOST),mode]+([] if mode=='smoke' else [str(cid),how]);print('\n===',tag,'===',flush=True)
    begin=time.time(); rc=-1
    try:
        with lp.open('x',encoding='utf-8') as f:
            proc=subprocess.Popen(args,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,encoding='utf-8',errors='replace',bufsize=1)
            try:
                for line in proc.stdout:
                    print(line,end='',flush=True);f.write(line);f.flush()
                rc=proc.wait()
            except KeyboardInterrupt:
                proc.terminate();proc.wait();f.write('\nINTERRUPTED BY USER\n');rc=130
    except OSError as e:
        die(str(e))
    ok,reason=verify_log(lp.read_text(encoding='utf-8'),mode,cid,how,case_by_id.get(cid))
    rec=dict(tag=tag,case=cid,mode=how or mode,exit_code=rc,pass_marker_check=ok,reason=reason,log=lp.name,seconds=round(time.time()-begin,3))
    rec['pass']=rc==0 and ok;meta['runs'].append(rec);save(session/'session.json',meta)
    print(('PASS' if rec['pass'] else 'FAIL')+': '+tag+'; '+reason,flush=True)
    return rec['pass']

def report(session,meta,cases):
    valid={r['case'] for r in meta['runs'] if r['pass'] and r['case'] is not None}
    profiles={c['profile'] for c in cases if c['case'] in valid}; fit=[c for c in cases if c['fit']]
    smoke=any(r['pass'] and r['tag']=='smoke' for r in meta['runs'])
    negative=[r['tag'] for r in meta['runs'] if r['pass'] and r['mode'] in ('quick','all')]
    lines=['# P6 R01 hardware campaign (test vectors only)','',f'- Smoke: {"PASS" if smoke else "NOT PASS"}',f'- Passed distinct cases: {len(valid)}/{len(fit)} R01-compatible, {len(valid)}/36 full corpus',f'- Passed distinct profiles: {len(profiles)}/18',f'- Negative runs: {", ".join(negative) or "none"}',f'- Incompatible case IDs: {", ".join(str(c["case"]) for c in cases if not c["fit"])}','- External SRAM timing and CDC physical sign-off remain open. Not full 18-profile board acceptance.','','| Run | Status | Exit | Log |','|---|---|---:|---|']
    for r in meta['runs']:lines.append(f'| {r["tag"]} | {"PASS" if r["pass"] else "FAIL"} | {r["exit_code"]} | {r["log"]} |')
    (session/'summary.md').write_text('\n'.join(lines)+'\n',encoding='utf-8');print('\n'.join(lines))
    # One row per recorded result, including attempt and pass status; avoid double-counting retries.
    import csv
    with (session/'measurements.csv').open('w',encoding='utf-8',newline='') as f:
        w=csv.writer(f);w.writerow(['run','log','run_pass','operation','profile','input_bytes','output_bytes','verified','cycles','core_ms','host_ms'])
        for r in meta['runs']:
            for row in re.findall(r'^RESULT (\S+) profile=(\d+) in=(\d+) out=(\d+) verified=(\d+) cycles=(\d+) core_ms=([\d.]+) host_ms=(\d+)\s*$',(session/r['log']).read_text(encoding='utf-8'),re.M):w.writerow([r['tag'],r['log'],r['pass'],*row])

def main():
    ap=argparse.ArgumentParser();ap.add_argument('stage',choices=['inventory','first','coverage','negative','report']);ap.add_argument('--session',default='lab_20261214');ap.add_argument('--first-all',action='store_true');a=ap.parse_args()
    if not re.fullmatch(r'[A-Za-z0-9_-]+',a.session):die('invalid session name')
    cases=inventory(); by={c['case']:c for c in cases}; fit=[c for c in cases if c['fit']]
    if a.stage=='inventory':
        print('R01 compatible cases:')
        for c in fit:print(c['case'], 'profile',c['profile'],'max input',max(c['input_bytes']),'max output',max(c['output_bytes']))
        print(f'{len(fit)}/36 cases; {len(set(c["profile"] for c in fit))}/18 profiles');return
    session=Path('results/hardware/p6')/a.session
    if a.stage=='report':
        meta=json.loads((session/'session.json').read_text(encoding='utf-8'));report(session,meta,cases);return
    if subprocess.run(['git','diff','--exit-code',BASE,'--','rtl/system/','rtl/keccak/','tb/system/']).returncode:die('P5.6 source/vector differs; review before tests')
    ids=identity();session.mkdir(parents=True,exist_ok=True);mp=session/'session.json'
    if mp.exists():
        meta=json.loads(mp.read_text(encoding='utf-8'))
        if meta['identity']!=ids:die('source or SOF changed; use a new session after programming')
    else:
        meta=dict(baseline=BASE,identity=ids,runs=[]);save(mp,meta)
    if not by[18]['fit']:die('case 18 does not fit R01')
    if a.stage=='first':jobs=[('smoke',None,None),('case',18,'all' if a.first_all else 'quick')]
    elif a.stage=='coverage':
        if not any(r['pass'] and r['case']==18 for r in meta['runs']):die('run first successfully before coverage')
        done={r['case'] for r in meta['runs'] if r['pass']};jobs=[('case',c['case'],'valid') for c in sorted(fit,key=lambda c:(c['case']%2,c['case'])) if c['case'] not in done]
    else:
        if not any(r['pass'] and r['case']==18 for r in meta['runs']):die('run first successfully before negative')
        jobs=[('case',18,'all')]
    for mode,cid,how in jobs:
        if not run_job(session,meta,by,mode,cid,how):report(session,meta,cases);die('campaign stopped; keep log; investigate before continuing')
    report(session,meta,cases)
if __name__=='__main__':main()
