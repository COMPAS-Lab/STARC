package DpuComponents.Dsp

import DpuComponents.DpuConfig
import spinal.core._
import spinal.lib._
import DpuComponents.DataFormat._

class multfp32() extends BlackBox {
  val io = new Bundle {
    val aclk = in Bool
    val aresetn = in Bool
    val s_axis_a_tdata = in UInt(32 bits)
    val s_axis_a_tvalid = in Bool
    val s_axis_b_tdata = in UInt(32 bits)
    val s_axis_b_tvalid = in Bool
    val m_axis_result_tdata = out UInt(32 bits)
    val m_axis_result_tvalid = out Bool
  }

  noIoPrefix()
  mapCurrentClockDomain(clock = io.aclk)
}

class multfixed_core(dpuConfig: DpuConfig) extends BlackBox {
  val io = new Bundle {
    val CLK, SCLR = in Bool
    val A, B = in UInt(dpuConfig.WORD_WIDTH bits)
    val P = out UInt(dpuConfig.WORD_WIDTH bits)
  }

  noIoPrefix()
  mapCurrentClockDomain(clock = io.CLK)
}

class Mult(dpuConfig: DpuConfig) extends Component {
  val io = new Bundle {
    val softrstn = in Bool
    val inputA, inputB = slave Flow(UInt(dpuConfig.WORD_WIDTH bits))
    val outputP = master Flow(UInt(dpuConfig.WORD_WIDTH bits))
  }

  if (dpuConfig.DATA_FORMAT == FLOAT32) {
    val multCore = new multfp32
    multCore.io.aresetn <> io.softrstn
    multCore.io.s_axis_a_tdata <> io.inputA.payload
    multCore.io.s_axis_a_tvalid <> io.inputA.valid
    multCore.io.s_axis_b_tdata <> io.inputB.payload
    multCore.io.s_axis_b_tvalid <> io.inputB.valid
    multCore.io.m_axis_result_tdata <> io.outputP.payload
    multCore.io.m_axis_result_tvalid <> io.outputP.valid
  } else {
    val multCore = new multfixed_core(dpuConfig)
    multCore.io.SCLR := !io.softrstn
    multCore.io.A <> io.inputA.payload
    multCore.io.B <> io.inputB.payload
    multCore.io.P <> io.outputP.payload
    io.outputP.valid := Delay(io.inputA.valid, dpuConfig.MULT_LATENCY)
  }
}
