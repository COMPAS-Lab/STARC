# Dependencies

STARC does not include the tools below. Install them yourself before building.
Versions are the ones the project was developed and tested with. Other versions
may work but have not been tested.

## FPGA hardware design (`riscv_for_dnn/`)

| Dependency | Version | Used for |
| --- | --- | --- |
| Linux, 64-bit | Ubuntu 18.04 / 20.04 tested | Every Xilinx tool and script below |
| Xilinx Vivado Design Suite | **2020.1** (exactly) | `create_proj.tcl`, `make create/synth/impl/bit`, every script in `scripts/`. The project script and all IP versions are pinned to 2020.1. A newer Vivado makes you upgrade every IP. |
| Vivado license that covers the `xcu280` device | Enterprise or device-locked | Synthesis and implementation for the Alveo U280 (`xcu280-fsvh2892-2L-e`). The free Standard/WebPACK edition doesn't support this device. |
| Xilinx IP licenses | matching Vivado 2020.1 | Generating the IP described by the `.xci` files and by the block design in `create_proj.tcl`. The repo holds only each IP's `.xci` configuration, and Vivado regenerates the IP output from it. IP used: `floating_point` 7.1, `fifo_generator` 13.2, `axis_data_fifo` 2.0, `axis_interconnect` 1.1, `xdma` 4.1, `hbm` 1.0, `axi_datamover` 5.1, `axi_dma` 7.1, `clk_wiz` 6.0, `blk_mem_gen` 8.4, `smartconnect` 1.0 and other AXI infrastructure IP. |
| Alveo U280 board files (`xilinx.com:au280:part0:1.1`) | included with Vivado 2020.1 | Board part used by the project |
| GNU Make | any | `riscv_for_dnn/Makefile` |
| Perl 5 | any | `bin/genDpuArrayTopWrapper.pl` (`make mvm_rtl`), which generates `src/mvm/DpuArrayTopWrapper.sv` |
| GCC (C99), optional | any | Only for regenerating the SoftMax log/exp ROM tables (`make gen_log` in `src/SoftMax/generators/`). The generated `log_exp.sv` and `log_mant.sv` are checked in, so a normal build doesn't need it. |

`optbashrc.sh` puts Vivado on your `PATH`. Point it at your install and license first:

```bash
export XILINX_INSTALL_DIR=/path/to/Xilinx        # the directory that contains Vivado/2020.1
export XILINXD_LICENSE_FILE=port@license-server   # or the path to a .lic file
source riscv_for_dnn/optbashrc.sh 20.1
```

For the full build steps, see [riscv_for_dnn/README.md](riscv_for_dnn/README.md). Build order: `make dpu_rtl`, `make mvm_rtl`, then `make create`. `DpuArrayTopWrapper.sv` is generated and not checked in, and `create_proj.tcl` needs it.

### DPU generator (`riscv_for_dnn/src/dpu-generator/`)

You only need this to regenerate `target/verilog_files/DpuArrayTop.v` (`make dpu_rtl`), for example after changing `src/mvm/mvm_params`. A copy generated with the default parameters is checked in.

| Dependency | Version | Notes |
| --- | --- | --- |
| Java JDK | **8 or 11** | Tested with 11. Much newer JDKs make sbt 1.2.7 fail with an error about the Security Manager. |
| sbt (Scala Build Tool) | 1.2.7 (set in `project/build.properties`) | |
| Scala 2.11.12, SpinalHDL 1.4.0, slf4j 1.7.30 | downloaded by sbt | sbt fetches these from Maven Central on the first build, so that build needs internet access. |

### Simulation (optional)

| Dependency | Version | Notes |
| --- | --- | --- |
| Synopsys VCS | Q-2020.03 | The project's target simulator (`target_simulator = VCS`). You can switch the project to Vivado's built-in XSim instead. |
| Xilinx simulation libraries compiled for your simulator | from Vivado 2020.1 `compile_simlib` | Generated per machine and not checked in |

## RISC-V software

| Dependency | Version | Used for |
| --- | --- | --- |
| RISC-V GNU toolchain, `riscv64-unknown-elf-*` (gcc, binutils) | RV64IM, `lp64` ABI | Compiling programs for the on-chip RISC-V controller. `Host-SW` also calls `riscv64-unknown-elf-readelf` to load the runtime binary. |

`riscvPath.sh` adds the toolchain to your `PATH`. Point it at your install first:

```bash
export RISCV=/path/to/riscv          # prefix that contains bin/riscv64-unknown-elf-gcc
source riscv_for_dnn/riscvPath.sh
```

## Host software (`Host-SW/`)

| Dependency | Version | Used for |
| --- | --- | --- |
| C++ compiler (g++) | C++11 | `riscv_npu_app` |
| CMake | 3.5 or newer | Building `riscv_npu_app` |
| STARC runtime binary | not included | Expected at `../../runtime/build/starc/run`, relative to the directory you run the app from |
| Compiled model weights (`<model>/<ir>/weights.bin`) | not included | Expected under `STARC_WEIGHTS_DIR` (default `../../compiled-models`) |

You can override the two machine-specific paths when you configure:

```bash
cmake -DREADELF_PATH=/path/to/riscv64-unknown-elf-readelf \
      -DSTARC_WEIGHTS_DIR=/path/to/compiled-models ..
```

## Linux drivers and board bring-up (`compas-driver/`)

| Dependency | Version | Used for |
| --- | --- | --- |
| Xilinx Alveo U280 card | | The target hardware |
| Kernel headers for the running kernel (`/lib/modules/$(uname -r)/build`) and GCC | matching the running kernel | Building `base_driver`, `dma_driver` and `riscv_npu` |
| Root access (`sudo`) | | `insmod`/`rmmod`, `setpci`, PCIe rescan |
| pciutils (`lspci`, `setpci`) | any | `program_fpga.sh` |
| Vivado 2020.1 Hardware Manager (`hw_server`) and a JTAG/USB connection to the card | 2020.1 | `program_fpga.sh` / `program_fpga.tcl` to load the bitstream |
