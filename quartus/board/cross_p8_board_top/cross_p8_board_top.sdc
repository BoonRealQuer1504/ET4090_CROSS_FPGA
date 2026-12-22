# Bring-up only: 50 MHz internal clock. External SRAM and JTAG CDC review required.
create_clock -name clk -period 20.000 [get_ports CLOCK_50]
derive_clock_uncertainty
# No blanket false paths. Do not interpret unconstrained I/O as timing sign-off.
