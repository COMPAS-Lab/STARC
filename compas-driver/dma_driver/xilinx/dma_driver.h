/*
 *	@file dma_driver.h
 *  @brief Functions to be exported to application drivers
 *
 *  This file contains the function declarations to be
 *	used by the upper level drivers. They will call functions
 *	from the dma_operations.* files and will not directly 
 *	interact with the Xilinx AXI DMA Hardware.
 *
 *  Revision History
 *	Date		19.03.2019
 *  Author		[ppantode]
 *  Revision    [First draft of the new dma driver]
 */

#ifndef __COMPAS_DMA_DRIVER__H__
#define __COMPAS_DMA_DRIVER__H__

#include <linux/wait.h>

#include "dma_operations.h"

#define HUGE_PAGE_SIZE      (2UL*1024*1024)
#define HUGE_PAGE_MASK      (HUGE_PAGE_SIZE-1) 

extern int dma_device_init(struct pci_dev *, dma_dev_t *, struct dma_mem *, unsigned int, bool);
extern void dma_device_configure(u64, unsigned int, dma_dev_t *, bool, int, int);
extern void dma_device_start(dma_dev_t *, int, bool);
extern void dma_device_cleanup(dma_dev_t *dma_dev);
extern void dma_device_clear_interrupts(struct dmaRegAddrMap *dmaRegisters);
extern int dma_device_transfer_zero_copy(void *addr, unsigned int len, dma_dev_t *dma_dev, int dmaEngine, bool isSync);
extern void dma_device_transfer_m2m(dma_dev_t *, u64, unsigned int, u64, int, void *);
extern void dma_device_irq_handler(dma_dev_t *, int);
extern void dma_device_wait_check(dma_dev_t *, size_t *, size_t *, int *);
extern inline int dma_device_get_head(dma_dev_t *, int);
extern int dma_device_clear_comp_desc(dma_dev_t *, int);
extern dma_dev_t *dma_device_get(struct pci_dev *);
extern void dma_device_check_errors(struct dmaRegAddrMap *dmaRegisters);
extern dma_dev_t *ddev;

#endif /* __COMPAS_DMA_DRIVER_H__ */
