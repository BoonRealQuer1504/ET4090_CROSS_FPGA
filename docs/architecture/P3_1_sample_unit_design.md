# P3.1 - Sample Unit Architecture

## 1. Purpose

Define the initial FPGA implementation strategy for
Keccak, SHAKE and the CROSS Sample Unit.

## 2. Reference Architecture

Paper: 2025-1161.pdf, Section 3.4, Figures 4-5.

Main conceptual stages:

Input seed / message
  -> SHAKE
  -> FIFO
  -> Rejection Sampler
  -> Finite-field elements

SHAKE also serves hashing and challenge generation.

## 3. Proposed Modules

### cross_keccak_round.v

Purpose:
- Implement one complete Keccak round.

Type:
- Combinational logic.

Conceptual inputs:
- 1600-bit state
- 5-bit round index

Conceptual output:
- 1600-bit next state

### cross_keccak_f1600.v

Purpose:
- Perform 24 rounds sequentially.

Contains:
- 1600-bit state register
- Round counter
- Controller FSM
- Start / busy / done control

Baseline:
- One round per clock cycle.

### cross_shake.v

Purpose:
- Implement SHAKE128 and SHAKE256.

Contains:
- Absorb controller
- Padding
- Keccak integration
- Squeeze controller

Start with bounded test messages.
Streaming support will be specified later.

### cross_rejection_sampler.v

Purpose:
- Convert random bits into field elements.

Supported candidate widths:
- GF(7): 3 bits
- GF(127): 7 bits
- GF(509): 9 bits

Invalid candidates are discarded.

### cross_sample_unit.v

Purpose:
- Integrate SHAKE, FIFO and samplers.
- Support CROSS data-generation operations.

## 4. Design Decisions

- Target: Cyclone IV E EP4CE115F29C7.
- HDL: Verilog-2001.
- Toolchain: Quartus 18.1 / ModelSim 10.5b.
- Baseline: iterative Keccak, 1 round/clock.
- Verification before hardware deployment.
- FIFO implementation selected after measurement.

## 5. Open Design Decisions

- Exact SHAKE streaming interface.
- FIFO depth and physical implementation.
- CROSS domain-specific input formatting.
- Constant-time handling and output scheduling.
- Parallelism for FPGA resource optimization.

These decisions are NOT yet implemented.

## 6. Reference

High-Performance FPGA Accelerator for CROSS,
2025-1161.pdf, Sections 3.1, 3.2, 3.4 and 4.1.
