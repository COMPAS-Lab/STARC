package DpuComponents.Dsp

import spinal.core._

class subfp32 extends BlackBox {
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
