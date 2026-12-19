#include <linux/uaccess.h>
#include <linux/cdev.h>
#include <linux/fs.h>
#include <linux/init.h>
#include <linux/interrupt.h>
#include <linux/ioctl.h>
#include <linux/kernel.h>
#include <linux/kfifo.h>
#include <linux/module.h>
#include <linux/moduleparam.h>
#include <linux/pci.h>
#include <linux/sched.h>
#include <linux/version.h>

#include "riscv_npu_driver.h"
#include "riscv_npu_ops.h"

// Base driver files
#include "base_driver.h"
#include "dma_driver.h"
#include "dma_operations.h"

MODULE_LICENSE("GPL");
MODULE_AUTHOR("BatDan");
MODULE_DESCRIPTION("Application driver for riscv_npu Host");

extern int 	fpga_open(struct inode *, struct file *);
extern int 	fpga_fsync(struct file *, loff_t, loff_t, int);
extern long fpga_ioctl(struct file *, unsigned int, unsigned long);
extern int 	fpga_close(struct inode *inodep, struct file *);

extern ssize_t 	fpga_read(struct file *, char *, size_t , loff_t *);
extern ssize_t 	fpga_write(struct file *, const char *, size_t , loff_t *);

static struct file_operations fpga_fops = {
	.write			= fpga_write,
	.read 			= fpga_read,
	.fsync 			= fpga_fsync,
	.open 			= fpga_open,
	.release 		= fpga_close,
	.unlocked_ioctl = fpga_ioctl,
	.owner 			= THIS_MODULE
};

struct riscv_npu_device dev;

static int free_dma_buf(void)
{
	if (dev.dma_buf != NULL) {
		kfree(dev.dma_buf);
		dev.dma_buf = NULL;
		dev.dma_buf_size = 0;
	}
	return 0;
}

static int riscv_npu_probe(base_device *bdev, dma_dev_t **dma_dev)
{
	int i, j = 0, err;
	struct pci_dev *pdev;
	struct hw_info_table *hw_table;
	struct peripheral_table *p_table;

	printk("Start of Hardware table setup");
	
	hw_table = base_device_get_hw_table(bdev);
	if (IS_ERR(hw_table)) {
		pr_err("No hw table found!\n");
		return PTR_ERR(hw_table);
	}
	struct dma_mem *dma_info = (struct dma_mem *)kmalloc(sizeof(struct dma_mem), GFP_KERNEL);
	if (!dma_info) {
		printk(KERN_ERR "DMA initilaization failed while setting up dma_mem details\n");
		return -EFAULT;
	}
	pdev = bdev->pdev;
	for (i = 0; i < hw_table->project_info.peri_num; i++) {
		p_table = &hw_table->peripheral_tables[i];
		if (p_table->peri_base_info.type != TYPE_DMA)
			continue;
		if (j >= DMA_NUM_ENGINE) {
			pr_warn("ignoring extra DMA engines, only %d supported\n", DMA_NUM_ENGINE);
			break;
		}
		dma_info->bar = p_table->peri_base_info.bar;
		dma_info->offset = p_table->upper_offset;
		dma_info->offset = (dma_info->offset << 32) | p_table->lower_offset;
		dma_info->len = DMA_HARDWARE_LEN;
		dma_info->transfer_len_width = p_table->peri_exnd_info.dma_info.tf_len_width;
		printk("probing... \n");
		err = dma_device_init(pdev, dma_dev[j], dma_info, NUM_DMA_DESC_COUNT, true);
		if(err < 0) {
			pr_err("dma driver init failed!!\n");
			kfree(dma_info);
			return -EFAULT;
		}

		if (bdev->msi_msix_enabled == MSIX_INTERRUPTS) {
			base_device_register_irq( 2*j+1, dma_dev[j], base_dma_s2mm_irq);
			base_device_register_irq( 2*j+2, dma_dev[j], base_dma_mm2s_irq);
		} else if (bdev->msi_msix_enabled == MSI_INTERRUPTS) {
			base_device_register_irq( 0, &dev, base_all_irq);
		} else {
			printk("No interrupt allocated\n");
		}
		dev.dma_dev[j] = dma_dev[j];
		j++;
	}
	kfree(dma_info);

	// Without this, the first transfer would dereference a NULL dma_dev
	if (j < DMA_NUM_ENGINE) {
		pr_err("found %d DMA engine(s) in the hw table, need %d!\n", j, DMA_NUM_ENGINE);
		return -ENODEV;
	}

	//ppantode: Storing the global base device
	// and dma device structures
	dev.bdev = bdev;
	
	err = base_device_PcieBarDevAddr(0, RISCV_HW_BASEADDR, RISCV_HW_LENGTH, &dev.riscv_npu_base);
	printk("riscv_npu_fpga: riscv base address is %lx\n", dev.riscv_npu_base);
	if (err < 0) {
		printk(KERN_ERR "riscv_npu_fpga: failed to get riscv base address!\n");
		err = -ENODEV;
	}
	
	//init_waitqueue_head(&(dev.epoch_queue)); //WXYZ

	dev.fpga_majorNumber = register_chrdev(0, "compas-fpga", &fpga_fops);
	// class_create() lost its module owner argument in 6.4
	#if LINUX_VERSION_CODE >= KERNEL_VERSION(6, 4, 0)
	dev.fpga_deviceClass = class_create("compas-fpgaClass");
	#else
	dev.fpga_deviceClass = class_create(THIS_MODULE, "compas-fpgaClass");
	#endif
	dev.fpga_device = device_create(dev.fpga_deviceClass, NULL,
			MKDEV(dev.fpga_majorNumber, 0), NULL, "compas-fpga");
			
	dev.dma_buf = NULL;
	dev.dma_buf_size = 0;
	if (bdev->msi_msix_enabled == MSIX_INTERRUPTS) {
		base_device_register_irq( 0, &dev, base_epoch_irq);
	}

	return 0;
}

static void riscv_npu_remove(void)
{
	int i;
	base_device *bdev = dev.bdev;
	dma_dev_t *dma_dev;

	pr_info("disabling device\n");

	free_dma_buf();
	for (i = 0; i < DMA_NUM_ENGINE; i++) {
		dma_dev = dev.dma_dev[i];
		if (bdev->msi_msix_enabled == MSIX_INTERRUPTS) {
			base_device_unregister_irq( 2*i+1, dma_dev);
			base_device_unregister_irq( 2*i+2, dma_dev);
		} else if (bdev->msi_msix_enabled == MSI_INTERRUPTS) {
			base_device_unregister_irq( 0, &dev);
		}
		dma_device_cleanup(dma_dev);
	}

	unregister_chrdev(dev.fpga_majorNumber, "compas_fpga");
	device_destroy(dev.fpga_deviceClass, MKDEV(dev.fpga_majorNumber, 0));
	// Before 6.4, class_destroy() after class_unregister() is a double free;
	// class_destroy() alone already unregisters the class.
	#if LINUX_VERSION_CODE >= KERNEL_VERSION(6, 4, 0)
	class_unregister(dev.fpga_deviceClass);
	#endif
	class_destroy(dev.fpga_deviceClass);
}

static int __init riscv_npu_init(void)
{
	base_device *base_dev;
	dma_dev_t *dma_dev[DMA_NUM_ENGINE];
	pr_info("module loading...\n");
	base_dev = base_device_get(BASE_PCI_VENDOR_ID, PCI_DEVICE_ID_COMPAS_FPGA, NULL);
	if (IS_ERR(base_dev)) {
		pr_err("No base device found\n");
		return PTR_ERR(base_dev);
	}
	// TODO: Change dma_device_get to return an array
	dma_dev[0] = dma_device_get(base_dev->pdev);
	if (IS_ERR(dma_dev[0])) {
		pr_err("No dma device found\n");
		return PTR_ERR(dma_dev[0]);
	}
	return riscv_npu_probe(base_dev, dma_dev);
}

static void __exit riscv_npu_exit(void)
{
	riscv_npu_remove();
	pr_info("module unloaded\n");
}

static size_t dma_unit_round_up(size_t len)
{
	return (len + FPGA_DMA_UNIT - 1ULL) / FPGA_DMA_UNIT * FPGA_DMA_UNIT;
}

int alloc_dma_buf(size_t size)
{
	size = dma_unit_round_up(size);
	if (dev.dma_buf_size == size) {
		return 0;
	}

	free_dma_buf();

	if (size == 0) {
		return 0;
	}

	dev.dma_buf = kmalloc(size, GFP_KERNEL);
	if (dev.dma_buf == NULL) {
		pr_err("riscv_npu_fpga: alloc_dma_buf() failed for size %lx\n", size);
		return -ENOMEM;
	}
	dev.dma_buf_size = size;
	return 0;
}

int transferDataToFPGA(void *ptr, size_t len, size_t offset) {
	u64 dma_start, dma_finish;
	unsigned long diff;
	u32 scaleFactor;
	int err;

	if (dev.dma_buf_size < len) {
		printk(KERN_INFO "riscv_npu_fpga: dma_buf is too small: %lx, %lx\n", dev.dma_buf_size, len);
		return -EINVAL;
	}

	err = copy_from_user(dev.dma_buf, ptr, len);
	if (err != 0) {
		pr_err("Failed in %s with code %d\n", __FUNCTION__, err);
		return -EBUSY;
	}
	
	#if LINUX_VERSION_CODE >= KERNEL_VERSION(5, 2, 2)
	dma_start = rdtsc();
	#else
	rdtscll(dma_start);
	#endif
	dma_device_transfer_m2m(dev.dma_dev[0], __pa(dev.dma_buf), dma_unit_round_up(len), FPGA_DRAM_BASE + offset,
			SYNC_CALL | TX_SOF | TX_EOF, NULL);
	#if LINUX_VERSION_CODE >= KERNEL_VERSION(5, 2, 2)
	dma_finish = rdtsc();
	#else
	rdtscll(dma_finish);
	#endif
	diff = dma_finish-dma_start;
	scaleFactor = (u32)((1000000) << 10)/(HZ*(u32)100000u);
	//printk(KERN_INFO "dma ns %ld\n", (diff * scaleFactor) >> 10);
	return 0;
}

int transferDataFromFPGA(void *ptr, size_t len, size_t offset) {
	u64 dma_start, dma_finish;
	unsigned long diff;
	u32 scaleFactor;
	int err;

	if (dev.dma_buf_size < len) {
		pr_err("riscv_npu_fpga: dma_buf is too small: %lx, %lx\n", dev.dma_buf_size, len);
		return -EINVAL;
	}

	#if LINUX_VERSION_CODE >= KERNEL_VERSION(5, 2, 2)
	dma_start = rdtsc();
	#else
	rdtscll(dma_start);
	#endif
	//printk(KERN_INFO "FPGA address being accessed is %ld\n", FPGA_DRAM_BASE + offset);
	dma_device_transfer_m2m(dev.dma_dev[0], FPGA_DRAM_BASE + offset, dma_unit_round_up(len), __pa(dev.dma_buf),
			SYNC_CALL | TX_SOF | TX_EOF, NULL);
	#if LINUX_VERSION_CODE >= KERNEL_VERSION(5, 2, 2)
	dma_finish = rdtsc();
	#else
	rdtscll(dma_finish);
	#endif
	err = copy_to_user(ptr, dev.dma_buf, len);
	if (err != 0)
	{
		pr_err("Failed in %s with code %d\n", __FUNCTION__, err);
		return -EBUSY;
	}
	diff = dma_finish-dma_start;
	scaleFactor = (u32)((1000000) << 10)/(HZ*(u32)100000u);
	//printk(KERN_INFO "dma ns %ld\n", (diff * scaleFactor) >> 10);
	return 0;
}

module_init(riscv_npu_init);
module_exit(riscv_npu_exit);
