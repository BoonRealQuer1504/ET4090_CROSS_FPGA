#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

QUARTUS="/c/intelFPGA_lite/18.1/quartus/bin64/quartus_sh.exe"

if [[ ! -f "$QUARTUS" ]]; then
    echo "ERROR: Quartus executable not found."
    exit 1
fi

compile_project() {
    local rev="$1"

    local project="$ROOT/quartus/sampling/$rev"
    local results="$ROOT/results/synthesis/$rev"

    mkdir -p "$results"

    echo "======================================="
    echo "Compiling: $rev"
    echo "======================================="

    (
        cd "$project"

        "$QUARTUS" --flow compile "$rev" -c "$rev" \
            2>&1 | tee "$results/compile.log"

        for ext in map fit sta flow asm; do
            if [[ -f "output_files/$rev.$ext.rpt" ]]; then
                cp "output_files/$rev.$ext.rpt" "$results/"
            fi
        done
    )

    echo "Reports collected: $rev"
}

compile_project cross_sample_unit_v22_eval
compile_project cross_challenge2_eval

echo "PASS: Phase 3 evaluation compilation completed"
