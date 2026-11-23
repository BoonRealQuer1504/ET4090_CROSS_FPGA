# CROSS Keccak-f[1600] Simulation Report

## 1. Hardware and Tools

- Target: Cyclone IV E EP4CE115F29C7
- HDL: Verilog-2001
- Simulator: ModelSim Intel FPGA 10.5b

## 2. Design Under Test

- cross_keccak_round.v
- cross_keccak_f1600.v

Architecture:
- 1600-bit state
- 25 lanes, 64 bits each
- 24 rounds
- One round per clock
- Start / Busy / Done interface

## 3. Verification Method

Independent Python reference:
scripts/gen_keccak_vectors.py

Reference cross-check:
- SHAKE128 empty message
- SHAKE128 "abc"
- SHAKE256 empty message
- SHAKE256 "abc"

All SHAKE references must match Python hashlib.

## 4. Simulation Tests

| Test | Description | Status |
|---|---|---|
| K01 | Zero state, round 0 | PENDING |
| K02 | Bit-0 state, round 0 | PENDING |
| K03 | Pattern state, round 0 | PENDING |
| K04 | Zero state, 24 rounds | PENDING |
| K05 | Bit-0 state, 24 rounds | PENDING |
| K06 | Pattern state, 24 rounds | PENDING |
| K07 | Busy / Done / 24 clocks | PENDING |

## 5. Waveform Evidence

Required signals:
- clk
- rst_n
- start
- busy
- done
- round_idx
- state_reg
- state_out

Screenshot: NOT YET CAPTURED

## 6. Current Result

RTL simulation: PENDING

## 7. Limitations

- SHAKE absorb/padding/squeeze not yet integrated.
- No Quartus synthesis results yet.
- No physical DE2-115 hardware verification.
- Further boundary and randomized tests required.

## 8. References

- NIST FIPS 202, Section 3.
- CROSS paper 2025-1161.pdf, Section 3.4.
- Keccak Team Specifications Summary.
