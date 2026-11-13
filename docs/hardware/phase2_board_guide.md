# Phase 2 Hardware Demo — DE2-115

## Purpose
Demonstrate the already-verified scalar CROSS finite-field ALU on a physical
Terasic DE2-115, **without changing** the arithmetic RTL. This is not full
KeyGen/Sign/Verify hardware integration.

## Sources
- `DE2_115_User_manual.pdf`, Sections 4.2–4.5, Tables 4-1–4-5:
  SWITCH/KEY/LED/HEX/clock behavior and physical pin mapping.
- `DE2_115_User_manual.pdf`, Section 4.1, JTAG using `.sof`, USB-Blaster,
  RUN/PROG switch SW19 set to RUN.
- `2025-1161.pdf`, Section 3.3, Arithmetic Unit. The board top is our demo
  control adapter rather than a circuit copied from the paper.

## Controls
- SW[8:0] = 9-bit operand value (set and then press KEY0 to capture A;
  set again and press KEY1 to capture B).
- SW[10:9] = field, 00=7, 01=127, 10=509; 11=invalid.
- SW[12:11] = operation, 00=ADD, 01=SUB, 10=MUL; 11=invalid.
- KEY[3] = active-low reset; KEY[2] reserved.
- LEDR[8:0] = result in binary; LEDR[9] = valid.
- LEDG[0]=valid, LEDG[1]=A captured, LEDG[2]=B captured.
- HEX2:HEX1:HEX0 = unsigned hexadecimal result, e.g. 505 decimal -> 1F9.
  Note: HEX displays use active-LOW segment signals. Inputs/LEDs have
  different active levels; the board top implements them correctly.

## Voltage safety
This bundle uses `2.5 V` for SW, KEY, LEDR, LEDG, HEX0..2 and `3.3-V LVTTL`
for CLOCK_50, following manual Tables 4-1..4-5 under the assumption that
**JP7 physically selects 2.5 V** (default according to manual section 4.7).
Do not blindly use these I/O-standard assignments if your board's JP7 is
set differently. With board OFF, inspect JP7 against the board's labels
and the manual; adjust hardware or constraints before configuring FPGA.

## Steps
1. Create a Quartus project with name/top-level `cross_arithmetic_board_top`,
   target device `EP4CE115F29C7`, directory
   `quartus/board/cross_arithmetic_board_top`.
2. Add five Verilog files: `cross_mod7.v`, `cross_mod127.v`,
   `cross_mod509.v`, `cross_arithmetic_unit.v`, and
   `rtl/board/cross_arithmetic_board_top.v`. Do NOT add testbench to Quartus.
3. Add `cross_arithmetic_board_top.sdc` to project Files, clock 20 ns.
4. Save/close Quartus project (to flush its QSF), run from Git Bash:
   `bash quartus/board/cross_arithmetic_board_top/install_pins.sh`
   and reopen / reload the Quartus project; verify Pin Planner assignments.
5. Before board use run ModelSim testbench script:
   `cd C:/FPGA/cross-fpga-de2-115`, then
   `do sim/scripts/run_arithmetic_board.do`.
   Expected `PASS: board top, 13 checks, 0 errors.`
6. Run Processing -> Start Compilation. Review Fitter I/O Assignment
   warnings, pin planner, setup slack and Fmax. Do not interpret compilation
   success as hardware PASS. Async switch and display I/O are not externally
   timing-constrained in this demonstration.
7. Power board with proper 12V supply, SW19 (RUN/PROG) in RUN, USB-Blaster
   cable to PC/board, open Tools -> Programmer, choose USB-Blaster, JTAG,
   add `output_files/cross_arithmetic_board_top.sof`, select Program/Configure,
   Start, confirm 100% successful. `.sof` is volatile on power cycle.
8. On board: Reset KEY3, then set SW[8:0] to A, press/release KEY0; set
   SW[8:0] to B, press/release KEY1; set SW[10:9]/SW[12:11] to operation.
   Observe LEDG0 valid + HEX2:HEX1:HEX0 result.
9. Compare with test vectors from `results/hardware/p2_hardware_demo.md`.
   Take actual photos of board and record report before Git push.

## Design boundaries
- This demo tests a scalar ALU, not complete paper Arithmetic Unit vector/matrix
  and exponentiation functions; these remain future work.
- KEY buttons are debounced in DE2-115 hardware (manual section 4.2),
  and 2-flop synchronization is used before edge detection on CLOCK_50.
- SW data are user-set and held stable before pressing KEY; they are not
  themselves synchronously sampled with metastability protection on each bit.
- JTAG `.sof` programming is lost when power is removed.
