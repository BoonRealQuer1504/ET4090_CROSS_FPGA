# Internal FPGA timing target, 50 MHz reference oscillator
create_clock -name CLOCK_50 -period 20.000 [get_ports {CLOCK_50}]
derive_clock_uncertainty
# NOTE: asynchronous SW/KEY and LED/HEX I/O paths are not externally constrained here.
