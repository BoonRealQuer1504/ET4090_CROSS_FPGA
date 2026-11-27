import hashlib
from math import comb
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "tb/sampling/vectors/cross_v22_audit.json"


class BitReader:
    def __init__(self, data):
        self.word = int.from_bytes(data, "little")
        self.remaining = len(data) * 8

    def take(self, width):
        if width > self.remaining:
            raise ValueError("randomness budget exhausted")

        value = self.word & ((1 << width) - 1)
        self.word >>= width
        self.remaining -= width

        return value


def sample(data, q, count, add_one=False):
    if q < 2:
        raise ValueError("q must be at least 2")

    br = BitReader(data)
    width = (q - 1).bit_length()

    values = []
    rejects = 0

    while len(values) < count:
        x = br.take(width)

        if x < q:
            values.append(x + int(add_one))
        else:
            rejects += 1

    return values, rejects, len(data) * 8 - br.remaining


def shake(mode, message, dsc, nbytes):
    framed = message + dsc.to_bytes(2, "little")

    return {
        128: hashlib.shake_128,
        256: hashlib.shake_256
    }[mode](framed).digest(nbytes)


def shuffle(data, t, w):
    if not 0 <= w <= t:
        raise ValueError("invalid weight")

    br = BitReader(data)
    bits = [1] * w + [0] * (t - w)

    for i in range(t - 1):
        bound = t - i
        width = (bound - 1).bit_length()

        while True:
            j = br.take(width)

            if j < bound:
                break

        j += i
        bits[i], bits[j] = bits[j], bits[i]

    return bits


def candidate_budget(q, count, security):
    width = (q - 1).bit_length()
    total = 1 << width
    k = count

    while True:
        bad = sum(
            comb(k, i) * q**i * (total-q)**(k-i)
            for i in range(count)
        )

        if (bad << security) <= total**k:
            return k, (k * width + 7) // 8

        k += 1


def main():
    msg = bytes(range(16))
    records = []

    for mode in (128, 256):

        # Synthetic audit label, not a protocol label.
        dsc = 0x1234

        stream = shake(mode, msg, dsc, 256)

        assert stream != shake(
            mode, msg, dsc | 0x8000, 256
        )

        print(f"PASS domain separation SHAKE{mode}")

        for p in (7, 127, 509):
            vals, rej, used = sample(stream, p, 32)

            assert len(vals) == 32
            assert all(0 <= v < p for v in vals)

            records.append(dict(
                mode=mode,
                kind="field",
                p=p,
                samples=vals,
                rejects=rej,
                bits_used=used
            ))

            print(
                f"PASS SHAKE{mode} F{p}: "
                f"32 samples, rejects={rej}"
            )

        for p in (127, 509):
            vals, rej, used = sample(
                stream, p-1, 32, True
            )

            assert len(vals) == 32
            assert all(1 <= v < p for v in vals)

            records.append(dict(
                mode=mode,
                kind="nonzero",
                p=p,
                samples=vals,
                rejects=rej,
                bits_used=used
            ))

            print(
                f"PASS SHAKE{mode} F{p}*: "
                f"32 samples, rejects={rej}"
            )

        # Toy byte budgets, not official CROSS constants.
        z, rz, uz = sample(stream[:64], 7, 16)
        p, rp, up = sample(stream[64:192], 127, 16)

        assert p != sample(stream[:128], 127, 16)[0]

        records.append(dict(
            mode=mode,
            kind="paired",
            z=z,
            p=p,
            budgets=[64, 128]
        ))

        print(f"PASS SHAKE{mode} fixed byte boundary")

        bits = shuffle(stream, 16, 7)

        assert len(bits) == 16
        assert sum(bits) == 7

        records.append(dict(
            mode=mode,
            kind="fixed_weight",
            t=16,
            w=7,
            values=bits
        ))

        print(
            f"PASS SHAKE{mode} Fisher-Yates: "
            "t=16 w=7"
        )

    for q, expected in [
        (7, 1),
        (127, 1),
        (509, 3),
        (126, 2),
        (508, 4)
    ]:
        width = (q - 1).bit_length()
        assert (1 << width) - q == expected

    assert sample(bytes.fromhex("07"), 7, 1)[0] == [0]

    try:
        sample(b"\xff", 7, 1)

    except ValueError:
        print("PASS budget exhaustion")

    else:
        raise AssertionError("budget exhaustion not detected")

    for q in (7, 127, 509, 126, 508):
        k, b = candidate_budget(q, 32, 128)

        print(
            f"DEMO budget q={q}: "
            f"{k} candidates, {b} bytes"
        )

    OUT.parent.mkdir(parents=True, exist_ok=True)

    OUT.write_text(
        json.dumps({
            "message_hex": msg.hex(),
            "dsc_hex": "1234",
            "vectors": records
        }, indent=2) + "\n",
        encoding="utf-8"
    )

    print(f"PASS audit model: {len(records)} vector records")


if __name__ == "__main__":
    main()
