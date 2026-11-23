# CROSS Keccak-f[1600] Simulation Report

## 1. Hardware and Tools

- Target FPGA: Cyclone IV E EP4CE115F29C7
- HDL: Verilog-2001
- Simulator: ModelSim Intel FPGA Starter Edition 10.5b
- Architecture: iterative, one round per clock

## 2. Design Under Test

- rtl/keccak/cross_keccak_round.v
- rtl/keccak/cross_keccak_f1600.v
- tb/keccak/tb_cross_keccak_f1600.v

The permutation contains 25 lanes of 64 bits
and performs 24 rounds.

## 3. Software Reference

- scripts/gen_keccak_vectors.py
- Four SHAKE128/SHAKE256 known-answer tests: PASS
- Zero-state first-lane check: PASS

## 4. ModelSim Results

| Test | Result |
|---|---|
| Round 0, vector 0 | PASS |
| Round 0, vector 1 | PASS |
| Round 0, vector 2 | PASS |
| Full permutation, vector 0 | PASS |
| Full permutation, vector 1 | PASS |
| Full permutation, vector 2 | PASS |
| 24 processing cycles per permutation | PASS |

Simulation completed at 796 ns.
No mismatches reported.

## 5. Waveform

Observed signals:
- clk, rst_n, start
- busy, done, round_idx
- state_reg, next_state
- state_in, state_out

## 6. Conclusion

P3.2 functional simulation: PASS.

Git commit: 6c7305f

## 7. Limitations

- Only three initial states were checked.
- Only round 0 was individually compared.
- Reset during processing was not yet tested.
- No FPGA synthesis or timing results yet.
- SHAKE absorb/squeeze not implemented yet.

## 8. References
- Keccak Team / XKCP reference implementation.
EOFIST FIPS 202, Section 3.
- CROSS paper 2025-1161.pdf, Section 3.4.
- Keccak Team / XKCP reference implementation.
