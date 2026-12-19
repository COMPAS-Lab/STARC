#include "riscv_npu_device.h"
const unsigned int EXEC_ADDR = 0x30000;
const unsigned int START_PTR_ADDR = 0x30004;
const unsigned int START_PTR_ADDR_MSB = 0x30008;
const unsigned int STACK_PTR_ADDR = 0x3000C;
const unsigned int STACK_PTR_ADDR_MSB = 0x30010;
const unsigned int SATP_PTR_ADDR = 0x30014;
const unsigned int SATP_PTR_ADDR_MSB = 0x30018;
const unsigned int DEBUG0_LSW = 0x3001C;
const unsigned int DEBUG0_MSW = 0x30020;
const unsigned int DEBUG1_LSW = 0x30024;
const unsigned int DEBUG1_MSW = 0x30028;


#include <unistd.h>
#define GetCurrentDir getcwd
#define DEBUG 0

using namespace std;
using std::cout;
using std::endl;
using std::string;
using std::vector;
using std::runtime_error;
using std::chrono::duration;
using std::chrono::duration_cast;
using std::chrono::steady_clock;
using std::to_string;
#include <fstream>
#include <iostream>
#include <math.h>

Riscv_NPU_device::Riscv_NPU_device(const std::string &dev_name){
  
  dev_fd = open(dev_name.c_str(), O_RDWR);
  if (dev_fd < 0)
    throw runtime_error("Riscv_NPU_device(): can't open " + dev_name);
}

Riscv_NPU_device::~Riscv_NPU_device() {
  if (dev_fd >= 0)
    close(dev_fd);
}

void Riscv_NPU_device::checked_ioctl(int fd, unsigned long request,
                                      void *data) {
  auto ret = ioctl(fd, request, data);
  if (ret < 0) {
    throw runtime_error("checked_ioctl: " + consume_sys_err());
  }
}

void Riscv_NPU_device::write_riscv_register(unsigned int reg_addr,
                                            unsigned int data) {
  riscv_npu_write_cmd cmd{reg_addr, data};
  checked_ioctl(dev_fd, RISCV_NPU_WRITE, &cmd);
}

int Riscv_NPU_device::init_riscv_code(__u64 RISCV_CODE_LENGTH, const std::string Filename) {
  //allocate memory for the code
  char *code;
  code = (char *) mmap (NULL, RISCV_CODE_LENGTH, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (code == MAP_FAILED)
    throw runtime_error("Riscv_NPU_device(): can't allocate mem for code");

  //init inputs and outputs to be 0
  memset(code, 0, RISCV_CODE_LENGTH);
   ifstream rf(Filename, ios::in | ios::binary);
   if(!rf) {
      cout << "Cannot open file!" << endl;
      return 1;
   }
   rf.read(code, RISCV_CODE_LENGTH);
   rf.close();
   if(!rf.good()) {
      cout << "Error occurred at reading time!" << endl;
      return 1;
   }
  
  
  compas_alloc_dma_buf_cmd cmd1{RISCV_CODE_LENGTH};
  checked_ioctl(dev_fd, COMPAS_IOC_ALLOC_DMA_BUF, &cmd1);


  riscv_npu_data_input_cmd cmd{code, RISCV_CODE_LENGTH, 0};
  checked_ioctl(dev_fd, RISCV_NPU_SEND_DATA_BLOCK_CMD, &cmd);

  if (code != NULL)
    if (munmap(code, RISCV_CODE_LENGTH)) 
      throw runtime_error("Riscv_NPU_device(): failed to release code mem! Err " + to_string(errno));

  return 0;
}

void Riscv_NPU_device::send_dma_chunk(char *chunk, __u64 length, __u64 npu_offset) {
    compas_alloc_dma_buf_cmd alloc_cmd{length};
    checked_ioctl(dev_fd, COMPAS_IOC_ALLOC_DMA_BUF, &alloc_cmd);
    riscv_npu_data_input_cmd send_cmd{chunk, length, npu_offset};
    checked_ioctl(dev_fd, RISCV_NPU_SEND_DATA_BLOCK_CMD, &send_cmd);
}

int Riscv_NPU_device::init_riscv_data(__u64 RISCV_DATA_LENGTH, __u64 RISCV_DATA_OFFSET, const std::string filePath, size_t fileOffset) {
    const size_t CHUNK_SIZE = 512 * 1024; // 512KB
    ifstream rf(filePath, ios::in | ios::binary);
    if (!rf)
        throw runtime_error("init_riscv_data(): cannot open file: " + filePath);

    char *data = (char *)mmap(NULL, CHUNK_SIZE, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (data == MAP_FAILED)
        throw runtime_error("Riscv_NPU_device(): can't allocate mem for data chunk");

    rf.seekg(fileOffset, ios::beg);

    __u64 bytes_remaining = RISCV_DATA_LENGTH;
    __u64 npu_offset = RISCV_DATA_OFFSET;
    while (bytes_remaining > 0) {
        size_t to_read = (bytes_remaining > CHUNK_SIZE) ? CHUNK_SIZE : bytes_remaining;
        memset(data, 0, to_read);
        rf.read(data, to_read);
        size_t bytes_read = rf.gcount();
        if (bytes_read == 0) {
            if (rf.eof()) break;
            munmap(data, CHUNK_SIZE);
            throw runtime_error("init_riscv_data(): read error in " + filePath);
        }
        send_dma_chunk(data, bytes_read, npu_offset);
        bytes_remaining -= bytes_read;
        npu_offset += bytes_read;
    }
    rf.close();
    if (munmap(data, CHUNK_SIZE))
        throw runtime_error("Riscv_NPU_device(): failed to release data mem! Err " + to_string(errno));
    return 0;
}

void Riscv_NPU_device::init_riscv_buffer(const void *src, __u64 length, __u64 npu_offset) {
    const size_t CHUNK_SIZE = 512 * 1024;
    char *data = (char *)mmap(NULL, CHUNK_SIZE, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (data == MAP_FAILED)
        throw runtime_error("init_riscv_buffer(): can't allocate mem for data chunk");

    const char *cursor = static_cast<const char *>(src);
    while (length > 0) {
        size_t to_send = (length > CHUNK_SIZE) ? CHUNK_SIZE : length;
        memcpy(data, cursor, to_send);
        send_dma_chunk(data, to_send, npu_offset);
        cursor += to_send;
        npu_offset += to_send;
        length -= to_send;
    }
    if (munmap(data, CHUNK_SIZE))
        throw runtime_error("init_riscv_buffer(): failed to release data mem! Err " + to_string(errno));
}

int Riscv_NPU_device::init_fixed_data(__u64 RISCV_DATA_LENGTH, __u64 RISCV_DATA_OFFSET, int FixedData) {
  //allocate memory for the data
  char *data;
  data = (char *) mmap (NULL, RISCV_DATA_LENGTH, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (data == MAP_FAILED)
    throw runtime_error("Riscv_NPU_device(): can't allocate mem for data");
  //init inputs and outputs to be 0
  memset(data, FixedData, RISCV_DATA_LENGTH);
  compas_alloc_dma_buf_cmd cmd1{RISCV_DATA_LENGTH};
  checked_ioctl(dev_fd, COMPAS_IOC_ALLOC_DMA_BUF, &cmd1);
  riscv_npu_data_input_cmd cmd{data, RISCV_DATA_LENGTH, RISCV_DATA_OFFSET};
  checked_ioctl(dev_fd, RISCV_NPU_SEND_DATA_BLOCK_CMD, &cmd);
  if (data != NULL) {
    if (munmap(data, RISCV_DATA_LENGTH)) 
      throw runtime_error("Riscv_NPU_device(): failed to release data mem! Err " + to_string(errno));
  }
  return 0;
}


int Riscv_NPU_device::check_riscv_status(__u64 offset) {

  char *status;
	status = (char *) mmap (NULL, 64, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	if (status == MAP_FAILED)
		throw runtime_error("Riscv_NPU_device(): can't allocate mem for status");
		
  compas_alloc_dma_buf_cmd cmd1{64};
  checked_ioctl(dev_fd, COMPAS_IOC_ALLOC_DMA_BUF, &cmd1);
		
  riscv_npu_read_data cmd{status, 64, offset};
  checked_ioctl(dev_fd, RISCV_NPU_GET_DATA_BLOCK_CMD, &cmd);
  if(DEBUG){
    for(int i =0; i< 4; i=i+4)
        cout << "[Status] " << hex << ((((uint8_t)status[i+3] * 256 + (uint8_t)status[i+2]) * 256 + (uint8_t)status[i+1]) * 256 + (uint8_t)status[i]) << endl;
  }
  int output = ((((uint8_t)status[3] * 256 + (uint8_t)status[2]) * 256 + (uint8_t)status[1]) * 256 + (uint8_t)status[0]);
  
  if (status != NULL)
    if (munmap(status, 64))
      throw runtime_error("Riscv_NPU_device(): failed to release status mem! Err " + to_string(errno));

  return output;
}

int Riscv_NPU_device::check_riscv_data(__u64 offset, __u64 length) {

  char *status;
	status = (char *) mmap (NULL, length, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	if (status == MAP_FAILED)
		throw runtime_error("Riscv_NPU_device(): can't allocate mem for data");
		
  compas_alloc_dma_buf_cmd cmd1{length};
  checked_ioctl(dev_fd, COMPAS_IOC_ALLOC_DMA_BUF, &cmd1);
		
  riscv_npu_read_data cmd{status, length, offset};
  checked_ioctl(dev_fd, RISCV_NPU_GET_DATA_BLOCK_CMD, &cmd);
  if(DEBUG){
    for(unsigned int i =0; i< length; i=i+4)
	  cout << "The current data is :" << hex << ((((uint8_t)status[i+3] * 256 + (uint8_t)status[i+2]) * 256 + (uint8_t)status[i+1]) * 256 + (uint8_t)status[i]) << endl;
  }
  
  int output = ((((uint8_t)status[3] * 256 + (uint8_t)status[2]) * 256 + (uint8_t)status[1]) * 256 + (uint8_t)status[0]);
  
  if (status != NULL)
    if (munmap(status, length))
      throw runtime_error("Riscv_NPU_device(): failed to release data mem! Err " + to_string(errno));

  return output;
}

int Riscv_NPU_device::save_riscv_data(__u64 offset, __u64 length, std::string filePath, std::string variableName, int W_WIDTH) {

  char *status;
	status = (char *) mmap (NULL, length, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	if (status == MAP_FAILED)
		throw runtime_error("Riscv_NPU_device(): can't allocate mem for data");
		
  compas_alloc_dma_buf_cmd cmd1{length};
  checked_ioctl(dev_fd, COMPAS_IOC_ALLOC_DMA_BUF, &cmd1);
		
  riscv_npu_read_data cmd{status, length, offset};
  checked_ioctl(dev_fd, RISCV_NPU_GET_DATA_BLOCK_CMD, &cmd);
  
  ofstream wf(filePath);
   if(!wf) {
      cout << "Cannot open file!" << endl;
      return 1;
   }
   wf << "__uint32_t " << variableName << " = {";
   for(unsigned int i =0; i< length; i=i+4)
   {
	if(i % (4*W_WIDTH) == 0)
		wf << "\n{";
	wf << "0x" << hex << ((((uint8_t)status[i+3] * 256 + (uint8_t)status[i+2]) * 256 + (uint8_t)status[i+1]) * 256 + (uint8_t)status[i]) << ",";
	if((i+4) % (4*W_WIDTH) == 0)
		wf << "},";
   }
   wf << "\n};";
   wf.close();
   if(!wf.good()) {
      cout << "Error occurred at writing time!" << endl;
      return 1;
   }
	
  int output = ((((uint8_t)status[3] * 256 + (uint8_t)status[2]) * 256 + (uint8_t)status[1]) * 256 + (uint8_t)status[0]);
  
  if (status != NULL)
    if (munmap(status, length))
      throw runtime_error("Riscv_NPU_device(): failed to release data mem! Err " + to_string(errno));

  return output;
}


int Riscv_NPU_device::begin_exec(__u32 mainPtr) {

  
  riscv_npu_write_cmd cmd1{STACK_PTR_ADDR, 0x70000000};
  checked_ioctl(dev_fd, RISCV_NPU_WRITE, &cmd1);
  riscv_npu_write_cmd cmd2{STACK_PTR_ADDR_MSB, 0x00008000};
  checked_ioctl(dev_fd, RISCV_NPU_WRITE, &cmd2);
  riscv_npu_write_cmd cmd3{START_PTR_ADDR, mainPtr};
  checked_ioctl(dev_fd, RISCV_NPU_WRITE, &cmd3);
  riscv_npu_write_cmd cmd4{START_PTR_ADDR_MSB, 0x00008000};
  checked_ioctl(dev_fd, RISCV_NPU_WRITE, &cmd4);
  riscv_npu_write_cmd cmd5{EXEC_ADDR, 0x1};
  checked_ioctl(dev_fd, RISCV_NPU_WRITE, &cmd5);

  riscv_npu_write_cmd cmd6{START_PTR_ADDR, 0x0};
  checked_ioctl(dev_fd, RISCV_NPU_READ, &cmd6);
  

  

  return 0;
}

int Riscv_NPU_device::end_exec() {

  riscv_npu_write_cmd cmd5{EXEC_ADDR, 0x0};
  checked_ioctl(dev_fd, RISCV_NPU_WRITE, &cmd5);

  riscv_npu_write_cmd cmd1{START_PTR_ADDR, 0x0};
  checked_ioctl(dev_fd, RISCV_NPU_READ, &cmd1);

  riscv_npu_write_cmd cmd2{DEBUG0_LSW, 0x0};
  checked_ioctl(dev_fd, RISCV_NPU_READ, &cmd2);

  riscv_npu_write_cmd cmd3{DEBUG0_MSW, 0x0};
  checked_ioctl(dev_fd, RISCV_NPU_READ, &cmd3);

  riscv_npu_write_cmd cmd4{DEBUG1_LSW, 0x0};
  checked_ioctl(dev_fd, RISCV_NPU_READ, &cmd4);

  riscv_npu_write_cmd cmd6{DEBUG1_MSW, 0x0};
  checked_ioctl(dev_fd, RISCV_NPU_READ, &cmd6);

  return 0;
}

void Riscv_NPU_device::read_raw(uint64_t offset, uint64_t length, void* buf) {
  char* tmp = (char*)mmap(NULL, length, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (tmp == MAP_FAILED) return;
  compas_alloc_dma_buf_cmd cmd1{length};
  checked_ioctl(dev_fd, COMPAS_IOC_ALLOC_DMA_BUF, &cmd1);
  riscv_npu_read_data cmd{tmp, length, offset};
  checked_ioctl(dev_fd, RISCV_NPU_GET_DATA_BLOCK_CMD, &cmd);
  memcpy(buf, tmp, length);
  munmap(tmp, length);
}
