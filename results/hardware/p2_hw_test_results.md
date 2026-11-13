# CROSS Arithmetic Unit — P2.HW Physical Test Results

## Hardware and Tools
- **Date:** 2026-11-13 (local date displayed by the user tools).
- **Board:** Terasic DE2-115, Intel/Altera Cyclone IV E EP4CE115F29C7.
- **HDL:** Verilog-2001.
- **FPGA project/top:** `quartus/board/cross_arithmetic_board_top`, `cross_arithmetic_board_top`.
- **Bitstream:** `output_files/cross_arithmetic_board_top.sof`.
- **Toolchain:** Quartus Prime Lite 18.1.0 Build 625; onboard USB-Blaster, JTAG.
- **Source modules:** `rtl/board/cross_arithmetic_board_top.v`, `rtl/arithmetic/cross_arithmetic_unit.v`, `cross_mod7.v`, `cross_mod127.v`, `cross_mod509.v`.

## Input and Output Mapping (from board RTL)
- `SW[8:0]`: data input. `KEY[0]`: capture A; `KEY[1]`: capture B; `KEY[3]`: active-low reset.
- `SW[10:9]` field: `00`→mod7, `01`→mod127, `10`→mod509, `11`→invalid.
- `SW[12:11]` opcode: `00`→ADD, `01`→SUB, `10`→MUL, `11`→invalid.
- `HEX2 HEX1 HEX0` display **hexadecimal**, active-low segments; `LEDR[8:0]` binary result.
- `LEDG[0]` and `LEDR[9]` indicate active valid. `LEDG[1]` indicates A latched; `LEDG[2]` B latched.
- Repeated KEY0/KEY1 presses overwrite A and B. A/B must each be captured before active valid can assert.

## Procedure
1. Press/release `KEY3` to reset if a clean start is required. (No reset necessary between valid cases if both operands are reloaded.)
2. Put A in `SW[8:0]`, press/release `KEY0`.
3. Put B in `SW[8:0]`, press/release `KEY1`.
4. Select field using `SW10:9`, select operation using `SW12:11`.
5. Compare hexadecimal display and valid LED with the columns below.

## Physical Test Case Matrix

| TC | A | B | SW10:9 (field) | SW12:11 (op) | Test purpose | Expected decimal | Expected HEX2–HEX0 | Expected valid | On-board result |
|---|---:|---:|:---:|:---:|---|---:|:---:|:---:|:---:|
| TC01 | 3 | 5 | `00` | `00` | mod7 ADD | 1 | `001` | 1 | PASS |
| TC02 | 2 | 5 | `00` | `01` | mod7 SUB | 4 | `004` | 1 | PASS |
| TC03 | 4 | 6 | `00` | `10` | mod7 MUL | 3 | `003` | 1 | PASS |
| TC04 | 6 | 6 | `00` | `00` | mod7 ADD boundary | 5 | `005` | 1 | PASS |
| TC05 | 100 | 50 | `01` | `00` | mod127 ADD | 23 | `017` | 1 | PASS |
| TC06 | 10 | 20 | `01` | `01` | mod127 SUB negative intermediate | 117 | `075` | 1 | PASS |
| TC07 | 20 | 30 | `01` | `10` | mod127 MUL | 92 | `05C` | 1 | PASS |
| TC08 | 126 | 126 | `01` | `10` | mod127 MUL boundary | 1 | `001` | 1 | PASS |
| TC09 | 500 | 20 | `10` | `00` | mod509 ADD | 11 | `00B` | 1 | PASS |
| TC10 | 10 | 20 | `10` | `01` | mod509 SUB negative intermediate | 499 | `1F3` | 1 | PASS |
| TC11 | 20 | 30 | `10` | `10` | mod509 MUL | 91 | `05B` | 1 | PASS |
| TC12 | 508 | 508 | `10` | `10` | mod509 MUL boundary | 1 | `001` | 1 | PASS |
| TC13 | 7 | 2 | `00` | `00` | INVALID: A not in field | invalid | `000` | 0 | PASS |
| TC14 | 3 | 4 | `11` | `00` | INVALID: unsupported field code | invalid | `000` | 0 | PASS |
| TC15 | 3 | 4 | `01` | `11` | INVALID: unsupported opcode | invalid | `000` | 0 | PASS |

**Observed status:** The tester explicitly reported **PASS for all 15 cases** in this session. A per-case automated capture of SW/KEY values is **not available**; expected outputs are independently derived from modular arithmetic and the provided RTL. Do not confuse the expected values above with instrument-recorded per-case outputs.

## Summary
| Group | Passed | Total |
|---|---:|---:|
| GF(7) / mod7 | 4 | 4 |
| GF(127) / mod127 | 4 | 4 |
| GF(509) / mod509 | 4 | 4 |
| Invalid input / control | 3 | 3 |
| **Overall** | **15** | **15** |

**P2.HW directed functional hardware verification: PASS (15/15, user observed).**

## Evidence
- [Quartus Programmer 100% Successful](../evidence/arithmetic_board_top/quartus_programmer_100_success.png).
- [Board photograph 01](../evidence/arithmetic_board_top/board_hardware_test_01.jpg), [Board photograph 02](../evidence/arithmetic_board_top/board_hardware_test_02.jpg).
- [Board first result](../evidence/arithmetic_board_top/board_first_functional_result.jpg), [board before input B](../evidence/arithmetic_board_top/board_before_operand_b.jpg), [board after configuration](../evidence/arithmetic_board_top/board_after_configuration.jpg).
- Physical jumper photo: [JP6 and JP7](../evidence/arithmetic_board_top/jp6_jp7_voltage_setup.jpg); user confirmed **JP7=2.5 V, JP6=3.3 V**.

## Limitations
- Photographs show FPGA board powered and changing HEX/LED states; individual photo frames do not unambiguously identify every switch setting or all 15 test cases.
- This is a set of directed physical tests, not exhaustive hardware verification, power measurement, or full pin-I/O timing closure.
- `.sof` JTAG configuration is volatile: power cycling the board typically requires reprogramming.
- For repeat JTAG use, the legacy USB-Blaster driver conflicts with Windows Memory Integrity (see [hardware demo report](p2_hardware_demo.md)); restore Windows security after the session and prefer a compatible driver in future.
