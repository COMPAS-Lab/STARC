package DpuComponents

import spinal.core._
import org.slf4j.Logger
import org.slf4j.LoggerFactory

object DataFormat extends Enumeration {
  type DataFormat = Value
  val FLOAT32, FIXED16 = Value
}

object CompileType extends Enumeration {
  type CompileType = Value
  val SIMU, IMPL = Value
}

import DpuComponents.DataFormat._
import DpuComponents.CompileType._

class DpuConfig(
                  val WORD_WIDTH: Int = 32,
                  val NUM_MULTS_PER_DPU: Int,
                  val NUM_DPUS: Int,
                  val MAX_NUM_WEI_PER_DPU: Int,
                  val MAX_NUM_GRPS: Int,
                  val DATA_FORMAT: DataFormat = FLOAT32,
                  val COMPILE_TYPE: CompileType = SIMU,
                  val IN_PIPESTAGE: Int = 0,
                  val OUT_PIPESTAGE: Int = 0,
                  val SOFT_RST_KIND: ResetKind = SYNC,
                  val WMEM_TYPE: String = "block",
                  val NUM_ROWS : Int
                ) {

  def WEIGHTS_RAM_DEPTH: Int = MAX_NUM_WEI_PER_DPU * MAX_NUM_GRPS

  def ADD_LATENCY: Int = if (DATA_FORMAT == FLOAT32) 11 else 1

  def MULT_LATENCY: Int = if (DATA_FORMAT == FLOAT32) 8 else 1

  def ADDER_TREE_LATENCY: Int = ADD_LATENCY * log2Up(NUM_MULTS_PER_DPU)

  def NONLIN_FUNC_LATENCY: Int = ADD_LATENCY * 2 + MULT_LATENCY

  def NONLIN_CELL_LATENCY: Int = 2 * NONLIN_FUNC_LATENCY + 2 * MULT_LATENCY + ADD_LATENCY

  def SIG3_DELAY: Int = MULT_LATENCY + ADD_LATENCY + NONLIN_FUNC_LATENCY

  def ELEMMUL_ADDTREE_LATENCY: Int = MULT_LATENCY + ADDER_TREE_LATENCY

  def DPU_LATENCY: Int = ELEMMUL_ADDTREE_LATENCY + ADD_LATENCY
  
  def TEMP_WDITH: Int = NUM_MULTS_PER_DPU / NUM_DPUS

  //logging
  val logger = LoggerFactory.getLogger("DPUConfigLog")
  var msg: String = 
      s"\n===========Argus DPUGen Config Log============\n" +
      s"#Mults per DPU: $NUM_MULTS_PER_DPU \n" + 
      s"#DPUs: $NUM_DPUS \n" +
      s"#ROWs: $NUM_ROWS \n" +
      s"DSP usages: ${NUM_MULTS_PER_DPU*NUM_DPUS*2} \n" +
      s"DPU Latency: $DPU_LATENCY \n" +
      s"Max WeightMem depth: $WEIGHTS_RAM_DEPTH \n"
  msg += s"===========Argus DPUGen Config Log============\n"

  logger.debug(msg)
}

case class DpuConfigException(msg: String) extends Exception(msg) {
  override def getMessage: String = "Parameter Violation found: " + msg
}

case class DpuConfigWarning(msg: String) extends Exception(msg) {
  override def getMessage: String = "Parameter Warning found: " + msg
}

object DpuConfig {
  def apply(
             WORD_WIDTH: Int = 32,
             NUM_MULTS_PER_DPU: Int,
             NUM_DPUS: Int,
             MAX_NUM_WEI_PER_DPU: Int = 32,
             MAX_NUM_GRPS: Int = 256,
             DATA_FORMAT: DataFormat = FLOAT32,
             COMPILE_TYPE: CompileType = SIMU,
             IN_PIPESTAGE: Int = 0,
             OUT_PIPESTAGE: Int = 3,
             SOFT_RST_KIND: ResetKind = SYNC,
             WMEM_TYPE: String = "block",
             NUM_ROWS: Int
           ): DpuConfig = {
    //Parameter correctness check
    val dpuConfigInst = new DpuConfig(WORD_WIDTH, NUM_MULTS_PER_DPU, NUM_DPUS,
      MAX_NUM_WEI_PER_DPU, MAX_NUM_GRPS, DATA_FORMAT, COMPILE_TYPE, IN_PIPESTAGE,
      OUT_PIPESTAGE, SOFT_RST_KIND, WMEM_TYPE, NUM_ROWS)

    try {
      if (dpuConfigInst.NUM_MULTS_PER_DPU % 2 != 0)
        throw DpuConfigException("NUM_MULTS_PER_DPU should be even!")
    } catch {
      case e: DpuConfigException => {
        println(e.getMessage)
        System.exit(1)
      }
    }

    try {
      if (dpuConfigInst.WEIGHTS_RAM_DEPTH > 2048 && dpuConfigInst.WMEM_TYPE == "ultra")
        throw DpuConfigWarning("Using on-chip memory for this model can result in RAM under-utilization.")
    } catch {
      case e: DpuConfigWarning => {
        println(e.getMessage + " Continue? (Y/n):")
        val userIns = scala.io.StdIn.readLine()
        if(userIns == "n") System.exit(1)
      }
    }

    val memUsage: Double =
      (dpuConfigInst.NUM_MULTS_PER_DPU * dpuConfigInst.NUM_DPUS
        * dpuConfigInst.WEIGHTS_RAM_DEPTH * dpuConfigInst.WORD_WIDTH).toDouble / 1024.0 / 1024.0
    println("Approximate memory usage: " + memUsage.toString + "Mbs")

    dpuConfigInst
  }
}
