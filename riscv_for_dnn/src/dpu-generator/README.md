# DPU Generator

A DPU generator based on SpinalHDL

**Read the [document](doc/DPU.md) before using DPU Array**

## 1. Requirement

This project requires JDK 8 or 11.

This project requires sbt installation. On Ubuntu:

```bash
echo "deb https://dl.bintray.com/sbt/debian /" | sudo tee -a /etc/apt/sources.list.d/sbt.list
curl -sL "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x2EE0EA64E40A89B84B2DF73499E82A75642AC823" | sudo apt-key add
sudo apt-get update
sudo apt-get install sbt
```

Or you can [download SBT](https://piccolo.link/sbt-1.3.4.zip), extract to `$HOME/.local/` and add `$HOME/.local/sbt/bin` into you $PATH.

After installation, run `which sbt` to verify the installation.

## 2. Create design:

On a fresh checkout, first run `mkdir -p target/verilog_files`, because the generator does not create its output folder. (`make dpu_rtl` does this for you.)

To create DPU top verilog file, run `sbt ""runMain DpuComponents.DpuArrayTopGener"`. This will generate a DPU design with default parameters.

To create customized DPU top verilog file, run  `sbt "runMain DpuComponents.DpuArrayTopGener [num_mults_per_dpu] [num_dpus] [reset_kind] [mem_type] [max_num_wei_per_dpu] [max_num_grps] [input_pipe] [output_pipe] [num_rows]"`.

| Parameter name          | parameter name in scala cli command | type                      | default value | max value |
| ----------------------- | ----------------------------------- | ------------------------- | ------------- | --------- |
| NUM_MULTS_PER_DPU       | num_mults                           | static, int               | 4             | -         |
| NUM_DPUS                | num_dpus                            | static, int               | 8             | -         |
| MAX_NUM_WEIGHTS_PER_DPU | max_num_wei_per_dpu                 | static, int, min value 11 | 32            | -         |
| MAX_NUM_GRPS            | max_num_grps                        | static, int               | 256           | -         |
| Reset Kind              | reset_kind                          | string, "async" or "sync" | "async"       | -         |
| What memory for Weights | mem_type                            | string, "block" or "ultra"| "block"       | -         |
| Pipeline stages (Input) | input_pipe                          | static, int               | "0"           | -         |
| Pipeline stages (Output)| output_pipe                         | static, int               | "0"           | -         |
| Number of Rows          | num_rows                            | static, int               | "2"           | -         |

The generated file will be at `target/verilog_files/`

The default values for the Starc project is currently: 
"runMain DpuComponents.DpuArrayTopGener 8 8 async ultra 64 256 4 1 4"

## 3. Use verilog top for DPU

The definition of DPU top consists of input ports, output ports, clock, resetn and control ports.
Here is a coding sample of instantiation of the top level of DPU, with the default configuration.

```verilog
DpuArrayTop u_DpuArrayTop(
  .io_softrstn                  (io_softrstn                ), //in, 1 bit
  .io_WdataIn_0_valid           (io_WdataIn_0_valid         ), //in, 1 bit
  .io_WdataIn_0_payload         (io_WdataIn_0_payload       ), //in, 32 bits
  .io_WdataIn_1_valid           (io_WdataIn_1_valid         ), //in, 1 bit
  .io_WdataIn_1_payload         (io_WdataIn_1_payload       ), //in, 32 bits
  .io_WdataIn_2_valid           (io_WdataIn_2_valid         ), //in, 1 bit
  .io_WdataIn_2_payload         (io_WdataIn_2_payload       ), //in, 32 bits
  .io_WdataIn_3_valid           (io_WdataIn_3_valid         ), //in, 1 bit
  .io_WdataIn_3_payload         (io_WdataIn_3_payload       ), //in, 32 bits
  .io_IdataIn_0_valid           (io_IdataIn_0_valid         ), //in, 1 bit
  .io_IdataIn_0_payload         (io_IdataIn_0_payload       ), //in, 32 bits
  .io_IdataIn_1_valid           (io_IdataIn_1_valid         ), //in, 1 bit
  .io_IdataIn_1_payload         (io_IdataIn_1_payload       ), //in, 32 bits
  .io_IdataIn_2_valid           (io_IdataIn_2_valid         ), //in, 1 bit
  .io_IdataIn_2_payload         (io_IdataIn_2_payload       ), //in, 32 bits
  .io_IdataIn_3_valid           (io_IdataIn_3_valid         ), //in, 1 bit
  .io_IdataIn_3_payload         (io_IdataIn_3_payload       ), //in, 32 bits
  .io_dataOut_0_valid           (io_dataOut_0_valid         ), //out, 1 bit
  .io_dataOut_0_payload         (io_dataOut_0_payload       ), //out, 32 bits
  .io_dataOut_1_valid           (io_dataOut_1_valid         ), //out, 1 bit
  .io_dataOut_1_payload         (io_dataOut_1_payload       ), //out, 32 bits
  .io_dataOut_2_valid           (io_dataOut_2_valid         ), //out, 1 bit
  .io_dataOut_2_payload         (io_dataOut_2_payload       ), //out, 32 bits
  .io_dataOut_3_valid           (io_dataOut_3_valid         ), //out, 1 bit
  .io_dataOut_3_payload         (io_dataOut_3_payload       ), //out, 32 bits
  .io_dataOut_4_valid           (io_dataOut_4_valid         ), //out, 1 bit
  .io_dataOut_4_payload         (io_dataOut_4_payload       ), //out, 32 bits
  .io_dataOut_5_valid           (io_dataOut_5_valid         ), //out, 1 bit
  .io_dataOut_5_payload         (io_dataOut_5_payload       ), //out, 32 bits
  .io_dataOut_6_valid           (io_dataOut_6_valid         ), //out, 1 bit
  .io_dataOut_6_payload         (io_dataOut_6_payload       ), //out, 32 bits
  .io_dataOut_7_valid           (io_dataOut_7_valid         ), //out, 1 bit
  .io_dataOut_7_payload         (io_dataOut_7_payload       ), //out, 32 bits
  .io_doubleBuffLoad            (io_doubleBuffLoad          ), //in, 1 bit
  .io_doubleBuffOp              (io_doubleBuffOp            ), //in, 1 bit
  .io_dataLable                 (io_dataLable               ), //in, 3 bits
  .io_dimConfig_numWeiPerDpu    (io_dimConfig_numWeiPerDpu  ), //in, 5 bits
  .io_dimConfig_numGrpsVec      (io_dimConfig_numGrpsVec    ), //in, 8 bits
  .io_dimConfig_numWeixnumGrps  (io_dimConfig_numWeixnumGrps), //in, 13 bits
  .clk                          (clk                        )
);
```

Taking the design generated by default as an example, it has 4 input data ports each with a valid signal, 
because it has 4 multipliers per DPU, and 8 output parallel ports because it has 8 DPUs computing the 
Dot Product Layer at the same time. `io_dataLable` is used to differentiate the inputs/weights/biases, `io_dimConfig_numWeiPerDpu` specifies the number of weights in this DPU, and `io_dimConfig_numGrpsVec` 
specifies how many groups of inputs does this Dot Product Layer has (each group has "number of multipliers 
per dpu" elements, in this case 4). `io_dimConfig_numWeiPerDpu` and`io_dimConfig_numGrpsVec` should not 
change once the computation starts.

To add the DPU Array in your design, add the following files in your vivado project:

```bash
.
├── src
│   └── xil_lib
│       ├── addfp32.xcix
│       └── multfp32.xcix
└── target
    └── verilog_files
        └── DpuArrayTop.v
```

Then instantiate the DpuArrayTop in your code.