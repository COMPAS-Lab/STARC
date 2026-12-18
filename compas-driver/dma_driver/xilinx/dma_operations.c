/*
 *	@file dma_operations.c
 *  @brief Utility Functions to be used by the DMA driver
 *
 *  This file contains the definitions for the DMA
 *  driver that will directly interact with the Xilinx
 *	AXI DMA Hardware. The functions defined here are only
 *	to be used here and not called by upper level drivers.
 *
 *  Revision History
 *	Date		18.03.2019
 *  Author		[ppantode]
 *  Revision    [First draft of the new dma driver]
 */

#include <linux/printk.h>

#include "dma_operations.h"

unsigned int gDMASizePerDesc = 0x1000;
unsigned int gDMADescCount = 64;


inline unsigned int compute_ceil(unsigned int a, unsigned int b)
{
	if ((a != 0) && (b != 0))
		return (1 + ((a - 1) / b));
	else
		return 0;
}

// Clearing the interrupt. Interrupt bit is RW1C
void baseclearTheInterrupts(struct dmaRegAddrMap *dmaRegisters, int dmaEngine)
{
	if ((dmaEngine == MM2S_ENGINE) && 
		(dmaRegisters->MM2S_DMASR & DMASR_IRQ) == DMASR_IRQ) {
		dmaRegisters->MM2S_DMASR = DMASR_IRQ | dmaRegisters->MM2S_DMASR;
	}

	if ((dmaEngine == S2MM_ENGINE) &&
		(dmaRegisters->S2MM_DMASR & DMASR_IRQ) == DMASR_IRQ) {
		dmaRegisters->S2MM_DMASR = DMASR_IRQ | dmaRegisters->S2MM_DMASR;
	}
}

int init_descriptors(dma_dev_t *dma_dev, struct pci_dev *pdev,
					unsigned int desc_count, unsigned short transfer_len_width)
{
	int i;
	u32 dmaSgLenBit = transfer_len_width;
	size_t desc_ring_size;
	dma_addr_t mm2sNextDesc;
	dma_addr_t s2mmNextDesc;
	struct descriptor *mm2sDescriptors;
	struct descriptor *s2mmDescriptors;

	gDMADescCount = desc_count;
	desc_ring_size = sizeof(struct descriptor) * desc_count;
	//printk(KERN_INFO "desc_count=%u, ring sizee=%u\n", desc_count,desc_ring_size);
	gDMASizePerDesc = (1 << dmaSgLenBit) - 1;
	gDMASizePerDesc = (gDMASizePerDesc >> 6) << 6;

	BUG_ON(sizeof(struct descriptor) != 64);

	// Allocate memory for descriptors
	dma_dev->dev = &pdev->dev;
	dma_dev->mm2sRing.ringVirt =dma_alloc_coherent(&pdev->dev, desc_ring_size, 
					&(dma_dev->mm2sRing.ringPhys), GFP_KERNEL | __GFP_ZERO);
	if (dma_dev->mm2sRing.ringVirt == NULL) {
		pr_err("dma_driver: Failed to allocate memory for MM2S descriptors\n");
		goto err_out_alloc_mm2s_desc;
	}

	dma_dev->s2mmRing.ringVirt = dma_alloc_coherent(&pdev->dev, desc_ring_size,
					&(dma_dev->s2mmRing.ringPhys), GFP_KERNEL | __GFP_ZERO);
	if (dma_dev->s2mmRing.ringVirt == NULL) {
		pr_err("dma_driver: Failed to allocate memory for S2MM descriptors\n");
		goto err_out_alloc_s2mm_desc;
	}

	// init head and tails
	dma_dev->mm2sRing.head = 0;
	dma_dev->mm2sRing.tail = 0;
	dma_dev->mm2sRing.freeCnt = desc_count;
	dma_dev->s2mmRing.head = 0;
	dma_dev->s2mmRing.tail = 0;
	dma_dev->s2mmRing.freeCnt = desc_count;

	// Connect descriptor addresses to be a ring
	mm2sDescriptors = (struct descriptor *)dma_dev->mm2sRing.ringVirt;
	s2mmDescriptors = (struct descriptor *)dma_dev->s2mmRing.ringVirt;

	mm2sNextDesc = dma_dev->mm2sRing.ringPhys;
	s2mmNextDesc = dma_dev->s2mmRing.ringPhys;

	for (i = 0; i < desc_count; i++) {
		if (i < desc_count - 1) {
			mm2sNextDesc += sizeof(struct descriptor);
			s2mmNextDesc += sizeof(struct descriptor);
		} else {
			mm2sNextDesc = dma_dev->mm2sRing.ringPhys;
			s2mmNextDesc = dma_dev->s2mmRing.ringPhys;
		}
		mm2sDescriptors[i].nextDesc = mm2sNextDesc;
		mm2sDescriptors[i].nextDescMSB = mm2sNextDesc >> 32;
		s2mmDescriptors[i].nextDesc = s2mmNextDesc;
		s2mmDescriptors[i].nextDescMSB = s2mmNextDesc >> 32;
	}

	// check DMA software structure addresses
	//pr_info("mm2sring %p s2mmring %p\n",
	//		&dma_dev->mm2sRing, &dma_dev->s2mmRing);
	//pr_info("mm2sringPhy %llx s2mmringPhy %llx\n",
	//		dma_dev->mm2sRing.ringPhys, dma_dev->s2mmRing.ringPhys);

	return 0;

err_out_alloc_s2mm_desc:
	dma_free_coherent(&pdev->dev, desc_ring_size, dma_dev->mm2sRing.ringVirt,
												  dma_dev->mm2sRing.ringPhys);
err_out_alloc_mm2s_desc:
	return -1;
}

int init_registers(struct pci_dev *pdev, dma_dev_t *dma_dev, struct dma_mem *dma_info, bool use_cyclic)
{
	int timeout = 0;
	struct dmaRegAddrMap *dmaRegisters;

	dma_dev->dmaRegs = ioremap(pci_resource_start(pdev, dma_info->bar)
									+ dma_info->offset, dma_info->len);

	dmaRegisters = dma_dev->dmaRegs;


	if (use_cyclic) {
		iowrite32((u32)DMACR_CYCLICBD | dmaRegisters->MM2S_DMACR,
				(void *)&dmaRegisters->MM2S_DMACR);
		iowrite32((u32)DMACR_CYCLICBD | dmaRegisters->S2MM_DMACR,
				(void *)&dmaRegisters->S2MM_DMACR);
	}

	// Init hardware current descriptors and next descriptors
	iowrite32((u32)(dma_dev->mm2sRing.ringPhys),
			(void *)&dmaRegisters->MM2S_CURDESC);
	iowrite32((u32)(dma_dev->mm2sRing.ringPhys >> 32),
			(void *)&dmaRegisters->MM2S_CURDESC_MSB);
	iowrite32((u32)(dma_dev->mm2sRing.ringPhys),
			(void *)&dmaRegisters->MM2S_TAILDESC);
	iowrite32((u32)(dma_dev->mm2sRing.ringPhys >> 32),
			(void *)&dmaRegisters->MM2S_TAILDESC_MSB);

	iowrite32((u32)(dma_dev->s2mmRing.ringPhys),
			(void *)&dmaRegisters->S2MM_CURDESC);
	iowrite32((u32)(dma_dev->s2mmRing.ringPhys >> 32),
			(void *)&dmaRegisters->S2MM_CURDESC_MSB);
	iowrite32((u32)(dma_dev->s2mmRing.ringPhys),
			(void *)&dmaRegisters->S2MM_TAILDESC);
	iowrite32((u32)(dma_dev->s2mmRing.ringPhys >> 32),
			(void *)&dmaRegisters->S2MM_TAILDESC_MSB);

	// TODO: HACK. Add a different flag.
	if (use_cyclic)
	iowrite32((u32)DMACR_IRQ_EN | dmaRegisters->MM2S_DMACR,
			(void *)&dmaRegisters->MM2S_DMACR);

	iowrite32((u32)DMACR_IRQ_EN | dmaRegisters->S2MM_DMACR,
			(void *)&dmaRegisters->S2MM_DMACR);

	// Enable interrupt on errors.
	iowrite32((u32)DMACR_ERR_IRQ_EN | dmaRegisters->S2MM_DMACR,
			(void *)&dmaRegisters->S2MM_DMACR);

	// Start hardware DMA engines
	iowrite32((u32)DMACR_RUN | dmaRegisters->MM2S_DMACR,
			(void *)&dmaRegisters->MM2S_DMACR);
	iowrite32((u32)DMACR_RUN | dmaRegisters->S2MM_DMACR,
			(void *)&dmaRegisters->S2MM_DMACR);

	// Wait for DMA ready
	timeout = 0;
	while ((ioread32((void *)&dmaRegisters->MM2S_DMASR) & DMASR_HALT) ||
		 (ioread32((void *)&dmaRegisters->S2MM_DMASR) & DMASR_HALT)) {
		udelay(100);
		timeout++;
		if (timeout > DMA_INIT_TIMEOUT) {
		printk(KERN_ERR "fpga: Failed to start DMA\n");
		printk(KERN_ERR "fpga: mm2s DMASR: %x, 0x%p\n",
				ioread32((void *)&dmaRegisters->MM2S_DMASR),
				&dmaRegisters->MM2S_DMASR);
		printk(KERN_ERR "fpga: s2mm DMASR: %x, 0x%p\n",
				ioread32((void *)&dmaRegisters->S2MM_DMASR),
				&dmaRegisters->S2MM_DMASR);
		goto err_out_dma_hw_timeout;
		}
	}
/*
	printk(KERN_ERR "fpga: mm2s CR & SR: %x, %x\n",
		 ioread32((void *)&dmaRegisters->MM2S_DMACR),
		 ioread32((void *)&dmaRegisters->MM2S_DMASR));
	printk(KERN_ERR "fpga: s2mm CR & SR: %x, %x\n",
		 ioread32((void *)&dmaRegisters->S2MM_DMACR),
		 ioread32((void *)&dmaRegisters->S2MM_DMASR));

	printk(KERN_INFO "mm2s ringPhy:%llx mm2s currentDesc:%x%x\n",
		 dma_dev->mm2sRing.ringPhys,
		 ioread32((void *)&dmaRegisters->MM2S_CURDESC_MSB),
		 ioread32((void *)&dmaRegisters->MM2S_CURDESC));
	printk(KERN_INFO "s2mm ringPhy:%llx s2mm currentDesc:%x%x\n",
		 dma_dev->s2mmRing.ringPhys,
		 ioread32((void *)&dmaRegisters->S2MM_CURDESC_MSB),
		 ioread32((void *)&dmaRegisters->S2MM_CURDESC));
*/
	return 0;

err_out_dma_hw_timeout:
	return -1;
}

void configureDMA(u64 Address, unsigned int len, dma_dev_t *dma_dev,
			  bool isWaitComplete, int dmaEngine, int flag)
{

	struct ringBuffer *Ring;
	unsigned int lastDescInCurrTran, data_align = 64;
	unsigned int numBytesTransferring, numBytesTransferred;
	unsigned int numDescRequired;
	unsigned int j;

	if (dmaEngine == MM2S_ENGINE){
		Ring = &(dma_dev->mm2sRing); //this is the problem!
	}
	else if (dmaEngine == S2MM_ENGINE){
		Ring = &(dma_dev->s2mmRing);
	}
	else
		BUG();

	if (len <= 0 /*&& len % data_align != 0*/ ) {
		pr_err("Wrong DMA transfer length! Length must > 0 and aligned \n");
		return;
	}

	numBytesTransferring = 0;
	numBytesTransferred = 0;

	// TODO: here another locking mechanism is needed to detect if
	// DMA is occupied by another process (maybe spinlock?)
	numDescRequired = compute_ceil(len, gDMASizePerDesc);
	numDescRequired = min(numDescRequired, gDMADescCount);

	/*printk("Start of %d DMA transaction, numDescReq: %d, "
					"total length: %d\n",
		dmaEngine, numDescRequired, len);
*/

	// check DMA complete status and recycle rings
	// TODO: Change Name of flag
	if (
		(numDescRequired > Ring->freeCnt) || isWaitComplete)
	baseRecycleRings(Ring);

	// when we need only part of descriptors to finish all transfers
	if (numDescRequired <= Ring->freeCnt) {

		for (j = 0; j < numDescRequired; j++) {
			if (j == (numDescRequired - 1))
				numBytesTransferring = len - numBytesTransferred;
			else
				numBytesTransferring = gDMASizePerDesc;

			// update ring buffer
			if (flag & (TX_EOF | TX_SOF)) {
				if((flag & TX_SOF) && j == 0) {
					Ring->ringVirt[Ring->tail].control.sof = 1;
					//printk(KERN_INFO "Setting the start************* %d %d\n", Ring->tail, Ring->head);
				}
				else
					Ring->ringVirt[Ring->tail].control.sof = 0;
				if((flag & TX_EOF) && j == (numDescRequired - 1)) {
					Ring->ringVirt[Ring->tail].control.eof = 1;
					//printk(KERN_INFO "Setting the end ############## %d %d\n", Ring->tail, Ring->head) ;
				}
				else
					Ring->ringVirt[Ring->tail].control.eof = 0;
			}
			
		    Ring->ringVirt[Ring->tail].control.bufferLength = numBytesTransferring;
			Ring->ringVirt[Ring->tail].bufferAddress = Address;
			Ring->ringVirt[Ring->tail].bufferAddressMSB = Address >> 32;
			
			Ring->freeCnt--;
			Ring->tail = (Ring->tail + 1) % gDMADescCount;
			Address += numBytesTransferring;
			numBytesTransferred += numBytesTransferring;
		}
	  // when we need more descriptors than we have:
	} else {
	 	printk(KERN_ERR "DMA %d transfer requires more "
		"descriptors than allocated!\n", dmaEngine);
		return;
	}

	if (Ring->tail == 0)
	  lastDescInCurrTran = gDMADescCount - 1;
	else
	  lastDescInCurrTran = Ring->tail - 1;

	Ring->isWaitingIntr = true;
	
	//update hardware tail
	Ring->tailPhyAddr = Ring->ringPhys +
	(sizeof(struct descriptor) * lastDescInCurrTran);
}

//TODO: add dmaEngine, return transferedBytes
void baseRecycleRings(struct ringBuffer *ring)
{
	unsigned int pendingCnt;
	unsigned int timeout;
	size_t transferedBytes = 0;
	

	pendingCnt = gDMADescCount - ring->freeCnt;

	if (pendingCnt == 0) {
		//printk(KERN_INFO "No need to recycle descriptors");
		return;
	}
	if (pendingCnt < 0)
		BUG();
	//printk(KERN_INFO "Recycling descriptors-free:%d, pending:%d\n",
	//	   ring->freeCnt, pendingCnt);

	timeout = 0;
	while (pendingCnt != 0) {
		if ((ring->ringVirt[ring->head].status.complete) == 1) {
			ring->ringVirt[ring->head].status.complete = 0;
			transferedBytes += ring->ringVirt[ring->head].status.transferedBytes;
			ring->head = (ring->head + 1) % gDMADescCount;
			ring->freeCnt += 1;
			pendingCnt--;
			continue;
		}

		udelay(50);
		timeout++;
		if (timeout > (gDMADescCount * 2)) {
			printk(KERN_INFO
				"Recycle time out! head %d's control: %8x, status: %8x\n",
				ring->head, *(u32 *)&(ring->ringVirt[ring->head].control),
				*(u32 *)&(ring->ringVirt[ring->head].status));
			break;
		}
	}
	//printk(KERN_INFO "Pending descriptors recycled.\n");
}

//TODO Integrate it with baseRecycleRings
int dma_wait_check(struct ringBuffer *ring, int dmaEngine)
{
	int rx_eof = 1, i;
	size_t transferred_bytes = 0;
	unsigned int number_of_pending;
	struct descriptor *descriptors;

	number_of_pending = gDMADescCount - ring->freeCnt;
	descriptors = (struct descriptor*) ring->ringVirt;

	printk(KERN_INFO "fpga: In dma_wait_check Number of pending desc - %u\n", number_of_pending);
	for (i=0;i<number_of_pending;i++) {

		if(descriptors[ring->head].status.complete) {
			descriptors[ring->head].status.complete = 0;
			transferred_bytes += descriptors[ring->head].status.transferedBytes;
			ring->freeCnt++;
			if (dmaEngine == S2MM_ENGINE) {
				if (descriptors[ring->head].status.eof) {
					rx_eof = -1;
					ring->head = (ring->head + 1) % gDMADescCount;
					break;
				}
			}
			ring->head = (ring->head + 1) % gDMADescCount;
		}
		else {
			printk(KERN_INFO "Base: In dma_wait_check status not yet complete - %d\n", ring->head);
			break;
		}
	}

	return (transferred_bytes * rx_eof);
}

// Return -1 if complete bit if head descriptor is 0,
// else go around the ring buffer until complete=0 is
// encountered.Return the index where complete bit is 0.
int clear_comp_desc(struct ringBuffer *ring)
{
	struct descriptor *descriptors;
	descriptors = (struct descriptor*) ring->ringVirt;
	debug(KERN_INFO "fpga: In clear_comp_desc\n");
	if (!descriptors[ring->head].status.complete) {
            return -1; // empty
	}
	while (descriptors[ring->head].status.complete) {
		descriptors[ring->head].status.complete = 0;
		ring->freeCnt++;
		ring->head  = (ring->head + 1) % gDMADescCount;
	}
	return ring->head;
}

void start_dma(dma_dev_t *dma_dev, int dmaEngine, bool isSync)
{
	dma_addr_t tailPhyAddr;
	struct dmaRegAddrMap *dmaRegisters = dma_dev->dmaRegs;
	
	if (dmaEngine == MM2S_ENGINE) {
		dma_dev->mm2sRing.isWaitingIntr = true;

		tailPhyAddr = dma_dev->mm2sRing.tailPhyAddr;
		iowrite32((u32)(tailPhyAddr),
					(void *)&dmaRegisters->MM2S_TAILDESC);
		iowrite32((u32)(tailPhyAddr >> 32),
					(void *)&dmaRegisters->MM2S_TAILDESC_MSB);
					
		/*printk(KERN_ERR "fpga: mm2s CR & SR: %x, %x\n",
		 ioread32((void *)&dmaRegisters->MM2S_DMACR),
		 ioread32((void *)&dmaRegisters->MM2S_DMASR));
		printk(KERN_ERR "fpga: s2mm CR & SR: %x, %x\n",
		 ioread32((void *)&dmaRegisters->S2MM_DMACR),
		 ioread32((void *)&dmaRegisters->S2MM_DMASR));
			*/		
					
		if (isSync)
			wait_event_interruptible(dma_dev->mm2sIntrWaitQueue,
							!(dma_dev->mm2sRing.isWaitingIntr));
	}
	else if (dmaEngine == S2MM_ENGINE) {
		
		//printk(KERN_INFO "we have started the s2mm dma\n");
		
		dma_dev->s2mmRing.isWaitingIntr = true;
                debug(KERN_INFO "tail=%llu\n", dma_dev->s2mmRing.tailPhyAddr);
		tailPhyAddr = dma_dev->s2mmRing.tailPhyAddr;
		iowrite32((u32)(tailPhyAddr),
				(void *)&dmaRegisters->S2MM_TAILDESC);
		iowrite32((u32)(tailPhyAddr >> 32),
				(void *)&dmaRegisters->S2MM_TAILDESC_MSB);
				
		/*printk(KERN_INFO "we are waiting on the s2mm dma\n");
		
		printk(KERN_ERR "fpga: mm2s CR & SR: %x, %x\n",
		 ioread32((void *)&dmaRegisters->MM2S_DMACR),
		 ioread32((void *)&dmaRegisters->MM2S_DMASR));
		printk(KERN_ERR "fpga: s2mm CR & SR: %x, %x\n",
		 ioread32((void *)&dmaRegisters->S2MM_DMACR),
		 ioread32((void *)&dmaRegisters->S2MM_DMASR));
		*/
		
		if (isSync)
			wait_event_interruptible(dma_dev->s2mmIntrWaitQueue,
							!(dma_dev->s2mmRing.isWaitingIntr));
	}
	else
		BUG();
}
