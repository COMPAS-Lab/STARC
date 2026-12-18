module_name = base_driver
obj-m += base_driver.o
#mod-objs := acc_irq.o

MY_CFLAGS += -g3 -DDEBUG -O0
ccflags-y += ${MY_CFLAGS}
CC += ${MY_CFLAGS}

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

debug:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules EXTRA_CFLAGS="$(MY_CFLAGS)"

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean

new: clean all

install:
	-sudo rmmod $(module_name)
	sudo insmod $(module_name).ko

remove:
	-sudo rmmod $(module_name)
