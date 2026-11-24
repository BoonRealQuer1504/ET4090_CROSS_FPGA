# CROSS Sample Unit Timing Evaluation

## 1. Hardware and Tools

- FPGA: Cyclone IV E EP4CE115F29C7
- Quartus Prime Lite: 18.1.0 Build 625
- Design: cross_sample_unit_eval
- Timing models: Final
- Supply voltage model: 1200 mV
- Evaluation date: 2026-11-24

## 2. Timing Constraints

- Clock: clk
- Period: 20.000 ns
- Target frequency: 50 MHz
- Clock uncertainty derivation: enabled

## 3. Compilation

- Full Compilation: PASS
- Errors: 0
- Warnings: 7

## 4. TimeQuest Results

- Fmax: 64.46 MHz
- Restricted Fmax: 64.46 MHz
- Equivalent Fmax period: approximately 15.51 ns
- Setup timing at 50 MHz: PASS for analyzed paths

## 5. Multi-Corner Timing Results

All slack values are in ns.

| Check | Slow 85C | Slow 0C | Fast 0C |
|---|---:|---:|---:|
| Setup | 4.486 | 5.815 | 11.913 |
| Hold | 0.358 | 0.353 | 0.144 |
| Recovery | 14.529 | 14.859 | 17.099 |
| Removal | 1.744 | 1.600 | 0.819 |
| Minimum Pulse Width | 9.556 | 9.559 | 9.203 |

All reported endpoint TNS values: 0.000 ns.

## 6. Worst-Case Timing Summary

- Setup slack: +4.486 ns
- Hold slack: +0.144 ns
- Recovery slack: +14.529 ns
- Removal slack: +0.819 ns
- Minimum pulse width slack: +9.203 ns
- Constrained internal timing: PASS

## 7. Unconstrained Paths

| Property | Setup | Hold |
|---|---:|---:|
| Illegal Clocks | 0 | 0 |
| Unconstrained Clocks | 0 | 0 |
| Unconstrained Input Ports | 63 | 63 |
| Unconstrained Input Port Paths | 10286 | 10286 |
| Unconstrained Output Ports | 30 | 30 |
| Unconstrained Output Port Paths | 48 | 48 |

## 8. Reset and Metastability

- Automatically detected synchronizer chains: 16
- Shortest detected chain: 2 registers
- MTBF: not calculated
- Synchronizer identification requires review.
- Internal asynchronous sampler abort reset requires review.
- Positive reported recovery and removal slack does not
  establish safety of every unconstrained reset path.

## 9. Evidence

- results/synthesis/sample_unit/cross_sample_unit_eval.sta.rpt
- results/evidence/sample_unit/sample_unit_fmax.png
- results/evidence/sample_unit/sample_unit_setup.png
- results/evidence/sample_unit/sample_unit_hold.png
- results/evidence/sample_unit/sample_unit_removal.png
- results/evidence/sample_unit/sample_unit_unconstrained.png

## 10. Limitations

- External I/O timing is not fully constrained.
- Critical path endpoints have not been identified.
- Fmax is specific to this fitted standalone design.
- No physical FPGA frequency measurement.
- No board-level Sample Unit verification yet.

## 11. Conclusion

P3.EVAL.2 internal timing at 50 MHz: PASS.
Complete board-level timing sign-off: PENDING.
