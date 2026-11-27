# P3.COMPAT.3 - Fixed-Budget and Nonzero Sampling

## 1. Objective

Implement CROSS v2.2 fixed-budget rejection sampling
and nonzero challenge sampling.

## 2. Environment

- FPGA target: Cyclone IV E EP4CE115F29C7
- Board: Terasic DE2-115
- HDL: Verilog-2001
- Simulator: ModelSim 10.5b
- Baseline commit: 00593b7
- CROSS reference revision:
  7e9a4d93ab072b7c59f89589d0eb2d90751330fb

## 3. Architecture

- Existing Keccak-f1600
- Existing SHAKE128 and SHAKE256
- Existing domain separation wrapper
- Fixed-budget rejection sampler
- Nonzero sampling
- Sequential two-object controller
- Ready/valid streaming interface

The original Sample Unit hardware baseline is preserved.

## 4. Verification Plan

| Test | Expected | Result |
|---|---:|---|
| Fz/Fp sequential pairs | 36 | PENDING |
| Nonzero challenge vectors | 36 | PENDING |
| Directed cases | 3 | PENDING |
| Transaction tests | 75 | PENDING |
| Tail byte comparisons | 608 | PENDING |
| Exact byte budgets | All | PENDING |
| Output backpressure | Exercised | PENDING |
| Invalid configuration | 2 | PENDING |
| Reset recovery | Verified | PENDING |

## 5. Measured Results

- Sample comparisons: PENDING
- Sampler input bytes: PENDING
- Sample stall cycles: PENDING
- Total simulation time: PENDING

## 6. Evidence

- results/simulation/fixed_budget_sampling.log
- results/evidence/fixed_sampling/fixed_sampling_waveform.png

## 7. Scope and Limitations

The regression uses vectors generated from the official
C reference across all 18 parameter configurations.

Full signature interoperability, constant-time execution,
matrix-specific sampling verification, and physical
hardware timing for this updated architecture are not
established by this regression.

## 8. References

[1] CROSS Technical Specification v2.2,
    Sections 2.3 and 5.1.
    https://www.cross-crypto.com/CROSS_Specification_v2.2.pdf

[2] Karl et al., High-Performance FPGA Accelerator
    for the Post-Quantum Signature Scheme CROSS,
    IACR ePrint 2025/1161, Section 3.4.
    https://eprint.iacr.org/2025/1161

[3] CROSS Reference Implementation.
    https://github.com/CROSS-signature/CROSS-implementation

## 9. Conclusion

Status: PENDING MODEL SIMULATION.
