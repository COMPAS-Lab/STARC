package DpuComponents

import spinal.core._
import spinal.lib._
import CompileType._

class xpm_memory_spram(wordWidth: Int, depth: Int, memType: String) extends BlackBox {
  val generic = new Generic {
    val ADDR_WIDTH_A = log2Up(depth)
    val BYTE_WRITE_WIDTH_A = wordWidth
    val MEMORY_PRIMITIVE = memType
    val MEMORY_SIZE = wordWidth * depth
    val READ_DATA_WIDTH_A = wordWidth
    val READ_LATENCY_A = 3
    val WRITE_DATA_WIDTH_A = wordWidth
    val WRITE_MODE_A = "write_first"
  }

  val io = new Bundle {
    val addra = in UInt (log2Up(depth) bits)
    val clka, rsta, ena, wea = in Bool
    val dina = in UInt (wordWidth bits)
    val douta = out UInt (wordWidth bits)
    val regcea = in Bool
  }

  noIoPrefix()
  mapCurrentClockDomain(clock = io.clka)
}

class xpm_memory_tdpram(wordWidth: Int, depth: Int, memType: String) extends BlackBox {
  val generic = new Generic {
    val ADDR_WIDTH_A = log2Up(depth)
    val ADDR_WIDTH_B = log2Up(depth)
    val AUTO_SLEEP_TIME = 0
    val BYTE_WRITE_WIDTH_A = 8
    val BYTE_WRITE_WIDTH_B = 8
    val CLOCKING_MODE = "common_clock"
    val ECC_MODE = "no_ecc"
    val MEMORY_INIT_FILE = "none"
    val MEMORY_INIT_PARAM = "0"
    val MEMORY_OPTIMIZATION = "true"
    val MEMORY_PRIMITIVE = memType
    val MEMORY_SIZE = wordWidth * depth
    val READ_RESET_VALUE_A = "0"
    val READ_RESET_VALUE_B = "0"
    val USE_EMBEDDED_CONSTRAINT = 0
    val WAKEUP_TIME = "disable_sleep"
    val READ_DATA_WIDTH_A = wordWidth
    val READ_DATA_WIDTH_B = wordWidth
    val READ_LATENCY_A = 3
    val READ_LATENCY_B = 3
    val WRITE_DATA_WIDTH_A = wordWidth
    val WRITE_DATA_WIDTH_B = wordWidth
    val WRITE_MODE_A = "no_change"
    val WRITE_MODE_B = "no_change"
  }

  val io = new Bundle {
    val addra, addrb = in UInt (log2Up(depth) bits)
    val clka, rsta, rstb, ena, enb = in Bool
    val wea, web = in UInt(wordWidth/8 bits)
    val dina, dinb = in UInt(wordWidth bits)
    val douta, doutb = out UInt(wordWidth bits)
    val regcea, regceb = in Bool
    val sleep = in Bool
  }

  noIoPrefix()
  mapCurrentClockDomain(clock = io.clka)
}

class WeightRamForDpu(dpuConfig: DpuConfig) extends Component {
  val io = new Bundle {
    val addrIn = in UInt(log2Up(dpuConfig.WEIGHTS_RAM_DEPTH)+1 bits)
    val addrOut = in UInt(log2Up(dpuConfig.WEIGHTS_RAM_DEPTH)+1 bits)
    val dataInVec = in Vec(UInt(dpuConfig.WORD_WIDTH bits), dpuConfig.NUM_MULTS_PER_DPU)
    val wrEn = in UInt(dpuConfig.NUM_MULTS_PER_DPU bits)
    val dataOutVec = out Vec(UInt(dpuConfig.WORD_WIDTH bits), dpuConfig.NUM_MULTS_PER_DPU)
  }

  //Combining Ultraram for multiple multipliers
  if (dpuConfig.WMEM_TYPE == "ultra") {
    val wordsPerUramPort = (72.0 / dpuConfig.WORD_WIDTH.toDouble).floor.toInt
    val numUrams = (dpuConfig.NUM_MULTS_PER_DPU.toDouble / (wordsPerUramPort.toDouble)).ceil.toInt
    val memDepth = dpuConfig.WEIGHTS_RAM_DEPTH * 2
    val mems = Array.fill(numUrams)(
      new xpm_memory_tdpram(wordsPerUramPort * dpuConfig.WORD_WIDTH, memDepth, dpuConfig.WMEM_TYPE))

    for (ramIdx <- 0 until numUrams) {
      mems(ramIdx).io.web := 0
      mems(ramIdx).io.dinb := 0
      mems(ramIdx).io.addra := Delay(io.addrIn,2)
      mems(ramIdx).io.addrb := io.addrOut
      Array(mems(ramIdx).io.rsta, mems(ramIdx).io.rstb, mems(ramIdx).io.sleep).foreach(_ := False)
      Array(mems(ramIdx).io.ena, mems(ramIdx).io.enb,
        mems(ramIdx).io.regcea, mems(ramIdx).io.regceb).foreach(_ := True)
      //Array(mems(ramIdx).io.wea, mems(ramIdx).io.web).foreach(_ <> io.wrEn) Old method doesn't work for R-Maj

      for (portIdx <- 0 until wordsPerUramPort) {
        val currWordIdx = ramIdx * wordsPerUramPort + portIdx
        io.dataOutVec(currWordIdx) := Delay(mems(ramIdx).io.doutb.subdivideIn(dpuConfig.WORD_WIDTH bits)(portIdx),2)
        mems(ramIdx).io.dina.subdivideIn(dpuConfig.WORD_WIDTH bits)(portIdx) := Delay(io.dataInVec(currWordIdx),2)
        mems(ramIdx).io.wea.subdivideIn(dpuConfig.WORD_WIDTH / 8 bits)(portIdx).setAllTo(Delay(io.wrEn(currWordIdx),2))
      }
    }

  //Or using standalone BRAM for multipliers
  } else {
    val mems = Array.fill(dpuConfig.NUM_MULTS_PER_DPU)(
      new xpm_memory_tdpram(dpuConfig.WORD_WIDTH, dpuConfig.WEIGHTS_RAM_DEPTH*2, dpuConfig.WMEM_TYPE))
    for (idx <- 0 until dpuConfig.NUM_MULTS_PER_DPU) {
      mems(idx).io.rsta := False
	  mems(idx).io.rstb := False
	  mems(idx).io.sleep := False
      mems(idx).io.addra <> io.addrIn
	  mems(idx).io.addrb <> io.addrOut
      mems(idx).io.ena := True
	  mems(idx).io.enb := True
      mems(idx).io.regcea := True
	  mems(idx).io.regceb := True
      mems(idx).io.wea.setAllTo(io.wrEn(idx))
	  mems(idx).io.web := 0
      mems(idx).io.dina <> io.dataInVec(idx)
	  mems(idx).io.dinb := 0
      mems(idx).io.doutb <> io.dataOutVec(idx)
    }
  }
}

//Temporary memory for rearranging Row-Major Data
class TempRamForWeights(dpuConfig: DpuConfig) extends Component {
  val io = new Bundle {
    val iaddr = in Vec(UInt(log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU)+1 bits), dpuConfig.TEMP_WDITH)
	val oaddr = in UInt(log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU)+1 bits)
    val dataInVec = in Vec(UInt(dpuConfig.WORD_WIDTH bits), dpuConfig.TEMP_WDITH)
    val wrEn = in Bool
    val dataOutVec = out Vec(UInt(dpuConfig.WORD_WIDTH bits), dpuConfig.TEMP_WDITH)
  }
    val mems = Array.fill(dpuConfig.TEMP_WDITH)(
      new xpm_memory_tdpram(dpuConfig.WORD_WIDTH, 2 * dpuConfig.MAX_NUM_WEI_PER_DPU, "block"))
    for (idx <- 0 until dpuConfig.TEMP_WDITH) {
      mems(idx).io.rsta := False
	  mems(idx).io.rstb := False
	  mems(idx).io.sleep := False
      mems(idx).io.addra <> io.iaddr(idx)
	  mems(idx).io.addrb <> io.oaddr
      mems(idx).io.ena := True
	  mems(idx).io.enb := True
      mems(idx).io.regcea := True
	  mems(idx).io.regceb := True
      mems(idx).io.wea := (default -> io.wrEn)
	  mems(idx).io.web := 0
      mems(idx).io.dina <> io.dataInVec(idx)
	  mems(idx).io.dinb := 0
      mems(idx).io.doutb <> io.dataOutVec(idx)
    }
  }
