# Implements the design (and synthesizes it first if needed), then writes the
# bitstream to vivado_proj/vivado_proj.runs/<active implementation run>/top.bit
set run [current_run -implementation]
launch_runs $run -to_step write_bitstream -jobs 12
wait_on_run $run
puts "$run: [get_property STATUS $run]"
