module_name = xil_dma_driver
obj-m += xil_dma_driver.o

xil_dma_driver-objs := dma_operations.o dma_driver.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean
	- rm *.ur-safe

new: clean all

install:
	-sudo rmmod $(module_name)
	sudo insmod $(module_name).ko

remove:
	-sudo rmmod $(module_name)
