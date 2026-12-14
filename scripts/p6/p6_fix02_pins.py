#!/usr/bin/env python3
"""P6 R01 Fix 02: repair QSF node names only; no RTL changes."""
from pathlib import Path
import argparse, re

PINS = {'CLOCK_50': 'PIN_Y2', 'KEY[0]': 'PIN_M23', 'LEDR[0]': 'PIN_G19', 'LEDR[1]': 'PIN_F19', 'LEDR[2]': 'PIN_E19', 'LEDR[3]': 'PIN_F21', 'SRAM_ADDR[0]': 'PIN_AB7', 'SRAM_ADDR[1]': 'PIN_AD7', 'SRAM_ADDR[2]': 'PIN_AE7', 'SRAM_ADDR[3]': 'PIN_AC7', 'SRAM_ADDR[4]': 'PIN_AB6', 'SRAM_ADDR[5]': 'PIN_AE6', 'SRAM_ADDR[6]': 'PIN_AB5', 'SRAM_ADDR[7]': 'PIN_AC5', 'SRAM_ADDR[8]': 'PIN_AF5', 'SRAM_ADDR[9]': 'PIN_T7', 'SRAM_ADDR[10]': 'PIN_AF2', 'SRAM_ADDR[11]': 'PIN_AD3', 'SRAM_ADDR[12]': 'PIN_AB4', 'SRAM_ADDR[13]': 'PIN_AC3', 'SRAM_ADDR[14]': 'PIN_AA4', 'SRAM_ADDR[15]': 'PIN_AB11', 'SRAM_ADDR[16]': 'PIN_AC11', 'SRAM_ADDR[17]': 'PIN_AB9', 'SRAM_ADDR[18]': 'PIN_AB8', 'SRAM_ADDR[19]': 'PIN_T8', 'SRAM_DQ[0]': 'PIN_AH3', 'SRAM_DQ[1]': 'PIN_AF4', 'SRAM_DQ[2]': 'PIN_AG4', 'SRAM_DQ[3]': 'PIN_AH4', 'SRAM_DQ[4]': 'PIN_AF6', 'SRAM_DQ[5]': 'PIN_AG6', 'SRAM_DQ[6]': 'PIN_AH6', 'SRAM_DQ[7]': 'PIN_AF7', 'SRAM_DQ[8]': 'PIN_AD1', 'SRAM_DQ[9]': 'PIN_AD2', 'SRAM_DQ[10]': 'PIN_AE2', 'SRAM_DQ[11]': 'PIN_AE1', 'SRAM_DQ[12]': 'PIN_AE3', 'SRAM_DQ[13]': 'PIN_AE4', 'SRAM_DQ[14]': 'PIN_AF3', 'SRAM_DQ[15]': 'PIN_AG3', 'SRAM_CE_N': 'PIN_AF8', 'SRAM_OE_N': 'PIN_AD5', 'SRAM_WE_N': 'PIN_AE8', 'SRAM_LB_N': 'PIN_AD4', 'SRAM_UB_N': 'PIN_AC4'}
Q = Path('quartus/board/cross_p6_board_top/cross_p6_board_top.qsf')

def stop(s):
    raise SystemExit('FAIL: '+s)

def norm(s):
    s=s.strip()
    if s.startswith('"') and s.endswith('"'): s=s[1:-1]
    if s.startswith('{') and s.endswith('}'): s=s[1:-1]
    return s

def apply(root):
    p=root/Q
    raw=p.read_bytes(); txt=raw.decode('utf-8')
    loc={}; io={}; changed=0; lines=[]
    for line in txt.splitlines(keepends=True):
        m=re.match(r'^(\s*set_location_assignment\s+)(PIN_\w+)(\s+-to\s+)([^\r\n]+?)([ \t]*)(\r?\n)?$',line)
        k='loc'
        if not m:
            m=re.match(r'^(\s*set_instance_assignment\s+-name\s+IO_STANDARD\s+)("[^"]+"|[^\s]+)(\s+-to\s+)([^\r\n]+?)([ \t]*)(\r?\n)?$',line)
            k='io'
        if m:
            n=norm(m[4]); val=norm(m[2]); target=loc if k=='loc' else io
            if n not in PINS or n in target: stop('Unexpected or duplicate '+k+' assignment: '+n)
            target[n]=val
            if '{' in m[4] or '}' in m[4]:
                line=m[1]+m[2]+m[3]+n+m[5]+(m[6] or '')
                changed+=1
        lines.append(line)
    if loc!=PINS: stop('Pin location assignments do not match expected DE2-115 mapping')
    if set(io)!=set(PINS): stop('Missing or extra I/O standards')
    for n,std in io.items():
        allowed=({'2.5 V','3.3-V LVTTL'} if n=='KEY[0]' else {'2.5 V'} if n.startswith('LEDR') else {'3.3-V LVTTL'})
        if std not in allowed: stop('Unexpected I/O standard for '+n+': '+std)
    if changed:
        backup=root/'results/evidence/p6/cross_p6_board_top.pre_fix02.qsf'
        backup.parent.mkdir(parents=True,exist_ok=True)
        if backup.exists() and backup.read_bytes()!=raw: stop('Existing backup differs; refusing overwrite')
        if not backup.exists(): backup.write_bytes(raw)
        p.write_bytes(''.join(lines).encode('utf-8'))
    print('PASS: 47 pin locations and 47 I/O standards checked')
    print('PASS: corrected %d QSF target names' % changed)
    print('KEY[0] I/O standard:',io['KEY[0]'],'-- confirm JP7 physically')
    print('P5.6 RTL untouched; recompile required before programming')

def check(root):
    d=root/Q.parent/'output_files'
    path=d/'cross_p6_board_top.pin'
    if not path.is_file(): stop('Missing pin report: '+str(path))
    got={}
    for l in path.read_text(errors='replace').splitlines():
        f=[x.strip() for x in l.split(':')]
        if len(f)>2 and f[0] in PINS:
            if f[0] in got: stop('Duplicate pin report row: '+f[0])
            got[f[0]]=f[1] if f[1].startswith('PIN_') else 'PIN_'+f[1]
    mismatches=[f'{n}: expected {p}, got {got.get(n,"MISSING")}' for n,p in PINS.items() if got.get(n)!=p]
    if mismatches: stop('Pin report mismatch\n'+'\n'.join(mismatches))
    for kind in ('map','fit','sta'):
        rpt=d/f'cross_p6_board_top.{kind}.rpt'
        if not rpt.is_file(): stop('Missing report '+str(rpt))
        if re.search(r'^\s*Critical Warning\s*\((?:169085|136021)\)',rpt.read_text(errors='replace'),re.M): stop('Pin/assignment warning remains in '+str(rpt))
    print('PASS: 47/47 physical locations match DE2-115 pin report')
    print('PASS: no Critical Warning 169085 or 136021 in map/fit/sta reports')
    print('NOTE: this is a pin-location check, not timing/CDC or board sign-off')

if __name__=='__main__':
    ap=argparse.ArgumentParser(); ap.add_argument('--repo',default='.'); ap.add_argument('--check-pin',action='store_true'); a=ap.parse_args()
    (check if a.check_pin else apply)(Path(a.repo).resolve())
