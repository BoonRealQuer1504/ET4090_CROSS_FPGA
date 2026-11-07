# CROSS Arithmetic Unit — Simulation Report

## Hardware and Tools
- Project: CROSS Post-Quantum Signature FPGA Accelerator (Phase 2, P2.8).
- RTL language: **Verilog-2001**.
- Simulator: **ModelSim Intel FPGA Starter Edition 10.5b** (project toolchain).
- Design under test: `cross_arithmetic_unit`.
- Source: `rtl/arithmetic/cross_arithmetic_unit.v`.
- Testbench: `tb/arithmetic/tb_cross_arithmetic_unit.v`.
- Reused submodules: `cross_mod7`, `cross_mod127`, `cross_mod509`.
- Date of supplied results: **2026-11-07**.

## Objective and Interface
Verify scalar modular arithmetic across the finite-field moduli **7, 127, 509**.
Input field selector (`field_sel`): `00`→7, `01`→127, `10`→509; `11` invalid.
Operations (`opcode`): `00`→addition, `01`→subtraction, `10`→multiplication; `11` invalid.
Operands `a`, `b` and `result` are 9-bit; `valid` indicates a supported field/operation and in-range operands.

## Test Method
- Self-checking testbench with software-style reference `%` **in the testbench only**.
- Functional calculations: `(a+b)%p`, `(a+p-b)%p`, `(a*b)%p`.
- Full valid operand-pair coverage for mod7: `7 × 7 × 3 = 147` transactions.
- Full valid operand-pair coverage for mod127: `127 × 127 × 3 = 48,387` transactions.
- Mod509: **10,000 deterministic operand samples × 3 operations = 30,000** transactions, plus `5` boundary operand combinations × 3 operations = `15` transactions.
- Valid-operation subtotal: **78,549**.
- Invalid-input checks: **5** test cases after adding `check_invalid`.
- Total final-run cases: **78,554**.
- The reference comparison uses case inequality (`!==`) so unknown `X/Z` values fail.

## Simulation Results (observed in user-provided ModelSim transcript)
| Run | Test cases | Observed result | Simulation time | Status |
|---|---:|---|---:|---|
| Original valid-domain run | 78,549 | `PASS: 78549 ALU tests verified.` | 78,549 ns | **PASS** |
| Final run including invalid-input cases | **78,554** | `PASS: 78554 ALU tests verified.` | **78,554 ns** | **PASS** |

**Observed mismatches:** 0 in each of the two provided PASS logs.
The `$finish` note and simulator `Break in Module` at testbench line 118/151 are normal testbench termination and **not failures**.

## Waveform Inspection — Reproducible Commands
After compiling all four RTL modules plus the ALU testbench, in ModelSim Transcript run:

```tcl
vsim work.tb_cross_arithmetic_unit
add wave -r sim:/tb_cross_arithmetic_unit/*
add wave -r sim:/tb_cross_arithmetic_unit/dut/*
run 100 ns
wave zoom full
run -all
```

Inspect `field_sel`, `opcode`, `a`, `b`, `result`, `valid`, `raw`, and reduction-module outputs. Use **Radix → Unsigned** and **Wave → Zoom → Zoom Range** to inspect selected transactions. The transcript proves the automated checks, but **a waveform screenshot for this run was not supplied**, so visual waveform inspection is not independently evidenced yet.

## Evidence
- [ModelSim transcript excerpts](../evidence/arithmetic_unit/model_sim_transcript.txt).

## Limitations and Follow-Up
- Mod509 **operand-pair space is not exhaustive** (deterministic sample and selected boundaries only).
- The five invalid cases do not exhaustively cover all invalid encodings and out-of-range operand combinations.
- No randomized seed / coverage model / FPGA board validation is supplied.
- This is **scalar modular ALU** verification, not validation of the complete CROSS arithmetic subsystem (vector/matrix/exponentiation features remain).

## Conclusion
**PASS: 78,554/78,554 self-checking ALU test cases in the final supplied ModelSim run.**
