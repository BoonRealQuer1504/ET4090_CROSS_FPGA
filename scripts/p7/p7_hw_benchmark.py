"""HW10 controlled Profile-9 hardware benchmark; no Mock mode.
Run selftest without a board, or collect with the R01 board programmed.
All timing is reported in milliseconds. No secret material is exported.
"""
import argparse
import csv
import hashlib
import json
import platform
from pathlib import Path
import re
import statistics
import subprocess
import sys
import time

from p7_backend import Backend, ROOT, PROFILE
from p7_gui import Studio
from p7_keys import load_keypair, public_key_fingerprint, sign_message
from p7_message import prepare_text, prepare_file

TAG = 'p7-r01-software-pass'
SOF_HASH = 'b80a1a4c4d301efe514f7a12af0c001e44fef2b33f183e3b3f6ac84f85821d08'
PK_HASH = '36f23e508d7974d789d5480c9842eb628350ec9ee63bd6e18aee41ca7377d356'
EXPECTED = {
    'text': (10, 'a606ee57e1bca0813c6dee0a53091442b6edb6a8408a3b081b1daceae0143cdc'),
    'image': (473831, 'a6fb02225917f10b22156616f2fa03e2ff55ae67ff9934e1489efff401fb7765'),
}
REPEATS = 3
HASH_REPEATS = 20


def need(ok, message):
    if not ok:
        raise RuntimeError(message)


def timed(fn):
    start = time.perf_counter_ns()
    result = fn()
    return result, (time.perf_counter_ns() - start) / 1e6


def stats(values):
    need(len(values) >= 2, 'At least two samples required')
    return dict(n=len(values), mean=statistics.mean(values),
                min=min(values), max=max(values), stdev=statistics.stdev(values))


def checked_prepare(label, fn):
    prepared = fn()
    need((prepared.byte_count, prepared.digest_hex) == EXPECTED[label],
         f'{label}: input differs from accepted HW05/HW06 data')
    return prepared


def verify_metrics(m, operation):
    expected = {'SIGN': (112, 11980), 'VERIFY': (12066, 0)}[operation]
    need(m.profile == PROFILE and (m.input_bytes, m.output_bytes) == expected
         and m.cycles > 0 and m.host_ms >= 0
         and abs(m.core_ms - m.cycles / 50000) <= 0.000001,
         'Invalid hardware metrics')


class LoggedBackend(Backend):
    """Record completed Tcl subprocess stdout and status; never command args."""
    def __init__(self, transport):
        super().__init__(repo=ROOT)
        self.transport = transport
        self.count = 0

    def _run(self, args):
        self.count += 1
        self.transport.write(f'\n=== TX {self.count:02d} {args[0]} ===\n')
        self.transport.flush()
        result = super()._run(args)
        self.transport.write(result.stdout + '\n')
        self.transport.write(f'Tcl exit status: {result.returncode}\n')
        self.transport.flush()
        return result


def baseline():
    # Compare every original tracked file in the frozen source paths. New HW09
    # and HW10 files are not members of this baseline, and are not discarded.
    paths = subprocess.check_output([
        'git', 'ls-tree', '-r', '--name-only', TAG, '--', 'rtl/', 'scripts/p6/',
        'scripts/p7/', 'tb/board/p6/', 'tb/system/',
        'quartus/board/cross_p6_board_top/'], cwd=ROOT, text=True).splitlines()
    need(bool(paths), 'Empty baseline inventory')
    # Batch to avoid Windows command line length limits.
    for i in range(0, len(paths), 40):
        subprocess.run(['git', 'diff', '--exit-code', TAG, '--', *paths[i:i+40]],
                       cwd=ROOT, check=True)
    sof = ROOT / 'build/p6_lab_r01/cross_p6_board_top.sof'
    need(hashlib.sha256(sof.read_bytes()).hexdigest() == SOF_HASH, 'R01 SOF hash mismatch')
    print('PASS frozen tracked source files and archived SOF hash', flush=True)
    return len(paths)


def collect(run_id, image):
    need(re.fullmatch(r'hw10_r\d{2,4}', run_id) is not None, 'Invalid run ID')
    count = baseline()
    studio = Studio('hardware')
    pair = load_keypair(studio.pair_path('hw04-r01'), repo=ROOT)
    need(public_key_fingerprint(pair.public_key) == PK_HASH, 'HW04 key fingerprint mismatch')
    inputs = {'text': lambda: prepare_text('Hello FPGA'),
              'image': lambda: prepare_file(image)}
    for label, fn in inputs.items():
        checked_prepare(label, fn)  # warm-up, not counted
    out = ROOT / 'results/hardware/p7' / run_id
    out.mkdir(parents=True, exist_ok=False)
    print('Mode: HARDWARE | Profile: 9 | 50 MHz | no fallback')
    print('Output:', out, flush=True)
    hash_rows, tx_rows = [], []
    with (out / 'prehash.csv').open('x', newline='', encoding='utf-8') as hf, \
         (out / 'transactions.csv').open('x', newline='', encoding='utf-8') as tf, \
         (out / 'transport.log').open('x', encoding='utf-8') as raw:
        hw = csv.DictWriter(hf, fieldnames=['dataset', 'trial', 'input_bytes', 'prepare_ms'])
        tw = csv.DictWriter(tf, fieldnames=['dataset', 'trial', 'operation', 'input_bytes',
            'output_bytes', 'cycles', 'core_ms', 'host_ms', 'backend_wall_ms', 'status'])
        hw.writeheader(); tw.writeheader(); hf.flush(); tf.flush()
        backend = LoggedBackend(raw)
        for label, fn in inputs.items():
            for i in range(1, HASH_REPEATS + 1):
                p, ms = timed(lambda: checked_prepare(label, fn))
                row = dict(dataset=label, trial=i, input_bytes=p.byte_count, prepare_ms=ms)
                hw.writerow(row); hf.flush(); hash_rows.append(row)
            print(f'PASS {label} prehash {HASH_REPEATS}/{HASH_REPEATS}', flush=True)
        # Alternate datasets within each round; no concurrent JTAG operations.
        for i in range(1, REPEATS + 1):
            for label, fn in inputs.items():
                msg = checked_prepare(label, fn).message
                print(f'=== {label} trial {i} SIGN ===', flush=True)
                signed, sign_wall = timed(lambda: sign_message(backend, pair.secret_key, msg))
                for operation, result, wall in [('SIGN', signed, sign_wall)]:
                    m = result.metrics; verify_metrics(m, operation)
                    row = dict(dataset=label, trial=i, operation=operation,
                        input_bytes=m.input_bytes, output_bytes=m.output_bytes,
                        cycles=m.cycles, core_ms=m.core_ms, host_ms=m.host_ms,
                        backend_wall_ms=wall, status='PASS')
                    tw.writerow(row); tf.flush(); tx_rows.append(row)
                    print(f'PASS {label} {i} {operation} cycles={m.cycles} '
                          f'core_ms={m.core_ms:.6f} host_ms={m.host_ms} wall_ms={wall:.3f}', flush=True)
                print(f'=== {label} trial {i} VERIFY ===', flush=True)
                verified, wall = timed(lambda: backend.verify(pair.public_key, msg, signed.signature))
                m = verified.metrics; verify_metrics(m, 'VERIFY')
                row = dict(dataset=label, trial=i, operation='VERIFY',
                    input_bytes=m.input_bytes, output_bytes=m.output_bytes,
                    cycles=m.cycles, core_ms=m.core_ms, host_ms=m.host_ms,
                    backend_wall_ms=wall, status='PASS' if verified.valid is True else 'FAIL')
                tw.writerow(row); tf.flush(); tx_rows.append(row)
                need(verified.valid is True, f'{label} trial {i}: fresh signature rejected')
                print(f'PASS {label} {i} VERIFY cycles={m.cycles} '
                      f'core_ms={m.core_ms:.6f} host_ms={m.host_ms} wall_ms={wall:.3f}', flush=True)
        need(backend.count == REPEATS * 4, 'Unexpected transaction count')
    summary = dict(status='PASS', mode='hardware', profile=PROFILE, clock_hz=50000000,
                   frozen_tag=TAG, baseline_files=count, archived_sof_sha256=SOF_HASH,
                   public_key_sha256=PK_HASH, python=sys.version, platform=platform.platform(),
                   hash_samples_per_dataset=HASH_REPEATS, trials_per_dataset=REPEATS,
                   transactions=len(tx_rows), prehash={}, operations={})
    for label in inputs:
        summary['prehash'][label] = stats([r['prepare_ms'] for r in hash_rows if r['dataset']==label])
        for operation in ('SIGN', 'VERIFY'):
            rows = [r for r in tx_rows if r['dataset']==label and r['operation']==operation]
            summary['operations'][f'{label}_{operation}'] = {
                k: stats([r[k] for r in rows]) for k in ('cycles', 'core_ms', 'host_ms', 'backend_wall_ms')}
    summary['limitations'] = ['Warm-cache preparation; includes checks and file I/O, not pure SHA-256 throughput.',
        'Tcl host_ms includes the FPGA core and transaction overhead; not pure JTAG latency.',
        'Backend wall time includes subprocess, temporary files and evidence logging; not GUI end-to-end.',
        'Three trials per operation; no broad statistical or side-channel claim.',
        'Archived SOF hash does not independently establish the currently programmed image.',
        'Completed Tcl output retained; timeout exceptions may not contain partial stdout.']
    (out / 'summary.json').write_text(json.dumps(summary, indent=2)+'\n', encoding='utf-8')
    lines = ['# HW10 controlled hardware benchmark', '', 'Status: PASS — 12/12 FPGA operations', '',
             'Same HW04 key, fresh entropy per sign; original HW05/HW06 digests.', '',
             '| Dataset / operation | Metric | n | Mean | Min | Max | Sample SD |',
             '|---|---|---:|---:|---:|---:|---:|']
    for label, s in summary['prehash'].items():
        lines.append(f"| {label} | prepare_ms | {s['n']} | {s['mean']:.6f} | {s['min']:.6f} | {s['max']:.6f} | {s['stdev']:.6f} |")
    for label, measures in summary['operations'].items():
        for metric, s in measures.items():
            lines.append(f"| {label} | {metric} | {s['n']} | {s['mean']:.6f} | {s['min']:.6f} | {s['max']:.6f} | {s['stdev']:.6f} |")
    lines += ['', '## Limitations', ''] + ['- '+x for x in summary['limitations']]
    (out / 'summary.md').write_text('\n'.join(lines)+'\n', encoding='utf-8')
    print('PASS HW10 HARDWARE BENCHMARK 12/12', flush=True)


def selftest():
    from p7_backend import Metrics
    need(stats([1, 2, 3]) == dict(n=3, mean=2, min=1, max=3, stdev=1), 'Statistics')
    print('PASS T01 sample statistics')
    checked_prepare('text', lambda: prepare_text('Hello FPGA'))
    try:
        checked_prepare('text', lambda: prepare_text('Hello FPGB'))
    except RuntimeError:
        print('PASS T02 input digest guard')
    else:
        raise RuntimeError('Digest guard failed')
    verify_metrics(Metrics(9, 112, 11980, 1741975, 34.8395, 27491), 'SIGN')
    try:
        verify_metrics(Metrics(9, 112, 11980, 1741975, 34.0, 27491), 'SIGN')
    except RuntimeError:
        print('PASS T03 metric guard')
    else:
        raise RuntimeError('Metric guard failed')
    print('PASS HW10 SELFTEST 3/3 (NO HARDWARE)')


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest='action', required=True)
    sub.add_parser('selftest')
    p = sub.add_parser('collect')
    p.add_argument('--run-id', default='hw10_r01')
    p.add_argument('--image', type=Path, required=True)
    a = ap.parse_args()
    try:
        if a.action == 'selftest': selftest()
        else: collect(a.run_id, a.image)
        return 0
    except Exception as exc:
        print(f'FAIL HW10: {type(exc).__name__}: {exc}', file=sys.stderr, flush=True)
        return 1


if __name__ == '__main__':
    sys.exit(main())
