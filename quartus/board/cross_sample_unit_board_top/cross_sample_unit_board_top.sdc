# DE2-115 onboard oscillator: 50 MHz
create_clock -name CLOCK_50 -period 20.000 \
    [get_ports {CLOCK_50}]

derive_clock_uncertainty

# Human-operated asynchronous push-buttons.
# KEY0 is synchronized; KEY3 uses a reset synchronizer.
set_false_path -from [get_ports {KEY*}]

# LEDs are human-observed indicators, not a synchronous bus.
set_false_path -to [get_ports {LEDR* LEDG*}]
