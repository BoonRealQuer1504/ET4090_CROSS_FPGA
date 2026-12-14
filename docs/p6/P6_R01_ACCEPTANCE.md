# P6 R01 Functional Acceptance

Date: 2026-12-15
Target: Terasic DE2-115
Device: EP4CE115F29C7
Clock: 50 MHz
Core baseline: 6ff7ab5

## Accepted results

- ModelSim unit verification: PASS (3/3).
- Quartus compilation and resource fit: PASS.
- Physical pin locations: PASS (47/47).
- Constrained internal timing: PASS.
- Minimum reported Fmax: 52.74 MHz.
- Host-FPGA and physical SRAM smoke test: PASS.
- Hardware reference cases: 10/10 compatible R01 cases.
- Hardware profiles: 1, 2, 9, 10, 11.
- Distinct cryptographic transactions: 40 PASS.
- Successful executions including repeats: 52.
- Case 18 negative mutations: 10/10 PASS.
- Extended mock-controller fault suite: 12/12 PASS.
- Live GUI Case 18 and Case 22: PASS.
- Automatic closeout: exit status 0.

## Resources

- Logic elements: 56681 / 114480.
- Registers: 24765.
- Memory bits: 1789341 / 3981312.
- M9K: 268 / 432.
- Embedded 9-bit multipliers: 25 / 532.

## Evidence limitations

- Original failed smoke log retained for traceability.
- Some direct Tcl logs lack captured shell exit codes.
- Historical SOF identity is not proven by current hashes alone.
- Host latency outlier retained in raw measurements.
- GUI offline replay not independently verified.

## Open items

- Logic schematic evidence and netlist documentation.
- Remaining 13 hardware profiles.
- External SRAM timing sign-off.
- CDC physical sign-off.
- Comprehensive internal cryptographic fault injection.
- SPARK protocol integration.
- ASIC implementation and fabrication.

## Decision

P6 R01 hardware functional verification: PASS.
Full hardware coverage and production sign-off: OPEN.
