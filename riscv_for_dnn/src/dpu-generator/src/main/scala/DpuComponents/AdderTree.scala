package DpuComponents

import spinal.core._
import spinal.lib._
import Dsp._
import scala.math.pow
import scala.math.log
import scala.math.floor
import scala.util.Sorting

class BinAdderTree(dpuConfig: DpuConfig, inputLen: Int) extends Component {
  val io = new Bundle {
    val softrstn = in Bool
    val inputVec = Vec(slave Flow(UInt(dpuConfig.WORD_WIDTH bits)), inputLen)
    val outData = master Flow(UInt(dpuConfig.WORD_WIDTH bits))
  }

  val inputLength = inputLen
  val adders = Array.fill(inputLen-1)(new Add(dpuConfig))
  adders.foreach(_.io.softrstn <> io.softrstn)

  var adderIdx, decreIdx: Int = 0
  for (i <- log2Up(inputLen)-1 downto 0) {
    decreIdx = pow(2, (i+1)).toInt
    for (j <- 0 until pow(2, i).toInt) {
      if (i == log2Up(inputLen)-1) {
        adders(adderIdx).io.inputA <> io.inputVec(adderIdx*2)
        adders(adderIdx).io.inputB <> io.inputVec(adderIdx*2+1)
      } else {
        adders(adderIdx).io.inputA <> adders(adderIdx - decreIdx).io.outputS
        adders(adderIdx).io.inputB <> adders(adderIdx - decreIdx + 1).io.outputS
      }
      adderIdx += 1
      decreIdx -= 1
    }
  }

  adders(adders.length-1).io.outputS <> io.outData
}

class AdderTree(dpuConfig: DpuConfig) extends Component {
  val io = new Bundle {
    val softrstn = in Bool
    val inputVec = Vec(slave Flow(UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_MULTS_PER_DPU)
    val outData = master Flow(UInt(dpuConfig.WORD_WIDTH bits))
  }

  def isPow2(x: Int): Boolean = {
    var i = 2
    while(i <= x) {
      if (i == x) return true
      i *= 2
    }
    false
  }

  if(isPow2(dpuConfig.NUM_MULTS_PER_DPU)) {
    val innerTree = new BinAdderTree(dpuConfig, dpuConfig.NUM_MULTS_PER_DPU)
    innerTree.io.softrstn <> io.softrstn
    innerTree.io.inputVec <> io.inputVec
    innerTree.io.outData <> io.outData
  } else {
    val zeroFlow = Flow(UInt(dpuConfig.WORD_WIDTH bits))
    zeroFlow.payload := 0
    zeroFlow.valid := False

    // Create #input port list
    var numInPorts = Array[Int]()
    var restPorts = dpuConfig.NUM_MULTS_PER_DPU
    while (restPorts > 0) {
      val currNumPorts = pow(2, floor(log(restPorts)/log(2))).toInt
      numInPorts :+= currNumPorts
      restPorts -= currNumPorts
    }
    scala.util.Sorting.quickSort(numInPorts)

    val trees: Array[BinAdderTree] = numInPorts.map(new BinAdderTree(dpuConfig, _))
    val adders: Array[Add] = Array.fill(trees.size-1)(new Add(dpuConfig))
    var currSum = trees(0).inputLength
    for (idx <- 1 until numInPorts.size) {
      val delayStages = log2Up(trees(idx).inputLength) - log2Up(currSum)
      val delayedAdderRes: Flow[UInt] =
        DelayWithInit(if (idx == 1) trees(0).io.outData else adders(idx-2).io.outputS, delayStages * dpuConfig.ADD_LATENCY)(
          (x: Flow[UInt]) => when(!io.softrstn)(x := zeroFlow))
      adders(idx-1).io.softrstn <> io.softrstn
      adders(idx-1).io.inputA <> delayedAdderRes
      adders(idx-1).io.inputB <> trees(idx).io.outData
      currSum += trees(idx).inputLength
    }

    adders(trees.size-2).io.outputS <> io.outData
    var inPortId: Int = 0
    for (tree <- trees) {
      for (currTreeInIdx <- 0 until tree.inputLength) {
        tree.io.inputVec(currTreeInIdx) <> io.inputVec(inPortId)
        inPortId += 1
      }
      tree.io.softrstn <> io.softrstn
    }
  }
}