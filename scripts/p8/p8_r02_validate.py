#!/usr/bin/env python3
"""P8 R02 evidence validator. Run from p8-r02 root; no build, programming or git writes."""
import csv
import hashlib
import json
import re
import subprocess
from pathlib import Path
from decimal import Decimal

E = Path('results/evidence/p8')
H = Path('results/hardware/p8')
Q = Path('quartus/board/cross_p8_board_top')
R = E / 'p8a06_r01'
TOP = 'cross_p8_board_top'
TAG = 'p7-r01-hardware-pass'
BASE = 'd27099e90941db8ca22b7a881aa49f18744560ca'
SOF = Path('build/p8a06_r01/project/output_files/cross_p8_board_top.sof')
SOF_SHA = 'fa0c442e634596de6fbe521d4e9ec1dd9583a4c2a0289110ef7c7b995fbd7b71'
GUI_SHA = 'ed717adfdd9b86099c30e491dcd61021020dd9d6c07c8c15f509badfb1793ce5'
RTL_SHA = {
 'ctrl':'e44ba7f41e566755c8ba16b216d250c8e67d632b05ded2f2dd0917f521d01383',
 'led_status':'98e9c0723fc11ec21ea16ab9cc3338e7564e2020953022efc55fca0563e0a9d8',
 'bin2bcd':'c643ab231e4a1be51a9b4754e0f335523fcd6eca7200a2e8ea0440b87c10b152',
 'hex7seg':'837c3bb343e845c62884d528e1ab9dd6f9365cb549854d5bb3125e17101f8274',
 'hex_display':'a6df15e981cb2ca84b420afcdbb87f0ad621b3f17dc7cbabae8742d960d65b28',
 'lcd_writer':'dd92ea900f231213286d1233ba17f12771a8d9e9cac3771845c4d1e9f2010274',
 'lcd_text':'2b568377d21b2ef3d35056cdfe0512f897a0f28e5d4b7f1a11d3252d632a3334',
 'lcd_status':'6546e4b2fb8e7d166ad294c8736d5845a9d396d0c695557179acd310f7ab2a02',
 'dashboard':'996aba1881224a930857ccaf4fa89f413fa9d256d7a356e066c7e3ecb90c5bc8',
}
SIM = {'p8a02_r01':'P8A02 LED STATUS 20/20','p8a031_r01':'P8A031 BIN2BCD 18/18',
 'p8a032_r01':'P8A032 HEX7SEG 66/66','p8a033_r01':'P8A033 HEX DISPLAY 21/21',
 'p8a041_r01':'P8A041 LCD WRITER 12/12','p8a042_r01':'P8A042 LCD TEXT 12/12',
 'p8a043_r01':'P8A043 LCD STATUS 18/18','p8a051_fix01':'P8A051 DASHBOARD 13/13',
 'p8a052_r01':'P8A052 CTRL DASHBOARD 14/14'}
REF = {2:(1,13561,6100535,2250808,109,13152),4:(2,13561,12178555,3856852,109,12432),
 18:(9,5889,1741975,1145416,86,11980),20:(10,5885,3073376,1569680,86,9120),
 22:(11,5888,6015746,2816560,86,8960)}
VECTORS = [(18,'valid','130706_534633'),(18,'all','130908_057284'),(2,'valid','131630_366616'),
 (4,'valid','131856_742751'),(20,'valid','132013_908324'),(22,'valid','132125_645230')]
FAULT = 'fault_hardware_gui_20261222_132716_549507.log'
FAULT_OLD = 'fault_hardware_gui_20261222_132506_626794.log'
SPARK = 'spark_hardware_20261222_133635_656937.log'
RESULT = re.compile(r'^RESULT (\w+) profile=(\d+) in=(\d+) out=(\d+) verified=(\d+) cycles=(\d+) core_ms=([\d.]+) host_ms=(\d+)\s*$',re.M)

def require(ok, msg):
    if not ok: raise ValueError(msg)

def git(*args):
    return subprocess.check_output(['git', *args], encoding='utf-8').strip()

def read(p):
    return Path(p).read_text(encoding='latin1')

def sha(p, normalized=False):
    b=Path(p).read_bytes()
    return hashlib.sha256(b.replace(b'\r\n',b'\n') if normalized else b).hexdigest()

def exact(p, expected, normalized=False):
    require(sha(p, normalized)==expected, f'hash mismatch: {p}')

def contains(s, marker):
    require(marker in s, f'missing marker: {marker}')

def exit0(s):
    require(s.strip().endswith('Exit status: 0'), 'missing final exit 0')

def clean(s):
    require(not re.search(r'^\s*(?:#\s*)?(FAIL\b|ERROR\b|\*\*\s*(?:Fatal|Error))',s,re.M), 'failure marker present')

def say(msg): print('PASS',msg)

def pin_qsf(s):
    loc=re.findall(r'^set_location_assignment\s+PIN_(\w+)\s+-to\s+(\S+)\s*$',s,re.M)
    ios=re.findall(r'^set_instance_assignment -name IO_STANDARD "([^"]+)" -to (\S+)\s*$',s,re.M)
    require(len(loc)==len(ios)==124 and len({a for a,b in loc})==len({b for a,b in loc})==124 and len({b for a,b in ios})==124,'QSF pin count/duplicates')
    d=dict((b,a) for a,b in ios)
    require(set(d)=={b for a,b in loc},'QSF I/O set mismatch')
    return {b:(a,d[b]) for a,b in loc}

def sources(s):
    return [x.strip().strip('"') for x in re.findall(r'^set_global_assignment -name VERILOG_FILE (.+)$',s,re.M)]

def reports():
    flow=read(R/f'{TOP}.flow.rpt'); fit=read(R/f'{TOP}.fit.rpt'); sta=read(R/f'{TOP}.sta.rpt')
    expected={'Flow Status':'Successful','Device':'EP4CE115F29C7','Total logic elements':'57,538 / 114,480','Total registers':'25393','Total pins':'124 / 529','Total memory bits':'1,789,341 / 3,981,312','Embedded Multiplier 9-bit elements':'25 / 532'}
    for label,value in expected.items():
        require(re.search(r'^;\s*'+re.escape(label)+r'\s*;\s*'+re.escape(value),flow,re.M),f'flow {label}')
    require(re.search(r'^;\s*M9Ks\s*;\s*268 / 432',fit,re.M),'M9Ks')
    require(re.search(r'^;\s*\|cross_p8_dashboard:dashboard\|\s*;\s*934 \(0\)\s*;\s*628 \(0\)',fit,re.M),'dashboard hierarchy')
    fmax=[Decimal(x) for x in re.findall(r'^;\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz\s*;\s*clk\s*;',sta,re.M)]
    require(len(fmax)==2 and min(fmax)==Decimal('53.81') and max(fmax)==Decimal('59.11'),'Fmax mismatch')
    rows=[]; lines=sta.splitlines()
    for i,line in enumerate(lines):
        m=re.match(r'^; ((?:Slow|Fast) 1200mV (?:85|0)C) Model (Setup|Hold|Recovery|Removal|Minimum Pulse Width) Summary\s*;',line)
        if m:
            found=re.findall(r'^;\s*(clk|altera_reserved_tck)\s*;\s*(-?[\d.]+)\s*;\s*(-?[\d.]+)\s*;', '\n'.join(lines[i+1:i+9]),re.M)
            require(len(found)==2 and {x[0] for x in found}=={'clk','altera_reserved_tck'},'slack summary missing clocks')
            for clk,slack,tns in found:
                require(Decimal(slack)>0 and Decimal(tns)==0,'negative or zero slack / nonzero TNS')
                rows.append(dict(corner=m[1],check=m[2],clock=clk,slack_ns=slack,tns_ns=tns))
    require(len(rows)==30 and len({(x['corner'],x['check'],x['clock']) for x in rows})==30,'slack coverage')
    qsf=read(R/f'{TOP}.qsf'); pins=pin_qsf(qsf)
    actual={}
    for line in read(R/f'{TOP}.pin').splitlines():
        cols=[x.strip() for x in line.split(':')]
        if len(cols)==7 and cols[0] in pins:
            require(cols[0] not in actual and cols[6]=='Y','pin assignment duplicate or not user assigned')
            actual[cols[0]]=(cols[1],cols[3])
    require(actual==pins,'actual pin/standard mismatch')
    with (E/'p8a053_pin_plan.csv').open(newline='',encoding='utf-8-sig') as f:
        plan=list(csv.DictReader(f))
    require(len(plan)==77 and len({x['signal'] for x in plan})==77,'pin plan count')
    for x in plan:
        require(pins[x['signal']]==(x['pin'].removeprefix('PIN_'),x['io_standard_IF_default_jumpers_confirmed']),'pin plan mismatch')
    require(len(sources(qsf))==len(set(sources(qsf)))==64,'source count')
    require(re.search(r'create_clock\s+-name\s+clk\s+-period\s+20\.000',read(R/f'{TOP}.sdc')),'clock constraint')
    diag=read(E/'p8a06_r01_timing.log'); exit0(diag)
    contains(diag,'Design is not fully constrained for setup requirements'); contains(diag,'Design is not fully constrained for hold requirements')
    compile_log=read(E/'p8a06_r01_compile.log'); exit0(compile_log)
    contains(compile_log,'Full Compilation was successful. 0 errors, 561 warnings')
    require(not re.search(r'^\s*(Critical Warning|Error)\s*\(',compile_log,re.M),'compile error/critical warning')
    say('Quartus reports: 124/124 pins, 30/30 positive slacks, Fmax 53.81 MHz; external timing NOT signed off')
    return rows

def vector_log(s, case, variant):
    clean(s); p,kg,sign,ver,klen,slen=REF[case]
    contains(s,'PASS Virtual JTAG P6_ID'); contains(s,f'PASS P6 CASE {case} chained KeyGen Sign Verify')
    contains(s,f'PASS KEYGEN byte-exact ({klen} bytes)'); contains(s,f'PASS SIGN byte-exact ({slen} bytes)'); contains(s,'PASS VERIFY_VALID')
    expected=['KEYGEN','SIGN','VERIFY_VALID']+([f'VERIFY_MUTATION_{i}' for i in range(1,11)] if variant=='all' else [])
    rows=RESULT.findall(s)
    require([x[0] for x in rows]==expected,'vector result rows mismatch')
    for op,pid,ib,ob,valid,cycles,core,host in rows:
        require(int(pid)==p and int(cycles)>0 and int(host)>0,'vector fields')
        require(Decimal(core)==Decimal(cycles)/50000,'vector core time')
        if op=='KEYGEN': want=(32,klen,0,kg)
        elif op=='SIGN': want=(112,slen,0,sign)
        elif op=='VERIFY_VALID': want=(klen+slen,0,1,ver)
        else:
            want=(klen+slen,0,0,int(cycles)); contains(s,f'PASS {op} target=')
        require((int(ib),int(ob),int(valid),int(cycles))==want,f'vector mismatch {case} {op}')
    return rows

def check_cases(s, specs, prefix, marker):
    clean(s);contains(s,marker)
    rows=re.findall(r'^PASS ('+prefix+r'\d\d)\s+.*?expected=(\w+)\s+actual=(\w+)\s+layer=(\w+)',s,re.M)
    expected=[(f'{prefix}{i:02d}',a,a,b) for i,(a,b) in enumerate(specs,1)]
    require(rows==expected,f'{prefix} expected/actual/layer mismatch')
    return rows

def main():
    require(git('branch','--show-current')=='p8-r02','wrong branch')
    require(git('rev-parse',TAG+'^{commit}')==BASE,'wrong R01 tag')
    subprocess.run(['git','merge-base','--is-ancestor',BASE,'HEAD'],check=True)
    require(not git('diff','--cached','--name-only'),'staging not empty')
    subprocess.run(['git','diff','--exit-code',TAG,'--','rtl',':(exclude)rtl/board/p8/**','scripts/p6','scripts/p7','quartus/board/cross_p6_board_top'],check=True)
    say('frozen R01 tracked sources unchanged')
    exact(SOF,SOF_SHA); exact(Path('scripts/p8/p8_gui.py'),GUI_SHA,True)
    for mod,h in RTL_SHA.items(): exact(Path('rtl/board/p8')/f'cross_p8_{mod}.v',h,True)
    # Reuse the audited pure generation helpers without writing any files.
    import prepare_p8a053 as prep
    old=prep.frozen(prep.OLD_TOP)
    require(prep.make_top(old)==prep.NEW_TOP.read_text(encoding='utf-8'),'derived board top changed')
    project=Q/f'{TOP}.qsf'; expected=prep.make_qsf(prep.frozen(prep.OLD_DIR/(prep.OLD+'.qsf')),prep.pin_rows())
    require(project.read_text(encoding='utf-8')==expected,'canonical QSF changed')
    require(pin_qsf(read(project))==pin_qsf(read(R/f'{TOP}.qsf')),'compiled QSF pin mismatch')
    require(sources(read(project))==sources(read(R/f'{TOP}.qsf')),'compiled source list mismatch')
    require(read(Q/f'{TOP}.sdc')==read(R/f'{TOP}.sdc')==prep.frozen(prep.OLD_DIR/(prep.OLD+'.sdc')),'compiled SDC mismatch')
    require(read(Q/f'{TOP}.qpf').strip()==f'PROJECT_REVISION = "{TOP}"','QPF mismatch')
    for p in sources(read(project)): require((Q/p).is_file(),f'missing source {p}')
    say('bitstream, GUI, nine RTL source hashes, generated top/QSF verified')
    for name,mark in SIM.items():
        s=read(E/(name+'.log')); clean(s); exit0(s); contains(s,'# PASS '+mark)
        require(not re.search(r'Errors:\s*[1-9]',s),'simulation error count')
    require((E/'p8a051_r01.log').is_file(),'original dashboard regression failure missing')
    say('ModelSim 9/9 regression logs; initial dashboard attempt preserved')
    s=read(E/'p8b01_fix01_ui_selftest.log'); clean(s); exit0(s)
    require(re.findall(r'^PASS (U\d\d) ',s,re.M)==[f'U{i:02d}' for i in range(1,13)],'UI cases')
    contains(s,'PASS P8B GUI UI SELFTEST 12/12 (MOCK + FIXTURE ONLY)');say('GUI FIX01 12/12 MOCK + FIXTURE')
    timing=reports()
    s=read(H/'hw01_r01/programming.log');exit0(s)
    for marker in ('0x02A8476B','0x020F70DD',SOF.as_posix(),'Configuration succeeded','Successfully performed operation(s)'):contains(s,marker)
    s=read(H/'hw01_r01/smoke.log');clean(s);exit0(s)
    for marker in ('PASS Virtual JTAG P6_ID','PASS SRAM read/write, byte enable, high address, alias checks','PASS missing input word rejected by wrapper','PASS duplicate input word rejected by wrapper','PASS invalid opcode/profile rejected','PASS P6 SMOKE'):contains(s,marker)
    say('HW01 programming + smoke')
    vectors=[]
    for case,variant,t in VECTORS:
        p=H/'hw09_r01'/f'case{case}_{variant}_gui_20261222_{t}.log'
        rows=vector_log(read(p),case,variant)
        for row in rows: vectors.append((case,variant,*row))
    require(len(vectors)==28,'transaction count');say('HW09 28/28; 15/15 distinct valid cycle comparisons to R01; 10 mutations rejected')
    specs=[('VALID','BACKEND')]*2+[('INVALID','BACKEND')]*8+[('KEY_MISMATCH','PREFLIGHT'),('INVALID','BACKEND')]+[('FORMAT_REJECTED','PREFLIGHT')]*4+[('VALID','BACKEND')]
    fault=read(H/'hw10_r01'/FAULT)
    contains(fault,'mode=hardware | application data mutation only')
    frows=check_cases(fault,specs,'F','PASS P7 GUI FAULT LAB 17/17 mode=hardware executed=17 status=PASS')
    require((H/'hw10_r01'/FAULT_OLD).is_file(),'first fault attempt not preserved')
    say('HW10 17/17 accepted run; earlier failed/incomplete attempt preserved')
    spark=read(H/'hw11_r01'/SPARK)
    contains(spark,'mode=HARDWARE source=synthetic inner_spark_verify=NOT_EXECUTED')
    contains(spark,'report_bytes=822 header_bytes=63 signature_bytes=11980 frame_bytes=12865 digest_bytes=32')
    specs=[('OUTER_INVALID','BACKEND')]*2+[('CHALLENGE_MISMATCH','FRESHNESS'),('FORMAT_REJECTED','PREFLIGHT'),('OUTER_VALID','BACKEND'),('NO_ACTIVE_CHALLENGE','FRESHNESS'),('CHALLENGE_MISMATCH','FRESHNESS'),('OUTER_VALID','BACKEND')]
    srows=check_cases(spark,specs,'S','PASS P7 SPARK OUTER DEMO 8/8 mode=hardware inner_spark_verify=NOT_EXECUTED');say('HW11 8/8 outer only')
    recovery=read(H/'hw12_r01/gui.log')
    states=re.findall(r'^GUI mode=(\w+) status=(.+)$',recovery,re.M)
    require(states==[('HARDWARE',x) for x in ['BUSY','SYSTEM ERROR','BUSY','SIGNATURE VALID','BUSY','SIGNATURE INVALID']],'HW12 state sequence')
    names=[]
    for line in read(H/'hw12_r01/screenshots_sha256.txt').splitlines():
        h,n=line.split();require(re.fullmatch(r'hw12_0[1-4]_[a-z_]+\.webp',n),'unexpected screenshot filename');exact(H/'hw12_r01'/n,h);names.append(n)
    require(set(names)=={'hw12_01_system_error.webp','hw12_02_recovered_valid.webp','hw12_03_recovered_invalid.webp','hw12_04_session_history.webp'} and len(names)==4,'four distinct screenshot hashes required')
    say('HW12 six hardware statuses and screenshot hashes; no mid-transaction disconnect claim')
    for p in [H/'hw04_r01/hw04_text.crosssig',H/'hw07_r01/hw07_image.crosssig']:
        require(p.stat().st_size==12023,'signature container size');require(p.read_bytes()[:8]==b'CROSSSIG','signature mode magic')
    require((H/'hw07_r01/lenna_modified.png').stat().st_size==473868,'modified image size')
    kp=Path.home()/'.cross-security-studio/keys/hardware/key-key-p8-hw03-r01'
    require((kp/'secret_key.bin').stat().st_size==32 and (kp/'public_key.bin').stat().st_size==54,'key size check')
    say('HW03 key sizes / HW04 HW07 container sizes (no secret read or export)')
    out=E/'hw13_r02_acceptance.json'
    summary=dict(status='PASS_AUTOMATED_EVIDENCE_CHECKS',baseline=BASE,head_before_freeze=git('rev-parse','HEAD'),bitstream_sha256=SOF_SHA,gui_sha256_lf=GUI_SHA,modelsim_suites=9,gui_mock_fixture_checks=12,pins=124,min_fmax_mhz=53.81,logic_elements=57538,dashboard_le=934,registers=25393,m9k=268,slacks=timing,vector_transactions=len(vectors),valid_cycle_comparisons=15,fault_cases=len(frows),spark_outer_cases=len(srows),recovery_states=states,limitations=['HW02-HW08 display observations are manual; not established by automated log checks','HW10 first failed/incomplete attempt preserved; cause not inferred','HW12 recovery is GUI/host evidence, no direct post-recovery HEX evidence','external SRAM I/O timing and CDC not fully signed off','SPARK inner proof/network/TPM not executed','Bitstream file hash is checked, not a cryptographic readback of configured FPGA'])
    out.write_text(json.dumps(summary,indent=2)+'\n',encoding='utf-8')
    with (E/'hw13_reference_metrics.csv').open('w',newline='',encoding='utf-8') as f:
        w=csv.writer(f);w.writerow(['case','variant','operation','profile','input_bytes','output_bytes','verified','cycles','core_ms','host_ms']);w.writerows(vectors)
    print('WROTE',out);print('PASS HW13.2 AUTOMATED EVIDENCE CHECKS (manual evidence review and Git freeze pending)')

if __name__=='__main__':
    try: main()
    except (ValueError,OSError,KeyError,subprocess.CalledProcessError) as exc:
        raise SystemExit('FAIL HW13.2: '+str(exc))
