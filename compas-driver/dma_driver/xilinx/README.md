# DMA Driver

# Install dma_driver

- `cd dma_driver/`
- This should ideally have different folders per vendor. Currently Xilinx.
- `cd xilinx`
- `make`
- `make install`

# How to use

## Initialization
- In the application driver's probe function, call `dma_device_init` function and pass a `dma_mem` struct by reading the `hw_info_table`
- Register interrupts for each dma engine using `base_device_register_irq`
- Look at `template_probe` function for a general idea

## Data Transfer
- For data transfer look at the following functions:
    - `dma_device_configure` - It takes the following parameters
        - Address - Has to be physical address
        - len - Self explanatory
        - dma_dev - Which dma engine to use (Useful if more than 1 dma present)
        - isSync - True => Cleanup descriptors before use
        - dmaEngine - S2MM_ENGINE or MM2S_ENGINE (Use these macros according to your needs)
        - flag - Used for setting up SOF and EOF
        - This function only sets up the the descriptors but doesn't start the data transfer
    - `dma_device_start` - This function should be called after the above function to actually start the dma transfer. Params:
        - dma_dev and dmaEngine same as above
        - isSync - True => Wait for DMA to complete i.e. Synchronous
    - `dma_device_transfer_zero_copy` - Useful when we don't have physical address. Converts virt to phy and calls `dma_device_configure` internally. Params
        - addr - Virtual address
        - len, dma_dev, dmaEngine same as above
        - isSync Same as in `dma_device_start`
        - Calls `dma_device_start` internally

## Cleanup
- In the application driver's remove function, call `dma_device_cleanup`
- Unregister interrupts for each dma engine using `base_device_unregister_irq`
- Look at `template_remove` for a general idea

## Interrupt Handling
- When a DMA interrupt occurs, the function passed to `base_device_register_irq` is called
- After application specific processing is done, call `dma_device_irq_handler`. It'll automatically cleanup the descriptors, registers & wakeup threads that are waiting for DMA to complete

# Logical Division

The driver is logically divided into two parts:
## dma_driver.c
- This file contains methods that are like an API for the upper level application drivers
- As much as I possibly could, I refrained from interacting with hardware here
- Application driver should call the functions mentioned here

## dma_operations.c
- This file contains methods that interact with registers and descriptors
- The functions in dma_driver.c internally call the functions in this file
- Application driver should never call functions in this file

# Improvements

- As each project moving forward will have multiple dma engines, we will need to rewrite the `dma_device_get` function
- Get rid of the `DMA_NUM_ENGINE` macro and read from the `hw_info_table`