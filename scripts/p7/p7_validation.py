#!/usr/bin/env python3
"""P7.8 read-only evidence closeout. No FPGA, Quartus, or ModelSim execution.
Run from scripts/p7. Reports distinguish historical P6 hardware from P7 mock.
"""
import argparse
import csv
from datetime import datetime, timezone
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
P6 = 'a858edb776a45ad3b7b83b038200efa5a1e245aa'
P76 = '1b6d03eb85b078113143cdac47203527264e8d2c'
P77 = 'db0e33a36f82110a3674250c3412ff8c874d5bd2'
EXTRA = {
    'test_p7_application.py': '024dfa1c3ea3469174a923ec8ee749a4258584d905714cd9d39f255664f1ac7e',
    'p7_spark.py': '74e1a27dfb19272471409333cb251c9328176001b0889ad37fa13b8464a4b7ff',
}
CASES = [2, 3, 4, 5, 18, 19, 20, 21, 22, 23]
PROFILES = [1, 2, 9, 10, 11]
OPS = ['KEYGEN', 'SIGN', 'VERIFY_VALID']
SPARK_RESULTS = [('OUTER_INVALID', 'BACKEND'), ('OUTER_INVALID', 'BACKEND'),
                 ('CHALLENGE_MISMATCH', 'FRESHNESS'), ('FORMAT_REJECTED', 'PREFLIGHT'),
                 ('OUTER_VALID', 'BACKEND'), ('NO_ACTIVE_CHALLENGE', 'FRESHNESS'),
                 ('CHALLENGE_MISMATCH', 'FRESHNESS'), ('OUTER_VALID', 'BACKEND')]
ROW = re.compile(r'^RESULT (\S+) profile=(\d+) in=(\d+) out=(\d+) verified=(\d+) cycles=(\d+) core_ms=([\d.]+) host_ms=(\d+)\s*$', re.M)


def require(ok, message):
    if not ok:
        raise ValueError(message)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def read(path):
    return path.read_text(encoding='utf-8-sig')


def matching_hash(path, expected):
    """Accept only exact digest or exact uniform newline reconstruction."""
    raw = path.read_bytes()
    lf = raw.replace(b'\r\n', b'\n')
    for label, candidate in [('raw', raw), ('LF', lf), ('CRLF', lf.replace(b'\n', b'\r\n'))]:
        if sha(candidate) == expected:
            return label
    raise ValueError('Hash mismatch: ' + str(path))


def module(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    obj = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(obj)
    return obj


def baseline(root, regression):
    info = regression.baseline(root)
    git = lambda *args: regression.git(root, *args)
    for rev, paths in [(P6, ['results/evidence/p6/', 'results/hardware/p6/', 'results/simulation/p6_faults.log']),
                       (P76, ['results/verification/p7/p76_r01/', 'results/verification/p7/p76_r01_console.log']),
                       (P77, ['scripts/p7/', ':(exclude)scripts/p7/p7_validation.py', 'results/verification/p7/p7_spark_selftest.log', 'results/verification/p7/p7_spark_demo.log'])]:
        git('merge-base', '--is-ancestor', rev, 'HEAD')
        git('diff', '--exit-code', rev, '--', *paths)
        git('diff', '--cached', '--exit-code', rev, '--', *paths)
    for name, expected in EXTRA.items():
        raw = (root / 'scripts/p7' / name).read_bytes()
        normalized = sha(raw.replace(b'\r\n', b'\n'))
        require(normalized == expected, 'Source hash mismatch: ' + name)
        info['source_hashes'][name] = dict(sha256_raw=sha(raw), sha256_lf=normalized)
    return info


def completed_log(path):
    lines = read(path).splitlines()
    require(lines and lines[-1] == 'Exit status: 0', 'Missing final exit 0: ' + path.name)
    require(sum(x.startswith('Exit status:') for x in lines) == 1, 'Ambiguous exit: ' + path.name)
    return '\n'.join(lines[:-1])


def audit_p76(folder, regression, check_baseline=True):
    meta = json.loads(read(folder / 'summary.json'))
    require(meta['software_status'] == 'PASS' and meta['hardware_status'] == 'PENDING_HARDWARE', 'P7.6 summary scope/status')
    if check_baseline:
        before = meta['baseline_before']
        require(before == meta['baseline_after'] and before['head'] == regression.P7 and before['p6_commit'] == P6 and before['p7_commit'] == regression.P7, 'P7.6 historical baseline')
        require({k: v['sha256_lf'] for k,v in before['source_hashes'].items()} == regression.HASHES, 'P7.6 historical source hashes')
    jobs = regression.jobs(Path('unused'))
    rows = meta['runs']
    require([r['id'] for r in rows] == [j['id'] for j in jobs], 'P7.6 run inventory')
    with (folder / 'verification_matrix.csv').open(encoding='utf-8-sig', newline='') as handle:
        matrix = list(csv.DictReader(handle))
    require(len(matrix) == len(rows), 'P7.6 CSV row count')
    records = []
    for job, row, csvrow in zip(jobs, rows, matrix):
        require(row['status'] == 'PASS' and row['exit_code'] == 0 and row['expected_markers'] == job['total'] and row['log'] == job['id'] + '.log', 'P7.6 row mismatch')
        require(all(csvrow[k] == str(row[k]) for k in ['id','status','exit_code','expected_markers','log','log_sha256','reason']), 'P7.6 CSV disagrees with JSON')
        path = folder / row['log']
        hash_mode = matching_hash(path, row['log_sha256'])
        ok, reason = regression.validate(job, completed_log(path), 0)
        require(ok, job['id'] + ': ' + reason)
        records.append(dict(id=job['id'], markers=job['total'], status='PASS', log=path.name, hash_mode=hash_mode))
    return records


def audit_spark(folder):
    unit = completed_log(folder / 'p7_spark_selftest.log').splitlines()
    demo = completed_log(folder / 'p7_spark_demo.log').splitlines()
    for lines, prefix, count, terminal in [(unit,'T',14,'PASS P7 SPARK OUTER SELFTEST 14/14 (MOCK ONLY; NO INNER SPARK VERIFY)'),
            (demo,'S',8,'PASS P7 SPARK OUTER DEMO 8/8 mode=mock inner_spark_verify=NOT_EXECUTED')]:
        require(lines[-1] == terminal and lines.count(terminal) == 1, 'SPARK terminal marker')
        require(not any(x.startswith(('FAIL','Error:','Traceback')) for x in lines), 'SPARK failure marker')
        seen = [m.group(1) for x in lines if (m := re.match(r'^PASS ('+prefix+r'\d+) ',x))]
        require(seen == [f'{prefix}{i:02d}' for i in range(1,count+1)], 'SPARK ordered markers')
    require('mode=MOCK source=synthetic inner_spark_verify=NOT_EXECUTED' in demo and
            'report_bytes=822 header_bytes=63 signature_bytes=11980 frame_bytes=12865 digest_bytes=32' in demo, 'SPARK demo scope/length')
    for i,(status,layer) in enumerate(SPARK_RESULTS,1):
        line = next(x for x in demo if x.startswith(f'PASS S{i:02d} '))
        require(line.endswith(f'expected={status} actual={status} layer={layer} cycles=N/A core_ms=N/A transport_ms=N/A'), 'SPARK result mismatch')
    return dict(selftest=14, demo=8, inner_verify='NOT_EXECUTED', mode='mock')


def measurements(text, run):
    rows = []
    for op,pid,ni,no,v,cy,cm,hm in ROW.findall(text):
        rows.append(dict(log=run['log'], case=run['case'], mode=run['mode'], marker_pass=run['marker_pass'],
                         operation=op, profile=int(pid), input_bytes=int(ni), output_bytes=int(no),
                         verified=int(v), cycles=int(cy), core_ms=float(cm), host_ms=int(hm), host_review=int(hm)>120000))
    return rows


def audit_p6(root):
    folder = root / 'results/evidence/p6'
    hw = root / 'results/hardware/p6'
    meta = json.loads(read(folder / 'p6_closeout.json'))
    require(meta['smoke_marker_pass'] is True and meta['extended_mock_faults_pass'] is True, 'P6 smoke/controller status')
    require(meta['passed_cases'] == CASES and meta['compatible_cases'] == CASES and meta['profiles'] == PROFILES and meta['case18_mutations'] == 10, 'P6 coverage')
    validator = module(root / 'scripts/p6/p6_today.py', 'p6_today_audit')
    old = Path.cwd()
    try:
        os.chdir(root)
        inventory = {c['case']: c for c in validator.inventory()}
    finally:
        os.chdir(old)
    require(sorted(i for i,c in inventory.items() if c['fit']) == CASES, 'P6 vector inventory mismatch')
    rows, receipts = [], []
    seen = set()
    for run in meta['runs']:
        name = run['log']
        require(Path(name).name == name and name not in seen, 'P6 invalid/duplicate log name')
        seen.add(name)
        path = hw / name
        hash_mode = matching_hash(path, run['sha256'])
        text = read(path)
        cid = run['case']
        smoke = run['mode'] == 'smoke'
        if run['marker_pass']:
            ok,_ = validator.verify_log(text, 'smoke' if smoke else 'case', cid, run['mode'], inventory.get(cid))
            require(ok and 'PASS Virtual JTAG P6_ID' in text, 'P6 marker validation: ' + name)
            require(not re.search(r'^\s*(?:Error \(|Exit status: [1-9]\d*|INTERRUPTED BY USER)',text,re.M), 'P6 error marker: ' + name)
            if not smoke:
                for op,n in zip(OPS[:2],inventory[cid]['output_bytes']):
                    require(f'PASS {op} byte-exact ({n} bytes)' in text, 'P6 byte count')
        rc = re.findall(r'^Exit status: (\d+)\s*$',text,re.M)
        require((int(rc[-1]) if rc else None) == run['exit_status'], 'P6 receipt exit mismatch')
        receipts.append(dict(log=name, hash_mode=hash_mode, marker_pass=run['marker_pass'], exit_status=run['exit_status']))
        if not smoke:
            rows.extend(measurements(text,run))
    with (folder / 'p6_measurements.csv').open(encoding='utf-8-sig', newline='') as handle:
        old_rows = list(csv.DictReader(handle))
    require(len(rows) == len(old_rows) and all(all(str(v) == oldrow[k] for k,v in row.items()) for row,oldrow in zip(rows,old_rows)), 'P6 CSV/log mismatch')
    passed = [r for r in rows if r['marker_pass']]
    unique = {(r['case'],r['operation']) for r in passed}
    require(len(unique) == meta['unique_transactions'] == 40 and len(passed) == meta['successful_result_rows'], 'P6 transaction count')
    require(sorted({r['case'] for r in passed}) == CASES and sum(r['marker_pass'] and r['log'].startswith('smoke') for r in receipts)>0, 'P6 successful receipt coverage')
    faults = read(root / 'results/simulation/p6_faults.log')
    require('PASS P6 FAULT SUITE 12/12' in faults and len(set(re.findall(r'^#?\s*PASS (F\d\d)\b',faults,re.M))) == 12 and not re.search(r'^#?\s*(FAIL|\*\* (Fatal|Error))',faults,re.M), 'P6 controller mock faults')
    selected = []
    for cid in CASES:
        for op in OPS:
            candidates = [r for r in passed if r['case']==cid and r['operation']==op]
            # Prefer all-mode case 18; otherwise first historical non-anomalous valid row.
            candidates.sort(key=lambda r: (r['host_review'], r['mode']!='all' if cid==18 else r['mode']!='valid', '_gui_' in r['log'],r['log']))
            require(candidates and not candidates[0]['host_review'], 'No representative P6 row')
            selected.append(candidates[0])
    receipt = read(folder / 'bitstream_sha256.txt').strip().split(maxsplit=1)
    require(len(receipt)==2 and re.fullmatch(r'[0-9a-f]{64}',receipt[0]) and receipt[1]=='build/p6_lab_r01/cross_p6_board_top.sof', 'P6 archived SOF receipt')
    sof = root / receipt[1]
    sof_status = 'NOT_AVAILABLE'
    if sof.is_file():
        require(sha(sof.read_bytes())==receipt[0], 'Archived SOF hash mismatch')
        sof_status = 'MATCH'
    return dict(cases=CASES,profiles=PROFILES,unique_transactions=len(unique),successful_rows=len(passed),
                sof_sha256=receipt[0],local_archived_sof=sof_status,
                receipts=receipts,host_review_rows=[r for r in passed if r['host_review']],selected=selected,
                controller_mock_faults=12)


def read_quartus_report(path):
    """Decode report text only; preserve original bytes and strict log readers."""
    raw = path.read_bytes()
    try:
        text = raw.decode('utf-8-sig')
        info = dict(file=path.name, decoding='utf-8-sig', fallback=False)
    except UnicodeDecodeError as exc:
        # Latin-1 is a reversible byte mapping, not a claim about the source
        # code page. Resource fields and clock names are ASCII.
        text = raw.decode('latin-1')
        info = dict(file=path.name, decoding='latin-1', fallback=True,
                    first_invalid_utf8_offset=exc.start)
    info['sha256_raw'] = sha(raw)
    return text, info


def resources(folder):
    fit, fit_info = read_quartus_report(folder / 'cross_p6_board_top.fit.rpt')
    sta, sta_info = read_quartus_report(folder / 'cross_p6_board_top.sta.rpt')
    out = {}
    for key,label in [('le','Total logic elements'),('registers','Total registers*'),('memory_bits','Total memory bits'),('m9k','M9Ks'),('mult9','Embedded Multiplier 9-bit elements')]:
        match = re.search(r'^\s*;\s*'+re.escape(label)+r'\s*;\s*([\d,]+)\s*/\s*([\d,]+)',fit,re.M)
        require(match is not None, 'Missing Fitter field: '+label)
        used,total = [int(v.replace(',','')) for v in match.groups()]
        out[key] = dict(used=used,total=total,percent=round(100*used/total,4))
    fmax = [float(x) for x in re.findall(r'^\s*;\s*([\d.]+) MHz\s*;\s*[\d.]+ MHz\s*;\s*clk\s*;',sta,re.M)]
    require(fmax and min(fmax)>=50, 'Missing/insufficient reported clk Fmax')
    out['fmax_mhz_min_reported'] = min(fmax)
    out['report_decoding'] = [fit_info, sta_info]
    return out


def report(folder, data):
    p6 = data['p6']; res = data['resources']; p7 = data['p76']; spark = data['spark']
    lines = ['# P7.8 software closeout', '', 'Software evidence: PASS', 'P7 hardware: PENDING_HARDWARE',
             'SPARK inner proof: NOT_EXECUTED', '', '## Historical P6 R01 evidence (not rerun)', '',
             f"- Compatible cases: {len(p6['cases'])}/10; full corpus: {len(p6['cases'])}/36; profiles: {len(p6['profiles'])}/18.",
             f"- Distinct case/operation pairs: {p6['unique_transactions']}; successful rows including repeats: {p6['successful_rows']}.",
             '- Historical PASS markers do not imply a captured process exit or prove programming identity.',
             f"- Archived SOF SHA-256: `{p6['sof_sha256']}`; local archived file: {p6['local_archived_sof']}.",
             f"- Host latency anomalies >120 s: {len(p6['host_review_rows'])}; retained in JSON.",
             '- Controller fault simulation: 12/12, mock core; not physical fault injection.', '',
             '| Resource | Used | Available | Utilization |','|---|---:|---:|---:|']
    for key,v in res.items():
        if isinstance(v,dict): lines.append(f"| {key} | {v['used']} | {v['total']} | {v['percent']:.2f}% |")
    lines += ['',f"Minimum reported clk Fmax: {res['fmax_mhz_min_reported']} MHz; operating clock 50 MHz. Not physical timing sign-off.", '',
              '## Representative historical measurements', '', '| Case | Profile | KeyGen ms | Sign ms | Verify ms | Host total ms | Signature B |', '|---|---|---:|---:|---:|---:|---:|']
    for cid in CASES:
        a,b,c = [r for r in p6['selected'] if r['case']==cid]
        lines.append(f"| {cid} | {a['profile']} | {a['core_ms']:.6f} | {b['core_ms']:.6f} | {c['core_ms']:.6f} | {sum(r['host_ms'] for r in (a,b,c))} | {b['output_bytes']} |")
    lines += ['', 'One representative row per operation; CSV preserves source log. No averaging or new hardware measurement.', '',
              'Quartus report decoding (raw source hashes retained in JSON): ' + ', '.join(r['file'] + ': ' + r['decoding'] for r in res['report_decoding']) + '.', '',
              '## P7 software evidence', '', f"- P7.6: {len(p7)}/13 groups; {sum(r['markers'] for r in p7)} numbered markers (overlapping coverage), two application demos.",
              f"- P7.7: {spark['selftest']}/14 self-test; {spark['demo']}/8 outer demo. Mock only; publicly forgeable.",
              '- File digest and outer envelope are application protocols, not standardized CROSS prehash modes.', '',
              '## SPARK analytical overhead (not measured)', '',
              '- Synthetic 822 B report + 63 B header + 11980 B signature = 12865 B; added 12043 B.',
              '- Ideal incremental serialization: 0.96344 ms at 100 Mbps, 96.344 ms at 1 Mbps; excludes network framing/challenge/JTAG.',
              '- Outer freshness does not establish inner proof freshness or full post-quantum SPARK security.', '',
              '## Open work', '', '- HW01–HW10 from P7.6, plus real SPARK outer FPGA and independent inner-proof verification.',
              '- P6.10 logic schematic, SRAM/CDC physical sign-off, full 18-profile board coverage.',
              '- C-reference arbitrary-input interoperability, production key protection and replay persistence.',
              '- Independent paper comparison requires source/platform-specific review; no cross-device speedup claimed.',
              '- Audit validates archived evidence and specified tracked paths; not an independent certification.']
    (folder/'summary.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
    with (folder/'historical_p6_timings.csv').open('w',encoding='utf-8',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=list(p6['selected'][0]));writer.writeheader();writer.writerows(p6['selected'])
    (folder/'summary.json').write_text(json.dumps(data,indent=2)+'\n',encoding='utf-8')


def selftest():
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp)/'sample.log'; p.write_bytes(b'PASS example\r\nExit status: 0\r\n')
        require(completed_log(p)=='PASS example','exit parser')
        print('PASS V01 captured exit parser')
        require(matching_hash(p,sha(b'PASS example\nExit status: 0\n'))=='LF','newline reconstruction')
        print('PASS V02 normalized evidence hash')
        for action in (lambda: matching_hash(p,'0'*64),lambda: (p.write_text('PASS example\nExit status: 1\n'),completed_log(p))):
            try: action()
            except ValueError: pass
            else: raise AssertionError('negative evidence accepted')
        print('PASS V03 corrupt hash and nonzero exit rejected')
        rows=measurements('RESULT SIGN profile=9 in=112 out=11980 verified=0 cycles=1741975 core_ms=34.839500 host_ms=25226230',dict(log='test.log',case=18,mode='all',marker_pass=True))
        require(len(rows)==1 and rows[0]['host_review'] and rows[0]['cycles']==1741975,'historical timing parser')
        print('PASS V04 timing anomaly retained')
        # Reproduce legacy report byte 0xb0 with known resource fields.
        folder = Path(tmp)
        fit = folder / 'cross_p6_board_top.fit.rpt'
        sta = folder / 'cross_p6_board_top.sta.rpt'
        fit_raw = (b'; Total logic elements ; 56,681 / 114,480 ;\r\n'
                   b'; Total registers* ; 24,765 / 117,053 ;\r\n'
                   b'; Total memory bits ; 1,789,341 / 3,981,312 ;\r\n'
                   b'; M9Ks ; 268 / 432 ;\r\n'
                   b'; Embedded Multiplier 9-bit elements ; 25 / 532 ;\r\n'
                   b'; Low Junction Temperature ; 0 \xb0C ;\r\n')
        sta_raw = (b'; 52.74 MHz ; 52.74 MHz ; clk ;\r\n'
                   b'; 57.87 MHz ; 57.87 MHz ; clk ;\r\n'
                   b'; 127.71 MHz ; 127.71 MHz ; tck ;\r\n')
        fit.write_bytes(fit_raw); sta.write_bytes(sta_raw)
        res = resources(folder)
        require(res['le']['used']==56681 and res['registers']['used']==24765 and
                res['memory_bits']['used']==1789341 and res['m9k']['used']==268 and
                res['mult9']['used']==25 and res['fmax_mhz_min_reported']==52.74,
                'legacy report extraction')
        require(res['report_decoding'][0]['fallback'] and
                res['report_decoding'][0]['first_invalid_utf8_offset']==fit_raw.index(b'\xb0') and
                res['report_decoding'][0]['sha256_raw']==sha(fit_raw) and
                not res['report_decoding'][1]['fallback'] and
                fit.read_bytes()==fit_raw and sta.read_bytes()==sta_raw,
                'report decoding provenance or source bytes changed')
        print('PASS V05 legacy Quartus report decoding and unchanged source bytes')
        try: read(fit)
        except UnicodeDecodeError: pass
        else: raise AssertionError('strict evidence reader weakened')
        for path, raw, message in [(fit, fit_raw.replace(b'Total logic elements', b'Unknown field'), 'Missing Fitter field'),
                                  (sta, sta_raw.replace(b'52.74',b'49.74'), 'Missing/insufficient reported clk Fmax')]:
            original = path.read_bytes()
            path.write_bytes(raw)
            try: resources(folder)
            except ValueError as exc: require(message in str(exc), 'unexpected report rejection')
            else: raise AssertionError('bad report accepted')
            finally: path.write_bytes(original)
        print('PASS V06 strict evidence decoding and resource/timing guards retained')
    print('PASS P7 CLOSEOUT VALIDATOR 6/6')
    return 0


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=['selftest','collect'])
    parser.add_argument('--run-id',default='p78_r01')
    args=parser.parse_args()
    if args.action=='selftest': return selftest()
    require(re.fullmatch(r'[A-Za-z0-9_-]{1,64}',args.run_id),'Invalid run ID')
    folder=ROOT/'results/evidence/p7'/args.run_id
    folder.mkdir(parents=True,exist_ok=False)
    try:
        matching_hash(ROOT/'scripts/p7/test_p7_application.py',EXTRA['test_p7_application.py'])
        regression=module(ROOT/'scripts/p7/test_p7_application.py','p76_regression')
        before=baseline(ROOT,regression);print('PASS baseline before closeout',flush=True)
        p76=audit_p76(ROOT/'results/verification/p7/p76_r01',regression);print('PASS P7.6 evidence 13/13',flush=True)
        spark=audit_spark(ROOT/'results/verification/p7');print('PASS P7.7 evidence 14/14 + 8/8',flush=True)
        p6=audit_p6(ROOT);print('PASS historical P6 evidence',flush=True)
        res=resources(ROOT/'results/evidence/p6')
        for item in res['report_decoding']:
            print('INFO Quartus report decoding: '+item['file']+' = '+item['decoding'],flush=True)
        print('PASS P6 resource report extraction',flush=True)
        require(before==baseline(ROOT,regression),'Baseline changed during audit')
        data=dict(created_utc=datetime.now(timezone.utc).isoformat(),baseline=before,software_status='PASS',hardware_status='PENDING_HARDWARE',p6=p6,resources=res,p76=p76,spark=spark,scope='ARCHIVED_EVIDENCE_ONLY')
        report(folder,data)
        print('PASS P7 SOFTWARE CLOSEOUT (EVIDENCE ONLY; NO HARDWARE)')
        print('Hardware acceptance: PENDING_HARDWARE')
        return 0
    except Exception as exc:
        (folder/'failure.txt').write_text(type(exc).__name__+': '+str(exc)+'\n',encoding='utf-8')
        raise


if __name__=='__main__':
    try: sys.exit(main())
    except Exception as exc:
        print('FAIL P7 CLOSEOUT: '+type(exc).__name__+': '+str(exc),file=sys.stderr)
        sys.exit(1)
