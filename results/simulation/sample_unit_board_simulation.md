# CROSS Sample Unit Board Self-Test Simulation

## 1. Hardware and Tools

- Board: Terasic DE2-115
- FPGA: EP4CE115F29C7
- HDL: Verilog-2001
- Simulator: ModelSim Intel FPGA Starter 10.5b
- Clock frequency: 50 MHz

## 2. Design Under Test

- cross_sample_unit_board_top.v
- cross_sample_test_rom.v
- cross_sample_unit.v

## 3. Verification Results

| Test | Expected | Actual |
|---|---|---|
| Board reset | All status flags cleared | PENDING |
| Six normal sampling cases | PASS | PENDING |
| Byte budget exhaustion | Expected error | PENDING |
| Recovery after budget error | PASS | PENDING |
| Self-test bitmap | 0xFF | PENDING |
| Reset during operation | PASS | PENDING |
| Restart after reset | PASS | PENDING |
| Injected sample mismatch | FAIL LED asserted | PENDING |

## 4. Evidence

- results/simulation/sample_unit_board_simulation.log
- results/evidence/sample_unit/sample_unit_board_waveform.png

## 5. Limitations

- Board wrapper RTL simulation only.
- No board-specific fitting or timing results yet.
- No physical FPGA programming yet.
- Hardware self-test uses fixed reference vectors.
- Full CROSS algorithm compatibility remains pending.

## 6. Conclusion

P3.EVAL.3a board wrapper simulation: PENDING.
