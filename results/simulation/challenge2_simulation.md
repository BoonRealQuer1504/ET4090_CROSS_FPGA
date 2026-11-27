# P3.COMPAT.4 - Fisher-Yates Challenge 2 Sampler

## 1. Objective

Implement the CROSS v2.2 fixed-weight Challenge 2
sampler using Fisher-Yates shuffling.

## 2. Architecture

- Keccak-f1600
- SHAKE128 and SHAKE256
- Domain separation: DSC = 3*t
- Variable-width rejection sampling
- Synchronous single-port memory
- Four-state swap controller
- Fixed-budget randomness consumption
- Ready/valid output interface

Supported challenge length: 1 to 832 bits.

## 3. Verification

Reference revision:
7e9a4d93ab072b7c59f89589d0eb2d90751330fb

| Test | Expected | Result |
|---|---:|---|
| CROSS parameter sets | 18 | PASS |
| C-reference vectors | 36 | PASS |
| Directed cases | 8 | PASS |
| Transaction cases | 44 | PASS |
| Output bit comparisons | 14079 | PASS |
| Randomness bytes | 38579 | PASS |
| Rejected candidates | Exact match | PASS |
| Hamming weight | Exact match | PASS |
| Invalid configurations | 4 | PASS |
| Reset recovery | Verified | PASS |
| Output backpressure | Exercised | PASS |

## 4. Measured Results

- Rejected candidates: 5994
- Output stall cycles: 7056
- Total simulation time: 1704956 ns

## 5. Evidence

- results/simulation/challenge2_simulation.log
- results/evidence/fisher_yates/challenge2_waveform.png

## 6. References

[1] CROSS Technical Specification v2.2,
    Sections 2.3 and 5.1.
    https://www.cross-crypto.com/CROSS_Specification_v2.2.pdf

[2] Karl et al., High-Performance FPGA Accelerator
    for the Post-quantum Signature Scheme CROSS,
    IACR ePrint 2025/1161, Section 3.4.
    https://eprint.iacr.org/2025/1161

[3] CROSS Reference Implementation.
    https://github.com/CROSS-signature/CROSS-implementation

## 7. Limitations

Functional simulation does not establish full
signature interoperability, constant-time behavior,
physical timing, or resistance to side-channel attacks.

## 8. Conclusion

Status: PASS - RTL functional simulation.
