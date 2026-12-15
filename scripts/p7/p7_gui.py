"""P7.5B: CROSS Security Studio desktop prototype (Tkinter, Python 3.8+).
Default MOCK is publicly forgeable, NOT CROSS or cryptographic security.
--hardware starts in FPGA mode (P7 arbitrary input and P6 reference vectors).
Mode may be changed explicitly while idle; never falls back to mock.
--selftest needs no display/board; --ui-selftest needs Tk and a display only.
Raw keys are not encrypted. Use trusted local directories and dummy demo data.
"""
import argparse
from datetime import datetime
import importlib.util
import shutil
import subprocess
from pathlib import Path
import queue
import re
import sys
import tempfile
import threading
import time

from p7_backend import Backend, BackendError, ROOT, PROFILE, SIG_BYTES
from p7_keys import (default_key_root, generate_keypair, load_keypair,
                     save_keypair, sign_message, read_public_key,
                     public_key_fingerprint)
from p7_message import prepare_text, prepare_file
from p7_mock import MockBackend
from p7_faults import (CASE_COUNT, MAX_INPUT_BYTES, read_sample, validate_data,
                       run_suite, suite_passed)
from p7_signature import (make_envelope, save_signature, load_signature,
                          verify_prepared, PublicKeyMismatch, SignatureFormatError,
                          CONTAINER_BYTES)


def inside(path, parent):
    try:
        path.relative_to(parent)
        return True
    except ValueError:
        return False


def key_name(name):
    if not isinstance(name, str) or not re.fullmatch(r"[A-Za-z0-9_-]{1,32}", name):
        raise ValueError("Key name: 1-32 ASCII letters, digits, underscore or hyphen")
    return "key-" + name.lower()


def prepare(kind, value):
    if kind == "text":
        return prepare_text(value)
    if kind == "file" and value:
        return prepare_file(value)
    raise ValueError("Choose a file or select Text input")


def timing(mode, metrics):
    if mode == "mock":
        return "FPGA cycles / core / transport: N/A (MOCK)"
    return (f"FPGA cycles: {metrics.cycles:,} | core: {metrics.core_ms:.6f} ms | "
            f"host: {metrics.host_ms} ms")


def error_status(exc):
    if isinstance(exc, PublicKeyMismatch):
        return "KEY MISMATCH"
    if isinstance(exc, SignatureFormatError):
        return "FORMAT REJECTED"
    if isinstance(exc, BackendError):
        return "SYSTEM ERROR"
    if isinstance(exc, (OSError, ValueError, TypeError, RuntimeError)):
        return "INPUT / STORAGE ERROR"
    return "SYSTEM ERROR"


class Studio:
    """Application service, independent of Tk. Each instance has a fixed mode."""
    def __init__(self, mode="mock", key_root=None, repo=ROOT):
        if mode not in ("mock", "hardware"):
            raise ValueError("Unsupported backend mode")
        self.mode = mode
        self.repo = Path(repo).resolve()
        raw = Path(key_root if key_root is not None else default_key_root()).expanduser().absolute()
        self.key_root = raw.resolve()
        if inside(raw, self.repo) or inside(self.key_root, self.repo):
            raise ValueError("Key storage must be outside repository")
        self.directory = self.key_root / mode
        if self.directory.resolve() != self.directory:
            raise ValueError("Mode directory must not redirect to another location")
        # Do not create directories or contact hardware merely on startup.
        self.backend = MockBackend() if mode == "mock" else Backend(repo=self.repo)

    def pair_path(self, name):
        path = self.directory / key_name(name)
        if self.directory.resolve() != self.directory or path.resolve() != path:
            raise ValueError("Managed key path must not redirect")
        for filename in ("secret_key.bin", "public_key.bin"):
            item = path / filename
            if item.resolve() != item:
                raise ValueError("Managed key files must not redirect")
        return path

    def generate(self, name):
        path = self.pair_path(name)
        if path.exists():
            raise FileExistsError("Key name already exists; choose another")
        self.directory.mkdir(parents=True, exist_ok=True, mode=0o700)
        pair = generate_keypair(self.backend)
        save_keypair(path, pair, repo=self.repo)
        return path, public_key_fingerprint(pair.public_key), pair.metrics

    def output_path(self, value):
        if not value:
            raise ValueError("Choose an output signature file")
        path = Path(value).expanduser().absolute()
        name = path.name.lower()
        if self.mode == "mock":
            valid = name.endswith(".mock.crosssig")
        else:
            valid = name.endswith(".crosssig") and not name.endswith(".mock.crosssig")
        if not valid:
            raise ValueError("Use .mock.crosssig in mock mode or .crosssig in hardware mode")
        if inside(path.resolve(), self.key_root):
            raise ValueError("Save signatures outside managed key storage")
        if path.exists() or path.is_symlink():
            raise FileExistsError("Signature file already exists; choose another")
        return path

    def sign(self, name, kind, value, destination):
        path = self.output_path(destination)
        prepared = prepare(kind, value)
        pair = load_keypair(self.pair_path(name), repo=self.repo)
        result = sign_message(self.backend, pair.secret_key, prepared.message)
        envelope = make_envelope(pair.public_key, result.signature, mode=self.mode)
        # Check the signing pair and generated signature before exporting.
        check = verify_prepared(self.backend, pair.public_key, prepared, envelope, mode=self.mode)
        if not check.valid:
            raise BackendError("Generated signature failed self-verification; nothing saved")
        save_signature(path, envelope)
        return prepared, result.metrics, check.metrics, path

    def verify(self, public_key_path, kind, value, signature_path):
        if not public_key_path or not signature_path:
            raise ValueError("Choose public key and detached signature")
        pk_path = Path(public_key_path).expanduser()
        if not pk_path.is_file():
            raise ValueError("Public key must be an existing regular file")
        other = self.key_root / ("hardware" if self.mode == "mock" else "mock")
        if inside(pk_path.resolve(), other.resolve()):
            raise ValueError("Public key belongs to the other managed mode")
        pk = read_public_key(pk_path)
        envelope = load_signature(signature_path, mode=self.mode)
        prepared = prepare(kind, value)
        result = verify_prepared(self.backend, pk, prepared, envelope, mode=self.mode)
        return prepared, result


def fault_line(row, mode):
    measured = (timing(mode, row.metrics) if row.metrics is not None
                else "FPGA cycles / core / transport: N/A")
    return (f"{'PASS' if row.passed else 'FAIL'} {row.case_id} {row.label} | "
            f"expected={row.expected} actual={row.actual} layer={row.layer} | {measured}")


def run_fault_lab(studio, kind, value, progress=None):
    """Run the original fault engine, record each row immediately, no retry/fallback.

    Only fresh ephemeral keys are used; no user data, digest or key bytes in log.
    progress is a worker-safe callback, never a direct Tk widget update.
    """
    directory = studio.repo / ("results/hardware/p7" if studio.mode == "hardware"
                               else "results/verification/p7")
    directory.mkdir(parents=True, exist_ok=True)
    path = directory / ("fault_" + studio.mode + "_gui_" +
                        datetime.now().strftime("%Y%m%d_%H%M%S_%f") + ".log")
    rows = []
    with path.open("x", encoding="utf-8", buffering=1) as handle:
        handle.write(f"mode={studio.mode} | application data mutation only\n")
        if studio.mode == "mock":
            handle.write("MOCK ONLY; NOT CROSS; NO HARDWARE; NO SECURITY\n")
        try:
            if kind == "text":
                data = validate_data(value.encode("utf-8", errors="strict"))
            elif kind == "file" and value:
                data = read_sample(value)
            else:
                raise ValueError("Choose nonempty text or a file")
            handle.write(f"input_kind={kind} input_bytes={len(data)}\n")
            def emit(row):
                rows.append(row)
                handle.write(fault_line(row, studio.mode) + "\n")
                handle.flush()
                if progress is not None:
                    progress(row)
            returned = run_suite(studio.backend, data, mode=studio.mode, emit=emit)
            passed = returned == rows and suite_passed(rows)
            status = "PASS" if passed else "FAIL"
        except Exception as exc:
            # Do not log arbitrary exception text: it may contain private paths.
            status = error_status(exc)
            handle.write(f"ERROR {status} {type(exc).__name__}\n")
        count = sum(row.passed for row in rows)
        handle.write(f"{'PASS' if status == 'PASS' else 'FAIL'} P7 GUI FAULT LAB "
                     f"{count}/{CASE_COUNT} mode={studio.mode} executed={len(rows)} "
                     f"status={status}\n")
    return status, path, rows


# P6 R01 known-compatible cases. The actual reference inventory is checked
# again before a run. No P7 digest is substituted for a P6 vector message.
R01_CASES = (2, 3, 4, 5, 18, 19, 20, 21, 22, 23)


def p6_validator(repo):
    path = repo / "scripts/p6/p6_today.py"
    if not path.is_file():
        raise BackendError("P6 validator missing: scripts/p6/p6_today.py")
    spec = importlib.util.spec_from_file_location("p7_p6_validator", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    module.VEC = repo / "tb/system/vectors/pqc_system.txt"
    return module


def run_vector(studio, operation, case_id=18, variant="valid"):
    """Invoke the original P6 Tcl regression; save raw log and check P6 markers.

    Deliberately not routed through the arbitrary-input P7 Backend. A PASS
    requires process exit 0 AND P6 verify_log validation. No mock fallback.
    """
    if studio.mode != "hardware":
        raise BackendError("Reference vectors require explicit FPGA mode")
    if operation not in ("smoke", "case"):
        raise ValueError("Unsupported P6 operation")
    repo = studio.repo
    validator = p6_validator(repo)
    case = None
    args = [operation]
    if operation == "case":
        if case_id not in R01_CASES or variant not in ("valid", "quick", "all"):
            raise ValueError("Unsupported R01 case or variant")
        try:
            case = next((c for c in validator.inventory() if c["case"] == case_id), None)
        except (SystemExit, ValueError, IndexError, OSError) as exc:
            raise BackendError("Cannot validate P6 vector inventory: " + str(exc)) from exc
        if case is None or not case["fit"]:
            raise BackendError("Selected case does not fit R01 buffers")
        args += [str(case_id), variant]
    exe = shutil.which("quartus_stp") or shutil.which("quartus_stp.exe")
    host = repo / "scripts/p6/p6_host.tcl"
    if not exe or not host.is_file():
        raise BackendError("Quartus STP or P6 host script missing")
    directory = repo / "results/hardware/p7"
    directory.mkdir(parents=True, exist_ok=True)
    tag = "smoke" if operation == "smoke" else f"case{case_id}_{variant}"
    log_path = directory / (tag + "_gui_" + datetime.now().strftime("%Y%m%d_%H%M%S_%f") + ".log")
    timeout = 180 if operation == "smoke" else 1800
    # Exclusive creation; keep partial output and errors even when STP fails.
    with log_path.open("x", encoding="utf-8") as handle:
        try:
            proc = subprocess.run([exe, "-t", str(host), *args], cwd=str(repo),
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                  encoding="utf-8", errors="replace", timeout=timeout,
                                  check=False, shell=False)
            log, rc = proc.stdout, proc.returncode
        except subprocess.TimeoutExpired as exc:
            log = exc.stdout or ""
            if isinstance(log, bytes):
                log = log.decode("utf-8", errors="replace")
            log += "\nFAIL P7 VECTOR TIMEOUT; inspect JTAG before retrying\n"
            rc = 124
        except OSError as exc:
            log, rc = f"FAIL Cannot launch Quartus STP: {exc}\n", 1
        handle.write(log + f"\nExit status: {rc}\n")
    ok, why = validator.verify_log(log, operation, case_id, variant, case)
    passed = rc == 0 and ok
    with log_path.open("a", encoding="utf-8") as handle:
        handle.write(f"P7 VECTOR {'PASS' if passed else 'FAIL'}: {why}\n")
    return passed, log_path, log, rc, why


def checked(condition):
    if not condition:
        raise AssertionError("Self-test comparison failed")


def rejects(kind, action, *args):
    try:
        action(*args)
    except kind:
        return
    raise AssertionError("Expected " + kind.__name__)


def selftest():
    with tempfile.TemporaryDirectory(prefix="cross-gui-test-") as directory:
        base = Path(directory)
        repo = base / "repo"
        repo.mkdir()
        studio = Studio(key_root=base / "keys", repo=repo)
        hardware = Studio("hardware", base / "keys", repo)
        checked(studio.mode == "mock" and isinstance(studio.backend, MockBackend)
                and isinstance(hardware.backend, Backend) and not studio.key_root.exists())
        print("PASS T01 explicit backend selection; no startup I/O to hardware")
        path, fp, m = studio.generate("Demo")
        checked(path == studio.directory / "key-demo" and len(fp) == 64
                and path.is_dir() and hardware.directory != studio.directory)
        rejects(FileExistsError, studio.generate, "DEMO")
        print("PASS T02 managed keys and no overwrite")
        rejects(ValueError, studio.generate, "../bad")
        rejects(ValueError, Studio, "mock", repo / "keys", repo)
        checked(not (repo / "keys").exists())
        print("PASS T03 invalid key names and repository storage guard")
        pk = path / "public_key.bin"
        sig = base / "demo.mock.crosssig"
        prepared, sm, vm, saved = studio.sign("demo", "text", "Hello FPGA", sig)
        checked(prepared.byte_count == 10 and saved == sig and sig.stat().st_size == CONTAINER_BYTES)
        checked(sm.output_bytes == SIG_BYTES and vm.output_bytes == 0)
        print("PASS T04 text sign, self-verify and detached export")
        _, result = studio.verify(pk, "text", "Hello FPGA", sig)
        checked(result.valid)
        _, result = studio.verify(pk, "text", "Hello FPGB", sig)
        checked(not result.valid)
        print("PASS T05 original accepted and modified text rejected (MOCK)")
        fresh = Studio(key_root=base / "keys", repo=repo)
        checked(fresh.verify(pk, "text", "Hello FPGA", sig)[1].valid)
        print("PASS T06 reopen with fresh service and persisted files")
        data = base / "sample.bin"
        data.write_bytes(bytes(range(256)) * 100)
        sig2 = base / "file.mock.crosssig"
        studio.sign("demo", "file", data, sig2)
        checked(studio.verify(pk, "file", data, sig2)[1].valid)
        data.write_bytes(b"!" + data.read_bytes()[1:])
        checked(not studio.verify(pk, "file", data, sig2)[1].valid)
        print("PASS T07 file sign and actual file mutation rejected (MOCK)")
        rejects(FileExistsError, studio.sign, "demo", "text", "new", sig)
        rejects(ValueError, studio.sign, "demo", "text", "new", base / "new.crosssig")
        checked(studio.verify(pk, "text", "Hello FPGA", sig)[1].valid)
        print("PASS T08 output mode suffix and no overwrite")
        wrong = studio.generate("other")[0] / "public_key.bin"
        rejects(PublicKeyMismatch, studio.verify, wrong, "text", "Hello FPGA", sig)
        print("PASS T09 independent wrong public key rejected")
        rejects(ValueError, hardware.verify, pk, "text", "Hello FPGA", sig)
        external_pk = base / "external.bin"
        external_pk.write_bytes(pk.read_bytes())
        rejects(SignatureFormatError, hardware.verify, external_pk, "text", "Hello FPGA", sig)
        print("PASS T10 mode separation before hardware calls")
        # A deliberately mismatched pair must not export a broken signature.
        pk.write_bytes(wrong.read_bytes())
        bad = base / "bad.mock.crosssig"
        rejects(BackendError, studio.sign, "demo", "text", "Hello FPGA", bad)
        checked(not bad.exists())
        print("PASS T11 self-verification prevents mismatched pair export")
        checked("N/A" in timing("mock", m) and error_status(BackendError()) == "SYSTEM ERROR"
                and error_status(PublicKeyMismatch()) == "KEY MISMATCH"
                and error_status(SignatureFormatError()) == "FORMAT REJECTED")
        print("PASS T12 mock timing and error classification")
        # Exercise original P6 validator with an artificial vector inventory.
        # No real reference values, no executable or hardware is invoked.
        from unittest.mock import patch
        p6 = repo / "scripts/p6"
        p6.mkdir(parents=True)
        shutil.copyfile(ROOT / "scripts/p6/p6_today.py", p6 / "p6_today.py")
        (p6 / "p6_host.tcl").write_text("# test fixture only", encoding="utf-8")
        vectors = repo / "tb/system/vectors"
        vectors.mkdir(parents=True)
        tokens = [36]
        for cid in range(36):
            tokens += [cid, cid // 2, 2, 3, 4, 5] + [0] * 17
            tokens += [0, 0, 0, 1] + [2, 0, 1, 0] * 10
        (vectors / "pqc_system.txt").write_text(" ".join(map(str, tokens)), encoding="utf-8")
        good = ("PASS KEYGEN byte-exact\nPASS SIGN byte-exact\nPASS VERIFY_VALID\n"
                "RESULT KEYGEN profile=9 in=2 out=5 verified=0 cycles=100 core_ms=0.002000 host_ms=1\n"
                "RESULT SIGN profile=9 in=9 out=5 verified=0 cycles=100 core_ms=0.002000 host_ms=1\n"
                "RESULT VERIFY_VALID profile=9 in=12 out=0 verified=1 cycles=100 core_ms=0.002000 host_ms=1\n"
                "PASS P6 CASE 18 chained KeyGen Sign Verify\n")
        with patch("shutil.which", return_value="fake-quartus-stp"), patch("subprocess.run") as runner:
            rejects(BackendError, run_vector, studio, "case", 18, "valid")
            rejects(ValueError, run_vector, hardware, "case", 0, "valid")
            checked(not runner.called)
            print("PASS T13 vector mode and supported case guards")
            runner.return_value = subprocess.CompletedProcess([], 0, good)
            passed, lp, _, rc, _ = run_vector(hardware, "case", 18, "valid")
            checked(passed and rc == 0 and "Exit status: 0" in lp.read_text())
            checked(runner.call_args.args[0][-3:] == ["case", "18", "valid"])
            print("PASS T14 original P6 command and marker validation (FAKE PROCESS)")
            runner.return_value = subprocess.CompletedProcess([], 0, good.replace("verified=1", "verified=0"))
            checked(not run_vector(hardware, "case", 18, "valid")[0])
            runner.return_value = subprocess.CompletedProcess([], 1, good)
            checked(not run_vector(hardware, "case", 18, "valid")[0])
            print("PASS T15 wrong vector result or nonzero exit rejected")
            runner.side_effect = subprocess.TimeoutExpired("fake", 1800, output=b"partial")
            passed, lp, _, rc, _ = run_vector(hardware, "case", 18, "all")
            checked(not passed and rc == 124 and "partial" in lp.read_text())
            print("PASS T16 vector timeout and partial evidence preserved")
            runner.side_effect = None
            def mutation_row(j):
                return (f"RESULT VERIFY_MUTATION_{j} profile=9 in=12 out=0 verified=0 cycles=100 core_ms=0.002000 host_ms=1\n"
                        f"PASS VERIFY_MUTATION_{j} target=2 offset=0\n")
            for variant, count in (("quick", 1), ("all", 10)):
                runner.return_value = subprocess.CompletedProcess([], 0, good + "".join(mutation_row(j) for j in range(1, count + 1)))
                checked(run_vector(hardware, "case", 18, variant)[0])
                checked(runner.call_args.args[0][-1] == variant)
            runner.return_value = subprocess.CompletedProcess([], 0, good)
            checked(not run_vector(hardware, "case", 18, "all")[0])
            smoke = "\n".join(("PASS Virtual JTAG P6_ID",
                "PASS SRAM read/write, byte enable, high address, alias checks",
                "PASS missing input word rejected by wrapper",
                "PASS duplicate input word rejected by wrapper",
                "PASS invalid opcode/profile rejected", "PASS P6 SMOKE"))
            runner.return_value = subprocess.CompletedProcess([], 0, smoke)
            checked(run_vector(hardware, "smoke")[0] and runner.call_args.args[0][-1] == "smoke")
            print("PASS T17 quick/all mutation coverage and smoke validation (FAKE PROCESS)")
        with patch.object(hardware.backend, "keygen", side_effect=BackendError("simulated unavailable FPGA")), patch.object(MockBackend, "keygen") as forbidden:
            rejects(BackendError, hardware.generate, "no-board")
            checked(not forbidden.called and not hardware.pair_path("no-board").exists())
        print("PASS T18 hardware failure does not fall back to mock or save keys")
        # Fault lab runs the actual P7.5A engine with ephemeral keys.
        emitted = []
        state, log, rows = run_fault_lab(studio, "text", "Hello FPGA", emitted.append)
        checked(state == "PASS" and rows == emitted and suite_passed(rows)
                and log.parent == repo / "results/verification/p7"
                and "PASS P7 GUI FAULT LAB 17/17 mode=mock executed=17" in log.read_text()
                and "Hello FPGA" not in log.read_text())
        print("PASS T19 fault lab text, incremental rows and mock evidence")
        sample = base / "fault.bin"
        original = b"\x00\xfftest sample"
        sample.write_bytes(original)
        state, log, rows = run_fault_lab(studio, "file", str(sample))
        checked(state == "PASS" and sample.read_bytes() == original and suite_passed(rows)
                and sum(r.layer == "PREFLIGHT" for r in rows) == 5
                and all("N/A" in fault_line(r, "mock") for r in rows))
        print("PASS T20 file mutation laboratory, original unchanged")
        state, log, rows = run_fault_lab(studio, "text", "")
        checked(state == "INPUT / STORAGE ERROR" and not rows
                and "executed=0" in log.read_text())
        print("PASS T21 invalid input recorded without backend access")
        with patch.object(hardware.backend, "keygen", side_effect=BackendError("fake failure")), \
                patch.object(MockBackend, "keygen") as forbidden:
            state, log, rows = run_fault_lab(hardware, "text", "sample")
            checked(state == "SYSTEM ERROR" and not rows and not forbidden.called
                    and log.parent == repo / "results/hardware/p7"
                    and "mode=hardware executed=0" in log.read_text())
        print("PASS T22 hardware setup failure, no fallback; partial log retained (FAKE)")
        with patch.object(studio.backend, "verify", side_effect=BackendError("fake verify failure")):
            state, log, rows = run_fault_lab(studio, "text", "sample")
            checked(state == "FAIL" and len(rows) == 1 and rows[0].actual == "SYSTEM_ERROR"
                    and "FAIL F01" in log.read_text() and "executed=1" in log.read_text())
        print("PASS T23 unexpected fault result stops suite and retains evidence")
    print("PASS P7 GUI SERVICE SELFTEST 23/23 (MOCK + FAKE PROCESS; NO HARDWARE)")


class Window:
    def __init__(self, root, studio, *, test_only=False):
        import tkinter as tk
        from tkinter import ttk, filedialog, messagebox
        self.tk, self.ttk, self.dialog, self.messagebox = tk, ttk, filedialog, messagebox
        self.root, self.studio = root, studio
        self.test_only = test_only
        self.busy = False
        self.events = queue.Queue()
        self.fault_events = queue.Queue()
        self.controls = []
        self.last_status = "READY"
        mode = studio.mode.upper()
        root.title(f"CROSS Security Studio | {mode}")
        root.geometry("1000x740")
        root.minsize(800, 640)
        root.protocol("WM_DELETE_WINDOW", self.close)
        style = ttk.Style(root)
        style.configure("Title.TLabel", font=("Segoe UI", 19, "bold"))
        style.configure("Section.TLabel", font=("Segoe UI", 11, "bold"))
        outer = ttk.Frame(root, padding=16)
        outer.pack(fill="both", expand=True)
        ttk.Label(outer, text="CROSS Security Studio", style="Title.TLabel").pack(anchor="w")
        notice = ("MOCK ONLY — NOT CROSS / NO SECURITY / NO FPGA" if studio.mode == "mock"
                  else "HARDWARE MODE — P7 hardware validation pending; no fallback to mock")
        self.notice = tk.Label(outer, text=notice, bg="#fff0d5" if studio.mode == "mock" else "#e0ecff",
                 fg="#653500" if studio.mode == "mock" else "#123a70", padx=10, pady=7,
                 anchor="w")
        self.notice.pack(fill="x", pady=(8, 4))
        modes = ttk.Frame(outer)
        modes.pack(fill="x", pady=3)
        self.button(modes, "Switch Mock / FPGA mode", self.switch_mode).pack(side="left")
        ttk.Label(modes, text="FPGA mode supports both arbitrary inputs and P6 test vectors.").pack(side="left", padx=8)
        ttk.Label(outer, text=f"RSDPG-1-fast (profile {PROFILE}) | digest 32 B | signature {SIG_BYTES:,} B").pack(anchor="w")
        self.tabs = ttk.Notebook(outer)
        self.tabs.pack(fill="both", expand=True, pady=8)
        self.key = tk.StringVar(value="demo01")
        self.public = tk.StringVar()
        self.output = tk.StringVar()
        self.signature = tk.StringVar()
        keys = self.tab("1  Key management")
        ttk.Label(keys, text="Create a new managed key pair", style="Section.TLabel").pack(anchor="w")
        self.entry_row(keys, "Key name", self.key)
        self.button(keys, "Generate and save keys", self.generate).pack(anchor="w", pady=5)
        ttk.Label(keys, text="Managed key directory (outside Git):").pack(anchor="w", pady=(12, 0))
        self.key_location = tk.StringVar(value=str(studio.directory))
        ttk.Label(keys, textvariable=self.key_location, wraplength=700).pack(anchor="w")
        ttk.Label(keys, text="Keys are raw, unencrypted files. Do not copy real keys into Mock storage.\n"
                  "Use a trusted private directory; Windows ACLs are not managed by this app.\n"
                  "An existing key name is never overwritten.", wraplength=700).pack(anchor="w", pady=12)
        sign = self.tab("2  Sign data")
        self.entry_row(sign, "Managed key name", self.key)
        self.sign_input = self.input_panel(sign)
        self.entry_row(sign, "Save signature", self.output, lambda: self.browse(self.output, True))
        self.button(sign, "Sign, self-verify and save", self.sign).pack(anchor="w", pady=5)
        ttk.Label(sign, text="The original file is not modified. Self-verification adds one Verify operation.",
                  wraplength=700).pack(anchor="w")
        verify = self.tab("3  Verify data")
        self.verify_input = self.input_panel(verify)
        self.entry_row(verify, "Public key (trusted)", self.public, lambda: self.browse(self.public))
        self.button(verify, "Use managed public key", self.use_public).pack(anchor="w")
        self.entry_row(verify, "Detached signature", self.signature, lambda: self.browse(self.signature))
        self.button(verify, "Verify current data", self.verify).pack(anchor="w", pady=5)
        ttk.Label(verify, text="Trust the public key independently. Fingerprint matching is not identity proof.",
                  wraplength=700).pack(anchor="w")
        self.vector_tab = self.tab("4  P6 reference vectors")
        ttk.Label(self.vector_tab, text="Original P6 R01 regression — FPGA ONLY", style="Section.TLabel").pack(anchor="w")
        ttk.Label(self.vector_tab, text="KeyGen / Sign byte-exact comparisons; valid Verify and optional negative mutations.\n"
                  "Uses the original Tcl and reference corpus, not P7 file hashing.\n"
                  "Only the 10 R01-compatible cases are selectable. No mock vector PASS.", wraplength=750).pack(anchor="w", pady=8)
        self.cid = tk.StringVar(value="18")
        self.variant = tk.StringVar(value="valid")
        row = ttk.Frame(self.vector_tab)
        row.pack(anchor="w", pady=5)
        ttk.Label(row, text="Case ID").pack(side="left")
        self.case_box = self.track(ttk.Combobox(row, textvariable=self.cid, values=tuple(map(str, R01_CASES)), state="readonly", width=8))
        self.case_box.pack(side="left", padx=8)
        ttk.Label(row, text="Test variant").pack(side="left")
        self.variant_box = self.track(ttk.Combobox(row, textvariable=self.variant, values=("valid", "quick", "all"), state="readonly", width=10))
        self.variant_box.pack(side="left", padx=8)
        self.vector_run = self.button(self.vector_tab, "Run selected case on FPGA", lambda: self.vector("case"))
        self.vector_run.pack(anchor="w", pady=5)
        self.smoke_run = self.button(self.vector_tab, "Run P6 smoke on FPGA", lambda: self.vector("smoke"))
        self.smoke_run.pack(anchor="w", pady=5)
        ttk.Label(self.vector_tab, text="valid: 3 operations | quick: one mutation per target | all: all 10 mutations.\n"
                  "Full raw logs are saved in results/hardware/p7/. The result pane shows a summary.", wraplength=750).pack(anchor="w", pady=8)
        fault = self.tab("5  Fault laboratory")
        ttk.Label(fault, text="Application mutation lab — 17 fault/control cases", style="Section.TLabel").pack(anchor="w")
        ttk.Label(fault, text="Fresh temporary keys; input is never modified. 1 byte to 8 MiB. Replay and re-sign are ACCEPT controls.",
                  wraplength=750).pack(anchor="w")
        self.fault_input = self.input_panel(fault)
        self.fault_input[1].configure(height=2)
        bar = ttk.Frame(fault)
        bar.pack(fill="x", pady=4)
        self.fault_run = self.button(bar, "Run F01–F17", self.fault)
        self.fault_run.pack(side="left")
        self.fault_progress = tk.StringVar(value="0/17 completed")
        ttk.Label(bar, textvariable=self.fault_progress).pack(side="left", padx=12)
        self.fault_bar = ttk.Progressbar(bar, maximum=CASE_COUNT, length=160)
        self.fault_bar.pack(side="left", fill="x", expand=True)
        table = ttk.Frame(fault)
        table.pack(fill="both", expand=True)
        columns = ("id", "fault", "expected", "actual", "layer", "test")
        self.fault_table = ttk.Treeview(table, columns=columns, show="headings", height=6)
        for col, title, width in zip(columns, ("ID", "Fault / control", "Expected", "Actual", "Layer", "Test"),
                                     (42, 240, 115, 115, 85, 55)):
            self.fault_table.heading(col, text=title)
            self.fault_table.column(col, width=width, minwidth=35, stretch=col == "fault")
        self.fault_table.tag_configure("pass", foreground="#17643c")
        self.fault_table.tag_configure("fail", foreground="#a32121")
        scrollbar = ttk.Scrollbar(table, orient="vertical", command=self.fault_table.yview)
        self.fault_table.configure(yscrollcommand=scrollbar.set)
        scrollbar.pack(side="right", fill="y")
        self.fault_table.pack(side="left", fill="both", expand=True)
        self.status = tk.StringVar(value="READY")
        ttk.Label(outer, textvariable=self.status, style="Section.TLabel").pack(anchor="w")
        result_frame = ttk.Frame(outer)
        result_frame.pack(fill="x", pady=(4, 0))
        self.result = tk.Text(result_frame, height=7, wrap="word", state="disabled", font=("Consolas", 10))
        result_scroll = ttk.Scrollbar(result_frame, orient="vertical", command=self.result.yview)
        self.result.configure(yscrollcommand=result_scroll.set)
        result_scroll.pack(side="right", fill="y")
        self.result.pack(side="left", fill="both", expand=True)
        self.update_mode()
        root.after(50, self.poll)

    def tab(self, title):
        panel = self.ttk.Frame(self.tabs, padding=12)
        self.tabs.add(panel, text=title)
        return panel

    def track(self, widget):
        self.controls.append(widget)
        return widget

    def button(self, parent, text, action):
        return self.track(self.ttk.Button(parent, text=text, command=action))

    def entry_row(self, parent, title, var, browse=None):
        row = self.ttk.Frame(parent)
        row.pack(fill="x", pady=3)
        self.ttk.Label(row, text=title, width=22).pack(side="left")
        self.track(self.ttk.Entry(row, textvariable=var)).pack(side="left", fill="x", expand=True)
        if browse:
            self.button(row, "Browse…", browse).pack(side="left", padx=(6, 0))

    def input_panel(self, parent):
        kind = self.tk.StringVar(value="text")
        file = self.tk.StringVar()
        row = self.ttk.Frame(parent)
        row.pack(anchor="w", pady=3)
        self.track(self.ttk.Radiobutton(row, text="Text (UTF-8)", variable=kind, value="text")).pack(side="left")
        self.track(self.ttk.Radiobutton(row, text="File (image / PDF / any bytes)", variable=kind, value="file")).pack(side="left", padx=12)
        text = self.track(self.tk.Text(parent, height=5, wrap="word"))
        text.pack(fill="x", pady=3)
        self.entry_row(parent, "Input file", file, lambda: self.browse(file, kind=kind))
        return kind, text, file

    def snapshot(self, panel):
        kind, text, path = panel
        return (kind.get(), text.get("1.0", "end-1c") if kind.get() == "text" else path.get())

    def browse(self, variable, save=False, kind=None):
        if save:
            ext = ".mock.crosssig" if self.studio.mode == "mock" else ".crosssig"
            value = self.dialog.asksaveasfilename(parent=self.root, defaultextension=ext,
                                                   filetypes=[("Detached signature", "*" + ext)])
        else:
            value = self.dialog.askopenfilename(parent=self.root)
        if value:
            variable.set(value)
            if kind is not None:
                kind.set("file")

    def report(self, status, details):
        self.last_status = status
        self.status.set(status)
        self.result.configure(state="normal")
        self.result.delete("1.0", "end")
        self.result.insert("1.0", details)
        self.result.configure(state="disabled")
        # Only fixed status labels in terminal logs, no user data/keys/digest.
        label = "GUI TEST ONLY (NO HARDWARE)" if self.test_only else "GUI"
        print(f"{label} mode={self.studio.mode.upper()} status={status}", flush=True)

    def update_mode(self):
        mock = self.studio.mode == "mock"
        self.root.title("CROSS Security Studio | " + self.studio.mode.upper())
        self.notice.configure(text=("MOCK ONLY — NOT CROSS / NO SECURITY / NO FPGA" if mock else
                                   "FPGA MODE — P7 arbitrary-input hardware validation pending; NO fallback"),
                              bg="#fff0d5" if mock else "#e0ecff", fg="#653500" if mock else "#123a70")
        if self.test_only:
            self.notice.configure(text="UI SELFTEST ONLY — FAKE PROCESS / NO HARDWARE")
        self.key_location.set(str(self.studio.directory))
        self.case_box.configure(state="disabled" if mock else "readonly")
        self.variant_box.configure(state="disabled" if mock else "readonly")
        self.vector_run.configure(state="disabled" if mock else "normal")
        self.smoke_run.configure(state="disabled" if mock else "normal")

    def switch_mode(self):
        if self.busy:
            return
        mode = "hardware" if self.studio.mode == "mock" else "mock"
        if not self.messagebox.askyesno("Change mode", f"Switch to {mode.upper()}? Current form selections will be cleared. No saved files will be deleted.", parent=self.root):
            return
        try:
            self.studio = Studio(mode, self.studio.key_root, self.studio.repo)
        except (OSError, ValueError) as exc:
            self.report(error_status(exc), str(exc))
            return
        self.key.set("demo01")
        for var in (self.public, self.signature, self.output):
            var.set("")
        for kind, text, path in (self.sign_input, self.verify_input, self.fault_input):
            kind.set("text")
            text.delete("1.0", "end")
            path.set("")
        self.update_mode()
        self.clear_fault()
        self.report("READY", "Mode changed explicitly; no hardware access performed.")

    def vector(self, operation):
        if self.studio.mode != "hardware" or self.busy:
            return
        self.start(run_vector, (self.studio, operation, int(self.cid.get()), self.variant.get()), self.vector_done)

    def vector_done(self, value):
        passed, path, log, rc, why = value
        rows = "\n".join(line for line in log.splitlines() if line.startswith(("RESULT ", "PASS P6 ", "FAIL")))
        self.report("FPGA VECTOR PASS" if passed else "FPGA VECTOR FAIL",
                    f"Exit: {rc} | {why}\nLog: {path}\n{rows}")

    def clear_fault(self):
        for item in self.fault_table.get_children():
            self.fault_table.delete(item)
        self.fault_bar.configure(value=0)
        self.fault_progress.set(f"0/{CASE_COUNT} completed")

    def fault(self):
        if self.busy:
            return
        # start() asks for FPGA confirmation before clearing any previous results.
        self.start(run_fault_lab, (self.studio, *self.snapshot(self.fault_input),
                                  self.fault_events.put), self.fault_done,
                   on_start=self.clear_fault)

    def fault_row(self, row):
        self.fault_table.insert("", "end", iid=row.case_id,
                                values=(row.case_id, row.label, row.expected, row.actual,
                                        row.layer, "PASS" if row.passed else "FAIL"),
                                tags=("pass" if row.passed else "fail",))
        self.fault_table.see(row.case_id)
        count = len(self.fault_table.get_children())
        self.fault_bar.configure(value=count)
        self.fault_progress.set(f"{count}/{CASE_COUNT} completed")

    def fault_done(self, value):
        status, path, rows = value
        count = sum(row.passed for row in rows)
        prefix = "MOCK" if self.studio.mode == "mock" else "FPGA"
        self.report(f"{prefix} FAULT {status}",
                    f"Passed: {count}/{CASE_COUNT} | Executed: {len(rows)}\nLog: {path}\n" +
                    "\n".join(fault_line(row, self.studio.mode) for row in rows))

    def start(self, action, args, callback, *, on_start=None):
        if self.busy:
            return
        if self.studio.mode == "hardware" and not self.messagebox.askyesno(
                "Exclusive FPGA access", "Confirm correct R01 SOF is loaded, board is connected, and no other program is using JTAG. Start operation?", parent=self.root):
            return
        if on_start is not None:
            on_start()
        self.busy = True
        for control in self.controls:
            control.configure(state="disabled")
        self.report("BUSY", "Processing. Wait for this transaction before starting another.")
        def work():
            try:
                self.events.put((callback, action(*args), None))
            except Exception as exc:
                self.events.put((callback, None, exc))
        threading.Thread(target=work, daemon=True).start()

    def drain_fault_events(self):
        while True:
            try:
                row = self.fault_events.get_nowait()
            except queue.Empty:
                break
            self.fault_row(row)

    def poll(self):
        self.drain_fault_events()
        try:
            callback, value, exc = self.events.get_nowait()
        except queue.Empty:
            pass
        else:
            self.drain_fault_events()
            self.busy = False
            for control in self.controls:
                control.configure(state="normal")
            self.update_mode()
            if exc is not None:
                self.report(error_status(exc), f"{type(exc).__name__}: {exc}")
            else:
                callback(value)
        self.root.after(50, self.poll)

    def close(self):
        if self.busy:
            self.root.bell()
            return
        self.root.destroy()

    def generate(self):
        self.start(self.studio.generate, (self.key.get(),), self.generated)

    def generated(self, value):
        path, fingerprint, metrics = value
        self.public.set(str(path / "public_key.bin"))
        self.report("KEYS SAVED", f"Location: {path}\nPublic key fingerprint: {fingerprint}\n"
                    + timing(self.studio.mode, metrics))

    def use_public(self):
        try:
            self.public.set(str(self.studio.pair_path(self.key.get()) / "public_key.bin"))
        except Exception as exc:
            self.report(error_status(exc), str(exc))

    def sign(self):
        self.start(self.studio.sign, (self.key.get(), *self.snapshot(self.sign_input), self.output.get()), self.signed)

    def signed(self, value):
        prepared, sm, vm, path = value
        self.signature.set(str(path))
        prefix = "MOCK " if self.studio.mode == "mock" else ""
        self.report(prefix + "SIGNATURE SAVED", f"File: {path}\nInput: {prepared.byte_count:,} B | container: {CONTAINER_BYTES:,} B\n"
                    f"Digest: {prepared.digest_hex}\nSign: {timing(self.studio.mode, sm)}\n"
                    f"Self-verify: {timing(self.studio.mode, vm)}")

    def verify(self):
        self.start(self.studio.verify, (self.public.get(), *self.snapshot(self.verify_input), self.signature.get()), self.verified)

    def verified(self, value):
        prepared, result = value
        prefix = "MOCK " if self.studio.mode == "mock" else "SIGNATURE "
        self.report(prefix + ("VALID" if result.valid else "INVALID"),
                    f"Current input: {prepared.byte_count:,} B\nDigest: {prepared.digest_hex}\n"
                    + timing(self.studio.mode, result.metrics))


def ui_selftest():
    import tkinter as tk
    with tempfile.TemporaryDirectory(prefix="cross-ui-test-") as directory:
        base = Path(directory)
        root = tk.Tk()
        app = Window(root, Studio(key_root=base / "keys", repo=base / "repo"), test_only=True)
        def wait(expected):
            deadline = time.monotonic() + 10
            while app.busy and time.monotonic() < deadline:
                root.update()
                time.sleep(0.01)
            checked(not app.busy and app.last_status == expected)
        try:
            root.update()
            app.generate()
            wait("KEYS SAVED")
            print("PASS U01 key generation callback")
            app.output.set(str(base / "sample.mock.crosssig"))
            app.sign_input[1].insert("1.0", "Hello FPGA")
            app.sign()
            checked(app.busy)
            wait("MOCK SIGNATURE SAVED")
            print("PASS U02 sign worker and GUI result")
            app.verify_input[1].insert("1.0", "Hello FPGA")
            app.verify()
            wait("MOCK VALID")
            app.verify_input[1].insert("end", "!")
            app.verify()
            wait("MOCK INVALID")
            print("PASS U03 valid/invalid text statuses")
            app.signature.set(str(base / "missing.crosssig"))
            app.verify()
            wait("INPUT / STORAGE ERROR")
            print("PASS U04 missing file error and controls recovered")
            data = base / "image.bin"
            data.write_bytes(b"\x89PNG\x00\xff")
            app.output.set(str(base / "file.mock.crosssig"))
            app.sign_input[0].set("file")
            app.sign_input[2].set(str(data))
            app.sign()
            wait("MOCK SIGNATURE SAVED")
            app.verify_input[0].set("file")
            app.verify_input[2].set(str(data))
            app.verify()
            wait("MOCK VALID")
            data.write_bytes(b"changed")
            app.verify()
            wait("MOCK INVALID")
            print("PASS U05 file selection path and changed file statuses")
            from unittest.mock import patch
            with patch.object(app.messagebox, "askyesno", return_value=True):
                checked(str(app.vector_run.cget("state")) == "disabled")
                app.switch_mode()
                checked(app.studio.mode == "hardware" and str(app.vector_run.cget("state")) == "normal"
                        and str(app.case_box.cget("state")) == "readonly" and not app.signature.get())
                app.switch_mode()
                checked(app.studio.mode == "mock" and str(app.vector_run.cget("state")) == "disabled")
            print("PASS U06 explicit mode switching; vector controls gated; no JTAG")
            with patch.object(app.messagebox, "askyesno", return_value=True):
                app.switch_mode()
                with patch(__name__ + ".run_vector", return_value=(True, base / "fixture.log", "PASS P6 CASE 18 chained KeyGen Sign Verify", 0, "FAKE UI response")) as vector:
                    app.vector("case")
                    wait("FPGA VECTOR PASS")
                    checked(vector.call_args.args[1:] == ("case", 18, "valid"))
                app.switch_mode()
            print("PASS U07 vector tab worker and status callback (FAKE PROCESS)")
            app.tabs.select(4)
            app.fault_input[1].insert("1.0", "Hello FPGA")
            app.fault_run.invoke()
            checked(app.busy and str(app.fault_run.cget("state")) == "disabled")
            wait("MOCK FAULT PASS")
            checked(len(app.fault_table.get_children()) == CASE_COUNT
                    and app.fault_table.item("F02", "values")[3] == "VALID"
                    and app.fault_table.item("F03", "values")[3] == "INVALID"
                    and app.fault_table.item("F11", "values")[4] == "PREFLIGHT")
            print("PASS U08 fault tab text, worker, progress and result table")
            data.write_bytes(b"file sample")
            app.fault_input[0].set("file")
            app.fault_input[2].set(str(data))
            app.fault_run.invoke()
            wait("MOCK FAULT PASS")
            checked(data.read_bytes() == b"file sample" and len(app.fault_table.get_children()) == 17)
            app.fault_input[2].set(str(base / "missing.bin"))
            app.fault_run.invoke()
            wait("MOCK FAULT INPUT / STORAGE ERROR")
            checked(not app.fault_table.get_children() and str(app.fault_run.cget("state")) == "normal")
            print("PASS U09 fault file input, reset results and error recovery")
            with patch.object(app.messagebox, "askyesno", return_value=True):
                app.switch_mode()
                checked(not app.fault_input[2].get() and not app.fault_table.get_children())
                app.fault_input[1].insert("1.0", "sample")
                with patch.object(app.studio.backend, "keygen", side_effect=BackendError("fake failure")):
                    app.fault_run.invoke()
                    wait("FPGA FAULT SYSTEM ERROR")
                with patch.object(app.messagebox, "askyesno", return_value=False), \
                        patch(__name__ + ".run_fault_lab") as forbidden:
                    app.fault_run.invoke()
                    checked(not app.busy and not forbidden.called)
                app.switch_mode()
            print("PASS U10 explicit hardware fault path, failure and cancel (FAKE)")
        finally:
            root.destroy()
    print("PASS P7 GUI UI SELFTEST 10/10 (TK + MOCK + FAKE PROCESS ONLY)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--hardware", action="store_true", help="explicit hardware mode; board required for operations")
    group.add_argument("--selftest", action="store_true", help="headless application service tests")
    group.add_argument("--ui-selftest", action="store_true", help="Tk widget/callback tests without FPGA")
    args = parser.parse_args()
    try:
        if args.selftest:
            selftest()
        elif args.ui_selftest:
            ui_selftest()
        else:
            import tkinter as tk
            root = tk.Tk()
            Window(root, Studio("hardware" if args.hardware else "mock"))
            root.mainloop()
        return 0
    except Exception as exc:
        print(f"FAIL P7 GUI: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
