# CROSS Sample Unit - P3.6 Simulation Report

## 1. Hardware and Tools

- FPGA: Cyclone IV E EP4CE115F29C7
- Board: Terasic DE2-115
- HDL: Verilog-2001
- Simulator: ModelSim Intel FPGA 10.5b
- Reference: Python hashlib

## 2. Architecture

- Iterative Keccak-f[1600]
- SHAKE128/SHAKE256
- 16 x 8-bit synchronous-clock FIFO
- Sequential rejection sampler
- Sample Unit control FSM
- Valid/ready streaming interfaces

## 3. Verification Results

| Test | Expected | Actual |
|---|---|---|
| SHAKE128 GF(7) | 32 samples | PENDING |
| SHAKE128 GF(127) | 32 samples | PENDING |
| SHAKE128 GF(509) | 32 samples | PENDING |
| SHAKE256 GF(7) | 32 samples | PENDING |
| SHAKE256 GF(127) | 32 samples | PENDING |
| SHAKE256 GF(509) | 32 samples | PENDING |
| Byte budget exhaustion | Error | PENDING |
| Zero samples | Done | PENDING |
| Invalid field | Error | PENDING |
| Zero byte budget | Error | PENDING |
| Restart after error | 32 samples | PENDING |
| FIFO full | Exercised | PENDING |
| SHAKE backpressure | Exercised | PENDING |
| Sample stability | PASS | PENDING |
| Total comparisons | 224/224 | PENDING |

## 4. Performance Observations

- Simulation time: PENDING
- FIFO full cycles: PENDING
- SHAKE stall cycles: PENDING
- Quartus resource utilization: NOT MEASURED
- FPGA maximum frequency: NOT MEASURED

## 5. Evidence

- results/simulation/sample_unit_simulation.log
- results/evidence/sample_unit/sample_unit_waveform.png

## 6. Limitations

- Sequential baseline architecture.
- Single FIFO and single rejection sampler.
- No parallel Fp/Fz sampling.
- No Fisher-Yates challenge sampler.
- No complete CROSS domain separation.
- No official parameter-specific randomness budgets.
- No complete CROSS reference compatibility test.
- No Quartus synthesis or board validation yet.

## 7. Reference

High-Performance FPGA Accelerator for the
Post-quantum Signature Scheme CROSS.

2025-1161.pdf, Section 3.4, Figures 4 and 5,
Appendix A.1.

## 8. Conclusion

P3.6 functional simulation status: PENDING.
