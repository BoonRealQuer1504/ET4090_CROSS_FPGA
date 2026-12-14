# P6 R01 closeout — DE2-115

Baseline: `6ff7ab5f52d2a7c6684fea3ac81eab94ffe9e6e3`. Target clock 50 MHz. Do not recompile or program while coverage is running. Public deterministic vectors only.

## Known evidence (provided by user, not rerun here)
- P6 unit tests: 3/3, zero errors/warnings. Fix 01 syntax, Fix 02 pin names, Fix 03 Host JTAG IDCODE selection.
- Fit: 56,681 LE, 24,765 registers, 1,789,341 memory bits, 268 M9K, 25 9-bit multiplier elements. Fmax 52.74 MHz; worst reported setup +1.039 ns, hold +0.136 ns; 47/47 physical pin locations verified.
- Timing exceptions: no unconstrained clocks; 19 input and 46 output ports lack delay constraints (71/242 input/output paths respectively). External SRAM timing and CDC sign-off remain open.
- Physical smoke PASS. Case 18 quick 6/6 and all 13/13, 10/10 negative mutations. All-mode keygen 5889 cycles, sign 1741975, verify 1145416. Sum 2,893,280 cycles = 57.86560 ms; Host sum 55,244 ms. Quick mutation 3 host 25,226,230 ms anomalous; preserve raw result.
- Coverage of other cases pending log audit. R01 buffer 16 KiB each limits board coverage; P5.6 ModelSim full corpus remains distinct.

## Fault suite (P6.9)
`vsim -c -do sim/scripts/run_p6_faults.do` — mock core, no board. New suite not yet executed in ModelSim. F01 missing word; F02 out of order/duplicate; F03 invalid buffer address; F04 oversize; F05 unknown RPC/zero write mask; F06 busy rejection; F07 premature done/short input; F08 short output; F09 excess output; F10 propagated core error; F11 reset active; F12 recovery/stalled byte. These are functional error-injection tests, not physical fault resistance or fault coverage of all cryptographic internals. No CRC, replay defense, ECU-level SPARK integration or timing side-channel sign-off claimed.

## Logic schematic (P6.10)
Open the already compiled `quartus/board/cross_p6_board_top/cross_p6_board_top.qpf` in Quartus 18.1. Tools > Netlist Viewers > RTL Viewer; open top-level and expand actual hierarchy. Save screenshots under `results/evidence/p6/logic_schematics/` with descriptive filenames: top, core, vector engine, SHAKE/Keccak, tree, SRAM, controller, mailbox. Use actual hierarchy names (not assumed names). Open Technology Map Viewer (Post-Fitting) and save top/core or a representative submodule; record revision and SOF hash. If a gate-level simulation netlist is needed, use Quartus EDA Netlist Writer / supported simulation settings after archiving reports; document tool/library dependencies. FPGA technology-mapped netlist is not an ASIC fabrication netlist. ASIC requires separate PDK, standard cells, SRAM macros, DFT, P&R, CTS, STA, DRC/LVS and security evaluation. Do not claim fabrication readiness.

## Closeout
Run `python scripts/p6/p6_closeout.py --collect` AFTER coverage ends. This copies current reports and archives SOF; verifies direct Tcl log markers, bytes, profile, cycles and mutations against local vector corpus. Existing shell exit status usually was not captured by tee; do not infer it from PASS marker. GUI logs include exit status. Inspect `results/evidence/p6/p6_closeout.md`, JSON and CSV. Current hashes are not proof of historical device programming; use programming evidence and session records. Host >120s flagged for review without deleting values. Do not count repeated Quick/All rows as unique. Run offline GUI `python scripts/p6/p6_gui.py`; `--live` only after exclusive JTAG access, correct SOF and no concurrent coverage. Save one screenshot of live run if available. Offline replay is not new measurement.

Acceptance: R01 functional bring-up is PASS for observed vectors; compatible regression only complete if all fitting cases pass; GUI live and fault suite must be verified separately. Full 18-profile hardware support, physical timing/CDC, cryptographic module fault suite and ASIC remain open. Archive evidence, review Git staging, never use `git add .` or force unrelated outputs. No production keys.
