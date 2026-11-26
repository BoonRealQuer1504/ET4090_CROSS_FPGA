# CROSS Sample Unit Hardware Test Report

## 1. Test Environment

- Test date: 2026-11-26
- Platform: Terasic DE2-115
- FPGA: Cyclone IV E EP4CE115F29C7
- Tool: Quartus Prime Lite 18.1
- Clock frequency: 50 MHz
- Programming interface: USB-Blaster JTAG
- Top-level entity: cross_sample_unit_board_top

## 2. Design Under Test

- Keccak-f[1600]
- SHAKE128 and SHAKE256
- FIFO buffer
- Rejection sampler
- Integrated Sample Unit
- Board self-test controller and test ROM

## 3. Hardware Configuration

| Parameter | Configuration |
|---|---|
| JP7 | 2.5 V |
| SW19 | RUN |
| Programming mode | JTAG |
| Programming file | cross_sample_unit_board_top.sof |
| Programming result | 100% Successful |

## 4. Verification Results

| Test | Result |
|---|---|
| JTAG programming | PASS |
| KEY3 reset | PASS |
| First self-test execution | 8/8 PASS |
| Pass bitmap | 0xFF |
| Second execution after reset | 8/8 PASS (operator confirmed) |
| PASS indicator | ON |
| BUSY indicator after completion | OFF |
| FAIL indicator | OFF |

The first hardware execution was documented by photographs.
The second execution was confirmed by the operator.

## 5. Synthesis and Timing

| Metric | Result |
|---|---:|
| Logic elements | 10702 |
| Logic utilization | 9.35% |
| Registers | 5046 |
| Memory blocks | 1 M9K |
| Memory bits | 128 |
| I/O pins | 32 |
| Reported Fmax | 63.44 MHz |
| Worst setup slack | +4.238 ns |
| Worst hold slack | +0.154 ns |

Timing results are obtained from Quartus static timing analysis,
not from physical frequency measurements.

## 6. Evidence

![JTAG programming](../evidence/sample_unit/sample_unit_jtag_success.png)

![Board reset](../evidence/sample_unit/sample_unit_board_reset.png)

![Hardware self-test PASS](../evidence/sample_unit/sample_unit_board_pass.png)

## 7. Limitations

The hardware test validates the implemented Sample Unit
against the embedded reference test vectors.

Full compatibility with the official CROSS specification,
including domain separation and specialized sampling
procedures, remains to be verified.

## 8. Conclusion

The integrated Sample Unit was successfully implemented
and functionally verified on the Terasic DE2-115 FPGA
at the configured clock frequency of 50 MHz.

P3.EVAL.3c Status: PASS.
