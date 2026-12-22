#!/usr/bin/env python3
"""R02 closeout: revalidate, document, archive locally, allowlist commit, atomic publish."""
import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from datetime import datetime
import zipfile

E=Path('results/evidence/p8'); H=Path('results/hardware/p8')
Q=Path('quartus/board/cross_p8_board_top'); R=E/'p8a06_r01'
SOF=Path('build/p8a06_r01/project/output_files/cross_p8_board_top.sof')
BASE='d27099e90941db8ca22b7a881aa49f18744560ca'
START='d046169e38b33ff48a7a843f48b9045c14e8517e'
TAG='p8-r02-hardware-pass'; BRANCH='p8-r02'
VALIDATOR_SHA='6cc488ff394dcf16c16604d5ed9c9efde21dc171a720e6f96742ad097ca36382'
SOF_SHA='fa0c442e634596de6fbe521d4e9ec1dd9583a4c2a0289110ef7c7b995fbd7b71'
MODS='ctrl led_status bin2bcd hex7seg hex_display lcd_writer lcd_text lcd_status dashboard board_top'.split()
TBS='led_status bin2bcd hex7seg hex_display lcd_writer lcd_text lcd_status dashboard ctrl_dashboard'.split()
DOS='031 032 033 041 042 043 051 052'.split()
SIM='02_r01 031_r01 032_r01 033_r01 041_r01 042_r01 043_r01 051_r01 051_fix01 052_r01'.split()
VECTORS=['case18_valid_gui_20261222_130706_534633.log','case18_all_gui_20261222_130908_057284.log','case2_valid_gui_20261222_131630_366616.log','case4_valid_gui_20261222_131856_742751.log','case20_valid_gui_20261222_132013_908324.log','case22_valid_gui_20261222_132125_645230.log']
FAULTS=['fault_hardware_gui_20261222_132506_626794.log','fault_hardware_gui_20261222_132716_549507.log']
SPARK='spark_hardware_20261222_133635_656937.log'
MANUAL=[('HW03','KeyGen',5897,363,5897,'hw03_gui.webp','hw03_board.webp'),('HW04','Sign text',1741953,26900,1741953,'hw04_gui.webp','hw04_sign_board.webp'),('HW04','Self-Verify text',1145367,26996,None,'hw04_gui.webp',''),('HW05','Verify text valid',1145367,27749,1145367,'hw05_gui.webp','hw05_board.webp'),('HW06','Verify text invalid',1145393,25837,1145393,'hw06_gui.webp','hw06_board.webp'),('HW07','Sign image',1741956,26614,1741956,'hw07_sign_gui.webp','hw07_sign_board.webp'),('HW07','Verify original image',1145404,27124,1145404,'hw07_valid_gui.webp','hw07_valid_board.webp'),('HW07','Verify modified image',1145390,26135,1145390,'hw07_invalid_gui.webp','hw07_invalid_board.webp'),('HW09','Case 18 reference Sign',1741975,26677,1741975,'hw09_v01_gui.webp','hw09_v01_sign_board.webp'),('HW12','Recovered valid',1145367,27291,None,'hw12_02_recovered_valid.webp',''),('HW12','Recovered invalid',1145393,26724,None,'hw12_03_recovered_invalid.webp','')]

def need(ok,msg):
    if not ok: raise RuntimeError(msg)
def sha(p): return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def normsha(p): return hashlib.sha256(Path(p).read_bytes().replace(b'\r\n',b'\n')).hexdigest()
def git(*a): return subprocess.check_output(['git',*a],text=True,encoding='utf-8').strip()
def run(*a): subprocess.run(list(a),check=True)
def write(p,s):
    p=Path(p); p.parent.mkdir(parents=True,exist_ok=True)
    p.write_bytes(s.encode('utf-8'))
def copy(src,dst):
    src,dst=Path(src),Path(dst)
    need(src.is_file() and not src.is_symlink(),f'missing/unsafe file: {src}')
    dst.parent.mkdir(parents=True,exist_ok=True)
    if dst.exists(): need(sha(src)==sha(dst),f'would overwrite different file: {dst}')
    else: shutil.copy2(src,dst)
    need(sha(src)==sha(dst),f'copy mismatch: {dst}')
def remote_refs():
    return {r:h for h,r in (l.split('\t') for l in git('ls-remote','origin','refs/heads/main','refs/heads/'+BRANCH,'refs/tags/p7-r01-hardware-pass','refs/tags/p7-r01-hardware-pass^{}','refs/tags/'+TAG,'refs/tags/'+TAG+'^{}').splitlines())}

def selection():
    sources=[Path(f'rtl/board/p8/cross_p8_{m}.v') for m in MODS]+[Path(f'tb/board/p8/tb_cross_p8_{m}.v') for m in TBS]+[Path(f'sim/scripts/run_p8a{n}.do') for n in DOS]
    sources += [Path('scripts/p8')/n for n in ['p8_gui.py','prepare_p8a053.py','p8_timing_diagnostics.tcl','p8_r02_validate.py','p8_r02_finalize.py']]
    sources += [Q/f'cross_p8_board_top.{x}' for x in ['qpf','qsf','sdc']]
    evidence=[E/f'p8a{n}.log' for n in SIM]+[E/n for n in ['p8a053_pin_plan.csv','p8a053_prepare.log','p8a053_project.log','p8a06_r01_compile.log','p8a06_r01_summary.log','p8a06_r01_timing.log','p8b01_ui_selftest.log','p8b01_fix01_ui_selftest.log','hw10_validation.log','hw11_validation.log','hw13_validation.log','hw13_r02_acceptance.json','hw13_reference_metrics.csv','hw13_manual_metrics.csv','hw13_photo_manifest.csv','hw13_final_report.md']]
    evidence += [R/n for n in ['bitstream_sha256.txt','cross_p8_board_top.fit.rpt','cross_p8_board_top.flow.rpt','cross_p8_board_top.map.rpt','cross_p8_board_top.pin','cross_p8_board_top.qsf','cross_p8_board_top.sdc','cross_p8_board_top.sta.rpt','timing_diagnostics.rpt','unconstrained_paths.rpt']]
    evidence += [H/'hw01_r01'/n for n in ['programming.log','smoke.log']]+[H/'hw09_r01'/n for n in VECTORS]+[H/'hw10_r01'/n for n in FAULTS]+[H/'hw11_r01'/SPARK,H/'hw12_r01/gui.log',H/'hw12_r01/screenshots_sha256.txt']
    return sources+evidence

def report(a):
    s=['# Nghiệm thu CROSS FPGA R02 — Phase 8','', 'Ngày kiểm thử: 22/12/2026. DE2-115, EP4CE115F29C7, clock 50 MHz; Quartus Prime Lite 18.1 và ModelSim 10.5b.','',f'- Baseline R01: `{BASE}`.','- GUI: CROSS Security Studio R02 FIX01.','- Kết quả: PASS chức năng prototype trong phạm vi đã kiểm thử; không phải sign-off toàn bộ thiết kế.','- Nguồn: validator HW13.2, log gốc, số liệu chép từ ảnh thực nghiệm và quan sát người vận hành.','- SHA-256 SOF: `'+SOF_SHA+'`.','- SHA-256 GUI (LF): `'+a['gui_sha256_lf']+'`.','', '## 1. Tài nguyên và timing','', '| Chỉ tiêu | R01 | R02 |','|---|---:|---:|','| Logic elements | 56681 | 57538 |','| Registers | 24765 | 25393 |','| Memory bits | 1789341 | 1789341 |','| M9K | 268 | 268 |','| Embedded 9-bit multiplier | 25 | 25 |','| Fmax nhỏ nhất của clk (MHz) | 52.74 | 53.81 |','| Pin sử dụng | 47 | 124 |','', 'Dashboard riêng: 934 LE, 628 registers. Tăng ròng 857 LE (1,51% so với R01). Pin location và I/O standard 124/124. 30/30 dòng slack summary dương, TNS=0, chỉ trong phạm vi đã constraint. Clock JTAG 10 MHz là constraint do IP khai báo, không phải tốc độ đo. Compile 0 errors, 561 warnings, không có critical warning theo log kiểm tra.','', '| Timing check | Worst slack (ns) |','|---|---:|']
    for c in ['Setup','Hold','Recovery','Removal','Minimum Pulse Width']:
        s.append(f'| {c} | {min(float(r["slack_ns"]) for r in a["slacks"] if r["check"]==c):.3f} |')
    s += ['','## 2. Ma trận nghiệm thu','', '| Mốc | Kết quả và bằng chứng |','|---|---|','| P8A ModelSim | 9/9 suite PASS; lưu lần dashboard ban đầu FAIL và fix01 PASS |','| P8B GUI | 12/12 Mock + fixture, Windows; nút Sign/Verify kiểm tra trực quan |','| HW01 | Programming + smoke PASS, checksum 0x02A8476B |','| HW02 | READY, HEX blank và trạng thái LED quan sát từ ảnh; chu kỳ heartbeat không đo bằng ảnh tĩnh |','| HW03 | KeyGen PASS; SK 32 B, PK 54 B; HEX khớp GUI |','| HW04 | Sign + Self-Verify PASS qua GUI; ảnh board tại Sign DONE, không có ảnh riêng Self-Verify |','| HW05–06 | Verify văn bản gốc VALID và sửa đổi INVALID; GUI/HEX khớp |','| HW07 | Sign ảnh, Verify gốc VALID, thêm 37 B metadata INVALID; thiếu số cycles riêng của Self-Verify ảnh |','| HW08 | 7/7 đối chiếu GUI/HEX ứng dụng; thêm 1 đối chiếu Sign reference ở HW09 |','| HW09 | 6 lượt, 28/28 giao dịch (25 giao dịch phân biệt theo vector/operation), 5 profile, 10 mutation bị từ chối |','| HW10 | 17/17 lần đạt: 3 valid, 9 invalid, 5 preflight; lần đầu không đạt được bảo lưu |','| HW11 | 8/8 outer signature và freshness; 4 Verify FPGA, 4 kiểm tra Host |','| HW12 | Log 6 trạng thái đúng thứ tự, cùng phiên HARDWARE; không có ảnh HEX sau phục hồi |','| HW13 | Validator PASS; freeze bằng commit/tag riêng, kiểm tra remote sau push |','', '## 3. Số liệu ứng dụng (chép từ ảnh)','', '| Test | Operation | Cycles | Core ms @50 MHz | Host ms | HEX cycles |','|---|---|---:|---:|---:|---:|']
    for hw,op,cy,host,hx,_,_ in MANUAL: s.append(f'| {hw} | {op} | {cy} | {cy/50000:.6f} | {host} | {hx if hx is not None else "N/A"} |')
    s += ['','Dữ liệu ký văn bản 10 B, ảnh 473831 B, ảnh thêm metadata 473868 B; cả hai container chữ ký 12023 B, raw signature 11980 B. Digest domain-separated SHA-256 32 B do Host tạo. Host time bao gồm core, giao tiếp và điều khiển; chưa tách riêng thông lượng JTAG.','', '## 4. Reference regression: cùng vector R01/R02','', '| Case | Profile | KeyGen cycles | Sign cycles | Verify cycles |','|---:|---:|---:|---:|---:|']
    with (E/'hw13_reference_metrics.csv').open(encoding='utf-8',newline='') as f: rows=list(csv.DictReader(f))
    for case in [2,4,18,20,22]:
        rr=[r for r in rows if int(r['case'])==case and r['variant']=='valid']; need(len(rr)==3,'reference report rows')
        s.append('| '+ ' | '.join([str(case),rr[0]['profile']]+[r['cycles'] for r in rr])+' |')
    s += ['','15/15 phép đối chiếu cycles với R01 trùng khớp; 0% overhead chu kỳ trên năm vector này, không suy rộng cho toàn bộ cấu hình. KeyGen và Sign byte-exact. CSV lưu đủ 28 giao dịch, gồm cả 10 mutation.','', '## 5. Fault và SPARK','', 'Fault Lab: 12 Verify thực trên FPGA, 5 preflight; Verify dao động 1145383–1145420 cycles (740 ns). Lần đầu 13:25:06 không đạt, lần sau 13:27:16 đạt 17/17; chưa xác định nguyên nhân lần đầu. Replay chữ ký thường là đối chứng VALID.','', 'SPARK synthetic: report 822 B, header 63 B, signature 11980 B, frame 12865 B, digest 32 B. S01/S02 invalid; S03 nonce mismatch; S04 truncated; S05 valid; S06 replay no active challenge; S07 old frame mismatch; S08 valid. Không kiểm chứng inner SPARK, mạng ECU hoặc TPM.','', '## 6. Giới hạn và hướng phát triển','', '- SRAM external I/O timing và CDC chưa được sign-off; TimeQuest còn đường thiếu input/output delay. Không suy diễn Fmax thành bảo đảm toàn bộ giao tiếp.','- JTAG/Host latency lớn hơn core latency; chưa đo riêng chi phí từng khâu.','- Không khẳng định constant-time hay chống side-channel.','- HW12 kiểm thử mất kết nối lúc nghỉ; không kiểm thử ngắt giữa giao dịch. Log không tự chứng minh không reset/reprogram.','- Hash SOF xác nhận file local, không phải readback mật mã FPGA.','- Các số liệu/ảnh HW02–HW08 là bằng chứng quan sát thủ công; không phải toàn bộ được validator tái đo.','- RTL Viewer / Technology Map Viewer và phân tích hướng ASIC là công việc riêng, không nằm trong phạm vi freeze Phase 8.','', '## 7. Tái lập và lưu trữ','', '- `scripts/p8/p8_r02_validate.py`: kiểm tra log, source, report và SOF trong worktree hiện có.','- `hw13_reference_metrics.csv`, `hw13_manual_metrics.csv`, `hw13_photo_manifest.csv`: số liệu và hash ảnh gốc.','- Ảnh cá nhân, file chữ ký, public key, ảnh nguồn và SOF được giữ trong archive local; secret key không đọc, không xuất, không commit.','- Tag `p8-r02-hardware-pass` là nghiệm thu chức năng prototype, không phải chứng nhận an toàn hay timing sign-off.','- `main` và tag R01 được giữ nguyên.','']
    return '\n'.join(s)

def main():
    ap=argparse.ArgumentParser(); ap.add_argument('--publish',action='store_true',required=True); args=ap.parse_args()
    bundle=Path(__file__).resolve().parent
    need(git('rev-parse','--show-toplevel').replace('\\','/').rstrip('/').casefold()==Path.cwd().resolve().as_posix().casefold(),'run from repo root')
    need(git('branch','--show-current')==BRANCH and git('rev-parse','HEAD')==START,'unexpected branch/HEAD; stop and inspect, do not reset')
    need(not git('diff','--cached','--name-only'),'staging must be empty')
    need(git('rev-parse','p7-r01-hardware-pass^{commit}')==BASE,'R01 tag mismatch')
    need(not git('tag','--list',TAG),'local R02 tag already exists; do not overwrite')
    url=git('remote','get-url','origin'); need(url.lower().rstrip('/').removesuffix('.git') in ['https://github.com/boonrealquer1504/et4090_cross_fpga','git@github.com:boonrealquer1504/et4090_cross_fpga','ssh://git@github.com/boonrealquer1504/et4090_cross_fpga'],'unexpected origin')
    before=remote_refs(); need(before.get('refs/heads/main')==BASE and before.get('refs/heads/'+BRANCH)==START,'unexpected remote main/branch')
    need(before.get('refs/tags/p7-r01-hardware-pass^{}',before.get('refs/tags/p7-r01-hardware-pass'))==BASE,'remote R01 tag mismatch')
    need('refs/tags/'+TAG not in before,'remote R02 tag exists')
    need(normsha('scripts/p8/p8_r02_validate.py')==VALIDATOR_SHA,'validator hash mismatch')
    need(sha(SOF)==SOF_SHA,'SOF mismatch')
    # Existing automated checker reads only key sizes, never key contents.
    result=subprocess.run([sys.executable,'scripts/p8/p8_r02_validate.py'],stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
    sys.stdout.buffer.write(result.stdout); sys.stdout.flush()
    need(result.returncode==0 and b'PASS HW13.2 AUTOMATED EVIDENCE CHECKS' in result.stdout,'validator failed')
    write(E/'hw13_validation.log',result.stdout.decode('utf-8',errors='replace').replace('\r\n','\n')+'Exit status: 0\n')
    a=json.loads((E/'hw13_r02_acceptance.json').read_text(encoding='utf-8')); need(a['status']=='PASS_AUTOMATED_EVIDENCE_CHECKS','validator summary')
    print('PASS preflight and existing validator',flush=True)
    # Archive outside worktree. Never add screenshot or binary to Git.
    archive=Path.cwd().parent/('CROSS_R02_archive_'+datetime.now().strftime('%Y%m%d_%H%M%S'))
    archive.mkdir(exist_ok=False); print('LOCAL ARCHIVE:',archive,flush=True)
    photo_src=bundle/'photos'; manifest=json.loads((bundle/'photos.json').read_text(encoding='utf-8'))
    need(len(manifest)==24,'unexpected photo count')
    for name,digest in manifest.items():
        need(Path(name).name==name and name.endswith('.webp'),'unsafe photo filename')
        need(sha(photo_src/name)==digest,'bundle photo hash mismatch '+name)
        copy(photo_src/name,archive/'photos'/name)
    for name in ['hw12_01_system_error.webp','hw12_02_recovered_valid.webp','hw12_03_recovered_invalid.webp','hw12_04_session_history.webp']:
        copy(H/'hw12_r01'/name,archive/'photos'/name); manifest[name]=sha(archive/'photos'/name)
    with (E/'hw13_photo_manifest.csv').open('w',encoding='utf-8',newline='') as f:
        w=csv.writer(f);w.writerow(['local_archive_photo','sha256','evidence_type']);w.writerows((n,h,'manual screenshot') for n,h in sorted(manifest.items()))
    with (E/'hw13_manual_metrics.csv').open('w',encoding='utf-8',newline='') as f:
        w=csv.writer(f);w.writerow(['test','operation','gui_cycles','core_ms_at_50mhz','host_ms','hex_cycles','gui_photo','board_photo','source']);
        for hw,op,cy,host,hx,g,b in MANUAL:
            need(g in manifest and (not b or b in manifest),'manual evidence missing');w.writerow([hw,op,cy,f'{cy/50000:.6f}',host,hx,g,b,'manual screenshot transcription'])
    write(E/'hw13_final_report.md',report(a))
    copy(Path(__file__),Path('scripts/p8/p8_r02_finalize.py'))
    selected=selection(); allowed={p.as_posix() for p in selected}; need(len(allowed)==len(selected),'duplicate allowlist')
    for p in selected: need(p.is_file() and not p.is_symlink(),f'missing allowlisted file {p}')
    dirty=set(git('diff','--name-only').splitlines()); need(dirty<=allowed,f'unexpected tracked edits: {dirty-allowed}')
    for p in selected: copy(p,archive/'evidence_and_sources'/p)
    for p in [SOF,H/'hw04_r01/hw04_text.crosssig',H/'hw07_r01/hw07_image.crosssig',H/'hw07_r01/lenna_modified.png',E/'hw13_inventory.log',H/'hw03_r01/gui.log',H/'hw12_r01/screenshots_sha256.txt']:
        copy(p,archive/'local_only'/p)
    kp=Path.home()/'.cross-security-studio/keys/hardware/key-key-p8-hw03-r01/public_key.bin'; copy(kp,archive/'local_only/public_key.bin')
    original=Path.home()/'Downloads/lenna.png'
    if original.is_file() and sha(original)=='7e497501a28bcf9a353ccadf6eb9216bf098ac32888fb542fb9bfe71d486761f': copy(original,archive/'local_only/lenna.png')
    else: print('NOTE original image absent or hash differs from previously recorded R01 file; not archived')
    # Refuse obvious PEM private-key markers in public-bound text.
    # Raw reports can contain machine metadata; no redaction of validated originals.
    import re
    for p in selected:
        data=p.read_bytes()
        need(not re.search(rb'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----',data),f'private key marker in {p}')
    print('PASS report, manual CSV and local evidence archive',flush=True)
    print('STAGING explicit allowlist:',len(selected),'files',flush=True)
    run('git','add','-f','--',*[p.as_posix() for p in selected])
    staged=set(git('diff','--cached','--name-only').splitlines()); need(staged and staged<=allowed,f'unexpected staged files: {staged-allowed}')
    tracked=set(git('ls-files','--',*[p.as_posix() for p in selected]).splitlines()); need(tracked==allowed,'allowlist missing from index')
    run('git','diff','--cached','--stat')
    run('git','commit','-m','test(p8): freeze R02 dashboard, GUI and hardware acceptance')
    commit=git('rev-parse','HEAD'); need(set(git('diff-tree','--no-commit-id','--name-only','-r',commit).splitlines())<=allowed,'unexpected committed paths')
    run('git','diff','--exit-code','HEAD','--',*[p.as_posix() for p in selected]); need(not git('diff','--cached','--name-only'),'staging not empty after commit')
    run('git','archive','--format=zip','--output='+str(archive/'git_source_snapshot.zip'),commit)
    # Archive integrity: all payload files covered; publication receipt is separate.
    lines=[f'{sha(p)}  {p.relative_to(archive).as_posix()}' for p in sorted(archive.rglob('*')) if p.is_file()]
    write(archive/'SHA256SUMS.txt','\n'.join(lines)+'\n')
    zip_path=archive.with_suffix('.zip')
    need(not zip_path.exists(),'archive ZIP exists')
    with zipfile.ZipFile(zip_path,'x',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
        for p in sorted(archive.rglob('*')):
            if p.is_file(): z.write(p,p.relative_to(archive).as_posix())
    with zipfile.ZipFile(zip_path) as z:
        need(z.testzip() is None,'archive CRC check failed')
        for line in lines:
            h,n=line.split('  ',1);need(hashlib.sha256(z.read(n)).hexdigest()==h,'archive ZIP hash mismatch '+n)
    print('PASS local archive ZIP integrity:',zip_path,flush=True)
    # Atomic non-force push: both branch and tag or neither. Main/R01 never in refspec.
    need(remote_refs()==before,'remote refs changed during closeout; stop before publishing')
    run('git','tag','-a',TAG,'-m','R02 prototype hardware functional acceptance; external timing and full SPARK out of scope')
    run('git','push','--atomic','origin','HEAD:refs/heads/'+BRANCH,'refs/tags/'+TAG)
    after=remote_refs(); tagobj=git('rev-parse',TAG)
    need(after.get('refs/heads/'+BRANCH)==commit and after.get('refs/tags/'+TAG)==tagobj and after.get('refs/tags/'+TAG+'^{}')==commit,'remote R02 verification failed')
    for key in ['refs/heads/main','refs/tags/p7-r01-hardware-pass','refs/tags/p7-r01-hardware-pass^{}']:
        need(before.get(key)==after.get(key),'R01 remote ref changed: '+key)
    receipt={'status':'PASS P8 R02 FUNCTIONAL FREEZE','commit':commit,'tag':TAG,'tag_object':tagobj,'remote_branch':after['refs/heads/'+BRANCH],'remote_tag_peeled':after['refs/tags/'+TAG+'^{}'],'r01_main':BASE,'archive_zip':str(zip_path),'archive_sha256':sha(zip_path),'archive_payload_file_count':len(lines)}
    write(archive/'publication_receipt.json',json.dumps(receipt,indent=2)+'\n')
    print(json.dumps(receipt,indent=2)); print('PASS P8 R02 FUNCTIONAL FREEZE')

if __name__=='__main__':
    try: main()
    except (RuntimeError,OSError,ValueError,KeyError,subprocess.CalledProcessError) as exc:
        print('STOP P8 CLOSEOUT:',exc,file=sys.stderr); print('Do not reset, clean, force-push, or rerun blindly. Inspect git status, HEAD and remote refs.',file=sys.stderr); sys.exit(1)
