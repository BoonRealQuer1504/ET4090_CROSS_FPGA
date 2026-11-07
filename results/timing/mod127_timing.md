
# CROSS Mod127 Timing Evaluation

## Hardware and Tools
- FPGA: Cyclone IV E EP4CE115F29C7
- Quartus Prime Lite: 18.1
- Design: cross_mod127_timing

## Timing Constraints
- Clock: clk
- Period: 20.000 ns
- Target frequency: 50 MHz

## Compilation
- Full Compilation: PASS
- Errors: 0
- Warnings: 7 (review pending)

## TimeQuest Results
- Fmax: 149.23 MHz
- Restricted Fmax: 149.23 MHz
- Setup Slack: +13.299 ns
- End Point TNS: 0.000 ns
- Setup timing at 50 MHz: PASS

## Limitations
- Results describe the registered timing wrapper.
- No physical board verification yet.
- External I/O timing and warnings require review.
