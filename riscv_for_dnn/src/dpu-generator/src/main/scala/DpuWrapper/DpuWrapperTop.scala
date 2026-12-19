package DpuWrapper

import spinal.lib._
import spinal.core._
import DpuComponents._
import XilInfrastructure.AxiStream

class DpuWrapperTop(dpuConfig: DpuConfig) extends Component {
  val io = new Bundle {
    val dmaWeightDataIn = slave Stream (UInt(dpuConfig.WORD_WIDTH * dpuConfig.NUM_MULTS_PER_DPU bits))
    val dmaInputDataIn = slave Stream (UInt(dpuConfig.WORD_WIDTH * dpuConfig.NUM_MULTS_PER_DPU * dpuConfig.NUM_ROWS bits))
    val dmaDataOut = master(AxiStream(dpuConfig.WORD_WIDTH * dpuConfig.NUM_DPUS))
    val softrstn = in Bool()
    val dataLable = in UInt (3 bits)
    val doubleBuffLoad = in UInt (1 bits)
    val doubleBuffOp = in UInt (1 bits)
    val dimConfig = new Bundle {
      val numWeiPerDpu = in UInt (log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU) bits)
      val numGrpsVec = in UInt (log2Up(dpuConfig.MAX_NUM_GRPS) bits)
      val numWeixnumGrps = in UInt (log2Up(dpuConfig.WEIGHTS_RAM_DEPTH) bits)
    }
  }

  val dpuArray = new DpuArrayTop(dpuConfig)
  dpuArray.io.softrstn <> io.softrstn
  dpuArray.io.dataLable <> io.dataLable
  dpuArray.io.doubleBuffLoad <> io.doubleBuffLoad
  dpuArray.io.doubleBuffOp <> io.doubleBuffOp
  dpuArray.io.dimConfig <> io.dimConfig

  def inputConnector(inputW: Stream[UInt], inputData: Stream[UInt], dpu: DpuArrayTop) = {
    val dwidth = dpuConfig.WORD_WIDTH
    inputW.ready := True
    dpu.io.WdataIn.foreach( _.valid := inputW.valid)
    Vec(dpu.io.WdataIn.map(_.payload)) := inputW.payload.subdivideIn(dpuConfig.NUM_MULTS_PER_DPU slices)
    inputData.ready := True
    dpu.io.IdataIn.foreach( _.valid := inputData.valid)
    Vec(dpu.io.IdataIn.map(_.payload)) := inputData.payload.subdivideIn(dpuConfig.NUM_MULTS_PER_DPU * dpuConfig.NUM_ROWS slices)
    
  }

  def outputConnector(output: AxiStream, dpu: DpuArrayTop) = {
    val dwidth = dpuConfig.WORD_WIDTH
    output.data.valid := dpu.io.dataOut(0).valid
    output.tkeep.setAll()
    output.tlast := True
    output.data.payload := U(dpu.io.dataOut.map(_.payload).asBits())
  }

  inputConnector(io.dmaWeightDataIn, io.dmaInputDataIn, dpuArray)
  outputConnector(io.dmaDataOut, dpuArray)
}

object DpuWrapperTopGener {
  def createVerilog(path: String) {
    val spinalConfig = SpinalConfig(
      defaultConfigForClockDomains = ClockDomainConfig(
        resetKind = BOOT,
        clockEdge = RISING
      ),
      targetDirectory = path
    )

    val dpuConfig = DpuConfig(
      NUM_MULTS_PER_DPU = 16,
      NUM_DPUS = 24,
      SOFT_RST_KIND = SYNC,
      WMEM_TYPE = "ultra",
      MAX_NUM_WEI_PER_DPU = 16,
      MAX_NUM_GRPS = 64,
      IN_PIPESTAGE = 0,
      OUT_PIPESTAGE = 3,
      NUM_ROWS = 4
    )

    spinalConfig.generateVerilog(new DpuWrapperTop(dpuConfig))
  }
}
