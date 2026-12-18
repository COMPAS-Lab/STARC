#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STARC_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$SCRIPT_DIR"

NAME=`hostname`
BITFILE_PATH=$STARC_ROOT/riscv_for_dnn/vivado_proj/vivado_proj.runs/impl_3/top

pkill -u $USER hw_server
source "$STARC_ROOT/riscv_for_dnn/optbashrc.sh" 20.1
hw_server &

echo "[PROGRAM FPGA] FPGA is ready to be programmed."

vivado -mode batch -source program_fpga.tcl -tclargs $NAME $BITFILE_PATH

rm vivado*

echo "[PROGRAM FPGA] Done."
killall hw_server
