/*
 *	@file dma_operations.h
 *  @brief Utility Functions to be used by the DMA driver
 *
 *  This file contains the declarations for the DMA
 *  driver that will directly interact with the Xilinx
 *	AXI DMA Hardware. The functions declared here and 
 *  defined in .c are only to be used here and not called
 *	by any upper level drivers.
 *
 *  Revision History
 *	Date		18.03.2019
 *  Author		[ppantode]
 *  Revision    [First draft of the new dma driver]
 */

#ifndef __COMPAS_DMA_OPERATIONS__H__
#define __COMPAS_DMA_OPERATIONS__H__

#include <linux/types.h>
#include <linux/dma-mapping.h>
#include <linux/pci.h>
#include <linux/errno.h>
#include <linux/delay.h>
#include <linux/wait.h>
#include <linux/sched.h>
#include <linux/version.h>

#include "base_driver.h"

typedef volatile u32    reg_t;
/*
 * Macros defined for DMA Control Registers
 */
#define DMACR_RUN 				0x1
#define DMACR_RESET 			0x4
#define DMACR_KEYHOLE 			0x8
#define DMACR_CYCLICBD 			0x10
#define DMACR_IRQ_EN 			0x1000
#define DMACR_DLY_IRQ_EN 		0x2000
#define DMACR_ERR_IRQ_EN 		0x4000
#define DMACR_IRQ_DELAY_TIME 	0x3f0000

/*
 * Macros defined for DMA Status Registers
 */
#define DMASR_HALT 			0x1
#define DMASR_IDLE 			0x2
#define DMASR_SG_ENABLE 	0x8
#define DMASR_INT_ERR 		0x10
#define DMASR_SLV_ERR 		0x20
#define DMASR_DEC_ERR 		0x80
#define DMASR_SGINT_ERR 	0x100
#define DMASR_SGSLV_ERR 	0x200
#define DMASR_SGDEC_ERR 	0x400
#define DMASR_IRQ 			0x1000
#define DMASR_DLY_IRQ 		0x2000
#define DMASR_ERR_IRQ 		0x4000

/*
 * Macros to be used by the application driver
 * to tell the dma_driver which direction to use
 * TODO: Should I use DMA Direction?
 */
#define MM2S_ENGINE 0
#define S2MM_ENGINE 1

#define DMA_INIT_TIMEOUT (0x10)

// align the transferred data to this amount(unit is byte)
// This restriction is from Xilinx AXI DMA without 
// "allow unaligned transfer" config. The data needs to be
// aligned to the datawidth of DMA's AXI stream channel. 
//#define DATA_ALIGNMENT 64

#define INTR_WAIT_TIMEOUT 		0x1

#define TX_SOF		0x1
#define TX_EOF		0x2
#define SYNC_CALL   true
#define AYNC_CALL   false

/*
 *	@bufferLength: Indicates the size in bytes of the transfer buffer
 *	@eof: Flag indicating the last buffer to be processed.
 *	@sof: Flag indicating the first buffer to be processed.
 */
struct descControl {
	u32 bufferLength: 26;
	u32 eof			:  1;
	u32 sof 		:  1;
	u32 reserved1 	:  4;
} __attribute__((__packed__));

/*
 *	@transferedBytes: Indicates the size in bytes of the actual data 
 *	    transferred for this descriptor
 *	@dmaIntErr:  This error can occur if a 0 length bytes 
 *	    to transfer is fed to the AXI DataMover
 *	@dmaSlvErr: This error occurs if the slave read
 *	    from the Memory Map interface issues a Slave Error
 *	@dmaDecErr: This error occurs if the Descriptor
 *	    Buffer Address points to an invalid address.
 *	@complete: This indicates to the software that the 
 *	    DMA Engine has completed the transfer.
 */
struct descStatus {
  u32 transferedBytes: 26;
  u32 eof		 	 :	1;
  u32 sof			 :  1;
  u32 dmaIntErr 	 : 	1;
  u32 dmaSlvErr 	 : 	1;
  u32 dmaDecErr 	 : 	1;
  u32 complete 		 : 	1;
} __attribute__((__packed__));

struct descriptor {
	u32 nextDesc;
	u32 nextDescMSB;
	u32 bufferAddress;
	u32 bufferAddressMSB;
	u32 reserved1;
	u32 reserved2;
	struct descControl control;
	struct descStatus status;
	u32 app0;
	u32 app1;
	u32 app2;
	u32 app3;
	u32 app4;
	u32 reserverd3[3];
};

struct dmaRegAddrMap {
	reg_t MM2S_DMACR;
	reg_t MM2S_DMASR;
	reg_t MM2S_CURDESC;
	reg_t MM2S_CURDESC_MSB;
	reg_t MM2S_TAILDESC;
	reg_t MM2S_TAILDESC_MSB;
	reg_t reserved[5];
	reg_t SG_CTL;
	reg_t S2MM_DMACR;
	reg_t S2MM_DMASR;
	reg_t S2MM_CURDESC;
	reg_t S2MM_CURDESC_MSB;
	reg_t S2MM_TAILDESC;
	reg_t S2MM_TAILDESC_MSB;
};

struct ringBuffer {
	struct descriptor *ringVirt;
	dma_addr_t ringPhys;
	unsigned int head;
	unsigned int tail;
	unsigned int freeCnt;
	dma_addr_t tailPhyAddr;
	bool isWaitingIntr;
};

struct dma_mem{
	int bar;
	unsigned long offset;
	unsigned long len;
	unsigned short transfer_len_width;
    unsigned short s2mm_irq;
    unsigned short s2mm_irq_en;
    unsigned short mm2s_irq;
    unsigned short mm2s_irq_en;
};

typedef struct {
    struct dma_mem dma_info;
	struct dmaRegAddrMap *dmaRegs;
	struct ringBuffer mm2sRing;
	wait_queue_head_t mm2sIntrWaitQueue;
	struct ringBuffer s2mmRing;
	wait_queue_head_t s2mmIntrWaitQueue;
	struct device *dev;
}dma_dev_t;

inline unsigned int compute_ceil(unsigned int a, unsigned int b);

// Function Prototypes
void baseRecycleRings(struct ringBuffer *);
void baseclearTheInterrupts(struct dmaRegAddrMap*, int);
int dma_wait_check(struct ringBuffer *, int);
int clear_comp_desc(struct ringBuffer *ring);
int init_descriptors(dma_dev_t *, struct pci_dev *, unsigned int, unsigned short);
int init_registers(struct pci_dev*, dma_dev_t *, struct dma_mem *, bool);
void configureDMA(u64, unsigned int, dma_dev_t *, bool, int, int);
void start_dma(dma_dev_t *, int, bool);

#if 0
#define debug(f, ...) printk(KERN_INFO f, ##__VA_ARGS__)
#else
#define debug(f, ...)
#endif
#endif /* __COMPAS_DMA_OPERATIONS__H__ */
