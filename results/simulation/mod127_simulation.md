# CROSS Mod127 Simulation Report

## Hardware and Tools
- Target FPGA: Cyclone IV E EP4CE115F29C7 (Terasic DE2-115)
- Simulator: ModelSim Intel FPGA Starter Edition 10.5b
- HDL: Verilog-2001
- DUT: `rtl/arithmetic/cross_mod127.v`
- Testbench: `tb/arithmetic/tb_cross_mod127.v`

## Verification Objective
Exhaustively verify the 14-bit Mersenne modulo-127 reducer for `x = 0..16383` using a testbench reference of `i % 127`.

## ModelSim Procedure (including Wave)

```tcl
cd C:/FPGA/cross-fpga-de2-115
vlib work
vmap work work
vlog rtl/arithmetic/cross_mod127.v
vlog tb/arithmetic/tb_cross_mod127.v
vsim work.tb_cross_mod127
add wave -r sim:/tb_cross_mod127/*
add wave -r sim:/tb_cross_mod127/dut/*
run 100 ns
wave zoom full
run -all
wave zoom full
```

Skip `vlib work` if the library exists. After `run -all`, zoom to an early time range in the Wave window to see individual input transitions. Set `x` and `y` to an unsigned decimal radix.

## Verification State
- **Implementation and ModelSim run: reported completed by the developer.**
- Planned exhaustive test space: **16,384 input values** (14 bits).
- Expected success line: `PASS: all 16384 inputs verified.`
- **Evidence status: the actual Verilog ModelSim PASS transcript has not been supplied in the available discussion.** This report therefore does **not** independently certify 16,384/16,384 PASS.
- Do not confuse a previously reported VHDL result with verification of the current Verilog module.

## Boundary Cases to Inspect

| Input `x` | Expected `x % 127` |
|---:|---:|
| 0 | 0 |
| 126 | 126 |
| 127 | 0 |
| 128 | 1 |
| 254 | 0 |
| 16383 | 0 |

## Evidence and Limitations
- The user has reported completing Verilog simulation, but the exact transcript (and mismatch count) remains to be archived.
- To close this evidence gap, save the ModelSim Transcript PASS line and a representative Wave screenshot, without rewriting the existing RTL/testbench.
- Behavioral simulation is not physical-board or post-route timing verification.

## Conclusion
**Developer-reported simulation completed; exhaustive 16,384/16,384 PASS transcript pending archival.**
