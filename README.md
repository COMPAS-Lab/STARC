# STARC

STARC is a neural network accelerator controlled by an on-chip RISC-V core. It runs on a Xilinx Alveo U280 FPGA card connected to a Linux host over PCIe.

This repository has three parts:

| Directory | What it is | What it produces |
| --- | --- | --- |
| [`riscv_for_dnn/`](riscv_for_dnn/) | FPGA hardware design: the RISC-V controller, the compute units and the Vivado project | The bitstream, `top.bit` |
| [`compas-driver/`](compas-driver/) | Linux kernel drivers, and scripts that program the card | The device file `/dev/compas-fpga` |
| [`Host-SW/`](Host-SW/) | Host application that loads a program and model weights onto the card, runs them and reads back the results | `riscv_npu_app` |

Use them in that order: build the bitstream, program the card and load the drivers, then run the host application.

[Dependencies.md](Dependencies.md) lists the tools and versions each part needs. The main ones are Vivado 2020.1 with a U280 license, the headers for your running kernel, CMake and a RISC-V GNU toolchain.

## 1. Build the hardware: `riscv_for_dnn/`

```bash
cd riscv_for_dnn
export XILINX_INSTALL_DIR=/path/to/Xilinx         # the directory that contains Vivado/2020.1
export XILINXD_LICENSE_FILE=port@license-server   # or the path to a .lic file
source optbashrc.sh

make dpu_rtl < /dev/null    # generate the DPU (needs a JDK and sbt)
make mvm_rtl                # generate the DPU wrapper
make create < /dev/null     # create the Vivado project
make bit                    # synthesize, implement and write the bitstream
```

`make bit` takes hours, and leaves you at the Vivado Tcl prompt when it finishes; type `exit` to leave. The bitstream is written to `riscv_for_dnn/vivado_proj/vivado_proj.runs/impl_3/top.bit`, where the programming scripts look for it.

See [riscv_for_dnn/README.md](riscv_for_dnn/README.md) for each step in detail, the expected warnings and the DPU settings.

## 2. Program the card and load the drivers: `compas-driver/`

Run this on the machine that holds the card. You need `sudo` rights and a JTAG/USB connection to the card. Set `XILINX_INSTALL_DIR` as in step 1.

```bash
cd compas-driver
./auto_driver_program_fpga.sh
```

This unloads any STARC drivers, programs the card, rescans PCIe, then builds and loads the drivers. When it succeeds, `/dev/compas-fpga` exists. If it doesn't, check `sudo dmesg` for driver errors.

You can also run the steps separately:

| Script | What it does |
| --- | --- |
| `program_fpga.sh` | Programs the card and rescans PCIe. Unload the drivers first. |
| `program_fpga_no_rescan.sh` | Programs the card only |
| `setup_drivers.sh` | Builds and loads the three drivers |
| `remove_drivers.sh` | Unloads the drivers |

The drivers depend on each other and load in this order:

1. `pci_driver/` (`base_driver`) sets up the PCIe device and its interrupts.
2. `dma_driver/xilinx/` (`xil_dma_driver`) moves data between the host and the card. See its [README](compas-driver/dma_driver/xilinx/README.md) for the API.
3. `application_driver/riscv_npu/` (`riscv_npu`) creates `/dev/compas-fpga`, which the host application uses.

Before you run the programming scripts, note that:

- They stop any `hw_server` you already have running.
- `program_fpga.sh` rescans the first Xilinx device that `lspci` lists. Check this if the machine has more than one Xilinx card.
- Programming over JTAG does not survive a power cycle, so repeat this step after one.

## 3. Run a model: `Host-SW/`

The application needs two files that are **not included in this repository**:

| File | Default location |
| --- | --- |
| STARC runtime binary (a RISC-V ELF file) | `runtime/build/starc/run` |
| Compiled model weights | `compiled-models/bert/tosa/weights.bin` |

These locations are relative to the top of this repository, and apply when you run the application from `Host-SW/build/` as shown here:

```bash
cd Host-SW
mkdir -p build && cd build
cmake ..
make
sudo ./riscv_npu_app
```

`sudo` is needed because `/dev/compas-fpga` is normally accessible only to root.

`riscv64-unknown-elf-readelf` must be on the `PATH`, including under `sudo`. To set its location, or the weights directory, when you configure:

```bash
cmake -DREADELF_PATH=/path/to/riscv64-unknown-elf-readelf \
      -DSTARC_WEIGHTS_DIR=/path/to/compiled-models ..
```

The runtime binary's location is fixed in `src/riscv_npu_app.cc`, as is the model (BERT).

The application clears the first 2 GB of the card's memory, loads the runtime and weights, starts the RISC-V core and prints its status and timing. It stops waiting after 50 seconds and prints `TIMEOUT` if the run has not finished. It writes these files to the current directory:

- `bert.res`: the model output
- `bcast_dump_starc.log`: intermediate tensors, if the runtime recorded any

After a timeout it still writes `bert.res`, so check for `Execution finished` before you use the results.
