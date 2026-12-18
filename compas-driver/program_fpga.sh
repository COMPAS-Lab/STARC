#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STARC_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$SCRIPT_DIR"

NAME=`hostname`
BITFILE_PATH=$STARC_ROOT/riscv_for_dnn/vivado_proj/vivado_proj.runs/impl_3/top

pkill -u $USER hw_server
source "$STARC_ROOT/riscv_for_dnn/optbashrc.sh" 20.1
hw_server &

DEVICE_BDF=`lspci | grep -i xil | awk 'NR==1{print $1}'`
device_bdf="0000:$DEVICE_BDF"
bridge_bdf=""

echo "[PROGRAM FPGA] Disabling error report to PCIe controller."

if [ -e "/sys/bus/pci/devices/$device_bdf" ]; then
    bridge_bdf=$(basename $(dirname $(readlink "/sys/bus/pci/devices/$device_bdf")))

    echo "[PROGRAM FPGA] Bridge BDF: $bridge_bdf"
    echo "[PROGRAM FPGA] Clearing SERR# and ERR_FATAL bits..."
    sudo setpci -s $bridge_bdf COMMAND=0000:0100
    sudo setpci -s $bridge_bdf CAP_EXP+8.w=0000:0004
fi

echo "[PROGRAM FPGA] FPGA is ready to be programmed."

vivado -mode batch -source program_fpga.tcl -tclargs $NAME $BITFILE_PATH

echo "[PROGRAM FPGA] Doing PCI-e link re-scan..."
if [ -e "/sys/bus/pci/devices/$device_bdf" ]; then
    echo "[PROGRAM FPGA] Removing and re-adding the device..."
    echo 1 | sudo tee "/sys/bus/pci/devices/${bridge_bdf}/${device_bdf}/remove" > /dev/null
    echo 1 | sudo tee "/sys/bus/pci/devices/${bridge_bdf}/rescan" > /dev/null
else
    echo "[PROGRAM FPGA] Device not found, performing a full bus rescan..."
    echo 1 | sudo tee "/sys/bus/pci/rescan" > /dev/null
fi

echo "[PROGRAM FPGA] Enabling memory space access..."
sudo setpci -s $device_bdf COMMAND=0x02

rm vivado*

echo "[PROGRAM FPGA] Done."
killall hw_server
