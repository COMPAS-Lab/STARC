# Definitional proc to organize widgets for parameters.
proc init_gui { IPINST } {
  ipgui::add_param $IPINST -name "Component_Name"
  ipgui::add_param $IPINST -name "numOfIntrs"

}

proc update_PARAM_VALUE.numOfIntrs { PARAM_VALUE.numOfIntrs } {
	# Procedure called to update numOfIntrs when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.numOfIntrs { PARAM_VALUE.numOfIntrs } {
	# Procedure called to validate numOfIntrs
	return true
}


proc update_MODELPARAM_VALUE.numOfIntrs { MODELPARAM_VALUE.numOfIntrs PARAM_VALUE.numOfIntrs } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.numOfIntrs}] ${MODELPARAM_VALUE.numOfIntrs}
}

