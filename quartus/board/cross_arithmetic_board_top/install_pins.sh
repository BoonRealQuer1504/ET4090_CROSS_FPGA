#!/usr/bin/env bash
set -euo pipefail
# Run from the repository root after creating the Quartus project.
QSF="quartus/board/cross_arithmetic_board_top/cross_arithmetic_board_top.qsf"
PINS="quartus/board/cross_arithmetic_board_top/de2_115_pins.qsf"
if [[ ! -f "$QSF" ]]; then
  echo "ERROR: First create the Quartus project ($QSF)."
  exit 1
fi
if grep -q 'BEGIN P2_HW PIN ASSIGNMENTS' "$QSF"; then
  echo "Pin assignments already present; nothing appended."
else
  cat "$PINS" >> "$QSF"
  echo "Added $(grep -c '^set_location_assignment' "$PINS") physical pin assignments."
fi
