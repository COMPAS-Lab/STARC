#ifndef __COMPAS_BASE_DRIVER_H__
#define __COMPAS_BASE_DRIVER_H__

#include <linux/pci.h>
#include <linux/interrupt.h>
#include <linux/module.h>

/*
 * Macros for PCI.
 * BASE_PCI_VENDOR_ID: PCI vendor ID of the FPGA
 * BASE_PCI_DEVICE_ID: must match the device ID configured in the PCIe IP
 */

#define KBUILD_MODULE 		"pci device driver"
#define BASE_PCI_VENDOR_ID      0x10EE /* Xilinx */
#define BASE_PCI_DEVICE_ID      0xC951 /* ComPaS 1 */
#define BASE_PCI_NEW_ARGUS_ID	0xC955 /* ComPaS 5*/
#define BASE_PCI_ARGUS_ID       0xC956 
#define BASE_PCI_RISCV_NPU_ID   0xDB01 
#define BASE_PCI_DEVICE_NAME    "COMPAS_BASE_DEVICE"

#define BASE_PCI_MSIX_NUM       6

#define NO_INTERRUPTS   -1
#define MSI_INTERRUPTS   0
#define MSIX_INTERRUPTS  1

#define NUM_PCIE_BARS   6

/*
 * Macros for the HW_INFO_TABLE
 */
// Location of the Table
#define HW_TABLE_BAR		0
#define HW_TABLE_OFFSET 	0
#define HW_TABLE_LEN		0x100
// Peripheral Type
#define TYPE_DMA	1
#define TYPE_MEM	2
#define TYPE_USR	3
//Memory Type
#define TYPE_MEM_BRAM	0
#define TYPE_MEM_DDR	1
#define TYPE_MEM_HBM	2

#ifdef pr_fmt
#undef pr_fmt
#endif

#define pr_fmt(fmt) KBUILD_MODULE ": " fmt

/*
 * Write an explanation for all members here
 */
struct dma_exnd_info {
    u32 alignment   	:  8;
    u32 tf_len_width	:  8;
    u32 rsvd            :  2;
    u32 s2mm_irq        :  6;
    u32 s2mm_irq_en     :  1;
    u32 mm2s_irq        :  6;
    u32 mm2s_irq_en     :  1;
} __attribute__((__packed__));

struct mem_exnd_info {
    u32 mem_size    : 16;
    u32 mem_type    :  4;
    u32 rsvd        : 12;
} __attribute__((__packed__));

struct user_exnd_info {
    u32 rsvd;
} __attribute__((__packed__));

union peripheral_exnd_info {
    struct dma_exnd_info    dma_info;
    struct mem_exnd_info    mem_info;
    struct user_exnd_info   user_info;
}__attribute__((__packed__));

struct peripheral_base_info {
    u32 bar			: 4;
    u32 rsvd        : 4;
    u32 major_ver   : 5;
    u32 minor_ver   : 3;
    u32 mode        : 4;
    u32 vendor      : 4;
    u32 seq_num     : 4;
    u32 type        : 4;
}__attribute__((__packed__));

struct peripheral_table {
    struct peripheral_base_info peri_base_info;
    union peripheral_exnd_info peri_exnd_info;
    u32 lower_offset;
    u32 upper_offset;
} __attribute__((__packed__));

struct project_info {
    u32 project_id  : 16;
    u32 major_ver   : 4;
    u32 minor_ver   : 4;
    u32 peri_num    : 8;
} __attribute__((__packed__));

struct hw_info_table{
    u64 compas_id;
    struct project_info project_info;
    u32 rsvd;
    struct peripheral_table peripheral_tables[15];
} __attribute__((__packed__));

typedef struct {
    struct pci_dev *pdev;
    struct msix_entry msix_entries[BASE_PCI_MSIX_NUM];
    bool irq_registered[BASE_PCI_MSIX_NUM];
    void* irq_dev_data[BASE_PCI_MSIX_NUM];
    int msi_msix_enabled;
}base_device;

/*
 * This struct will have be inside the pci_dev private
 * data field. Anytime a function needs any info,
 * it should use the dev_get_drvdata to retrieve
 * this struct and use the members accordingly.
 * 
 * @hw_table: This struct has data about the hardware
 * @bdev: This struct has data about the interrupts
 * @ddev: Since we are in the base driver, we don't
 *        have the structure for dma_dev_t here. So
 *        we have used the void* ptr. Use the ddev to
 *        retrieve information about the dma engine
 */
typedef struct
{
    struct hw_info_table    *hw_table;
    base_device                 *bdev;
    void                        *ddev;
} fpga_device;

extern int base_device_PcieBarDevAddr(unsigned int, unsigned long, unsigned long, u64 *);
extern int base_device_register_irq(int irq, void *dev, irq_handler_t handler);
extern int base_device_unregister_irq(int irq, void *dev);
extern base_device *base_device_get(unsigned int, unsigned int, struct pci_dev *);
extern struct hw_info_table *base_device_get_hw_table(base_device *);

#if 0
#define debug(f, ...) printk(KERN_INFO f, ##__VA_ARGS__)
#else
#define debug(f, ...)
#endif

#endif /* __COMPAS_BASE_DRIVER_H__ */
