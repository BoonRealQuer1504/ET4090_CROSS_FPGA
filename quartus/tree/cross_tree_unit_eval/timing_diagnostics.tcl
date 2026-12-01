project_open cross_tree_unit_eval

create_timing_netlist
read_sdc
update_timing_netlist

report_ucp -summary -file unconstrained_paths.rpt
check_timing -file timing_diagnostics.rpt

delete_timing_netlist
project_close
