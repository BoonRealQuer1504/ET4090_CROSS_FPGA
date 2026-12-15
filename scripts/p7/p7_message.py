"""P7.3A: convert text or file bytes into a 32-byte application message.
CROSS Studio v1 research format, not a standardized CROSS prehash mode.
No board, Quartus, signing, key access or external package is required.
"""
import argparse
from dataclasses import dataclass, field
import hashlib
import os
from pathlib import Path
import stat
import sys
import tempfile
from unittest.mock import patch

from p7_backend import MSG_BYTES, require_bytes

HASH_SCHEME = "CROSS-STUDIO/P7/FILE-DIGEST/SHA-256/v1"
DOMAIN_PREFIX = HASH_SCHEME.encode("ascii") + b"\x00"
CHUNK_BYTES = 1024 * 1024
_WINDOWS = os.name == "nt"


@dataclass(frozen=True)
class PreparedMessage:
    message: bytes = field(repr=False)
    byte_count: int

    def __post_init__(self):
        require_bytes(self.message, MSG_BYTES, "application message")
        if type(self.byte_count) is not int or self.byte_count < 0:
            raise ValueError("byte_count must be a nonnegative integer")

    @property
    def digest_hex(self):
        return self.message.hex()


def _new_hash():
    # The exact prefix, including its final NUL, is part of format v1.
    return hashlib.sha256(DOMAIN_PREFIX)


def prepare_bytes(data):
    """Hash exact bytes; empty content is supported."""
    if not isinstance(data, bytes):
        raise TypeError("data must be bytes")
    hasher = _new_hash()
    hasher.update(data)
    return PreparedMessage(hasher.digest(), len(data))


def prepare_text(text):
    """Encode UTF-8 strictly; no trimming or Unicode/newline normalization."""
    if not isinstance(text, str):
        raise TypeError("text must be str")
    return prepare_bytes(text.encode("utf-8", errors="strict"))


def _file_stamp(info):
    # Best-effort change detection, NOT a secure snapshot or file lock.
    return (info.st_dev, info.st_ino, info.st_size,
            info.st_mtime_ns, info.st_ctime_ns)


def _compatible_stamps(path_stamp, handle_stamp):
    # Windows stat(path) and fstat(fd) may report different file IDs or
    # timestamp representations. Compare size across APIs; compare the
    # full metadata within each API separately before/after reading.
    if _WINDOWS:
        return path_stamp[2] == handle_stamp[2]
    return path_stamp == handle_stamp


def _check_regular(info):
    if not stat.S_ISREG(info.st_mode):
        raise ValueError("Only regular files are supported")


def prepare_file(path, *, chunk_size=CHUNK_BYTES):
    """Stream exact file bytes; memory use is bounded by chunk_size.

    The caller must keep the file stable during hashing. Metadata comparisons
    detect ordinary concurrent changes, but cannot prove an atomic snapshot.
    """
    if type(chunk_size) is not int or not 1 <= chunk_size <= CHUNK_BYTES:
        raise ValueError("chunk_size must be an integer from 1 to 1048576")
    path = Path(path).expanduser()
    initial = path.stat()
    _check_regular(initial)
    initial_stamp = _file_stamp(initial)
    hasher = _new_hash()
    count = 0
    with path.open("rb") as handle:
        before = os.fstat(handle.fileno())
        _check_regular(before)
        before_stamp = _file_stamp(before)
        if not _compatible_stamps(initial_stamp, before_stamp):
            raise RuntimeError("File changed before hashing; retry with stable file")
        while True:
            block = handle.read(chunk_size)
            if not block:
                break
            hasher.update(block)
            count += len(block)
        after = os.fstat(handle.fileno())
        _check_regular(after)
        if count != before.st_size or before_stamp != _file_stamp(after):
            raise RuntimeError("File changed during hashing; retry with stable file")
        final = path.stat()
        _check_regular(final)
        if initial_stamp != _file_stamp(final):
            raise RuntimeError("File path changed during hashing; retry with stable file")
    return PreparedMessage(hasher.digest(), count)


def _check(condition):
    if not condition:
        raise AssertionError("self-test comparison failed")


def _reject(error, function, *args, **kwargs):
    try:
        function(*args, **kwargs)
    except error:
        return
    raise AssertionError(f"Expected {error.__name__}")


def selftest():
    # Known answers independently cross-checked using OpenSSL SHA-256.
    _check(prepare_bytes(b"").digest_hex ==
           "f1e180da1e352dc4a6bd443c0222ee033924fddedb8a1d4b65172e446d2f4580")
    _check(prepare_bytes(b"").byte_count == 0)
    print("PASS T01 empty content known answer")

    abc = prepare_bytes(b"abc")
    _check(abc.digest_hex ==
           "0e25cd8c8076acea979329fe5a96f39a69999a6c67a84de94c54b864c078bb6f")
    _check(len(abc.message) == MSG_BYTES and abc.byte_count == 3)
    _check(abc.message != hashlib.sha256(b"abc").digest())
    print("PASS T02 abc known answer and domain separation")

    text = "Xin ch\u00e0o FPGA \U0001f512"
    raw_text = b"Xin ch\xc3\xa0o FPGA \xf0\x9f\x94\x92"
    _check(prepare_text(text) == prepare_bytes(raw_text))
    print("PASS T03 strict UTF-8 encoding")

    raw = bytes(range(256)) + b"\x00\xff\x80"
    _check(prepare_bytes(raw).message == hashlib.sha256(DOMAIN_PREFIX + raw).digest())
    print("PASS T04 arbitrary binary bytes")

    with tempfile.TemporaryDirectory(prefix="cross p7 message ") as temp:
        root = Path(temp)
        path = root / "sample data.bin"
        path.write_bytes(raw_text)
        _check(prepare_file(path) == prepare_text(text))
        path.write_bytes(b"")
        _check(prepare_file(path) == prepare_bytes(b""))
        print("PASS T05 text-file equivalence and empty file")

        path.write_bytes(raw)
        for size in (1, 3, 64, 256, 257, CHUNK_BYTES):
            _check(prepare_file(path, chunk_size=size) == prepare_bytes(raw))
        print("PASS T06 chunk boundary independence")

        # File larger than two default chunks; build and hash incrementally.
        block = bytes(range(256)) * 4096
        tail = b"\x01\x00\xff"
        expected = hashlib.sha256(DOMAIN_PREFIX)
        with path.open("wb") as handle:
            for _ in range(3):
                handle.write(block)
                expected.update(block)
            handle.write(tail)
            expected.update(tail)
        prepared = prepare_file(path)
        _check(prepared.message == expected.digest())
        _check(prepared.byte_count == 3 * CHUNK_BYTES + len(tail))
        print("PASS T07 multi-megabyte streaming and final partial chunk")

        original = b"original data"
        variants = (bytes([original[0] ^ 1]) + original[1:],
                    original[:-1], original + b"!", original[:3] + original[2:])
        for changed in variants:
            path.write_bytes(changed)
            _check(prepare_file(path).message != prepare_bytes(original).message)
        print("PASS T08 bit flip, deletion, insertion and duplication")

        _check(prepare_text("a\n") != prepare_text("a\r\n"))
        _check(prepare_text("\u00e9") != prepare_text("e\u0301"))
        _check(prepare_text("x") != prepare_text("x "))
        print("PASS T09 no newline, Unicode or whitespace normalization")

        _reject(TypeError, prepare_bytes, "abc")
        _reject(TypeError, prepare_text, b"abc")
        _reject(UnicodeEncodeError, prepare_text, "\ud800")
        for size in (0, -1, True, 1.5, CHUNK_BYTES + 1):
            _reject(ValueError, prepare_file, path, chunk_size=size)
        _reject(ValueError, PreparedMessage, b"short", 0)
        print("PASS T10 invalid type, UTF-8, chunk and message guards")

        _reject(FileNotFoundError, prepare_file, root / "missing.bin")
        _reject(ValueError, prepare_file, root)
        print("PASS T11 missing and non-regular file rejection")

        # Simulate changes independently in the handle and path snapshots.
        stamp = _file_stamp(path.stat())
        changed_stamp = stamp[:-2] + (stamp[-2] + 1, stamp[-1])
        for stamps in ([stamp, stamp, changed_stamp, stamp],
                       [stamp, stamp, stamp, changed_stamp]):
            with patch(__name__ + "._file_stamp", side_effect=stamps):
                _reject(RuntimeError, prepare_file, path)
        print("PASS T12 simulated concurrent file change rejection")

        # Simulate older Windows runtimes with inconsistent stat/fstat IDs.
        handle_stamp = (0, 0, stamp[2], stamp[3], stamp[4] + 1)
        path_stamp = (17, 123456, stamp[2], stamp[3], stamp[4])
        wrong_size = handle_stamp[:2] + (stamp[2] + 1,) + handle_stamp[3:]
        with patch(__name__ + "._WINDOWS", True):
            with patch(__name__ + "._file_stamp", side_effect=[
                    path_stamp, handle_stamp, handle_stamp, path_stamp]):
                _check(prepare_file(path) == prepare_bytes(changed))
            with patch(__name__ + "._file_stamp", side_effect=[path_stamp, wrong_size]):
                _reject(RuntimeError, prepare_file, path)
        with patch(__name__ + "._WINDOWS", False):
            with patch(__name__ + "._file_stamp", side_effect=[path_stamp, handle_stamp]):
                _reject(RuntimeError, prepare_file, path)
        print("PASS T13 Windows stat/fstat compatibility and size guard (simulated)")

    print("PASS P7 MESSAGE SELFTEST 13/13 (HOST ONLY)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_subparsers(dest="mode", required=True)
    modes.add_parser("selftest", help="Run local tests without FPGA")
    modes.add_parser("text", help="Prepare UTF-8 text (shell history may retain it)").add_argument("text")
    modes.add_parser("file", help="Prepare exact bytes of a file").add_argument("path")
    args = parser.parse_args()
    try:
        if args.mode == "selftest":
            selftest()
            return 0
        result = prepare_text(args.text) if args.mode == "text" else prepare_file(args.path)
        print(f"scheme={HASH_SCHEME}")
        print(f"input_bytes={result.byte_count}")
        print(f"message_bytes={len(result.message)}")
        print(f"message_hex={result.digest_hex}")
    except Exception as exc:
        # Known, static diagnostics are safe; avoid printing arbitrary paths.
        detail = str(exc) if (type(exc) is RuntimeError and str(exc) in (
            "File changed before hashing; retry with stable file",
            "File changed during hashing; retry with stable file",
            "File path changed during hashing; retry with stable file",
        )) else ""
        print(f"FAIL P7 MESSAGE: {type(exc).__name__}" +
              (f": {detail}" if detail else ""), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
