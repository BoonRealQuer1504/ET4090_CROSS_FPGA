#!/usr/bin/env python3
"""P7.6 software regression for CROSS Security Studio, Python 3.8+.
No hardware access: fixed selftest/demo commands only. No automatic fallback.
Run from scripts/p7/ in the project. Reports are new, never overwrite old runs.
"""
import argparse
import csv
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
P6 = 'a858edb776a45ad3b7b83b038200efa5a1e245aa'
P7 = '755193afc2f7a679021a0b793351a15a885207a6'
HASHES = {
    'p7_host.tcl': '9430734214d4b094e6fc54062c87db2827aa359d39f520dcdacc7ad501343262',
    'p7_backend.py': 'f2336a35571835db4fed8055ad64d7492e65e0d017506476d203312c4bb59146',
    'p7_keys.py': '39ee779aec9ec509271d469681510b8e5ade5d941866db615be8d1cbd98ad257',
    'p7_message.py': '969ba84aa58c8680a02816014f7019b9da5a5c7650a90fcb7854ad28927b4e8c',
    'p7_signature.py': 'c555e4db946204077ec8e36618c424ec4fad3d12be9a365681268cae3623244c',
    'p7_mock.py': '47ed685cb41696c088ab536c5759c193f37f87d8d19d159c91e4b490f238ee31',
    'p7_gui.py': '5ce8013c7d2b214a5cfaa53947157da4b5f3a74df211e14d5c6e654a43e64c1c',
    'p7_faults.py': '0ea7d79f8bcb0d8e268313e4076ec1c2f9a386db63be44bcbb359f9dc6216c5a',
}
P6_PATHS = ['rtl/', 'scripts/p6/', 'tb/board/p6/', 'tb/system/',
            'quartus/board/cross_p6_board_top/']
P7_PATHS = ['scripts/p7/' + name for name in HASHES]
HARDWARE_PLAN = [
    ('HW01', 'Load R01 SOF; check hash, P6_ID, smoke and SRAM', 'All P6 smoke checks pass'),
    ('HW02', 'GUI reference vector case 18 valid and all', 'Byte-exact KeyGen/Sign, valid Verify, 10 negative variants rejected'),
    ('HW03', 'GUI reference vector supported cases', '10/10 R01-compatible cases; do not claim 36/36'),
    ('HW04', 'Fresh hardware KeyGen and save keys', 'SK 32 B, PK 54 B; no secret in Git/logs'),
    ('HW05', 'Arbitrary text sign, export and verify', '12,023 B container, original valid, changed text invalid'),
    ('HW06', 'Arbitrary image/file sign and verify after restart', 'Original valid, modified file invalid; rehash current file'),
    ('HW07', 'Application fault suite F01-F17', '3 valid controls, 9 backend rejects, 5 preflight rejects'),
    ('HW08', 'Hardware failure and invalid Verify exit code', 'No Mock fallback; rejection distinct from transport failure'),
    ('HW09', 'Independent CROSS C reference cross-verification', 'C verifies FPGA signature and FPGA verifies C signature for identical digest/profile'),
    ('HW10', 'Collect real timing and reproducibility evidence', 'Cycles, core and JTAG latency separately; retain raw logs'),
]


def sha(data):
    return hashlib.sha256(data).hexdigest()


def git(root, *args):
    result = subprocess.run(['git', *args], cwd=str(root), stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, encoding='utf-8', errors='replace',
                            timeout=30, check=False)
    if result.returncode:
        raise RuntimeError('Git check failed: ' + ' '.join(args) + '\n' + result.stdout)
    return result.stdout.strip()


def baseline(root):
    # Check index and worktree; normalized source hashes tolerate Git CRLF checkout.
    if git(root, 'rev-parse', 'p6-r01-functional-pass^{commit}') != P6:
        raise RuntimeError('P6 tag does not identify the accepted commit')
    for revision, paths in [(P6, P6_PATHS), (P7, P7_PATHS)]:
        git(root, 'merge-base', '--is-ancestor', revision, 'HEAD')
        git(root, 'diff', '--exit-code', revision, '--', *paths)
        git(root, 'diff', '--cached', '--exit-code', revision, '--', *paths)
    # git diff does not report untracked paths. Source hash check also catches missing files.
    records = {}
    for name, expected in HASHES.items():
        raw = (root / 'scripts/p7' / name).read_bytes()
        normalized = sha(raw.replace(b'\r\n', b'\n'))
        if normalized != expected:
            raise RuntimeError('Unexpected source content: ' + name)
        records[name] = {'sha256_raw': sha(raw), 'sha256_lf': normalized}
    return {'head': git(root, 'rev-parse', 'HEAD'), 'p6_commit': P6,
            'p7_commit': P7, 'source_hashes': records}


def jobs(sample):
    """Only these known commands are run. Never add --hardware here."""
    def py(name, *args):
        return [sys.executable, '-u', 'scripts/p7/' + name, *args]
    def unit(id_, file, arg, total, marker, prefix='T'):
        return dict(id=id_, command=py(file, arg), total=total, prefix=prefix, marker=marker)
    def demo(id_, file, arg, value, fault=False):
        return dict(id=id_, command=py(file, arg, value), total=17 if fault else 0,
                    prefix='F' if fault else None,
                    marker='PASS P7 FAULT DEMO 17/17 mode=mock executed=17' if fault else
                    'PASS P7 MOCK DEMO (temporary artifacts removed)', demo=not fault)
    return [
        unit('R01_backend', 'p7_backend.py', 'selftest', 12, 'PASS P7 BACKEND SELFTEST 12/12 (MOCK CLI ONLY)'),
        unit('R02_tcl', 'p7_backend.py', 'host-selftest', 8, 'PASS P7 BACKEND TO TCL SELFTEST (MOCK ONLY)'),
        unit('R03_keys', 'p7_keys.py', 'selftest', 12, 'PASS P7 KEYS SELFTEST 12/12 (MOCK BACKEND ONLY)'),
        unit('R04_message', 'p7_message.py', 'selftest', 13, 'PASS P7 MESSAGE SELFTEST 13/13 (HOST ONLY)'),
        unit('R05_signature', 'p7_signature.py', 'selftest', 13, 'PASS P7 SIGNATURE SELFTEST 13/13 (HOST + TEST DOUBLE ONLY)'),
        unit('R06_mock', 'p7_mock.py', 'selftest', 14, 'PASS P7 MOCK SELFTEST 14/14 (NOT CROSS; NO HARDWARE)'),
        unit('R07_faults', 'p7_faults.py', 'selftest', 10, 'PASS P7 FAULT SELFTEST 10/10 (MOCK ONLY; NO HARDWARE)'),
        unit('R08_gui_service', 'p7_gui.py', '--selftest', 23, 'PASS P7 GUI SERVICE SELFTEST 23/23 (MOCK + FAKE PROCESS; NO HARDWARE)'),
        unit('R09_gui_ui', 'p7_gui.py', '--ui-selftest', 10, 'PASS P7 GUI UI SELFTEST 10/10 (TK + MOCK + FAKE PROCESS ONLY)', 'U'),
        demo('R10_mock_text', 'p7_mock.py', 'demo-text', 'Hello FPGA'),
        demo('R11_mock_file', 'p7_mock.py', 'demo-file', str(sample)),
        demo('R12_fault_text', 'p7_faults.py', 'demo-text', 'Hello FPGA', True),
        demo('R13_fault_file', 'p7_faults.py', 'demo-file', str(sample), True),
    ]


def validate(job, output, rc):
    lines = [line.strip() for line in output.splitlines()]
    if rc != 0:
        return False, 'nonzero process exit'
    if any(line.startswith(('FAIL', 'Error:', 'Traceback (most recent call last):')) for line in lines):
        return False, 'failure marker'
    if lines.count(job['marker']) != 1:
        return False, 'missing/duplicate terminal marker'
    if job['prefix']:
        pattern = r'^PASS (' + job['prefix'] + r'\d+)\s'
        seen = [m.group(1) for line in lines if (m := re.match(pattern, line))]
        expected = [f"{job['prefix']}{i:02d}" for i in range(1, job['total'] + 1)]
        if seen != expected:
            return False, 'missing, duplicate or out-of-order case markers'
    if job['id'] == 'R02_tcl':
        if any(lines.count(m) != 1 for m in ['Tcl exit status: 0', 'PASS P7 HOST SELFTEST 8/8 (MOCK ONLY)']):
            return False, 'Tcl exit or summary missing'
    if job.get('demo'):
        for marker in ['mode=MOCK ONLY (NOT CROSS; NO HARDWARE)', 'MOCK VERIFY original=VALID',
                       'MOCK VERIFY flipped_digest=INVALID', 'message_bytes=32', 'signature_bytes=11980',
                       'container_bytes=12023', 'fpga_cycles=N/A fpga_core_ms=N/A host_transport_ms=N/A']:
            if lines.count(marker) != 1:
                return False, 'Mock demo evidence incomplete'
    if job['prefix'] == 'F':
        for i in range(1, 18):
            row = next(x for x in lines if x.startswith(f'PASS F{i:02d} '))
            wanted = ('VALID' if i in (1, 2, 17) else 'KEY_MISMATCH' if i == 11 else
                      'FORMAT_REJECTED' if i in (13, 14, 15, 16) else 'INVALID')
            layer = 'PREFLIGHT' if i in (11, 13, 14, 15, 16) else 'BACKEND'
            if f'expected={wanted} actual={wanted} layer={layer}' not in row or 'fpga_cycles=N/A fpga_core_ms=N/A host_transport_ms=N/A' not in row:
                return False, 'Fault result/layer/timing mismatch'
    return True, 'exact ordered markers and exit 0'


def run_job(root, folder, job):
    log = folder / (job['id'] + '.log')
    start = time.monotonic()
    try:
        result = subprocess.run(job['command'], cwd=str(root), stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, encoding='utf-8', errors='replace',
                                timeout=240, check=False)
        output, rc = result.stdout, result.returncode
    except subprocess.TimeoutExpired as exc:
        output = exc.output or b''
        if isinstance(output, bytes):
            output = output.decode('utf-8', 'replace')
        output += '\nFAIL REGRESSION TIMEOUT\n'
        rc = 124
    except OSError as exc:
        output, rc = 'FAIL REGRESSION LAUNCH: ' + str(exc) + '\n', 1
    ok, reason = validate(job, output, rc)
    log.write_text(output.rstrip('\n') + f'\nExit status: {rc}\n', encoding='utf-8')
    row = dict(id=job['id'], status='PASS' if ok else 'FAIL', exit_code=rc,
               expected_markers=job['total'], seconds=round(time.monotonic()-start, 3),
               log=log.name, log_sha256=sha(log.read_bytes()), reason=reason)
    print(f"{row['status']} {row['id']} | exit={rc} | {reason}", flush=True)
    return row


def report(folder, meta):
    rows = meta['runs']
    count = sum(r['status'] == 'PASS' for r in rows)
    meta['software_status'] = 'PASS' if count == 13 and meta.get('baseline_after') == meta.get('baseline_before') and meta.get('baseline_before') else 'FAIL'
    meta['hardware_status'] = 'PENDING_HARDWARE'
    meta['hardware_plan'] = [dict(id=i, task=t, acceptance=a, status='PENDING_HARDWARE') for i,t,a in HARDWARE_PLAN]
    (folder / 'summary.json').write_text(json.dumps(meta, indent=2) + '\n', encoding='utf-8')
    fields = ['id','status','exit_code','expected_markers','seconds','log','log_sha256','reason']
    with (folder / 'verification_matrix.csv').open('w', encoding='utf-8', newline='') as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader(); writer.writerows(rows)
    lines = ['# P7.6 application regression', '', f"Software: {meta['software_status']} ({count}/13 runs)",
             'Hardware: PENDING_HARDWARE', '', 'Host/Mock/FAKE PROCESS only. No FPGA transactions or timing measured.',
             'Mock signatures are publicly forgeable; not CROSS security.',
             'Elapsed seconds below are software test-run duration, not FPGA latency.', '',
             '| Run | Status | Exit | Expected numbered markers | Log |', '|---|---|---:|---:|---|']
    lines.extend(f"| {r['id']} | {r['status']} | {r['exit_code']} | {r['expected_markers']} | {r['log']} |" for r in rows)
    lines += ['', '## Hardware acceptance plan (not executed)', '', '| ID | Test | Acceptance | Status |', '|---|---|---|---|']
    lines.extend(f'| {i} | {t} | {a} | PENDING |' for i,t,a in HARDWARE_PLAN)
    lines += ['', '## Open limitations', '', '- SRAM/CDC physical sign-off and full 18-profile board coverage are open.',
              '- Internal RTL and physical fault injection are outside P7 application fault tests.',
              '- Key storage is unencrypted; Windows ACL and secure erasure not validated.',
              '- Replay freshness requires a protocol layer; F02 is an accepted control.',
              '- C-reference interoperability of P7 arbitrary inputs remains pending.',
              '- P6.10 logic schematic and SPARK integration remain separate work.',
              '- Baseline checks cover specified tracked paths and eight pinned P7 source files; not all untracked files.',
              '- Reports describe this run, not independent certification of the hardware.']
    if meta.get('error'):
        lines += ['', 'Regression error: ' + meta['error'].replace('\n',' ')]
    (folder / 'summary.md').write_text('\n'.join(lines) + '\n', encoding='utf-8')
    return meta['software_status'] == 'PASS'


def selftest():
    j = jobs(Path('dummy'))[0]
    good = '\n'.join([f'PASS T{i:02d} example' for i in range(1,13)] + [j['marker']])
    checks = [validate(j, good, 0)[0], not validate(j, good, 1)[0],
              not validate(j, good.replace('PASS T04 example\n',''), 0)[0],
              not validate(j, good+'\nPASS T04 duplicate',0)[0],
              not validate(j, good.replace(j['marker'], ''),0)[0],
              not validate(j, good+'\nFAIL injected',0)[0]]
    for i, ok in enumerate(checks, 1):
        print(f"{'PASS' if ok else 'FAIL'} V{i:02d} validator check")
    print(f"{'PASS' if all(checks) else 'FAIL'} P7 REGRESSION VALIDATOR {sum(checks)}/6")
    return 0 if all(checks) else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode', choices=['selftest','run'])
    parser.add_argument('--run-id', default='p76_r01')
    args = parser.parse_args()
    if args.mode == 'selftest':
        return selftest()
    if not re.fullmatch(r'[A-Za-z0-9_-]{1,64}', args.run_id):
        parser.error('invalid run ID')
    folder = ROOT / 'results/verification/p7' / args.run_id
    try:
        folder.mkdir(parents=True, exist_ok=False)
    except OSError as exc:
        print('FAIL: Cannot create fresh report directory: ' + str(exc), file=sys.stderr)
        return 1
    meta = dict(run_id=args.run_id, created_utc=datetime.now(timezone.utc).isoformat(),
                python=sys.version.split()[0], scope='HOST_MOCK_FAKE_PROCESS_ONLY', runs=[])
    try:
        meta['baseline_before'] = baseline(ROOT)
        print('PASS baseline before regression', flush=True)
        with tempfile.TemporaryDirectory(prefix='p76-regression-') as tmp:
            sample = Path(tmp) / 'fixture.bin'
            sample.write_bytes(bytes(range(256))*2048 + b'\x00\xff\x80')
            meta['fixture'] = dict(bytes=sample.stat().st_size, sha256=sha(sample.read_bytes()))
            for job in jobs(sample):
                meta['runs'].append(run_job(ROOT, folder, job))
        meta['baseline_after'] = baseline(ROOT)
        print('PASS baseline after regression', flush=True)
    except (Exception, KeyboardInterrupt) as exc:
        meta['error'] = type(exc).__name__ + ': ' + str(exc)
        print('FAIL ' + meta['error'], file=sys.stderr, flush=True)
    ok = report(folder, meta)
    count = sum(r['status']=='PASS' for r in meta['runs'])
    print(f"{'PASS' if ok else 'FAIL'} P7 APPLICATION REGRESSION {count}/13 (NO HARDWARE)")
    print('Hardware acceptance: PENDING_HARDWARE')
    print('Reports: ' + str(folder))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
