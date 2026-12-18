#ifndef RISCV_NPU_OPS_H
#define RISCV_NPU_OPS_H

#include <linux/ioctl.h>
#include <linux/types.h>

#define TIME_OUT 0xF0

struct riscv_npu_write_cmd {
  __u64 address;
  __u32 data;
};

struct riscv_npu_data_input_cmd {
 	const char *riscv_data;
	__u64 riscv_len;
	__u64 riscv_offset;
};

struct riscv_npu_read_data {
	const char *status;
	__u64 status_len;
	__u64 status_offset;
};

struct compas_alloc_dma_buf_cmd {
	__u64 size;
};

#define RISCV_NPU_IOC_MAGIC 0xFF
#define RISCV_NPU_WRITE 				_IOW(RISCV_NPU_IOC_MAGIC, 0, struct riscv_npu_write_cmd)
#define RISCV_NPU_READ 					_IOW(RISCV_NPU_IOC_MAGIC, 1, struct riscv_npu_write_cmd)
#define RISCV_NPU_SEND_DATA_BLOCK_CMD 		_IOW(RISCV_NPU_IOC_MAGIC, 2, struct riscv_npu_data_input_cmd)
#define RISCV_NPU_GET_DATA_BLOCK_CMD 			_IOWR(RISCV_NPU_IOC_MAGIC, 4, struct riscv_npu_read_data)
#define COMPAS_IOC_ALLOC_DMA_BUF      	_IOW(RISCV_NPU_IOC_MAGIC, 5, struct compas_alloc_dma_buf_cmd)

#endif
