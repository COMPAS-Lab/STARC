#create_pblock pblock_ddr
#resize_pblock [get_pblocks pblock_ddr] -add {CLOCKREGION_X4Y0:CLOCKREGION_X5Y2}
#add_cells_to_pblock [get_pblocks pblock_ddr] [get_cells -quiet [list #    shell_wrapper_i/shell_i/ddr4_0 #    shell_wrapper_i/shell_i/axi_interconnect_2 #    bluebox/bbox/mem_reader #    bluebox/bbox/mem_writer #]]

#create_pblock pblock_pcie
#resize_pblock [get_pblocks pblock_pcie] -add {CLOCKREGION_X6Y0:CLOCKREGION_X7Y3}
#resize_pblock [get_pblocks pblock_pcie] -add {CLOCKREGION_X5Y0:CLOCKREGION_X5Y1}
#add_cells_to_pblock [get_pblocks pblock_pcie] [get_cells -quiet [list #    shell_wrapper_i/shell_i/pcie #    shell_wrapper_i/shell_i/axi_interconnect_0 #    shell_wrapper_i/shell_i/MsixPrepherial #    shell_wrapper_i/shell_i/axi_dma_0 #    shell_wrapper_i/shell_i/axis_data_fifo_0 #    shell_wrapper_i/shell_i/axi_interconnect_1 #    bluebox/control #    bluebox/bbox/epoch_control #    shell_wrapper_i/shell_i/hbm/axi_interconnect_0 #]]

#create_pblock pblock_pcie_ddr
#add_cells_to_pblock [get_pblocks pblock_pcie_ddr] [get_cells -quiet [list shell_wrapper_i/shell_i/MsixPrepherial shell_wrapper_i/shell_i/axi_dma_0 shell_wrapper_i/shell_i/axi_interconnect_0 shell_wrapper_i/shell_i/axi_interconnect_1 shell_wrapper_i/shell_i/axi_interconnect_2 shell_wrapper_i/shell_i/axis_data_fifo_0 shell_wrapper_i/shell_i/ddr4_0 shell_wrapper_i/shell_i/hbm/axi_interconnect_0 shell_wrapper_i/shell_i/pcie]]
#resize_pblock [get_pblocks pblock_pcie_ddr] -add {CLOCKREGION_X6Y3:CLOCKREGION_X7Y3 CLOCKREGION_X4Y0:CLOCKREGION_X7Y2}

#create_pblock pblock_shell
#add_cells_to_pblock [get_pblocks pblock_shell] [get_cells -quiet [list shell_wrapper_i/*]]
#resize_pblock [get_pblocks pblock_shell] -add {CLOCKREGION_X0Y0:CLOCKREGION_X7Y5}

#set_property PARENT pblock_hbm [get_pblocks pblock_hbm_reader]
#create_pblock pblock_hbm_reader
#resize_pblock [get_pblocks pblock_hbm_reader] -add {CLOCKREGION_X4Y0:CLOCKREGION_X7Y0}
#add_cells_to_pblock [get_pblocks pblock_hbm_reader] [get_cells -quiet [list bluebox/bbox/hbm_reader ]]

#create_pblock pblock_clp
#resize_pblock [get_pblocks pblock_clp] -add {CLOCKREGION_X0Y4:CLOCKREGION_X7Y11 CLOCKREGION_X0Y3:CLOCKREGION_X5Y3 CLOCKREGION_X0Y0:CLOCKREGION_X3Y2}

#create_pblock pblock_riscv
#add_cells_to_pblock [get_pblocks pblock_riscv] [get_cells -quiet i_RiscvNpu_wrapper/riscv_top_0/*]
#add_cells_to_pblock [get_pblocks pblock_riscv] [get_cells i_RiscvNpu_wrapper/riscv_top_0]
#resize_pblock [get_pblocks pblock_riscv] -add {CLOCKREGION_X0Y0:CLOCKREGION_X3Y1}

#create_pblock pblock_TM
#add_cells_to_pblock [get_pblocks pblock_TM] [get_cells -quiet i_RiscvNpu_wrapper/npu_top_0/i_tensor_manager_top/*]
#add_cells_to_pblock [get_pblocks pblock_TM] [get_cells i_RiscvNpu_wrapper/npu_top_0/i_tensor_manager_top]
#add_cells_to_pblock [get_pblocks pblock_TM] [get_cells -quiet i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/*]
#add_cells_to_pblock [get_pblocks pblock_TM] [get_cells i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top]
#resize_pblock [get_pblocks pblock_TM] -add {CLOCKREGION_X0Y5:CLOCKREGION_X7Y7 CLOCKREGION_X0Y8:CLOCKREGION_X3Y8}

#create_pblock pblock_MFU1
#add_cells_to_pblock [get_pblocks pblock_MFU1] [get_cells -quiet i_RiscvNpu_wrapper/npu_top_0/i_mfu_1/*]
#add_cells_to_pblock [get_pblocks pblock_MFU1] [get_cells i_RiscvNpu_wrapper/npu_top_0/i_mfu_1]
#resize_pblock [get_pblocks pblock_MFU1] -add {CLOCKREGION_X4Y7:CLOCKREGION_X7Y8}

#create_pblock pblock_MFU2
#add_cells_to_pblock [get_pblocks pblock_MFU2] [get_cells -quiet i_RiscvNpu_wrapper/npu_top_0/i_mfu_2/*]
#add_cells_to_pblock [get_pblocks pblock_MFU2] [get_cells i_RiscvNpu_wrapper/npu_top_0/i_mfu_2]
#resize_pblock [get_pblocks pblock_MFU2] -add {CLOCKREGION_X4Y6:CLOCKREGION_X7Y7}

#create_pblock pblock_NPU
#add_cells_to_pblock [get_pblocks pblock_NPU] [get_cells -quiet i_RiscvNpu_wrapper/*]
#add_cells_to_pblock [get_pblocks pblock_NPU] [get_cells i_RiscvNpu_wrapper/]
#resize_pblock [get_pblocks pblock_NPU] -add {CLOCKREGION_X0Y4:CLOCKREGION_X7Y7}

#create_pblock pblock_RISCV
#add_cells_to_pblock [get_pblocks pblock_NPU] [get_cells -quiet i_RiscvNpu_wrapper/riscv_top_0/*]
#add_cells_to_pblock [get_pblocks pblock_NPU] [get_cells i_RiscvNpu_wrapper/riscv_top_0/]
#resize_pblock [get_pblocks pblock_NPU] -add {CLOCKREGION_X0Y2:CLOCKREGION_X7Y3}

#create_pblock pblock_SMLN
#add_cells_to_pblock [get_pblocks pblock_SMLN] [get_cells -quiet i_RiscvNpu_wrapper/npu_top_0/i_layernorm/*]
#add_cells_to_pblock [get_pblocks pblock_SMLN] [get_cells i_RiscvNpu_wrapper/npu_top_0/i_layernorm]
#add_cells_to_pblock [get_pblocks pblock_SMLN] [get_cells -quiet i_RiscvNpu_wrapper/npu_top_0/i_softmax/*]
#add_cells_to_pblock [get_pblocks pblock_SMLN] [get_cells i_RiscvNpu_wrapper/npu_top_0/i_softmax]
#resize_pblock [get_pblocks pblock_SMLN] -add {CLOCKREGION_X0Y0:CLOCKREGION_X3Y3}

#create_pblock pblock_clp_slr1

#resize_pblock [get_pblocks pblock_clp_slr1] -add {CLOCKREGION_X0Y4:CLOCKREGION_X7Y7}

#create_pblock pblock_clp_slr0
#resize_pblock [get_pblocks pblock_clp_slr0] -add {CLOCKREGION_X0Y3:CLOCKREGION_X5Y3 CLOCKREGION_X0Y0:CLOCKREGION_X3Y2}

#create_pblock pblock_1
#resize_pblock [get_pblocks pblock_1] -add {CLOCKREGION_X1Y4:CLOCKREGION_X6Y7}
#create_pblock pblock_2
#resize_pblock [get_pblocks pblock_2] -add {CLOCKREGION_X1Y8:CLOCKREGION_X6Y11}
#create_pblock pblock_3
#resize_pblock [get_pblocks pblock_3] -add {CLOCKREGION_X1Y1:CLOCKREGION_X6Y3}

#for {set idx 0} {$idx < 8} {incr idx} {
#    if {$idx < 2} {
#        add_cells_to_pblock [get_pblocks pblock_3] [get_cells -quiet -hier [format "*dpuCells_%d*" $idx]]
#    } elseif {$idx < 5} {
#        add_cells_to_pblock [get_pblocks pblock_1] [get_cells -quiet -hier [format "*dpuCells_%d*" $idx]]
#    } else {
#        add_cells_to_pblock [get_pblocks pblock_2] [get_cells -quiet -hier [format "*dpuCells_%d*" $idx]]
#    }
#}



