#!/bin/bash
# Unload the RISC-V NPU, DMA and PCI kernel drivers (paths relative to this script).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cd "$SCRIPT_DIR/application_driver/riscv_npu"
make remove
cd "$SCRIPT_DIR/dma_driver/xilinx"
make remove
cd "$SCRIPT_DIR/pci_driver"
make remove
