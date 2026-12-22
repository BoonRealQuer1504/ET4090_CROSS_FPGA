project_open cross_p8_board_top

create_timing_netlist

read_sdc

update_timing_netlist

report_ucp -summary -file unconstrained_paths.rpt

check_timing -file timing_diagnostics.rpt

delete_timing_netlist

project_close
