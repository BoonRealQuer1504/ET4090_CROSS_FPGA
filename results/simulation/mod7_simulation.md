# CROSS Mod7 Simulation Report

## Hardware and Tools
- Target FPGA: Cyclone IV E EP4CE115F29C7 (Terasic DE2-115)
- Simulator: ModelSim Intel FPGA Starter Edition 10.5b
- HDL: Verilog-2001
- DUT: `rtl/arithmetic/cross_mod7.v`
- Testbench: `tb/arithmetic/tb_cross_mod7.v`

## Verification Objective
Exhaustively check the combinational Mersenne modulo-7 reducer for every 6-bit input, `x = 0..63`. Expected output is calculated by `i % 7` **inside the testbench only**.

## ModelSim Procedure (including Wave)

```tcl
cd C:/FPGA/cross-fpga-de2-115
vlib work
vmap work work
vlog rtl/arithmetic/cross_mod7.v
vlog tb/arithmetic/tb_cross_mod7.v
vsim work.tb_cross_mod7
add wave -r sim:/tb_cross_mod7/*
add wave -r sim:/tb_cross_mod7/dut/*
run -all
wave zoom full
```

Skip `vlib work` when the library already exists. Set the Wave signal radix to Unsigned for `x` and `y`. Use **Wave → Zoom → Zoom Full** if the Tcl zoom command is unavailable.

## Observed Result (2026-11-07)
- **Status: PASS** (direct transcript provided)
- Inputs tested: **64 / 64**
- Reported mismatches: **0**
- Simulation time at `$finish`: **64 ns**
- Transcript:

```text
# PASS: all 64 inputs verified.
# ** Note: $finish    : tb/arithmetic/tb_cross_mod7.v(39)
#    Time: 64 ns  Iteration: 0  Instance: /tb_cross_mod7
```

`$finish` / `Break in Module` is normal simulator termination following a PASS message.

## Evidence and Limitations
- Evidence available: ModelSim PASS transcript.
- The testbench checks all 64 inputs rather than only representative boundary samples.
- Save a waveform screenshot showing `x`, `y`, `expected` (and DUT fold signals if expanded) for visual inspection.
- Behavioral simulation does not prove post-route timing or physical board operation.

## Conclusion
**PASS:** All 64 possible 6-bit inputs match modulo 7.
