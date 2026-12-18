#ifndef RISCV_NPU_DRIVER_H
#define RISCV_NPU_DRIVER_H

#include "base_driver.h"
#include "dma_driver.h"
#include "riscv_npu_ops.h"

#define APP_MODULE 		"riscv_npu driver"
#ifdef pr_fmt
#undef pr_fmt
#endif
#define pr_fmt(fmt) APP_MODULE ": " fmt

#define DEVICE_NAME "compas_fpga"

#define FPGA_DMA_UNIT 64ULL
#define FPGA_DRAM_BASE 0x800000000000ULL
#define NUM_DMA_DESC_COUNT	64

#define SYNC_CALL true
#define AYNC_CALL false

#define	RISCV_HW_BASEADDR	0x00000	
#define RISCV_HW_LENGTH		0x40000

#define DMA_HARDWARE_LEN 0x10000
#define DMA_NUM_ENGINE	0x1

#define PCI_VENDOR_ID_COMPAS_FPGA 0x10ee
#define PCI_DEVICE_ID_COMPAS_FPGA 0xDB01


struct riscv_npu_device 
{
	int			fpga_majorNumber;
	struct class 		*fpga_deviceClass;
	struct device 		*fpga_device;
	base_device 		*bdev;
	u64 				riscv_npu_base;
	void				*dma_buf;
	size_t				dma_buf_size;
	dma_dev_t			*dma_dev[DMA_NUM_ENGINE];
};

irqreturn_t base_all_irq(int irq, void *dev);
irqreturn_t base_dma_mm2s_irq(int irq, void *dev);
irqreturn_t base_dma_s2mm_irq(int irq, void *dev);
irqreturn_t base_epoch_irq(int irq, void *dev);

#endif
