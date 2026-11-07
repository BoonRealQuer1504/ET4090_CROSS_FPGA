# 50 MHz timing reference for the test wrapper
create_clock -name clk -period 20.000 [get_ports {clk}]

# Estimate clock uncertainty
derive_clock_uncertainty
