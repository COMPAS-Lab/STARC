#include <linux/pci.h>
#include <linux/errno.h>
#include <linux/printk.h>
#include "base_driver.h"

base_device *bdev;

static struct pci_device_id base_pci_id[] = {
	{ PCI_DEVICE(BASE_PCI_VENDOR_ID, BASE_PCI_DEVICE_ID) }, {0}
};
MODULE_DEVICE_TABLE(pci, base_pci_id);



int base_device_PcieBarDevAddr(unsigned int barIdx, unsigned long offset,
							unsigned long len, u64 *resAddr)
{
	struct pci_dev *pdev;

	pdev = bdev->pdev;

	*resAddr = (u64)(ioremap(pci_resource_start(pdev, barIdx) + offset, len));
	return 0;
}
EXPORT_SYMBOL(base_device_PcieBarDevAddr);

/*
 * Called by application driver to register an interrupt handler
 * @dev - Is the pointer passed to the handler function
 * @handler - Funtion pointer that calles when INT occurs
 */
int base_device_register_irq(int irq, void *dev, irq_handler_t handler)
{
    int err;
    if (irq >= BASE_PCI_MSIX_NUM)
        BUG();
    
    if (irq > 0 && bdev->msi_msix_enabled == MSI_INTERRUPTS)
        BUG();
        
    if (bdev->irq_registered[irq]) {
        pr_err("IRQ #%d is already registered!\n", irq);
        return -EFAULT;
    }
    
    if (bdev->msi_msix_enabled == MSIX_INTERRUPTS)
        err = request_irq(bdev->msix_entries[irq].vector, handler,
                         0, BASE_PCI_DEVICE_NAME, dev);
    else
        err = request_irq(bdev->pdev->irq, handler, 0,
                         BASE_PCI_DEVICE_NAME, dev);
    
    if (err) {
        pr_err("fail to register IRQ #%d!\n", irq);
        return err;
    }
    
    pr_info("register IRQ #%d succeed.\n", irq);
    bdev->irq_registered[irq] = true;
    bdev->irq_dev_data[irq] = dev;
    return 0;
}
EXPORT_SYMBOL(base_device_register_irq);

int base_device_unregister_irq(int irq, void *dev)
{
    if (irq >= BASE_PCI_MSIX_NUM)
        BUG();
        
    if (irq > 0 && bdev->msi_msix_enabled == MSI_INTERRUPTS)
        BUG();
        
    if (!bdev->irq_registered[irq]) {
        pr_err("IRQ #%d is not registered!\n", irq);
        return -EFAULT;
    }
    
    // Verify dev_data matches
    if (bdev->irq_dev_data[irq] != dev) {
        pr_warn("IRQ #%d dev_data mismatch: registered=%p, unregistering=%p\n", 
                irq, bdev->irq_dev_data[irq], dev);
    }
    
    if (bdev->msi_msix_enabled == MSIX_INTERRUPTS) {
        free_irq(bdev->msix_entries[irq].vector, bdev->irq_dev_data[irq]);
	}
    else {
        free_irq(bdev->pdev->irq, bdev->irq_dev_data[irq]);
	}
        
    bdev->irq_registered[irq] = false;
    bdev->irq_dev_data[irq] = NULL;
    return 0;
}
EXPORT_SYMBOL(base_device_unregister_irq);

void base_device_free_irq(base_device *base_dev)
{
    int i;
    
    if (base_dev->msi_msix_enabled == MSIX_INTERRUPTS) {
        for (i = 0; i < BASE_PCI_MSIX_NUM; ++i) {
            if (base_dev->irq_registered[i]) {
                pr_info("Freeing MSIX IRQ #%d, vector=%d, dev_data=%p\n", 
                        i, base_dev->msix_entries[i].vector, base_dev->irq_dev_data[i]);
                free_irq(base_dev->msix_entries[i].vector, base_dev->irq_dev_data[i]);
                base_dev->irq_registered[i] = false;
                base_dev->irq_dev_data[i] = NULL;
            }
        }
    }
	else if (base_dev->msi_msix_enabled == MSI_INTERRUPTS) {
        if (base_dev->irq_registered[0]) {
            pr_info("Freeing MSI IRQ, vector=%d, dev_data=%p\n", 
                    base_dev->pdev->irq, base_dev->irq_dev_data[0]);
            free_irq(base_dev->pdev->irq, base_dev->irq_dev_data[0]);
            base_dev->irq_registered[0] = false;
            base_dev->irq_dev_data[0] = NULL;
        }
    }
}

/*
 * Temporary debug function. To be deleted when
 * hw_table set up is stable
 */
void print_table(struct hw_info_table *hw_table)
{
	int i;
	if (hw_table == NULL) {
		pr_err("No Table Found\n");
		return ;
	}
	pr_info("Compas ID: 0x%llx\n", hw_table->compas_id);
	pr_info("Project ID: 0x%x\n", hw_table->project_info.project_id);
	pr_info("Major Ver: 0x%x\n", hw_table->project_info.major_ver);
	pr_info("Minor Ver: 0x%x\n", hw_table->project_info.minor_ver);
	pr_info("Peri Num: 0x%x\n", hw_table->project_info.peri_num);

	for (i = 0; i < hw_table->project_info.peri_num; i++) {
		pr_info("Peri_Base_Info.Bar : 0x%x\n", hw_table->peripheral_tables[i].peri_base_info.bar);
		pr_info("Peri_Base_Info.Major : 0x%x\n", hw_table->peripheral_tables[i].peri_base_info.major_ver);
		pr_info("Peri_Base_Info.Minor : 0x%x\n", hw_table->peripheral_tables[i].peri_base_info.minor_ver);
		pr_info("Peri_Base_Info.Mode : 0x%x\n", hw_table->peripheral_tables[i].peri_base_info.mode);
		pr_info("Peri_Base_Info.Vendor : 0x%x\n", hw_table->peripheral_tables[i].peri_base_info.vendor);
		pr_info("Peri_Base_Info.Seq_Num : 0x%x\n", hw_table->peripheral_tables[i].peri_base_info.seq_num);
		pr_info("Peri_Base_Info.Type : 0x%x\n", hw_table->peripheral_tables[i].peri_base_info.type);

		if (hw_table->peripheral_tables[i].peri_base_info.type == TYPE_DMA) {
            pr_info("DMA_Info.Align        : 0x%x\n", hw_table->peripheral_tables[i].peri_exnd_info.dma_info.alignment      );
            pr_info("DMA_Info.tf_len_width : 0x%x\n", hw_table->peripheral_tables[i].peri_exnd_info.dma_info.tf_len_width   );
            pr_info("DMA_Info.s2mm_irq     : 0x%x\n", hw_table->peripheral_tables[i].peri_exnd_info.dma_info.s2mm_irq       );
            pr_info("DMA_Info.s2mm_irq_en  : 0x%x\n", hw_table->peripheral_tables[i].peri_exnd_info.dma_info.s2mm_irq_en    );
            pr_info("DMA_Info.mm2s_irq     : 0x%x\n", hw_table->peripheral_tables[i].peri_exnd_info.dma_info.mm2s_irq       );
            pr_info("DMA_Info.mm2s_irq_en  : 0x%x\n", hw_table->peripheral_tables[i].peri_exnd_info.dma_info.mm2s_irq_en    );
		}
	}
}

static int base_device_probe(struct pci_dev *pdev,
						const struct pci_device_id *id)
{
	int err;
	uint8_t i, bar_idx;
	unsigned long bar_start, bar_len;
	base_device *base_dev = NULL;
	fpga_device *fpga_dev = NULL;
	struct hw_info_table *hw_table = NULL;

	//Enable Device
	if (pci_enable_device(pdev)) {
		pr_err("Unable to enable the PCI device!\n");
		err = -ENODEV;
		goto err_out;
	}
	pci_try_set_mwi(pdev);
	pr_info("Enabled the PCI device!\n");

	// An unassigned BAR has start address 0. Mapping it would access host
	// memory at physical address 0 instead of the FPGA.
	if (pci_resource_start(pdev, HW_TABLE_BAR) == 0 ||
		pci_resource_len(pdev, HW_TABLE_BAR) < HW_TABLE_LEN) {
		pr_err("BAR %d has no memory assigned! Warm reboot the host so the BIOS can allocate it.\n",
				HW_TABLE_BAR);
		err = -ENODEV;
		goto err_disable_device;
	}

	//Set DMA Mask
	if (!dma_set_mask_and_coherent(&pdev->dev, DMA_BIT_MASK(64))) {
	   	pr_info("64-bit DMA mask set!\n");
	} else if (!dma_set_mask_and_coherent(&pdev->dev, DMA_BIT_MASK(32))) {
	   	pr_info("32-bit DMA mask set!\n");
	} else {
		pr_err("Failed to set DMA mask\n");
		err = -EFAULT;
		goto err_disable_device;
	}
	pci_set_master(pdev);

	//Allocate and Init shared control data
	base_dev = kzalloc(sizeof(base_device), GFP_KERNEL | __GFP_ZERO);
	if (!base_dev) {
		pr_err("fail to alloc memory for base_device.\n");
		err = -ENOMEM;
		goto err_clear_master;
	}
	bdev = base_dev;
	base_dev->pdev = pdev;
	base_dev->msi_msix_enabled = NO_INTERRUPTS;
	for ( i = 0; i < BASE_PCI_MSIX_NUM; i++){
		base_dev->msix_entries[i].entry = i;
	}

	fpga_dev = kzalloc(sizeof(fpga_device), GFP_KERNEL | __GFP_ZERO);
	if (!fpga_dev) {
		pr_err("fail to alloc memory for fpga_device\n");
		err = -ENOMEM;
		goto err_free_base_device;
	}
	fpga_dev->bdev = base_dev;

	hw_table = ioremap(pci_resource_start(pdev, HW_TABLE_BAR)
								+ HW_TABLE_OFFSET, HW_TABLE_LEN);
	if (!hw_table) {
		pr_err("Failed to map the hardware table\n");
		err = -ENOMEM;
		goto err_free_fpga_device;
	}
	print_table(hw_table);
	fpga_dev->hw_table = hw_table;

	err = pci_alloc_irq_vectors(pdev, BASE_PCI_MSIX_NUM,
				BASE_PCI_MSIX_NUM, PCI_IRQ_MSIX);
	if (err > 0) {
		int i;
		pr_info("MSI-X request success! %d interrupts assigned\n", err);
		for (i = 0; i < BASE_PCI_MSIX_NUM; i++)
			base_dev->msix_entries[i].vector = pci_irq_vector(pdev, i);
		base_dev->msi_msix_enabled = MSIX_INTERRUPTS;
	}
	else if (pci_alloc_irq_vectors(pdev, 1, 1, PCI_IRQ_MSI) > 0) {
		pr_info("MSI request success!\n");
		base_dev->msi_msix_enabled = MSI_INTERRUPTS;
	}
	else {
		pr_err("Neither MSI or MSI-X available\n");
		err = -ENODEV;
		goto err_free_fpga_device;
	}

	for (bar_idx = 0; bar_idx < NUM_PCIE_BARS; ++bar_idx) {
		bar_len = pci_resource_len(pdev, bar_idx);

		if (bar_len == 0 )
			continue;

		bar_start = pci_resource_start(pdev, bar_idx);
		pr_info("PCI BAR%d start addr: 0x%lX len: 0x%lX\n",
			   bar_idx, bar_start, bar_len);

		err = pci_request_region(pdev, bar_idx, BASE_PCI_DEVICE_NAME);
		if (err) {
			pr_err("Failed to reserve memory for BAR %d\n",
					bar_idx);
			goto err_release_regions;
		}
	}

	pci_set_drvdata(pdev, fpga_dev);

	return 0;

err_release_regions:
	pci_release_regions(pdev);
	pci_free_irq_vectors(pdev);
err_free_fpga_device:
	if (fpga_dev)
		kfree(fpga_dev);
err_free_base_device:
	if (base_dev)
		kfree(base_dev);
	bdev = NULL;
err_clear_master:
	pci_clear_master(pdev);
err_disable_device:
	pci_clear_mwi(pdev);
	pci_disable_device(pdev);
err_out:
	return err;
}

struct hw_info_table *base_device_get_hw_table(base_device *base_dev)
{
	int err;
	fpga_device *fpga_dev;

	fpga_dev = (fpga_device *)pci_get_drvdata(base_dev->pdev);
	if (fpga_dev == NULL) {
		pr_err("Cannot get Compas Device\n");
		err = -EFAULT;
		goto out;
	}
	return fpga_dev->hw_table;
out:
	return ERR_PTR(err);
}
EXPORT_SYMBOL(base_device_get_hw_table);

base_device	*base_device_get(unsigned int vendor,
							unsigned int device,
							struct pci_dev *from)
{
	int err = 0;
	struct pci_dev *pdev 		= NULL;
	fpga_device *fpga_dev 	= NULL;
	base_device *base_dev 		= NULL;

	pdev = pci_get_device(vendor, device, from);
	if (pdev == NULL) {
		pr_err("Cannot get PCI Device\n");
		err = -ENXIO;
		goto out;
	}

	fpga_dev = (fpga_device *)pci_get_drvdata(pdev);
	if (fpga_dev == NULL) {
		pr_err("Cannot get Compas Device\n");
		err = -EFAULT;
		goto out;
	}

	base_dev = fpga_dev->bdev;
	if (base_dev == NULL) {
		pr_err("Cannot get Base Device\n");
		err = -EFAULT;
		goto out;
	}

	return base_dev;

out:
	return ERR_PTR(err);
}
EXPORT_SYMBOL(base_device_get);

static void base_device_remove(struct pci_dev *pdev)
{
    fpga_device *fpga_dev = (fpga_device *)pci_get_drvdata(pdev);
    base_device *base_dev = fpga_dev ? fpga_dev->bdev : NULL;
    int msi_msix_enabled = 0;
    
    pci_set_drvdata(pdev, NULL);
    
    if (base_dev) {
        msi_msix_enabled = base_dev->msi_msix_enabled;
    }
    
    if (base_dev) {
        base_device_free_irq(base_dev);
    }
    
    pci_free_irq_vectors(pdev);
    
    if (base_dev) {
        kfree(base_dev);
    }
    
    if (fpga_dev) {
        kfree(fpga_dev);
    }
    
    pci_release_regions(pdev);
    pci_clear_master(pdev);
    pci_clear_mwi(pdev);
    pci_disable_device(pdev);
}

static struct pci_driver base_device_driver = {
		.name 		= BASE_PCI_DEVICE_NAME,
		.id_table 	= base_pci_id,
		.probe 		= base_device_probe,
		.remove 	= base_device_remove
};

static int __init base_driver_init(void)
{
	int err;
	bool device_found = false;
	struct pci_dev *dev = NULL;

	while ((dev = pci_get_device(BASE_PCI_VENDOR_ID, PCI_ANY_ID, dev))) {
		if (dev->device == BASE_PCI_DEVICE_ID
		||  dev->device == BASE_PCI_ARGUS_ID
		||  dev->device == BASE_PCI_RISCV_NPU_ID
		||  dev->device == BASE_PCI_NEW_ARGUS_ID) {
				base_pci_id->device = dev->device;
				base_device_driver.id_table = base_pci_id;
				device_found = true;
				break;
			}
	}
	if (device_found == false) {
		pr_err("base_device_driver: no device found!\n");
		return -ENODEV;
	}
	err = pci_register_driver(&base_device_driver);
	if (err)
		return err;

	// pci_register_driver() succeeds even if the probe failed
	if (bdev == NULL) {
		pr_err("base_device_driver: device could not be initialized!\n");
		pci_unregister_driver(&base_device_driver);
		return -ENODEV;
	}
	pr_info("module loaded\n");
	return 0;
}

static void __exit base_driver_exit(void)
{
	pci_unregister_driver(&base_device_driver);
	pr_info("module unloaded\n");
}

module_init(base_driver_init);
module_exit(base_driver_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("COMPAS LAB, Stony Brook University");
MODULE_DESCRIPTION("COMPAS FPGA PCIe Driver");
