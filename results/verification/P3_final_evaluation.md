# CROSS FPGA - Phase 3 Final Evaluation

## 1. Platform

- Board: Terasic DE2-115
- FPGA: Cyclone IV E EP4CE115F29C7
- HDL: Verilog-2001
- Quartus Prime Lite 18.1
- ModelSim Intel FPGA 10.5b
- Target clock: 50 MHz
- CROSS reference version: 2.2
- Reference revision:
  7e9a4d93ab072b7c59f89589d0eb2d90751330fb

## 2. Functional Verification

| Module | Verification | Status |
|---|---|---|
| Keccak-f1600 | 168 intermediate round states | PASS |
| SHAKE128/256 | 11 test cases | PASS |
| Rejection Sampler | 72 sample comparisons | PASS |
| Baseline Sample Unit | 224 sample comparisons | PASS |
| Board Self-Test | 8/8 hardware tests | PASS |
| C Reference | 18 parameter sets, 252 comparisons | PASS |
| Domain Separation | 84 cases, 3422 output bytes | PASS |
| Fixed-Budget Sampling | 75 cases, 22938 samples | PASS |
| Fisher-Yates | 44 cases, 14079 bits | PASS |

## 3. Resource and Timing Evaluation

| Metric | Baseline | Sample Unit v2.2 | Challenge 2 |
|---|---:|---:|---:|
| Logic elements | 10426 | 10407 | 10453 |
| Registers | 5034 | 5063 | 5017 |
| Memory bits | 128 | 0 | 1024 |
| Fmax (MHz) | 64.46 | 63.57 | 63.23 |
| Setup slack (ns) | 4.486 | 4.270 | 4.184 |
| Hold slack (ns) | 0.144 | 0.182 | 0.181 |
| Full Compilation | PASS | PASS | PASS |

Each updated unit is evaluated as an independent
top-level design. Resource counts must not be treated
as those of a fully integrated shared-SHAKE accelerator.

## 4. Hardware Validation

The original Sample Unit was successfully programmed
and tested on DE2-115.

- JTAG configuration: PASS
- Hardware self-test: 8/8 PASS
- Clock: 50 MHz

The updated v2.2 sampling modules have been verified
in RTL simulation, but are not yet hardware-tested.

## 5. Limitations

- Full CROSS signature interoperability is not established.
- Matrix-specific sampling verification remains future work.
- Constant-time and side-channel resistance are not certified.
- External interface timing is not fully constrained.
- Shared-SHAKE accelerator integration is future work.

## 6. References

[1] Karl et al., High-Performance FPGA Accelerator
    for the Post-Quantum Signature Scheme CROSS.
    IACR ePrint 2025/1161.
    https://eprint.iacr.org/2025/1161

[2] CROSS Technical Specification v2.2.
    https://www.cross-crypto.com/CROSS_Specification_v2.2.pdf

[3] Official CROSS Reference Implementation.
    https://github.com/CROSS-signature/CROSS-implementation

## 7. Conclusion

All planned functional sampling compatibility milestones
have been verified.

Phase 3 final resource and timing evaluation: PASS (internal constrained paths at 50 MHz).

## 8. Next Phase

Phase 4 - Memory, Tree and Compression Units.
