# Dot Product Unit: the Architecture and the Principle

- [Dot Product Unit: the Architecture and the Principle](#dot-product-unit-the-architecture-and-the-principle)
  - [Architecture](#architecture)
  - [Principle of computation](#principle-of-computation)
    - [Blocking/Tiling the MVM computation](#blockingtiling-the-mvm-computation)
    - [Distributing multiple weights in one DPU](#distributing-multiple-weights-in-one-dpu)
    - [Parameters](#parameters)
  - [Usage](#usage)
    - [Weights and biases initialization](#weights-and-biases-initialization)
    - [MVM Computation](#mvm-computation)
  - [Appendix 1. Difference between DPU Array and BrainWave MVM unit](#appendix-1-difference-between-dpu-array-and-brainwave-mvm-unit)

## Architecture

The data path architecture of DPU Array is shown below.

![](figs/Arch.png)

Control ports like `io_dimConfig_numWeiPerDpu` and `io_dimConfig_numGrpsVec` are omitted.
Each DPU has `NUM_MULTS_PER_DPU` multipliers, an adder tree and an accumulator. 
The DPU array contains many of such DPUs. The DPU array consumes 
`NUM_WEIGHTS_PER_DPU` inputs each clock cycle, and generates `NUM_DPUS` outputs each clock cycle. 
A DPU Array can finish an entire MVM operation, with each DPU being responsible for the 
computation of several weights in a MVM operation.

Weights Memory blocks are used to store the weights of the MVM computation, each dedicated 
to a multiplier. These memory blocks share the same input port with the multipliers. Each 
pair of multiplier and weights memory block has a demux which routes the input to the 
multiplier during computation, and to the weights memory block during weight initialization.
The Bias cache stores biases. The initialization of biases is done by the first input port, 
which makes the first pair of multiplier and memory block special: it has a 3-to-1 
demux. During bias initialization, all input ports except input 0 are ignored, or "don't care".
A mechanism is need to differentiate inputs, weights and biases on the input port. `io_dataLable`
 is used to do this:

| `io_dataLable[2:0]` value | data type |
| ------------------------- | --------- |
| 001                       | inputs    |
| 010                       | weights   |
| 100                       | biases    |
| others                    | none      |

**Limitation:**  
* the reduced-summation adder after the adder tree may have multiple cycles 
of latency. To hide the latency, each DPU must compute number of weight vectors larger 
than this latency(`NUM_WEIGHTS_PER_DPU` >= adder latency). For 32-bit floating point operation, the latency is 11 cycles.
* the `NUM_MULTS_PER_DPU` should be integral multiple of 2.
* if some inputs are not available, these input ports should be fed by 0s. And the 
same to the weights.

## Principle of computation

The Dot Product Unit, or DPU, is used to finish a Fully Connected Layer computation 
which consists of MVM computation and element-wise addition for adding biases. 
DPU enables blocking/tiling of the MVM computation to finish the entire FC layer piece by piece.
Within one of the blocks of the MVM computation, multiple DPUs can compute parallely. 

### Blocking/Tiling the MVM computation

Giving the input vector length as `INPUT_SIZE` and output vector length as `OUTPUT_SIZE` = 4, 
we have the matrix-vector multiplication depicted in the figure below. Here only one input vector
 is illustrated but we can have many input vectors being fed iteratively.

![](figs/block_mmx.png)

Because of the limited number of the multipliers per DPU, we assume an DPU can only deal with 
`NUM_MULTS_PER_DPU` elements per clock cycle in an input vector. In this case, we divide 
the matrix-vector multiplication into many blocks, with each block has the height 
of `NUM_MULTSS_PER_DPU` and the width of `NUM_DPUS`(Here we assume having `OUTPUT_SIZE` 
DPUs, or 4 DPUs). The first block is highlighted by a red box in the figure. 
By doing so, these 4 DPUs can cooperate together in parallel and consume
the partial input vector at each clock cycle. And after 3 such clock cycles, the entire input 
vector is consumed. This process is illustrated in the figure above, where in each block, 
different colors show the multiply-and-add computation done by different DPUs. 
Every input vector is used by all DPUs but multiplied with different weights in different DPUs.
**Remember, the block size is `NUM_MULTS_PER_DPU` in heights and `NUM_DPUS` in width.**

In each DPU, after the multiplication of the partial inputs and weights, an adder tree sums 
up the multiplication results and stores it in a cache. When the next multiplication 
of the following partial inputs and weights finishes, the cached summation results will be 
fetched, being added by the current output of the adder tree. Then the updated summation will
 again be stored until the entire MVM finishes. Such a mechanism can be alternated to save 
 the addition for the biases. If we initialize the cache by the value of biases, then at 
 the first block the addition of biases can be done.

### Distributing multiple weights in one DPU

Now let's further reduce the computational resources, meaning that we will have smaller 
block in this section. Suppose we only have 1/2 of the DSPs in the previous section, so we 
reduce the block size to be  `NUM_MULTS_PER_DPU` x 2. In another word we reduce `NUM_DPUS` from 4 to 2. 
Now the blocking will be like:

![](figs/fold_block.png)

Now that we have a smaller block, we are not able to finish multiplying partial input vector
to all the weights at a clock cycle as before. We need 2 cycles to do it now, which gives us 
6 cycles in total to consume the entire input vector. If we consider this procedure as sliding 
the block window all over the weights, the sequence of such sliding will be like:

![](figs/fold_block_seq.png)

This also means a partial input vector will be taken twice repeatedly. This is because now a 
single DPU is responsible for the computation of not only 1 weight, but 2 weights. This looks 
like each 2 weights are assigned to one DPU. This requires special weight loading sequence but 
we will talk about this later.

It's worth noticing that since one DPU is responsible for 2 weights, it must have a cache to 
store the partial summation of the multiplication. For example, the DPU holding grey weights 
in the figure needs to store the partial summation of its first weights, because the 
DPU will switch to compute the second weights & input multiplication after the first clock 
cycle. Then at the third cycle, this DPU again computes the first weights, so it fetches 
the cached partial summation and adds the 3rd cycle's reduced-summation result to it and 
caches it again. At 5th cycle, the DPU repeats such procedure and finish the entire 
computation related to its first weights. 

Obviously this caching mechanism requires a counter generating address for the partial 
summation cache. Such an address needS to increment every cycle up till `OUTPUT_SIZE/NUM_DPUS` 
 because at that time the DPU has finished all the weights for a partial input vector. 
If you think about it, such value is just the number of weights that we assign to a DPU, 
or `NUM_WEIGHTS_PER_DPU`. In the figure, the value of it is 2. How should DPU know 
this value? It is designed as an input port of the DPU array top, `io_dimConfig_numWeiPerDpu`. 
Obviously this value should stay the same all the time during the computation. It's the "controller"'s 
responsibility to hold the value during the computation. Since the value can only be known 
on the fly but at the same time it is related to the hardware, there's 
`MAX_NUM_WEIGHTS_PER_DPU` which defines the max value of it. Since we define the 
max value of `NUM_WEIGHTS_PER_DPU`, we certainly can compute the max depth or the capacity of 
 the weight memory for a single multiplier `Weight Memory depth` 
 (or Memory Register File size in BrainWave terminology).

Similarly, the DPU should know when the entire MVM finishes so it can reload the biases into 
the aforementioned cache to prepare for the next input vector. In the figure, the biases should 
be reloaded to the cache after 6 cycles, or after the cache address overflows 3 times - 
they are the same. So if we have a counter counting how many times the cache address has 
overflowed, then when such the counter reaches 3, the DPU knows it's time to reload the 
biases. This is also the number of groups we have in the input vector, if we regard 
`NUM_WEIGHTS_PER_DPU` input elements as a group. So we name this parameter as 
`NUM_GROUPS_INPUT`. Again, this value changes on the fly so we have a port for it 
(`io_dimConfig_numGrpsVec`), and the max value of it `MAX_NUM_GRPS` can be configured offline.

Additionally, although the address for each weight memory in the DPUs is self-generated, these address
(implemented by counters) needs to know when to stop increment, or in another word, they need
 to know when to stop reading weights from weight memory. Each weight memory attached to a 
 multiplier will store `NUM_WEIGHTS_PER_DPU` * `NUM_GROUPS_INPUT` weight elements. So the weight 
 address counter should count up to this value and stop. Since multiplication is expensive on FPGA, 
 this value is designed to be fed into the port `io_dimConfig_numWeixnumGrps`. Similarly to the other 
 two aforementioned config ports
 (`io_dimConfig_numWeiPerDpu` and `io_dimConfig_numGrpsVec`), this port should hold the 
 value steadily during computation.

### Parameters

Let's do a summary of the parameters we mentioned so far, and see how they can computed.

| Parameter name           | parameter name in scala cli command/verilog | type                                 | default value                          | max value                              |
| ------------------------ | ------------------------------------------- | ------------------------------------ | -------------------------------------- | -------------------------------------- |
| Input size               | -                                           | -                                    | -                                      | -                                      |
| Output size              | -                                           | -                                    | -                                      | -                                      |
| NUM_MULTS_PER_DPU        | num_mults                                   | static, int                          | 4                                      | -                                      |
| NUM_DPUS                 | num_dpus                                    | static, int                          | 8                                      | -                                      |
| MAX_NUM_WEIGHTS_PER_DPU  | max_num_wei_per_dpu                         | static, int                          | 32                                     | -                                      |
| MAX_NUM_GRPS             | max_num_grps                                | static, int                          | 256                                    | -                                      |
| NUM_WEIGHTS_PER_DPU      | io_dimConfig_numWeiPerDpu                   | dynamic, int ,11 for min val         | OUTPUT_SIZE/NUM_DPUS                   | MAX_NUM_WEIGHTS_PER_DPU                |
| NUM_GROUPS_INPUT         | io_dimConfig_numGrpsVec                     | dynamic, int                         | INPUT_SIZE/NUM_MULTS_PER_DPU           | MAX_NUM_GRPS                           |
| NUM_WEIxNUM_GRPS         | io_dimConfig_numWeixnumGrps                 | dynamic, int                         | NUM_WEIGHTS_PER_DPU x NUM_GROUPS_INPUT | MAX_NUM_WEIGHTS_PER_DPU * MAX_NUM_GRPS |
| Block size               | -                                           | static, int                          | NUM_MULTS_PER_DPU * NUM_DPUS           | -                                      |
| Reset Kind               | reset_kind                                  | string, "async" or "sync"            | "async"                                | -                                      |
| Weight Memory type       | -                                           | string, "auto" or "ultra" or "block" | "block"                                | -                                      |
| Weight Memory depth      | -                                           | int                                  | MAX_NUM_WEIGHTS_PER_DPU * MAX_NUM_GRPS | -                                      |
| Total Weigth memory size | -                                           | int                                  | Weight Memory depth * Block size       | -                                      |

The parameters listed with valid value of "parameter name in scala cli command / verilog"
 are the ones that you can control either offline or online. Other parameters are either
 hidden and computed by the generator, or just parameters that are important for your 
 understanding. 
 
 "static" parameter type means 
 the parameter can only be changed offline, or through the DPU generator; "dynamic" means 
 the parameter can be changed online, or through a port in the DPU Array verilog top module.

## Usage

### Weights and biases initialization

The addresses for weight memory block and bias registers are generated locally in each DPU 
to maximize the frequency. Thus weight and bias initialization does not require addresses.
The cost is, weights and biases need to be sent into the DPU arrays in a special order. 

![](figs/wb_init.png)

Following the indexing method given in the above figure(`NUM_MULTS_PER_DPU`=3, 
`NUM_DPUS`=2, `INPUT_SIZE`=N+1=9, `OUTPUT_SIZE`=4): each cycle there are `NUM_MULTS_PER_DPU`=3 
weight elements being sent into a certain DPU, and only after being filled with all the 
weights in the same DPU will the DPU Array switches to accept the next DPU's weights. This is 
the same to the biases except only the first input port will hold the biase.
So the sequence of weights loading for the weight matrix in the figure is:

![](figs/wb_init_timing.png)

`io_dimConfig_numWeiPerDpu`, `io_dimConfig_numGrpsVec` and `io_dimConfig_numWeixnumGrps` 
help generates the address for weight memory and bias cache. So they should hold their
 values steadily during weight/bias initialization.

### MVM Computation
Since each DPU holds multiple weights, each group of inputs mentioned in the principle part 
will be taken multiple times during multiple cycles to finish the multiplication of each
weights in sequence. One input group will be taken by `NUM_WEIGHTS_PER_DPU` cycles.

![](figs/comp_seq.png)

For the figure above where `NUM_MULTS_PER_DPU`=3, `NUM_DPUS`=2, `INPUT_SIZE`=9, 
`OUTPUT_SIZE`=4, the computation sequence will be:

![](figs/comp_timing.png)

## Appendix 1. Difference between DPU Array and BrainWave MVM unit

Our DPU Array can be roughly regarded as a Tile Engine + Accumulator shown as the red box in the figure below.

![](figs/bw_mvm.png)

The main differences are:

1. Our DPU Array does not support tile-level parallelism.
    To build the Brainwave MVM Unit from our DPU, we can simply duplicate a DPU and attach 
    an adder tree to all DPUs. However so far, we haven't been able to find any benefit 
    of tile-level parallelism. 
2. Our DPU Array does not have Vector Register File. This is somewhat related to the 
    tile-level parallelism. Vector Register File becomes 
    necessary if tile-level parallelism is implemented, because different tile engine
    could require different portion of input vector at the same cycle.
3. There's no indexing for the weigth buffer. To implement such capibility we can easily 
    add a "DPU index" port in the DPU generator, like a we signal.
4. The control signals such as `io_dimConfig_numWeiPerDpu` and `io_dimConfig_numGrpsVec` 
   might be named differently in Brainwave.

As a summary, it is infeasible to use DPU directly in the NPU design, but with a proper 
wrapper and additional necessary components attached (like VRF), we should be able to 
build a 
## Appendix 2. Changes to the original design

Some of the changes that have been added are strictly implementation details and do not effect anyone trying to use the DPU for their own projects:
1. The dimConfig bus is now clocked to help these signals make timing at higher frequencies.
2. The Input/Output Bus values are no longer set to 0 during reset (now only the valids are held low).
3. The Accumulator is no longer a BRAM with a large MUX but instead a FIFO and a 2x1 MUX. (FIFO is defined the ADD scala file)

Other changes are significant to improve the usability of the system:
1. dataLabel now supports Row major and column major loading of weights (101 -> rowMaj Weights, 011-> colMaj Weigths)
    In order to support row major weight loading in the above memory format (we do all address and bank control on the write port so that reads are simple)
    we need to buffer the weights in a small temporary BRAM so they can be read out in column major order for storage. That 
    (as well as matching bus width to memory width) is the purpose of the tempBram structure.
    The underlying strategy for this is to use 3 counters for each format that increment in different orders:
        One that counts rows of the matrix (up to an input chunk (the number of input elements available each clock)) 
        One that counts the columns of the matrix (each different output)
        One that counts the rest of the rows of the matrix (one for each unique input bus value)

Finally some are added to improve the performance of the system:
1. Weights are now stored in two banks so that they can be double buffered. (doubleBuffLoad selects the bank to be written to, doubleBuffOp selects the bank to be read from).
2. This means that there are now seperate ports for the Inputs and the Weights.
3. There is now a parameter to define the number of input rows that will be loaded simultaneously. 
    Each row gets its own input port and set of MAC units/adder trees but will share the weights (delayed by enough time to not overuse the output bus).
    Once the partial sums of each DPU operation are calculated, the results of the first row will be stored into the output fifo. Then the second row, then so on.
