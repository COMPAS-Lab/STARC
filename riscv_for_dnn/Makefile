# exporting parameters to generate MVM unit correctly
include src/mvm/mvm_params
export

###############
## Targets
###############

# Target to generation DPU RTL which is used for MVM
dpu_rtl:
	echo "*********************************"
	echo "If JDK is not installed in your system, refer to src/dpu-generator/README.md and re-run the make command after installation"
	echo "*********************************"
	cd src/dpu-generator/ && pwd && mkdir -p target/verilog_files && sbt "runMain DpuComponents.DpuArrayTopGener $(num_mults) $(num_dpu) async ultra $(max_num_wei_per_dpu) $(max_num_grps) 4 1 $(num_rows)"
	touch dpu_rtl.tmp

# Target to generate DPU wrapper and other RTL files needed for MVM
mvm_rtl: dpu_rtl.tmp
	perl bin/genDpuArrayTopWrapper.pl $(num_mults) $(num_dpu) $(max_num_wei_per_dpu) $(max_num_grps) $(num_rows)
	touch mvm_rtl.tmp

vivado_gui:
	if [ -d "./vivado_proj" ]; then \
		vivado ./vivado_proj/vivado_proj.xpr; \
	else \
		echo "Cannot find vivado project, please make create first"; \
	fi

#################
## Targets related to vivado
#################

# Create a fresh vivado project from tcl script
create:
	if [ -d "./vivado_proj_core" ]; then \
		echo "Vivado project already exists."; \
	else \
		vivado -mode tcl -source create_proj.tcl; \
	fi

# Create a fresh vivado project containing only RISCVNpu core from tcl script
create_core:
	if [ -d "./vivado_proj" ]; then \
		echo "Vivado project already exists. Remove that to create a new project"; \
	else \
		vivado -mode tcl -source create_core.tcl; \
	fi

# Synthesise the project
synth:
	if [ -d "./vivado_proj" ]; then \
		vivado -mode tcl ./vivado_proj/*.xpr -source ./scripts/start_synth.tcl; \
	else \
		echo "Cannot find vivado project, please make create first"; \
	fi

# Implement the project
impl:
	if [ -d "./vivado_proj" ]; then \
		vivado -mode tcl ./vivado_proj/*.xpr -source ./scripts/start_impl.tcl; \
	else \
		echo "Cannot find vivado project, please make create first"; \
	fi

# Generate bitstream for the project
bit:
	if [ -d "./vivado_proj" ]; then \
		vivado -mode tcl ./vivado_proj/*.xpr -source ./scripts/write_bitstream.tcl; \
	else \
		echo "Cannot find vivado project, please make create first"; \
	fi

# Overwrite the existing project creation tcl script
commit:
	if [ -d "./vivado_proj" ]; then \
		vivado -mode tcl ./vivado_proj/*.xpr -source ./scripts/checkin_hw_design.tcl; \
		echo "exit" >> ./create_proj.tcl; \
	else \
		echo "Cannot find vivado project, please make create first"; \
	fi

##################
# Default target for all tmp files
%.tmp:
	make $*

dummy:
	rm -rf *log

clean:
	rm -rf *.tmp
	rm -rf *.out
	rm -rf vivado*

