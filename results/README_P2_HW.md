# CROSS FPGA Phase 2 Hardware — Results Index

The files here are a **repository-ready overlay**. Merge this `results/` directory with your project's existing `results/` directory. Files with the same names as the prior **board-top** preliminary reports are updated to final status; existing **mod7/mod127/mod509** reports are not included and should remain unchanged.

## Final P2.HW Deliverables
- `simulation/arithmetic_board_top_simulation.md` — ModelSim board-top **13/13 PASS**, with waveform commands.
- `synthesis/arithmetic_board_top_synthesis.md` — Quartus 218 LEs / 26 registers / 71 pins, full compilation, I/O rules.
- `timing/arithmetic_board_top_timing.md` — setup/hold slacks, Fmax and explicit missing I/O constraints.
- `hardware/p2_hardware_demo.md` — consolidated real-board closure and caveats.
- `hardware/p2_hw_test_results.md` — all **15** hardware test vectors (A, B, field, op, expected HEX) with user-reported PASS results.
- `evidence/arithmetic_board_top/` — Quartus reports, pinout text, JTAG 100% screenshot and actual DE2-115 board photos.

## Evidence Policy
User-confirmed **15/15 directed tests** are separate from photographic evidence; the photos do not establish all 15 switch settings. No exhaustive on-board assertion is made. An external I/O timing closure claim is not made.

## Next
P3.1: Keccak-f[1600] specification / iterative RTL architecture; then round verification, SHAKE, and sampling.
