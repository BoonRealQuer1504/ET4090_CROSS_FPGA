# CROSS Arithmetic Board Top — Simulation Report

## Hardware and Tools
- FPGA target: Terasic DE2-115, Cyclone IV E EP4CE115F29C7
- Simulator: ModelSim Intel FPGA Starter Edition 10.5b
- HDL: Verilog-2001
- Top-level DUT: `cross_arithmetic_board_top`
- Testbench: `tb/board/tb_cross_arithmetic_board_top.v`

## Verification Scope
- Simulated SW/KEY input and control sequencing: capture A via KEY0, capture B via KEY1, reset via KEY3.
- Integrated scalar arithmetic: ADD, SUB, MUL over moduli 7, 127, and 509.
- Checked valid/invalid field, opcode and operand handling, including display/control conditions.
- Physical switch bounce and analogue I/O electrical behavior are **not** modeled by the RTL testbench.

## Simulation Results
- ModelSim result: **PASS**.
- Final status: `PASS: board top, 13 checks, 0 errors.`
- Total checks: **13**, errors: **0**.
- Testbench `$finish`: line 116, simulation time **6311 ns**.
- Subsequent physical FPGA test: **15/15 directed cases PASS (reported by tester)**. This is separate from the 13/13 ModelSim checks.

## ModelSim Waveform Procedure
Open ModelSim from the repository root and run:

```tcl
cd C:/FPGA/cross-fpga-de2-115
do sim/scripts/run_arithmetic_board.do
```

If running commands manually, include:

```tcl
add wave -r sim:/tb_cross_arithmetic_board_top/*
add wave -r sim:/tb_cross_arithmetic_board_top/dut/*
run 1000 ns
wave zoom full
run -all
wave zoom full
```

Inspect `SW`, `KEY`, `load_a`, `load_b`, `a_reg`, `b_reg`, `alu_result`, `LEDR`, `LEDG`, and `HEX0..2`.
- `load_a` must capture SW into `a_reg` without changing `b_reg`.
- `load_b` must capture SW into `b_reg` without changing `a_reg`.
- Timing of synchronized KEY edges is delayed by several clock cycles; this is expected.

## Evidence
- User-supplied ModelSim transcript dated **2026-11-13** (reported in conversation).
- Board-top waveform screenshot has **not** yet been supplied; attach one when available.

## Physical Cross-check and Limitations
- **RTL simulation PASS (13/13)**; subsequently **JTAG programming PASS** and **directed hardware tests PASS (15/15)**.
- Physical test details: [P2.HW test matrix](../hardware/p2_hw_test_results.md), [hardware closure](../hardware/p2_hardware_demo.md).
- ModelSim PASS alone does not verify I/O voltage, physical wiring, bounce/noise, or JTAG; physical confirmation is documented separately.

