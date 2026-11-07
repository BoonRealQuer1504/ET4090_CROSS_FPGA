# CROSS Mod509 Simulation Report

## Hardware and Tools
- Target FPGA: Cyclone IV E EP4CE115F29C7 (Terasic DE2-115)
- Simulator: ModelSim Intel FPGA Starter Edition 10.5b
- HDL: Verilog-2001
- DUT: `rtl/arithmetic/cross_mod509.v`
- Testbench: `tb/arithmetic/tb_cross_mod509.v`

## Verification Objective
Verify the combinational Crandall modulo-509 reducer for **every 18-bit input** (`x = 0..262143`). The mathematical reference is `x % 509`, evaluated **only in the testbench**. The RTL uses shift/add and conditional reduction; the reference `%` operator is not synthesized.

## ModelSim Procedure
Run these commands in the ModelSim **Transcript** from the repository root:

```tcl
cd C:/FPGA/cross-fpga-de2-115
vlib work
vmap work work
vlog rtl/arithmetic/cross_mod509.v
vlog tb/arithmetic/tb_cross_mod509.v
vsim work.tb_cross_mod509
add wave -r sim:/tb_cross_mod509/*
add wave -r sim:/tb_cross_mod509/dut/*
run 100 ns
wave zoom full
run -all
wave zoom full
```

Skip `vlib work` if the work library already exists. For a clearer view of early transitions, use the Wave window's **Zoom Range** on 0–100 ns after the full run; 262,144 samples are too dense to inspect at once. In Wave, set the radix of `x`, `y` and `expected` to **Unsigned/Decimal** as appropriate.

## Observed Result (2026-11-07)
- **Status: PASS** (direct ModelSim transcript provided)
- Inputs tested: **262,144 / 262,144**
- Reported mismatches: **0** (testbench printed PASS)
- Simulation time at `$finish`: **262144 ns**
- Actual transcript:

```text
# PASS: all 262144 inputs verified.
# ** Note: $finish    : tb/arithmetic/tb_cross_mod509.v(41)
#    Time: 262144 ns  Iteration: 0  Instance: /tb_cross_mod509
```

The `Break in Module` message following `$finish`, when present, indicates normal simulator termination, not a failed test.

## Evidence and Limitations
- Evidence available: ModelSim transcript supplied in the project discussion.
- Waveform screenshots are not yet included in this repository report; save a representative waveform separately if required.
- This is **exhaustive combinational functional verification**, not post-route timing simulation or physical DE2-115 board validation.

## Conclusion
**PASS:** The simulated Verilog reducer matches the mathematical modulo-509 result for every 18-bit input.
