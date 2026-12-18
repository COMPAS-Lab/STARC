set device "xcu280_0"
set bitstream [lindex $argv 1].bit
set probes [lindex $argv 1].ltx
set fullprobes [lindex $argv 1].ltx

open_hw_manager
connect_hw_server -url [lindex ${argv} 0]:3121
open_hw_target
current_hw_device [get_hw_devices ${device}]
refresh_hw_device -update_hw_probes false [lindex [get_hw_devices ${device}] 0]
set_property PROBES.FILE ${probes} [get_hw_devices ${device}]
set_property FULL_PROBES.FILE ${fullprobes} [get_hw_devices ${device}]
set_property PROGRAM.FILE ${bitstream} [get_hw_devices ${device}]
program_hw_devices [get_hw_devices ${device}]
refresh_hw_device [lindex [get_hw_devices] 0]
quit
