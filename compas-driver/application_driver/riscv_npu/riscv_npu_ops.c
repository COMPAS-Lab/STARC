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
#include <linux/sched.h>
#include <linux/signal.h>
#include <linux/string.h>
#include <linux/wait.h>

#include "riscv_npu_ops.h"
#include "riscv_npu_driver.h"

extern struct riscv_npu_device dev;
extern int transferDataToFPGA(const void *, size_t, size_t);
extern int transferDataFromFPGA(void *, size_t, size_t);
extern int alloc_dma_buf(size_t size);

int fpga_open(struct inode *inodep, struct file *filep) {
	pr_info("fpga_open\n");
	return 0;
}

int fpga_close(struct inode *inodep, struct file *filep) {
	pr_info("fpga_close\n");
	return 0;
}

/*
 * Limitation: only DMA engine 0 is used. Hardware with
 * several DMA engines needs a way to select one, such as
 * an ioctl argument.
 */
long fpga_ioctl(struct file *filep, unsigned int ioc_num, unsigned long ioc_param) {
	int err;
	long transferred_len = 0;
	switch (ioc_num) {
		case RISCV_NPU_WRITE: { //set up RiscV regs
			
			struct riscv_npu_write_cmd cmd;
			volatile u64 *control_addr;
			err = copy_from_user(&cmd, (void __user *)ioc_param,
								sizeof(struct riscv_npu_write_cmd));
			if (err)
			return -EFAULT;
		
			control_addr = (volatile u64 *)(cmd.address + dev.riscv_npu_base);
			*((volatile unsigned int   *) control_addr) = (unsigned int )cmd.data;

			pr_info("WRITE: Addr: %lx, Data: %x", cmd.address + dev.riscv_npu_base, cmd.data);

			break;
		}
		case RISCV_NPU_READ: { //set up RiscV regs
			
			struct riscv_npu_write_cmd cmd;
			volatile u64 *control_addr;
			volatile u32 control_data;
			err = copy_from_user(&cmd, (void __user *)ioc_param,
								sizeof(struct riscv_npu_write_cmd));
			if (err)
			return -EFAULT;
		
			control_addr = (volatile u64 *)(cmd.address + dev.riscv_npu_base);
			
			control_data = *((volatile unsigned int   *) control_addr);
			pr_info("READ: Addr: %lx, Data: %x", cmd.address + dev.riscv_npu_base, control_data);

			break;
		}
		 case RISCV_NPU_SEND_DATA_BLOCK_CMD: {
			struct riscv_npu_data_input_cmd cmd;
	
			// read data from user space
			err = copy_from_user(&cmd, (void __user *)ioc_param,
								sizeof(struct riscv_npu_data_input_cmd));
			if (err)
			return -EFAULT;
			//transfer data
			err = transferDataToFPGA((void *) cmd.riscv_data, (size_t) cmd.riscv_len, (size_t) cmd.riscv_offset);
			if (err) return err;
			break;
		}
		case RISCV_NPU_GET_DATA_BLOCK_CMD: {
			struct riscv_npu_read_data cmd;
			
			//move data from userspace (ioc_param) to kernel (cmd)
			err = copy_from_user(&cmd, (void __user *)ioc_param, sizeof(struct riscv_npu_read_data));
			if (err)
			return -EFAULT;
	
			//feed data and collect results
			transferDataFromFPGA((void *) cmd.status, (size_t) cmd.status_len, (size_t) cmd.status_offset);
			break;
		}
		case COMPAS_IOC_ALLOC_DMA_BUF: {
			struct compas_alloc_dma_buf_cmd cmd;
			unsigned long err;
			err = copy_from_user(
				&cmd,
				(void __user *) ioc_param,
				sizeof(struct compas_alloc_dma_buf_cmd)
			);
			if (err) return -EFAULT;
			err = alloc_dma_buf(cmd.size);
			if (err) return err;
			break;
		}
		default:
			   break;
	}

	return transferred_len;
}

ssize_t fpga_write(struct file *filep, const char *buffer, size_t len,
		loff_t *offset) {
	return -EINVAL;
}

ssize_t fpga_read(struct file *filp, char __user *buffer, size_t len,
		loff_t *offset) {
	return -EINVAL;
}

int fpga_fsync(struct file *filp, loff_t start, loff_t end, int datasync) {
	return -EINVAL;
}
