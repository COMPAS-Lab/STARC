/*
 *	@file dma_driver.c
 *  @brief Functions to be exported to application drivers
 *
 *  This file contains the function definitions to be
 *	used by the upper level drivers. They will call functions
 *	from the dma_operations.* files and will not directly
 *	interact with the Xilinx AXI DMA Hardware.
 *
 *  Revision History
 *	Date		19.03.2019
 *  Author		[ppantode]
 *  Revision    [First draft of the new dna driver]
 */

#include <linux/module.h>
#include <linux/errno.h>
#include <linux/printk.h>
#include <linux/slab.h>
#include <linux/hugetlb.h>

#include "dma_driver.h"
#include "dma_operations.h"

dma_dev_t *ddev;
EXPORT_SYMBOL(ddev);

/*
 * extern variables
 * Number of DMA descriptors
 */
extern unsigned int gDMADescCount;
extern unsigned int gDMASizePerDesc;


//Huge page functions
int pmd_huge(pmd_t pmd)
{
	return !pmd_none(pmd) &&
		(pmd_val(pmd) & (_PAGE_PRESENT|_PAGE_PSE)) != _PAGE_PRESENT;
}

int pud_huge(pud_t pud)
{
	return !!(pud_val(pud) & _PAGE_PSE);
}

dma_addr_t translate_from_virt_to_phys(unsigned long addr)
{
	pgd_t *pgd;
	#if LINUX_VERSION_CODE >= KERNEL_VERSION(4, 15, 0)
	p4d_t *p4d;
	#endif
	pud_t *pud;
	pmd_t *pmd;
	struct vm_area_struct *vma = find_vma(current->mm,addr);

	//printk(KERN_INFO "fpga: temp - walking the page tables\n");
	if(!(vma->vm_flags & VM_HUGETLB)){
		printk(KERN_ERR "fpga: translate a non-hugepage address\n");
		return 0;
	}

	//printk(KERN_INFO "fpga: translate virt addr: 0x%lx\n",addr);
	pgd = pgd_offset(current->mm,addr);
	if(!pgd_none(*pgd) && !pgd_bad(*pgd)){
		#if LINUX_VERSION_CODE >= KERNEL_VERSION(4, 15, 0)
		p4d = p4d_offset(pgd, addr);
		if (!p4d_none(*p4d) && !p4d_bad(*p4d)){
			pud = pud_offset(p4d,addr);
		#else
			pud = pud_offset(pgd,addr);
		#endif
			if(pud_huge(*pud)){
				printk(KERN_INFO "fpga: translate: virt: 0x%lx, phys: 0x%llx\n",addr,(dma_addr_t)(pud_val(*pud) & PAGE_MASK & PHYSICAL_PAGE_MASK));
				return (dma_addr_t)(pud_val(*pud) & PAGE_MASK & PHYSICAL_PAGE_MASK);
			}
			if(!pud_bad(*pud)){
				pmd = pmd_offset(pud,addr);
				if(pmd_huge(*pmd)){
					printk(KERN_INFO "fpga: translate: virt: 0x%lx, phys: 0x%llx\n",addr,(dma_addr_t)(pmd_val(*pmd) & PAGE_MASK & PHYSICAL_PAGE_MASK));
					return (dma_addr_t)(pmd_val(*pmd) & PAGE_MASK & PHYSICAL_PAGE_MASK);
				}
				else{
					printk(KERN_ERR "fpga: Failed to translate this hugepage address\n");
				}
			}
		#if LINUX_VERSION_CODE >= KERNEL_VERSION(4, 15, 0)
		}
		#endif
	}
	printk(KERN_ERR "fpga: Failed to translate this hugepage address\n");
	return 0;
}

int dma_device_init(struct pci_dev *pdev, dma_dev_t *dma_dev,
					 struct dma_mem *dma_info, unsigned int desc_count, bool use_cyclic)
{
	int err;

	if (init_descriptors(dma_dev, pdev, desc_count, dma_info->transfer_len_width) != 0) {
		pr_err("dma_driver: init fail!");
		err = -EFAULT;
		goto err_out_dma_init_fail;
	}

	if (init_registers(pdev, dma_dev, dma_info, use_cyclic) != 0) {
		pr_err("dma_driver: init fail!");
		err = -EFAULT;
		goto err_out_dma_init_fail;
	}

	pr_info("dma_driver: init dma is done\n");

	// initialize the queues
	init_waitqueue_head(&dma_dev->mm2sIntrWaitQueue);
	init_waitqueue_head(&dma_dev->s2mmIntrWaitQueue);

	return 0;

err_out_dma_init_fail:
	return err;
}
EXPORT_SYMBOL(dma_device_init);

void dma_device_wait_check(dma_dev_t *dma_dev, size_t *tx_len,
							size_t *rx_len, int *rx_eof)
{
	int ret;
	struct ringBuffer *Ring;
	
	Ring = &(dma_dev->mm2sRing);
	ret = dma_wait_check(Ring, MM2S_ENGINE);
	*tx_len = (size_t)ret;

	Ring = &(dma_dev->s2mmRing);
	*rx_eof = 0;
	ret = dma_wait_check(Ring, S2MM_ENGINE);
	if (ret < 0) {
		*rx_eof = 1;
		ret *= (-1);
	}
	*rx_len = (size_t)ret;
}
EXPORT_SYMBOL(dma_device_wait_check);

void dma_device_configure(u64 Address, unsigned int len, dma_dev_t *dma_dev,
		  bool isSync, int dmaEngine, int flag)
{
	unsigned int numTransactions, i;
	unsigned int bufferSize = gDMASizePerDesc * gDMADescCount;
	unsigned int transferringBytes = 0, transferredBytes = 0;

	if (len > bufferSize) {
		printk(KERN_INFO "DMA %d transfer requires more descriptors than "
						"allocated.\n", dmaEngine);
	}

	numTransactions = compute_ceil(len, bufferSize);

	if (numTransactions != 1) {
		for (i = 0; i < numTransactions; i++) {
			if (i == numTransactions - 1)
				transferringBytes = len - transferredBytes;
			else
				transferringBytes = bufferSize;

			printk(KERN_INFO "DMA %d transfer: transferring %d bytes\n",
					dmaEngine, transferringBytes);

			configureDMA(Address + transferredBytes, transferringBytes,
					dma_dev, isSync, dmaEngine, flag);
			/*
			 * For the last transaction, the upper level will
			 * call dma_device_start() after this func returns
			 */
			if (i != numTransactions-1)
				start_dma(dma_dev, dmaEngine, isSync);
			transferredBytes += transferringBytes;
		}

		if (transferredBytes == len)
			printk(KERN_INFO "DMA %d transfer success!\n", dmaEngine);
	} else {
		configureDMA(Address, len, dma_dev, isSync, dmaEngine, flag);
	}
}
EXPORT_SYMBOL(dma_device_configure);

//@isSync: Whether to wait for interrupt or not
void dma_device_start(dma_dev_t *dma_dev, int dmaEngine, bool isSync)
{
	start_dma(dma_dev, dmaEngine, isSync);
}
EXPORT_SYMBOL(dma_device_start);

//zero-copy
int dma_device_transfer_zero_copy(void *addr, unsigned int len, dma_dev_t *dma_dev, 
		  int dmaEngine, bool isSync)
{
	int i;
	unsigned int transfer_bytes;
	unsigned int transferred_bytes;
	// a transaction here means transfer a chunk of data which is <= a huge page size
	unsigned int number_of_transactions;
	unsigned int offset;
	int desc_flag = 0;
	bool sync = false;
	dma_addr_t addr_phys;

	//zero copy MM2S
	if (dmaEngine == MM2S_ENGINE) {
		printk(KERN_INFO "dma_driver: MM2S zero copy start! addr %p, len %d\n",addr, len);
		desc_flag = 0;
		transfer_bytes = 0;
		transferred_bytes = 0;
		//Unaligned address
		offset = ((unsigned long)addr) & HUGE_PAGE_MASK;
		if(offset) {
			//Set descriptor SOF and EOF flags
			transfer_bytes = min((unsigned int)(HUGE_PAGE_SIZE - offset), len);
			desc_flag = (transfer_bytes == len) ? (TX_SOF | TX_EOF) : TX_SOF;
			sync = (transfer_bytes == len) ? isSync : false;
			
			addr_phys = translate_from_virt_to_phys((unsigned long)addr) + offset;
			if(addr_phys == 0) {
				printk(KERN_ERR "dma_driver: Error! Failed to translate virtual address.\n");
				return transferred_bytes;
			}
			printk(KERN_INFO "dma_driver: zero copy 1st DMA done < 2MB for addr - %llu length - %d\n", 
			                addr_phys, transfer_bytes);
			dma_device_configure(addr_phys, transfer_bytes, dma_dev, false, MM2S_ENGINE, desc_flag);
			dma_device_start(dma_dev, MM2S_ENGINE, sync);
			transferred_bytes += transfer_bytes;
		}
		//Aligned address
		number_of_transactions = compute_ceil(len - transferred_bytes, (unsigned int)(HUGE_PAGE_SIZE));
		for(i = 0; i < number_of_transactions; i++) {
			sync = false;
			if(i == 0) {
				if((desc_flag & TX_SOF) == 0) {
					desc_flag = TX_SOF;
					printk(KERN_INFO "dma_driver: aligned transfer, SOF set. #Transactions: %d\n", number_of_transactions);
				}
			} else {
				desc_flag = 0;
      		}
			if(i == number_of_transactions - 1) {
				desc_flag = desc_flag | TX_EOF;
				sync = isSync;
				printk(KERN_INFO "dma_driver: aligned transfer, EOF set, sync is %d.\n", sync);
			}
			transfer_bytes = min(len - transferred_bytes, (unsigned int)(HUGE_PAGE_SIZE));
			addr_phys = translate_from_virt_to_phys((unsigned long)(addr + transferred_bytes));
			if(addr_phys == 0) {
				printk(KERN_ERR "dma_driver: Error! Failed to translate virtual address.\n");
				return transferred_bytes;
			}
			printk(KERN_INFO "dma_driver: MM2S DMA called in loop for addr - %llu length - %d, iter - %d\n", 
         			 addr_phys, transfer_bytes, i);
			dma_device_configure(addr_phys, transfer_bytes, dma_dev, false, MM2S_ENGINE, desc_flag);
			dma_device_start(dma_dev, MM2S_ENGINE, sync);
			transferred_bytes += transfer_bytes;
		}
	//zero copy S2MM
	} else if (dmaEngine == S2MM_ENGINE) {
		//SOF and EOF is only applicable for S2MM in Micro mode,
		// ignore it here.
		desc_flag = 0;
		transfer_bytes = 0;
		transferred_bytes = 0;
		//rx does not support Unaligned address
		offset = ((unsigned long)addr) & HUGE_PAGE_MASK;
		if(offset) {
			transfer_bytes = min((unsigned int)(HUGE_PAGE_SIZE - offset), len);
			sync = (transfer_bytes == len) ? isSync : false;
			addr_phys = translate_from_virt_to_phys((unsigned long)addr) + offset;
			if(addr_phys == 0) {
				printk(KERN_ERR "dma_driver: Error! Failed to translate virtual address.\n");
				return transferred_bytes;
			}
			dma_device_configure(addr_phys, transfer_bytes, dma_dev, false, S2MM_ENGINE, desc_flag);
			dma_device_start(dma_dev, S2MM_ENGINE, sync);
			transferred_bytes += transfer_bytes;
		}
		number_of_transactions = compute_ceil(len - transferred_bytes, HUGE_PAGE_SIZE);
		for(i = 0; i < number_of_transactions; i++) {
			sync = (i == number_of_transactions - 1) ? isSync : false;
			transfer_bytes = min(len - transferred_bytes, (unsigned int)(HUGE_PAGE_SIZE));
			addr_phys = translate_from_virt_to_phys((unsigned long)(addr + transferred_bytes));
			if(addr_phys == 0) {
				printk(KERN_ERR "dma_driver: Error! Failed to translate virtual address.\n");
				return transferred_bytes;
			}
			dma_device_configure(addr_phys, transfer_bytes, dma_dev, false, S2MM_ENGINE, desc_flag);
			dma_device_start(dma_dev, S2MM_ENGINE, sync);
			transferred_bytes += transfer_bytes;
		}
	}

	return transferred_bytes;
}
EXPORT_SYMBOL(dma_device_transfer_zero_copy);

void dma_device_transfer_m2m(dma_dev_t *dma_dev, u64 srcAddress, unsigned int len,
					u64 destAddress, int flag, void *virt_addr)
{
	// A "transaction": using several or all descriptors to finish data transfer
	unsigned int numTransactions;
	// "buffer size": size of buffer for all descriptors
	unsigned int bufferSize;
	unsigned int transferringBytes = 0, transferredBytes = 0, i;

	bufferSize = gDMASizePerDesc * gDMADescCount;

	if (len > bufferSize) {
		printk(KERN_INFO "DMA Loop transfer requires more descriptors than "
						"allocated. Consider allocating more descriptors\n");

		numTransactions = compute_ceil(len, bufferSize);
		for (i = 0; i < numTransactions; i++) {
			if (i == numTransactions - 1) {
				transferringBytes = len - transferredBytes;
			} else {
				transferringBytes = bufferSize;
			}

			printk(KERN_INFO "DMA Loop transfer: transferring %d bytes\n",
					transferringBytes);

			dma_device_configure( srcAddress + transferredBytes, transferringBytes,
				dma_dev, true, MM2S_ENGINE, flag);

			dma_device_start(dma_dev, MM2S_ENGINE, false);
			
			dma_device_configure( destAddress + transferredBytes, transferringBytes,
				dma_dev, true, S2MM_ENGINE, flag);

			dma_device_start(dma_dev, S2MM_ENGINE, true);

			transferredBytes += transferringBytes;
		}

		if (transferredBytes == len)
		printk(KERN_INFO "DMA loop transfer success!\n");
	} else {
		dma_device_configure( srcAddress, len,
			dma_dev, true, MM2S_ENGINE, flag);

		dma_device_start(dma_dev, MM2S_ENGINE, false);
		
		//printk(KERN_INFO "DMA MM2S_ENGINE done!\n");
		
		dma_device_configure( destAddress, len,
			dma_dev, true, S2MM_ENGINE, flag);
			
		//printk(KERN_INFO "DMA S2MM_ENGINE pre-launch!\n");
		
		dma_device_start(dma_dev, S2MM_ENGINE, true);
		
		//printk(KERN_INFO "DMA S2MM_ENGINE began!\n");

	}
}
EXPORT_SYMBOL(dma_device_transfer_m2m);

void dma_device_cleanup(dma_dev_t *dmaDev)
{
	struct dmaRegAddrMap *dmaRegisters;
	unsigned int timeout = 0;

	if (dmaDev == NULL)
		return;
	dmaRegisters = dmaDev->dmaRegs;

  // Software structure cleanup
  // Free descriptor rings
	if (dmaDev->s2mmRing.ringVirt != NULL) {
		dma_free_coherent(dmaDev->dev, sizeof(struct descriptor) * gDMADescCount,
						dmaDev->s2mmRing.ringVirt, dmaDev->s2mmRing.ringPhys);
	}
	if (dmaDev->mm2sRing.ringVirt != NULL) {
		dma_free_coherent(dmaDev->dev, sizeof(struct descriptor) * gDMADescCount,
						dmaDev->mm2sRing.ringVirt, dmaDev->mm2sRing.ringPhys);
	}

  //clear_interrupts(dmaRegisters);

  // Hardware cleanup
  /*iowrite32(ioread32((void *)&dmaRegisters->MM2S_DMACR) & (~DMACR_IRQ_EN),
			(void *)&dmaRegisters->MM2S_DMACR);
  iowrite32(ioread32((void *)&dmaRegisters->MM2S_DMACR) & (~DMACR_ERR_IRQ_EN),
			(void *)&dmaRegisters->MM2S_DMACR);
  iowrite32(ioread32((void *)&dmaRegisters->S2MM_DMACR) & (~DMACR_IRQ_EN),
			(void *)&dmaRegisters->S2MM_DMACR);
  iowrite32(ioread32((void *)&dmaRegisters->S2MM_DMACR) & (~DMACR_ERR_IRQ_EN),
			(void *)&dmaRegisters->S2MM_DMACR);*/

	iowrite32((u32)DMACR_RESET | dmaRegisters->MM2S_DMACR,
				(void *)&dmaRegisters->MM2S_DMACR);
	iowrite32((u32)DMACR_RESET | dmaRegisters->S2MM_DMACR,
			(void *)&dmaRegisters->S2MM_DMACR);

	while (ioread32((void *)&dmaRegisters->MM2S_DMACR) & DMACR_RESET ||
			ioread32((void *)&dmaRegisters->S2MM_DMACR) & DMACR_RESET) {
		udelay(100);
		timeout++;
		if (timeout > DMA_INIT_TIMEOUT) {
		printk(KERN_ERR "fpga: Failed to  Reset DMA during unload\n");
		printk(KERN_ERR "fpga: mm2s DMASR: %x, 0x%p\n",
				ioread32((void *)&dmaRegisters->MM2S_DMASR),
				&dmaRegisters->MM2S_DMASR);
		printk(KERN_ERR "fpga: s2mm DMASR: %x, 0x%p\n",
				ioread32((void *)&dmaRegisters->S2MM_DMASR),
				&dmaRegisters->S2MM_DMASR);
		return;
		}
	}
	iounmap(dmaRegisters);
}
EXPORT_SYMBOL(dma_device_cleanup);

void dma_device_clear_interrupts(struct dmaRegAddrMap *dmaRegisters)
{
  // In NIC, right now, only S2MM is enabled.
  //baseclearTheInterrupts(dmaRegisters, MM2S_ENGINE);
  baseclearTheInterrupts(dmaRegisters, S2MM_ENGINE);
}
EXPORT_SYMBOL(dma_device_clear_interrupts);

void dma_device_check_errors(struct dmaRegAddrMap *dmaRegisters)
{
	printk(KERN_ALERT "check errrors\n");
	reg_t s2mmStatus = ioread32((void *)&dmaRegisters->S2MM_DMASR);

    if (s2mmStatus & DMASR_INT_ERR) {
		printk(KERN_ALERT "DMA internal error occurred: s2mm status register = %x\n",s2mmStatus);
	} else if (s2mmStatus & DMASR_SLV_ERR) {
		printk(KERN_ALERT "DMA slave error occurred: s2mm status register = %x\n",s2mmStatus);

	} else if (s2mmStatus & DMASR_DEC_ERR) {
		printk(KERN_ALERT "DMA decode error occurred: s2mm status register = %x\n",s2mmStatus);

	} else if (s2mmStatus & DMASR_SGINT_ERR) {
		printk(KERN_ALERT "Scatter Gather internal error occurred: s2mm status register = %x\n",s2mmStatus);

	} else if (s2mmStatus & DMASR_SGSLV_ERR) {
		printk(KERN_ALERT "Scatter Gather slave error occurred: s2mm status register = %x\n",s2mmStatus);

	} else if (s2mmStatus & DMASR_SGDEC_ERR) {
		printk(KERN_ALERT "Scatter Gather decode  error occurred: s2mm status register = %x\n",s2mmStatus);
	}
}
EXPORT_SYMBOL(dma_device_check_errors);


void dma_device_irq_handler(dma_dev_t *dma_dev, int dmaEngine)
{
	baseclearTheInterrupts(dma_dev->dmaRegs, dmaEngine);
	
	if (dmaEngine == S2MM_ENGINE) {
		baseRecycleRings(&dma_dev->s2mmRing);
		dma_dev->s2mmRing.isWaitingIntr = false;
		if (waitqueue_active(&(dma_dev->s2mmIntrWaitQueue)))
			wake_up_interruptible(&(dma_dev->s2mmIntrWaitQueue));
	} else if (dmaEngine == MM2S_ENGINE) {
		baseRecycleRings(&dma_dev->mm2sRing);
		dma_dev->mm2sRing.isWaitingIntr = false;
		if (waitqueue_active(&(dma_dev->mm2sIntrWaitQueue)))
			wake_up_interruptible(&(dma_dev->mm2sIntrWaitQueue));
	} else
		BUG();
}
EXPORT_SYMBOL(dma_device_irq_handler);

inline int dma_device_get_head(dma_dev_t *dma_dev, int dmaEngine)
{
	int ret;
	if (dma_dev == NULL) {
		ret = -EFAULT;
		goto out;
	}
	if (dmaEngine == S2MM_ENGINE) {
		ret =  dma_dev->s2mmRing.head;
		goto out;
	} else if (dmaEngine == MM2S_ENGINE) {
		ret = dma_dev->mm2sRing.head;
		goto out;
	} else
		BUG();
out:
	return ret;
}
EXPORT_SYMBOL(dma_device_get_head);

int dma_device_clear_comp_desc(dma_dev_t *dma_dev, int dmaEngine)
{
	struct ringBuffer *ring = NULL;

	if (dma_dev == NULL) {
		BUG();
	}
	
	if (dmaEngine == S2MM_ENGINE) {
		ring =  &dma_dev->s2mmRing;
	} else if (dmaEngine == MM2S_ENGINE) {
		ring = &dma_dev->mm2sRing;
	} else
		BUG();
	
	return clear_comp_desc(ring);
}
EXPORT_SYMBOL(dma_device_clear_comp_desc);

dma_dev_t *dma_device_get(struct pci_dev *pdev)
{
	int err = 0;
	fpga_device *fpga_dev = NULL;

	fpga_dev = (fpga_device *)pci_get_drvdata(pdev);
	if (fpga_dev == NULL) {
		pr_err("dma_driver: Cannot get fpga device\n");
		err = -EFAULT;
		goto out;
	}

	fpga_dev->ddev = ddev;
	if (ddev == NULL) {
		pr_err("dma_driver: Cannot get dma device\n");
		err = -EFAULT;
		goto out;
	}

	return ddev;

out:
	return ERR_PTR(err);
}
EXPORT_SYMBOL(dma_device_get);

int init_dma_device(void)
{
	ddev = NULL;
	fpga_device *fpga_dev = NULL;

	ddev = kzalloc(sizeof(dma_dev_t), GFP_KERNEL | __GFP_ZERO);
	if (!ddev) {
		pr_err("dma_driver: Failed to allocate memory for dma device\n");
		return -ENOMEM;
	}
	pr_info("dma_driver: Allocated memory for dma device\n");
	return 0;
}

void free_dma_device(void)
{
	if (ddev)
		kfree(ddev);
	pr_info("dma_driver: Deallocated memory for dma device\n");
}

static int __init dma_driver_init(void)
{
	pr_info("dma_driver: module loaded\n");
	return init_dma_device();
}

static void __exit dma_driver_exit(void)
{
	free_dma_device();
	pr_info("dma_driver: module unloaded\n");
}

module_init(dma_driver_init);
module_exit(dma_driver_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("COMPAS LAB, Stony Brook University");
MODULE_DESCRIPTION("COMPAS Xilinx DMA Driver");
