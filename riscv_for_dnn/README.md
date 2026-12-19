# riscv_for_dnn

FPGA design for STARC, a RISC-V-controlled neural network accelerator. It targets the Xilinx Alveo U280 (`xcu280-fsvh2892-2L-e`) and builds with Vivado 2020.1.

For the architecture of the MVM/DPU array, see [src/dpu-generator/doc/DPU.md](src/dpu-generator/doc/DPU.md).

## Building the project

Run every command from this directory (`riscv_for_dnn/`).

### 1. Install the tools

You need Vivado 2020.1 with a license that covers the U280, GNU Make and Perl 5. To regenerate the DPU you also need a JDK (8 or 11) and sbt. See [Dependencies.md](../Dependencies.md) for details.

### 2. Set up the environment

```bash
export XILINX_INSTALL_DIR=/path/to/Xilinx         # the directory that contains Vivado/2020.1
export XILINXD_LICENSE_FILE=port@license-server   # or the path to a .lic file
source optbashrc.sh
```

Check that `which vivado` prints the 2020.1 install, and that `sbt` is on your `PATH` if you are regenerating the DPU.

### 3. Generate the DPU

```bash
make dpu_rtl < /dev/null
```

This runs the SpinalHDL generator in `src/dpu-generator/` and writes `src/dpu-generator/target/verilog_files/DpuArrayTop.v`. The first run downloads Scala and SpinalHDL, so it needs internet access. `< /dev/null` accepts the generator's RAM-usage prompt, which otherwise waits for you to press Enter.

The settings come from `src/mvm/mvm_params`:

| Parameter | Default | Meaning |
| --- | --- | --- |
| `num_mults` | 8 | Multipliers per DPU |
| `num_dpu` | 8 | Number of DPUs |
| `max_num_wei_per_dpu` | 64 | Maximum weights per DPU |
| `max_num_grps` | 256 | Maximum input groups |
| `num_rows` | 4 | Number of rows |

Look for `[success]` in the output. `DpuArrayTop.v` is not checked in, so this step is required. Run it again after changing `mvm_params`.

### 4. Generate the DPU wrapper

```bash
make mvm_rtl
```

This runs `bin/genDpuArrayTopWrapper.pl` with the same settings and writes `src/mvm/DpuArrayTopWrapper.sv`. The wrapper is not checked in, and the next step fails without it.

### 5. Create the Vivado project

```bash
make create < /dev/null
```

This runs `create_proj.tcl`, which creates `vivado_proj/vivado_proj.xpr` with all sources, IP and block designs. It takes a few minutes. `< /dev/null` makes Vivado exit when the script finishes; without it you are left at the Vivado Tcl prompt.

One critical warning, `[BD 41-759]` about unconnected block design pins, is expected. There should be no errors.

If `vivado_proj/` already exists, delete it first. To open the finished project in the GUI, run `make vivado_gui`.

### 6. Synthesize

The project's active runs are `synth_3` and `impl_3`. Start synthesis from the Vivado GUI, or from a shell:

```bash
cat > synth.tmp <<'TCL'
open_project vivado_proj/vivado_proj.xpr
launch_runs synth_3 -jobs 8
wait_on_run synth_3
puts "synth_3: [get_property STATUS [get_runs synth_3]]"
TCL
vivado -mode batch -source synth.tmp
```

Set `-jobs` to suit your machine. The first run also synthesizes every IP.

A clean build takes about an hour with `-jobs 16`. Expect `synth_design Complete!` with 0 errors and 40 critical warnings: 32 `[Synth 8-6013]` about UltraRAM pipelining and 8 `[Synth 8-4442]` about unconnected AXI QoS pins.

### 7. Implement and write the bitstream

```bash
cat > impl.tmp <<'TCL'
open_project vivado_proj/vivado_proj.xpr
launch_runs impl_3 -to_step write_bitstream -jobs 8
wait_on_run impl_3
puts "impl_3: [get_property STATUS [get_runs impl_3]]"
TCL
vivado -mode batch -source impl.tmp
```

The bitstream is written to `vivado_proj/vivado_proj.runs/impl_3/top.bit`, which is where `../compas-driver/program_fpga.sh` looks for it.

`make bit` does the same thing, but leaves you at the Vivado Tcl prompt.

> `make synth` and `make impl` use `synth_1` and `impl_1`, not the active runs, so their output is not what `program_fpga.sh` loads.

## Starting over

`make clean` deletes the Vivado project, including any synthesis results and bitstreams, along with the logs and `.tmp` files. Then repeat from step 3.

## What is checked in

- `src/` holds the HDL sources and IP configurations (`.xci`), grouped by design unit.
- `bin/` holds the wrapper generator, and `scripts/` holds the Vivado Tcl scripts used by the Makefile.
- Build output is ignored by git: `vivado_proj/`, logs, sbt output, the generated wrapper, and the files Vivado generates from each `.xci`. Don't commit those IP files, because they are covered by Xilinx's license.
