set_false_path -from [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/csr_wdata_delay0_reg*/C] -to [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/csr_wdata_delay1_reg*/D]
set_false_path -from [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/csr_en_delay0_reg*/C] -to [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/csr_en_delay1_reg*/D]
set_false_path -from [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/csr_addr_delay0_reg*/C] -to [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/csr_addr_delay1_reg*/D]
set_false_path -from [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/csr_wen_delay0_reg*/C] -to [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/csr_wen_delay1_reg*/D]
set_false_path -from [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/SB_flags_delay0_reg*/C] -to [get_pins i_RiscvNpu_wrapper/npu_top_0/i_scheduler_top/i_regfetch_dispatch/SB_flags_delay1_reg*/D]

set_false_path -from [get_pins {RiscvNpu_resetn_pipe2_reg[0]*/C}] -to [get_pins {i_RiscvNpu_wrapper/npu_top_0/*/D}]
set_false_path -from [get_pins {RiscvNpu_resetn_pipe2_reg[0]*/C}] -to [get_pins {i_RiscvNpu_wrapper/npu_top_0/*/RSTRAMB}]
set_false_path -from [get_pins {RiscvNpu_resetn_pipe2_reg[0]*/C}] -to [get_pins {i_RiscvNpu_wrapper/npu_top_0/*/RDEN}]
set_false_path -from [get_pins {RiscvNpu_resetn_pipe2_reg[0]*/C}] -to [get_pins {i_RiscvNpu_wrapper/npu_top_0/*/R}]

set_false_path -from [get_pins -hier -filter {name=~RiscvNpu_resetn_pipe2_reg[0]/C}]
set_false_path -from [get_pins -hier -filter {name=~RiscvNpu_resetn_pipe2_reg[0]_lopt_replica/C}]
set_false_path -from [get_pins -hier -filter {name=~RiscvNpu_resetn_pipe2_reg[0]_replica_2/C}]

set_false_path -from [get_pins -hier -filter {name=~i_RiscvNpu_wrapper/perf_monitor_0/out_*}]

set_false_path -to [get_pins -hier -filter {name=~shell_wrapper_i/shell_i/hbm_0/inst/ONE_STACK.u_hbm_top/ONE_STACK_HBM.hbm_one_stack_intf/HBM_SNGLBLI_INTF_*_INST/ARESET_N}]
