#include <linux/interrupt.h>

#include "riscv_npu_driver.h"
#include "base_driver.h"
#include "dma_driver.h"

extern struct riscv_npu_device dev;
// Use this handler when all interrupt sources shares one interrupt handler
irqreturn_t base_all_irq(int irq, void *dev)
{
	int i;
	irqreturn_t ret;
	struct riscv_npu_device *fpgaDevice;
	fpgaDevice = (struct riscv_npu_device *)dev;
	
	//pr_info("DMA MSI interrupt handler called\n");
	for (i = 0; i < DMA_NUM_ENGINE; i++) {
		ret = base_dma_mm2s_irq(irq, (void *)fpgaDevice->dma_dev[i]);
		ret = base_dma_s2mm_irq(irq, (void *)fpgaDevice->dma_dev[i]);
	}
	ret = base_epoch_irq(irq, (void *)dev);

	return IRQ_HANDLED;
}

// interrupt handler for mm2s finish
irqreturn_t base_dma_mm2s_irq(int irq, void *dev)
{
	//pr_info("DMA MM2S interrupt handler called\n");
	// deal with mm2s interrupt only
	dma_device_irq_handler((dma_dev_t *)dev, MM2S_ENGINE);
	return IRQ_HANDLED;
}

// interrupt handler for s2mm finish
irqreturn_t base_dma_s2mm_irq(int irq, void *dev)
{
	//pr_info("DMA S2MM interrupt handler called\n");
	// deal with s2mm interrupt only
	dma_device_irq_handler((dma_dev_t *)dev, S2MM_ENGINE);
	return IRQ_HANDLED;
}

// interrupt handler for accelerator
irqreturn_t base_epoch_irq(int irq, void *dev)
{
	volatile u32 *ack_addr;
    // Uncomment the below two lines to get the device struct
	struct riscv_npu_device *fpgaDevice;
	fpgaDevice = (struct riscv_npu_device *)dev;

    /* Implement application specific ISR here*/
	
	printk(KERN_INFO "ERROR: Application Interrupt unsupported\n");
	ack_addr = (volatile u32*)(fpgaDevice->riscv_npu_base + 8); //This is just copied, I dont want to recieve IRQs for this application
	*ack_addr = 0;

	pr_info("riscv_npu interrupt\n");
	return IRQ_HANDLED;
}
