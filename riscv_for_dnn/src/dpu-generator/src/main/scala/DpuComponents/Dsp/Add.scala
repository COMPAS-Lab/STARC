package DpuComponents.Dsp

import DpuComponents.DataFormat._
import DpuComponents.DpuConfig
import spinal.core._
import spinal.lib._

class addfp32() extends BlackBox {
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

class axis_32bit_fifo() extends BlackBox {
  val io = new Bundle {
    val s_axis_aclk = in Bool
    val s_axis_aresetn = in Bool
    val s_axis_tdata = in UInt(32 bits)
    val s_axis_tvalid = in Bool
    val m_axis_tready = in Bool
    val m_axis_tdata = out UInt(32 bits)
    val m_axis_tvalid = out Bool
  }

  noIoPrefix()
  mapCurrentClockDomain(clock = io.s_axis_aclk)
}

class addfixed_core(dpuConfig: DpuConfig) extends BlackBox {
  val io = new Bundle {
    val CLK, SCLR = in Bool
    val A, B = in UInt(dpuConfig.WORD_WIDTH bits)
    val S = out UInt(dpuConfig.WORD_WIDTH bits)
  }

  noIoPrefix()
  mapCurrentClockDomain(clock = io.CLK)
}

class Add(dpuConfig: DpuConfig) extends Component {
  val io = new Bundle {
    val softrstn = in Bool
    val inputA, inputB = slave Flow(UInt(dpuConfig.WORD_WIDTH bits))
    val outputS = master Flow(UInt(dpuConfig.WORD_WIDTH bits))
  }

  if (dpuConfig.DATA_FORMAT == FLOAT32) {
    val addCore = new addfp32
    addCore.io.aresetn <> io.softrstn
    addCore.io.s_axis_a_tdata <> io.inputA.payload
    addCore.io.s_axis_a_tvalid <> io.inputA.valid
    addCore.io.s_axis_b_tdata <> io.inputB.payload
    addCore.io.s_axis_b_tvalid <> io.inputB.valid
    addCore.io.m_axis_result_tdata <> io.outputS.payload
    addCore.io.m_axis_result_tvalid <> io.outputS.valid
  } else {
    val addCore = new addfixed_core(dpuConfig)
    addCore.io.SCLR := !io.softrstn
    addCore.io.A <> io.inputA.payload
    addCore.io.B <> io.inputB.payload
    addCore.io.S <> io.outputS.payload
    io.outputS.valid := Delay(io.inputA.valid, dpuConfig.ADD_LATENCY)
  }
}

class FIFO(dpuConfig: DpuConfig) extends Component {
  val io = new Bundle {
    val softrstn, read = in Bool
    val inputA = slave Flow(UInt(dpuConfig.WORD_WIDTH bits))
    val outputS = master Flow(UInt(dpuConfig.WORD_WIDTH bits))
  }
    val fifoCore = new axis_32bit_fifo
    fifoCore.io.s_axis_aresetn <> io.softrstn
    fifoCore.io.s_axis_tdata <> io.inputA.payload
    fifoCore.io.s_axis_tvalid <> io.inputA.valid
    fifoCore.io.m_axis_tdata <> io.outputS.payload
    fifoCore.io.m_axis_tvalid <> io.outputS.valid
	fifoCore.io.m_axis_tready <> io.read
}

class WideFIFO(dpuConfig: DpuConfig) extends Component {
  val io = new Bundle {
    val softrstn, read = in Bool
    val inputA = Vec(slave Flow(UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_MULTS_PER_DPU)
    val outputS = Vec(master Flow(UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_MULTS_PER_DPU)
  }
    val fifoCore = Array.fill(dpuConfig.NUM_MULTS_PER_DPU) (new axis_32bit_fifo)
    for (i <- 0 until dpuConfig.NUM_MULTS_PER_DPU) {
        fifoCore(i).io.s_axis_aresetn <> io.softrstn
        fifoCore(i).io.s_axis_tdata <> io.inputA(i).payload
        fifoCore(i).io.s_axis_tvalid <> io.inputA(i).valid
        fifoCore(i).io.m_axis_tdata <> io.outputS(i).payload
        fifoCore(i).io.m_axis_tvalid <> io.outputS(i).valid
        fifoCore(i).io.m_axis_tready <> io.read
    }
}

