#ifndef RISCV_NPU_DEVICE
#define RISCV_NPU_DEVICE

#include <string>
#include <vector>
#include <cstddef>
#include <cstdint>
#include <exception>
#include <fcntl.h>
#include <iostream>
#include <stdexcept>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <cstring>
#include <unistd.h>
#include <chrono>
#include <errno.h>

#include "riscv_npu_ops.h"
#include "utils.h"

class Riscv_NPU_device {
public:
  Riscv_NPU_device(const std::string &dev_name);
  ~Riscv_NPU_device();
  int init_riscv_code(__u64 RISCV_CODE_LENGTH, const std::string Filename);
  int init_riscv_data(__u64 RISCV_DATA_LENGTH, __u64 RISCV_DATA_OFFSET, const std::string filePath, size_t fileOffset = 0);
  void init_riscv_buffer(const void *src, __u64 length, __u64 npu_offset);
  int check_riscv_status(__u64 offset);
  int check_riscv_data(__u64 offset, __u64 length);
  int save_riscv_data(__u64 offset, __u64 length, std::string filePath, std::string variableName, int W_WIDTH);
  int do_riscv_cheat(__u64 offsetRead, __u64 length, int cheatType, __u64 offsetWrite, unsigned int VECTOR_LEN, unsigned int STRIDE);
  int begin_exec(__u32 mainPtr);
  int init_fixed_data(__u64 RISCV_DATA_LENGTH, __u64 RISCV_DATA_OFFSET, int FixedData);
  int end_exec();
  void read_raw(uint64_t offset, uint64_t length, void* buf);

private:
  int dev_fd;

  void checked_ioctl(int fd, unsigned long request, void *data);
  void send_dma_chunk(char *chunk, __u64 length, __u64 npu_offset);
  void write_riscv_register(unsigned int reg_addr, unsigned int data);

  
};

#endif
