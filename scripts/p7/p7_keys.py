"""P7.2: Profile-9 key lifecycle for the CROSS research prototype.
Run: python scripts/p7/p7_keys.py selftest (no FPGA, Quartus or JTAG).
Raw secret keys are NOT encrypted; keep them outside the Git repository.
File lengths and fingerprints do not establish cryptographic key validity.
"""
import argparse
from dataclasses import dataclass, field
import hashlib
import os
from pathlib import Path
import secrets
import sys
import tempfile
from unittest.mock import patch

from p7_backend import (
    ROOT, PROFILE, SK_BYTES, PK_BYTES, ENTROPY_BYTES, MSG_BYTES, SIG_BYTES,
    KeyPair, Metrics, SignResult, require_bytes,
)


@dataclass(frozen=True)
class StoredKeys:
    secret_key: bytes = field(repr=False)
    public_key: bytes


def new_keygen_seed():
    """Obtain a fresh seed from the OS CSPRNG; never log it."""
    return secrets.token_bytes(SK_BYTES)


def new_signing_entropy():
    """Obtain fresh entropy for EACH sign request; never log it."""
    return secrets.token_bytes(ENTROPY_BYTES)


def generate_keypair(backend):
    """Real Backend calls hardware; tests inject an explicitly fake backend."""
    pair = backend.keygen(new_keygen_seed())
    require_bytes(pair.secret_key, SK_BYTES, "secret key")
    require_bytes(pair.public_key, PK_BYTES, "public key")
    return pair


def sign_message(backend, secret_key, message):
    """Sign one 32-byte message, generating entropy only after validation."""
    require_bytes(secret_key, SK_BYTES, "secret key")
    require_bytes(message, MSG_BYTES, "message")
    result = backend.sign(secret_key, new_signing_entropy(), message)
    require_bytes(result.signature, SIG_BYTES, "signature")
    return result


def public_key_fingerprint(public_key):
    """Display identifier only, not a certificate or trust decision."""
    require_bytes(public_key, PK_BYTES, "public key")
    return hashlib.sha256(public_key).hexdigest()


def default_key_root():
    """Suggested local directory; this function does not create it."""
    return Path.home() / ".cross-security-studio" / "keys"


def _outside_repo(path, repo):
    """Reject repository locations including resolved symlink destinations."""
    root = Path(repo).resolve()
    candidate = Path(path).expanduser().absolute()
    resolved = candidate.resolve()
    for item in (candidate, resolved):
        try:
            item.relative_to(root)
        except ValueError:
            continue
        raise ValueError("Secret key storage must be outside the repository")
    return resolved


def _read_exact(path, size, label):
    with Path(path).open("rb") as handle:
        raw = handle.read(size + 1)
    return require_bytes(raw, size, label)


def read_secret_key(path, *, repo=ROOT):
    return _read_exact(_outside_repo(path, repo), SK_BYTES, "secret key")


def read_public_key(path):
    return _read_exact(Path(path).expanduser(), PK_BYTES, "public key")


def load_keypair(directory, *, repo=ROOT):
    """Read a raw pair. Correct lengths do NOT prove that the two keys match."""
    directory = _outside_repo(directory, repo)
    return StoredKeys(read_secret_key(directory / "secret_key.bin", repo=repo),
                      read_public_key(directory / "public_key.bin"))


def _write_new(path, data):
    # Exclusive creation; on POSIX ask for owner-only read/write.
    # Windows mode bits do NOT configure NTFS ACLs.
    flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_BINARY", 0)
    fd = os.open(str(path), flags, 0o600)
    with os.fdopen(fd, "wb") as handle:
        handle.write(data)


def save_keypair(directory, pair, *, repo=ROOT):
    """Create a NEW pair directory under an existing private parent directory.

    Never overwrite an existing directory. Roll back files created here if
    normal I/O raises an exception. Not a crash-atomic or encrypted key vault.
    Caller must use a trusted, private local directory (no hostile writers).
    """
    sk = require_bytes(pair.secret_key, SK_BYTES, "secret key")
    pk = require_bytes(pair.public_key, PK_BYTES, "public key")
    directory = _outside_repo(directory, repo)
    directory.mkdir(mode=0o700, parents=False, exist_ok=False)
    try:
        _write_new(directory / "secret_key.bin", sk)
        _write_new(directory / "public_key.bin", pk)
    except BaseException:
        # Only touch the two names in the new directory created by this call.
        # Best-effort cleanup; never recursively delete other files.
        for name in ("secret_key.bin", "public_key.bin"):
            try:
                (directory / name).unlink()
            except OSError:
                pass
        try:
            directory.rmdir()
        except OSError:
            pass
        raise
    return directory


# Test-only double: no CROSS implementation and no hardware benchmark.
class _FakeBackend:
    def __init__(self):
        self.seeds = []
        self.sign_calls = []

    def keygen(self, seed):
        self.seeds.append(seed)
        return KeyPair(b"K" * SK_BYTES, b"P" * PK_BYTES,
                       Metrics(PROFILE, SK_BYTES, SK_BYTES + PK_BYTES, 1, 0.00002, 1))

    def sign(self, sk, entropy, message):
        self.sign_calls.append((sk, entropy, message))
        return SignResult(b"S" * SIG_BYTES,
                          Metrics(PROFILE, SK_BYTES + ENTROPY_BYTES + MSG_BYTES,
                                  SIG_BYTES, 1, 0.00002, 1))


def _check(condition):
    if not condition:
        raise AssertionError("self-test condition failed")


def _reject(error, function, *args, **kwargs):
    try:
        function(*args, **kwargs)
    except error:
        return
    raise AssertionError("expected rejection was not raised")


def selftest():
    fake = _FakeBackend()
    seed = b"A" * SK_BYTES
    entropy1 = b"B" * ENTROPY_BYTES
    entropy2 = b"C" * ENTROPY_BYTES
    message = b"M" * MSG_BYTES

    _check(len(new_keygen_seed()) == SK_BYTES and len(new_signing_entropy()) == ENTROPY_BYTES)
    print("PASS T01 OS random byte lengths")

    with patch.object(secrets, "token_bytes", side_effect=[seed, b"D" * SK_BYTES]) as rng:
        pair = generate_keypair(fake)
        generate_keypair(fake)
        _check(fake.seeds == [seed, b"D" * SK_BYTES] and rng.call_count == 2)
        _check(all(call.args == (SK_BYTES,) for call in rng.call_args_list))
    print("PASS T02 fresh seed forwarded for each KeyGen")

    with patch.object(secrets, "token_bytes", side_effect=[entropy1, entropy2]) as rng:
        result = sign_message(fake, pair.secret_key, message)
        sign_message(fake, pair.secret_key, message)
        _check(result.signature == b"S" * SIG_BYTES)
        _check(fake.sign_calls == [(pair.secret_key, entropy1, message),
                                   (pair.secret_key, entropy2, message)])
        _check(rng.call_count == 2 and all(c.args == (ENTROPY_BYTES,) for c in rng.call_args_list))
    print("PASS T03 fresh entropy forwarded for each Sign")

    with patch.object(secrets, "token_bytes") as rng:
        _reject(ValueError, sign_message, fake, b"x", message)
        _reject(ValueError, sign_message, fake, pair.secret_key, b"x")
        _reject(ValueError, sign_message, fake, bytearray(pair.secret_key), message)
        _check(not rng.called and len(fake.sign_calls) == 2)
    print("PASS T04 invalid inputs rejected before RNG/backend")

    with patch.object(fake, "keygen", return_value=StoredKeys(b"x", pair.public_key)):
        _reject(ValueError, generate_keypair, fake)
    with patch.object(fake, "sign", return_value=SignResult(b"x", result.metrics)):
        _reject(ValueError, sign_message, fake, pair.secret_key, message)
    print("PASS T05 malformed backend output rejected")

    with tempfile.TemporaryDirectory(prefix="cross p7 keys test ") as tmp:
        base = Path(tmp)
        repo = base / "repo"
        repo.mkdir()
        dest = base / "pair"
        _check(save_keypair(dest, pair, repo=repo) == dest.resolve())
        loaded = load_keypair(dest, repo=repo)
        _check((loaded.secret_key, loaded.public_key) == (pair.secret_key, pair.public_key))
        _check({p.name for p in dest.iterdir()} == {"secret_key.bin", "public_key.bin"})
        print("PASS T06 raw key pair save/load round trip")

        _reject(FileExistsError, save_keypair, dest, pair, repo=repo)
        _check(load_keypair(dest, repo=repo) == loaded)
        print("PASS T07 no overwrite of existing key directory")

        bad = base / "bad.bin"
        for n in (0, SK_BYTES - 1, SK_BYTES + 1):
            bad.write_bytes(b"X" * n)
            _reject(ValueError, read_secret_key, bad, repo=repo)
        for n in (0, PK_BYTES - 1, PK_BYTES + 1):
            bad.write_bytes(b"X" * n)
            _reject(ValueError, read_public_key, bad)
        _reject(FileNotFoundError, read_public_key, base / "absent.bin")
        print("PASS T08 missing/short/oversized key files rejected")

        _reject(ValueError, save_keypair, repo / "keys", pair, repo=repo)
        _reject(ValueError, save_keypair, base / "repo" / ".." / "repo" / "keys", pair, repo=repo)
        inside = repo / "secret.bin"
        inside.write_bytes(pair.secret_key)  # synthetic fixture only
        _reject(ValueError, read_secret_key, inside, repo=repo)
        _check(not (repo / "keys").exists())
        print("PASS T09 repository secret storage guard")

        failed = base / "failed"
        original_write = _write_new
        def fail_second(path, data):
            original_write(path, data)
            if path.name == "public_key.bin":
                raise OSError("injected write failure")
        with patch.object(sys.modules[__name__], "_write_new", side_effect=fail_second):
            _reject(OSError, save_keypair, failed, pair, repo=repo)
        _check(not failed.exists() and load_keypair(dest, repo=repo) == loaded)
        print("PASS T10 rollback after injected write failure")

        if os.name == "posix":
            _check(dest.stat().st_mode & 0o077 == 0)
            _check(all(p.stat().st_mode & 0o077 == 0 for p in dest.iterdir()))
            print("PASS T11 POSIX owner-only permission bits")
        else:
            _check(all(p.is_file() for p in dest.iterdir()))
            print("PASS T11 files created (Windows ACL not tested)")

        fingerprint = public_key_fingerprint(loaded.public_key)
        _check(fingerprint == hashlib.sha256(pair.public_key).hexdigest())
        _check(fingerprint != public_key_fingerprint(b"Q" * PK_BYTES))
        _reject(ValueError, public_key_fingerprint, b"x")
        _check(repr(loaded).find("secret_key") == -1)
        _check(repr(pair).find("secret_key") == -1)
        print("PASS T12 fingerprint and secret repr suppression")

    print("PASS P7 KEYS SELFTEST 12/12 (MOCK BACKEND ONLY)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["selftest"])
    parser.parse_args()
    try:
        selftest()
    except Exception as exc:
        # Do not print secret data or arbitrary backend exception strings.
        print(f"FAIL P7 KEYS SELFTEST: {type(exc).__name__}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
