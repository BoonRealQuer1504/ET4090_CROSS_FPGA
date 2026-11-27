# P3.COMPAT.1 - CROSS Reference Differential Verification

## 1. Reference Baseline

- CROSS version: 2.2
- Reference revision: 7e9a4d93ab072b7c59f89589d0eb2d90751330fb
- FPGA compatibility audit commit: 9def286
- Compiler: GCC 13.2.0
- Independent model: Python 3.11.7 hashlib

## 2. Build Method

Direct GCC compilation using reference sources:

- cross_ref_probe.c
- csprng_hash.c
- fips202.c
- keccakf1600.c

The 18 parameter configurations were extracted from
the CMake compilation database.

Optimized implementations and unrelated signing
functions were excluded from the sampling build.

## 3. Verification Results

| Test | Result |
|---|---|
| Reference C compilation | 18/18 PASS |
| Parameter-set coverage | 18/18 PASS |
| Vector records | 36/36 PASS |
| Object comparisons | 252/252 PASS |
| Domain separation | PASS |
| Fz sampling | PASS |
| Fp sampling | PASS |
| Consecutive sampling byte boundaries | PASS |
| Nonzero Challenge 1 | PASS |
| Fixed-weight Challenge 2 | PASS |
| Program exit status | 0 |

## 4. Verification Evidence

- scripts/cross_ref_probe.c
- scripts/build_cross_reference_direct.py
- scripts/check_cross_reference.py
- tb/sampling/vectors/cross_reference_vectors.json
- results/verification/cross_reference_differential.log

## 5. Conclusion

The independent Python model matches the official
CROSS C reference for all 18 parameter configurations
and the 36 selected deterministic vector records.

The generated vectors establish a reference baseline
for subsequent RTL verification.

Matrix sampling, full RTL interoperability, signature
KATs and side-channel security remain unverified.

## 6. References

1. CROSS Technical Specification v2.2, Sections 2.3 and 5.1.
   https://www.cross-crypto.com/CROSS_Specification_v2.2.pdf

2. CROSS Reference Implementation.
   https://github.com/CROSS-signature/CROSS-implementation

3. Karl et al., High-Performance FPGA Accelerator for
   the Post-quantum Signature Scheme CROSS, Section 3.4.
   https://eprint.iacr.org/2025/1161
