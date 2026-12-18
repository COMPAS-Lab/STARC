#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "[PROGRAM FPGA] Removing drivers."
"$SCRIPT_DIR/remove_drivers.sh"

"$SCRIPT_DIR/program_fpga.sh"

echo "[PROGRAM FPGA] Setting up drivers."
"$SCRIPT_DIR/setup_drivers.sh"
