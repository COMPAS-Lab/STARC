driver_base = $(M)/../../pci_driver
driver_dma = $(M)/../../dma_driver/xilinx

KBUILD_EXTRA_SYMBOLS := $(driver_base)/Module.symvers $(driver_dma)/Module.symvers

module_name = riscv_npu
obj-m += riscv_npu.o
riscv_npu-objs += riscv_npu_driver.o
riscv_npu-objs += riscv_npu_ops.o
riscv_npu-objs += riscv_npu_interrupts.o

all:
	-rm Module.symvers
	cat ../../pci_driver/Module.symvers ../../dma_driver/xilinx/Module.symvers > Module.symvers
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules
	sudo cp riscv_npu_ops.h /usr/local/include

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean

new: clean all

install:
	-sudo rmmod $(module_name)
	sudo insmod $(module_name).ko

remove:
	-sudo rmmod $(module_name)

go: new install
