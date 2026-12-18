#!/bin/bash
# Build and load the PCI, DMA and RISC-V NPU kernel drivers (paths relative to this script).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cd "$SCRIPT_DIR/pci_driver"
make new
make install
cd "$SCRIPT_DIR/dma_driver/xilinx"
make new
make install
cd "$SCRIPT_DIR/application_driver/riscv_npu"
make go
