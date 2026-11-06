# CROSS FPGA Accelerator on DE2-115

Porting and Evaluation of the CROSS Post-Quantum
Signature FPGA Accelerator on the Terasic DE2-115.

## Hardware

- Board: Terasic DE2-115
- FPGA: Cyclone IV E EP4CE115F29C7

## Toolchain

- Quartus Prime Lite 18.1
- ModelSim Intel FPGA 10.5b
- Verilog HDL

## Reference

High-Performance FPGA Accelerator for the
Post-quantum Signature Scheme CROSS.

## Current Status

Phase 0: Project setup in progress.

## First Module

cross_mod127 - Mersenne reduction modulo 127.

## Verification Policy

Theory -> RTL -> Testbench -> Simulation ->
Synthesis -> Fitting -> Timing -> Hardware Test
