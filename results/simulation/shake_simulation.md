# CROSS SHAKE128 / SHAKE256 Simulation Report

## 1. Hardware and Tools

- FPGA target: Cyclone IV E EP4CE115F29C7
- HDL: Verilog-2001
- Simulator: ModelSim Intel FPGA Starter 10.5b
- Keccak architecture: one round per clock

## 2. Design Under Test

- rtl/keccak/cross_keccak_round.v
- rtl/keccak/cross_keccak_f1600.v
- rtl/keccak/cross_shake.v

## 3. Functionality

- SHAKE128
- SHAKE256
- Byte-streaming input
- Byte-streaming output
- Absorb
- SHAKE padding
- Squeeze
- Multiple input blocks
- Multiple output blocks
- Valid / Ready handshake

## 4. Reference

Software reference:
scripts/gen_shake_vectors.py

Python hashlib supplies the expected output.
Four 32-byte known-answer vectors are also checked
against independently recorded values.

## 5. Test Results

| Test | Description | Status |
|---|---|---|
| S00 | SHAKE128 empty, 32 bytes | PENDING |
| S01 | SHAKE256 empty, 32 bytes | PENDING |
| S02 | SHAKE128 abc, 32 bytes | PENDING |
| S03 | SHAKE256 abc, 32 bytes | PENDING |
| S04 | SHAKE128 input 167, output 180 | PENDING |
| S05 | SHAKE128 input 168, output 180 | PENDING |
| S06 | SHAKE128 input 169, output 8 | PENDING |
| S07 | SHAKE256 input 135, output 150 | PENDING |
| S08 | SHAKE256 input 136, output 150 | PENDING |
| S09 | SHAKE256 input 137, output 8 | PENDING |
| S10 | SHAKE128 empty, zero output | PENDING |
| Handshake | Output backpressure | PENDING |

## 6. Waveform

Evidence:
results/evidence/shake/shake_waveform.png

Status: PENDING

## 7. Conclusion

P3.4 SHAKE RTL simulation: PENDING

## 8. Limitations

- This is an RTL baseline, not the optimized
  SHAKE implementation from the CROSS paper.
- No Quartus synthesis or timing data yet.
- No FPGA board verification yet.
- Exact CROSS domain separation and data formatting
  will be integrated in the Sample Unit phase.
- This is not a validated cryptographic product.
- Additional streaming, reset and randomized
  stress tests remain future verification work.

## 9. References

1. NIST FIPS 202, Sections 5-6.
2. Keccak Team, Specifications Summary.
3. CROSS paper 2025-1161.pdf, Section 3.4.
