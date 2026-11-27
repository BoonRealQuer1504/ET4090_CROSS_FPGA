#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

create_project() {
    local revision="$1"
    local top="$2"
    local sampler="$3"
    local controller="$4"

    local dir="$ROOT/quartus/sampling/$revision"

    mkdir -p "$dir"

    cat > "$dir/$revision.qpf" <<QPF
QUARTUS_VERSION = "18.1"
PROJECT_REVISION = "$revision"
QPF

    cat > "$dir/$revision.qsf" <<QSF
set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE115F29C7
set_global_assignment -name TOP_LEVEL_ENTITY $top
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name NUM_PARALLEL_PROCESSORS 4

set_global_assignment -name RESERVE_ALL_UNUSED_PINS "AS INPUT TRI-STATED"

set_global_assignment -name VERILOG_FILE ../../../rtl/keccak/cross_keccak_round.v
set_global_assignment -name VERILOG_FILE ../../../rtl/keccak/cross_keccak_f1600.v
set_global_assignment -name VERILOG_FILE ../../../rtl/keccak/cross_shake.v
set_global_assignment -name VERILOG_FILE ../../../rtl/keccak/cross_shake_dsc.v

set_global_assignment -name VERILOG_FILE ../../../rtl/sampling/$sampler
set_global_assignment -name VERILOG_FILE ../../../rtl/sampling/$controller

set_global_assignment -name SDC_FILE $revision.sdc

set_location_assignment PIN_Y2 -to clk
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk
QSF

    cat > "$dir/$revision.sdc" <<'SDC'
create_clock -name clk -period 20.000 [get_ports {clk}]
derive_clock_uncertainty
SDC

    echo "Created: $revision"
}

create_project \
    cross_sample_unit_v22_eval \
    cross_sample_unit_v22 \
    cross_fixed_sampler.v \
    cross_sample_unit_v22.v

create_project \
    cross_challenge2_eval \
    cross_challenge2_unit \
    cross_fixed_weight_sampler.v \
    cross_challenge2_unit.v
