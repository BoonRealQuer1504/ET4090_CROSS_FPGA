import json,re,sys,shutil
from pathlib import Path
R=Path(__file__).resolve().parents[1]; V=R/'results/verification'
mode=sys.argv[1] if len(sys.argv)>1 else 'full'
assert mode in ('quick','full','eval')
sim_mode='quick' if mode=='quick' else 'full'
meta=json.loads((V/'pqc_system_summary.json').read_text()); assert meta['reference_revision']=='7e9a4d93ab072b7c59f89589d0eb2d90751330fb'
assert len(meta['jobs'])==36
expected={}
for j in meta['jobs']:
    cid=j['case'];pid=j['profile'];b=j['sk'];pk=j['pk'];ml=j['message'];sig=j['signature'];assert cid//2==pid
    if sim_mode=='quick' and cid not in (0,18):continue
    expected[cid,0,0]=(pid,0,b,b+pk)
    expected[cid,1,0]=(pid,0,2*b+b//2+ml,sig)
    for v in range(11):
        if v and (cid not in (0,18) or sim_mode=='quick' and v not in (1,7)):continue
        expected[cid,2,v]=(pid,int(v==0),pk+ml+sig,0)
s=(R/f'results/simulation/pqc_system_{sim_mode}.log').read_text(errors='replace')
assert not re.search(r'^#\s*(?:FAIL|\*\* (?:Fatal|Error):|Errors:\s*[1-9]\d*)',s,re.M)
labels='case profile op variant verified in out cycles reads writes stalls'.split()
pat=r'^# PASS '+' '.join(k+r'=(\d+)' for k in labels)+r'\s*$'
rows=[tuple(map(int,r)) for r in re.findall(pat,s,re.M)];n=len(expected);copies,rem=divmod(len(rows),n);assert copies and not rem,(len(rows),n)
base=rows[:n];assert all(rows[i*n:(i+1)*n]==base for i in range(copies));assert len({(r[0],r[2],r[3]) for r in base})==n
for cid,pid,op,var,ok,ni,no,cy,rd,wr,st in base:
    assert (pid,ok,ni,no)==expected[cid,op,var];assert cy>0
    if op==0:assert rd==wr==st==0
    else:assert rd>0 and wr>0 and st>0
kg=sum(r[2]==0 for r in base);sg=sum(r[2]==1 for r in base);acc=sum(r[2]==2 and r[4] for r in base);rej=sum(r[2]==2 and not r[4] for r in base)
assert (kg,sg,acc,rej)==((2,2,2,4) if sim_mode=='quick' else (36,36,36,20))
for marker in ('PASS invalid opcode and profile rejected','PASS reset during active command','PASS chained RTL keys and signatures; busy start ignored; no external reset between commands',f'PASS keygen={kg} sign={sg} accepted={acc} rejected={rej}','PASS P5.6 CROSS system integration regression'):
    assert len(re.findall(r'^# '+re.escape(marker)+r'\s*$',s,re.M))==copies,marker
report=['# P5.6 CROSS unified system integration','',f'RTL simulation: PASS ({sim_mode})',f'C reference: {meta["reference_revision"]}',f'{n} transactions; KeyGen {kg}; Sign {sg}; Verify accepted {acc}; rejected {rej}.',f'Transcript copies counted once: {copies}.',f'Total RTL cycles: {sum(r[7] for r in base)}','Chained RTL key and signature data; logical scratch; no external reset between commands.','External entropy; no secure RNG or RAM zeroization.','']
summary=dict(mode=sim_mode,transactions=n,keygen=kg,sign=sg,accepted=acc,rejected=rej,rows=[dict(zip(labels,r)) for r in base],reference_revision=meta['reference_revision'])
print(f'PASS: {n} integrated transactions; KeyGen={kg} Sign={sg} Verify={acc}/{rej}')
if mode=='eval':
    name='cross_pqc_system_eval';P=R/'quartus/system'/name;O=P/'output_files';E=R/'results/evidence/pqc_system';E.mkdir(parents=True,exist_ok=True)
    def rpt(ext):
        p=O/f'{name}.{ext}.rpt';shutil.copy2(p,E/p.name);return p.read_text(errors='replace')
    flow,fit,sta=map(rpt,('flow','fit','sta'))
    assert re.search(r'Flow Status\s*;\s*Successful',flow);assert 'EP4CE115F29C7' in flow+fit
    assert not any(re.search(r'^\s*(?:Critical Warning|Error)\s*\(',p.read_text(errors='replace'),re.M) for p in O.glob('*.rpt'))
    assert re.search(r';\s*clk\s*;\s*Base\s*;\s*20\.000\s*;\s*50\.0 MHz',sta)
    fs=re.findall(r';\s*([\d.]+) MHz\s*;\s*([\d.]+) MHz\s*;\s*clk\s*;',sta);assert fs
    fmax=min(float(v) for pair in fs for v in pair);assert fmax>=50,fmax
    resources={}
    for k,lim in [('Total logic elements',114480),('Total registers',None),('Total memory bits',3981312),('M9Ks',432),('Embedded Multiplier 9-bit elements',532)]:
        m=re.search(r'^\s*;\s*'+re.escape(k)+r'\s*;\s*([^;\r\n]+)',fit,re.M);assert m,k;resources[k]=m[1].strip()
        if lim is not None:
            a=re.search(r'([\d,]+)\s*/\s*([\d,]+)',m[1]);assert a and int(a[2].replace(',',''))==lim and int(a[1].replace(',',''))<=lim,(k,m[1])
    slacks={}
    for k in ('setup','hold','recovery','removal','minimum pulse width'):
        vals=[float(x) for x in re.findall(r'Worst-case '+k+r' slack is\s+(-?[\d.]+)',sta)]
        if k in ('setup','hold'):assert len(vals)>=3,(k,vals)
        if vals:assert min(vals)>=0,(k,vals);slacks[k]=min(vals)
    assert 'minimum pulse width' in slacks
    for file in ('timing_diagnostics.rpt','unconstrained_paths.rpt'):
        assert (P/file).is_file(),file;shutil.copy2(P/file,E/file)
    report+=['Quartus: PASS (reported constrained checks)','',f'Minimum Fmax: {fmax:.2f} MHz',*[f'- {k}: {v}' for k,v in resources.items()],*[f'- Worst {k} slack: {v:.3f} ns' for k,v in slacks.items()],f'Unconstrained paths notice: {"not fully constrained" in sta.lower()}','Review timing diagnostics separately. Virtual pins; no board timing sign-off.','']
    summary.update(resources=resources,minimum_fmax_mhz=fmax,worst_slack_ns=slacks,board_validated=False)
    print('PASS: Quartus resources and constrained timing')
report+=['| '+' | '.join(labels+['ms at 50 MHz'])+' |','|'+'---:|'*(len(labels)+1)]+['| '+' | '.join(map(str,r))+f' | {r[7]/50000:.3f} |' for r in base]
name='pqc_system_'+mode+'_validation';(V/(name+'.md')).write_text('\n'.join(report)+'\n');(V/(name+'.json')).write_text(json.dumps(summary,indent=2)+'\n');print('PASS:',V/(name+'.md'))
