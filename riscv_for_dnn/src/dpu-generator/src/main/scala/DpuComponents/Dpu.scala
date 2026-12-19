package DpuComponents

import spinal.core._
import spinal.lib._
import DpuComponents.Dsp._

class Dpu(dpuConfig: DpuConfig, dpuId: Int) extends Component {
  val io = new Bundle {
    val softrstn = in Bool
    // data label: 001 -> input 010 -> weights 100 -> bias
    // 101 -> rowMaj Weights, 011-> colMaj Weigths
    val dataLabel = in UInt (3 bits)
    val doubleBuffLoad = in UInt (1 bits)
    val doubleBuffOp = in UInt (1 bits)
    val WdataIn = Vec(slave Flow (UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_MULTS_PER_DPU)
    val IdataIn = Vec(slave Flow (UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_MULTS_PER_DPU * dpuConfig.NUM_ROWS)
    val dataOut = master Flow (UInt(dpuConfig.WORD_WIDTH bits))
    val dimConfig = new Bundle {
      val numWeiPerDpu = in UInt(log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU) bits)
      val numGrpsVec = in UInt(log2Up(dpuConfig.MAX_NUM_GRPS) bits)
      val numWeixnumGrps = in UInt(log2Up(dpuConfig.WEIGHTS_RAM_DEPTH) bits) 
    }
  }

  //Constants
  val zeroFlow = Flow(UInt(dpuConfig.WORD_WIDTH bits))
  zeroFlow.valid := False
  zeroFlow.payload := 0
  //components
  val mults = Array.fill(dpuConfig.NUM_MULTS_PER_DPU * dpuConfig.NUM_ROWS)(new Mult(dpuConfig))
  val weightBram = new WeightRamForDpu(dpuConfig)
  val tempBram = new TempRamForWeights(dpuConfig)
  val biasRegs1 =
    Vec(RegInit(U(0, dpuConfig.WORD_WIDTH bits)), dpuConfig.MAX_NUM_WEI_PER_DPU)
  val biasRegs0 =
    Vec(RegInit(U(0, dpuConfig.WORD_WIDTH bits)), dpuConfig.MAX_NUM_WEI_PER_DPU)
  val tempWeightStore = Array.fill(dpuConfig.NUM_ROWS-1) (new WideFIFO(dpuConfig))
//The FIFO is in the ADD.scala file
  val mvmAccu = Array.fill(dpuConfig.NUM_ROWS) (new Add(dpuConfig))
  val adderTree = Array.fill(dpuConfig.NUM_ROWS)(new AdderTree(dpuConfig))
  //everything assumes that the valids from the mult and tree go low while that row isn't being worked on
  val mvmAccuCache = Array.fill(dpuConfig.NUM_ROWS) (new FIFO(dpuConfig))

  //Connections
  for (i <- 0 until dpuConfig.NUM_ROWS) {
    adderTree(i).io.softrstn <> io.softrstn
    mvmAccu(i).io.softrstn <> io.softrstn
    mvmAccuCache(i).io.softrstn <> io.softrstn
  }
  for (i <- 0 until dpuConfig.NUM_ROWS-1) {
    tempWeightStore(i).io.softrstn <> io.softrstn
  }

  def mvmMultsConnect(mult: Mult, ramDataOut: UInt, inputs: Flow[UInt], out: Flow[UInt]): Unit = {
    mult.io.softrstn <> io.softrstn
    mult.io.inputA <> Delay(inputs, 2)
    mult.io.inputB.valid := Delay(inputs.valid, 2)
    mult.io.inputB.payload := ramDataOut
    mult.io.outputP <> out
  } //Note: the input delay also applies to the subsequent rows, and is matched by the delay on Fifo SM 2

  //Computing path
  val inDataToMults = Vec(RegFlow(UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_MULTS_PER_DPU * dpuConfig.NUM_ROWS)
  //stage1: multiply input with weight
  //different mult, tree, acc for each row.
  //stagger the inputs at the MVM level, not here
  //2 pipeline stages added for UltraRam, so delay Input as well
  for (i <- 0 until dpuConfig.NUM_MULTS_PER_DPU) {
    mvmMultsConnect(mults(i), weightBram.io.dataOutVec(i), Delay(inDataToMults(i),2), adderTree(0).io.inputVec(i))
    tempWeightStore(0).io.inputA(i).payload := weightBram.io.dataOutVec(i)
    tempWeightStore(0).io.inputA(i).valid :=  Delay(inDataToMults(i).valid, 4) //can make this 0 instead of i if high fanout is better than mesh
  }
  
  for (j<- 1 until dpuConfig.NUM_ROWS-1) {
      for (i <- 0 until dpuConfig.NUM_MULTS_PER_DPU) {
        tempWeightStore(j).io.inputA(i).payload := tempWeightStore(j-1).io.outputS(i).payload
        tempWeightStore(j).io.inputA(i).valid := Delay(inDataToMults(i+j*dpuConfig.NUM_MULTS_PER_DPU).valid,4) //can make this j*NUM_MULTS_PER_DPU instead of i+* if high fanout is better than mesh
      }
  }
  
  for (j<- 1 until dpuConfig.NUM_ROWS) {
    tempWeightStore(j-1).io.read := Delay(inDataToMults(j*dpuConfig.NUM_MULTS_PER_DPU).valid , 4) //Assume that read moves to next data immediatly
    for (i <- 0 until dpuConfig.NUM_MULTS_PER_DPU) {
        mvmMultsConnect(mults(i+j*dpuConfig.NUM_MULTS_PER_DPU), tempWeightStore(j-1).io.outputS(i).payload, Delay(inDataToMults(i+j*dpuConfig.NUM_MULTS_PER_DPU),2), adderTree(j).io.inputVec(i))
    }
  }

  val softRstArea = new NewResetArea(
    reset = io.softrstn, newResetKind = dpuConfig.SOFT_RST_KIND, newResetActiveLevel = LOW, cumulative = false) {
    val mvmAccuCacheRdPtr, mvmAccuCacheWrPtr =
      DynaCounter(log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU), io.dimConfig.numWeiPerDpu)
    val resFinishCounter = DynaCounter(log2Up(dpuConfig.MAX_NUM_GRPS), io.dimConfig.numGrpsVec)
    val oneIterFinCounter = DynaCounter(log2Up(dpuConfig.MAX_NUM_GRPS), io.dimConfig.numGrpsVec)
    val overflowForRowsCounter = Counter(dpuConfig.NUM_ROWS)

    //stage 2: adder tree to mvm accumulator (two muxes for bias, can clock if timing is issue
    for(i <- 0 until dpuConfig.NUM_ROWS) {
        adderTree(i).io.outData <> mvmAccu(i).io.inputA
        mvmAccu(i).io.inputB.valid := adderTree(i).io.outData.valid
        mvmAccu(i).io.inputB.payload :=
            Mux(oneIterFinCounter === i, Mux(io.doubleBuffOp === 0, biasRegs0(mvmAccuCacheRdPtr), biasRegs1(mvmAccuCacheRdPtr)), mvmAccuCache(i).io.outputS.payload)

	//Skip accumulator read on first valid data
	when(oneIterFinCounter =/= i) 
    {
		mvmAccuCache(i).io.read := adderTree(i).io.outData.valid
	}
    .otherwise(mvmAccuCache(i).io.read := False)
	}
    //stage 3: read from and write to accumulator cache
    //This should count up resFinishCounter, then switch to Overlow counter
    //The RdPtr should only care about the first row as long as the group count is larger than the row count [sits at 0 for a while]
    when(mvmAccu(0).io.outputS.valid || mvmAccu(dpuConfig.NUM_ROWS-1).io.outputS.valid) {
      mvmAccuCacheWrPtr.increment()
    }
    for(i <- 0 until dpuConfig.NUM_ROWS) {
        mvmAccuCache(i).io.inputA.payload := mvmAccu(i).io.outputS.payload
    }

    when(mvmAccuCacheWrPtr.willOverflow && overflowForRowsCounter === 0) {
      resFinishCounter.increment()
    }
    when(mvmAccuCacheWrPtr.willOverflow && ((overflowForRowsCounter =/= 0) || resFinishCounter.willOverflowIfInc))
    {
      overflowForRowsCounter.increment()
    }
    
    when(adderTree(0).io.outData.valid) {
      mvmAccuCacheRdPtr.increment()
    }
    when(mvmAccuCacheRdPtr.willOverflow) {
      oneIterFinCounter.increment()
    }
    io.dataOut := zeroFlow
    for(i <- 0 until dpuConfig.NUM_ROWS) {
        when(resFinishCounter.willOverflowIfInc || overflowForRowsCounter =/= 0) 
        {
            when(overflowForRowsCounter === i)
            {
                io.dataOut := mvmAccu(i).io.outputS
                mvmAccuCache(i).io.inputA.valid := False
            }
            .otherwise(mvmAccuCache(i).io.inputA.valid := mvmAccu(i).io.outputS.valid)
        }
        .otherwise 
        {
          io.dataOut := zeroFlow
          mvmAccuCache(i).io.inputA.valid := mvmAccu(i).io.outputS.valid
        }
    }

    //  Weights and biases init path
    val weightsToRams, biasesToCaches =
      Vec(Flow(UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_MULTS_PER_DPU)
    val biasWrCounter = DynaCounter(log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU), io.dimConfig.numWeiPerDpu)
    val dpuIdCounter = Counter(dpuConfig.NUM_DPUS)
    //Each weight ram has all weights filled in the available capacity
    val weightRamAddrGrps, weightRamAddrGrps2, weightRamAddrGrps3 =
      DynaCounter(log2Up(dpuConfig.MAX_NUM_GRPS), io.dimConfig.numGrpsVec)
    val  weightRamAddrWeis, weightRamAddrWeis2, weightRamAddrWeis3, TempCountOut =
      DynaCounter(log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU), io.dimConfig.numWeiPerDpu)
    val weightRamAddrSubAddr = Counter(dpuConfig.NUM_MULTS_PER_DPU / dpuConfig.TEMP_WDITH)
	val tempInputValid = Bool
	val tempOutputValid = Reg(Bool)
    val tempOutputValidDly = Bool
	val tempOutputReady = Bool
	
	val TempRowCountIn = Counter(dpuConfig.TEMP_WDITH)
	val TempColCountIn =
      DynaCounter(log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU) - log2Up(dpuConfig.TEMP_WDITH), io.dimConfig.numWeiPerDpu(log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU)-1 downto log2Up(dpuConfig.TEMP_WDITH)))
    val TempBlockCountIn = Counter(2)
	val dpuIdCounterBias = Counter(dpuConfig.NUM_DPUS / dpuConfig.TEMP_WDITH)
	val TempBlockCountOut = Counter(dpuConfig.NUM_DPUS)

    // Weights init connection
    weightBram.io.addrOut := io.doubleBuffOp @@ weightRamAddrWeis @@ weightRamAddrGrps
    
    weightBram.io.addrIn := io.doubleBuffLoad @@ weightRamAddrWeis3 @@ weightRamAddrGrps3
    when(tempOutputValidDly) {
      weightBram.io.addrIn := io.doubleBuffLoad @@ weightRamAddrWeis2 @@ weightRamAddrGrps2
    }
    
	//Consider addresses! We want to be ok with IP = Z * OP
    for (i <- 0 until dpuConfig.NUM_MULTS_PER_DPU) {
      weightBram.io.dataInVec(i) := weightsToRams(i).payload
      weightBram.io.wrEn(i) := weightsToRams(i).valid
      when(tempOutputValidDly) {
        weightBram.io.dataInVec(i) := Delay(tempBram.io.dataOutVec((i + Delay(TempCountOut.value,3))(log2Up(dpuConfig.TEMP_WDITH)-1 downto 0)),3)
      }
      when(tempInputValid) {
          weightBram.io.wrEn(i) := False
      }
    }
    
	for (j <- 0 until dpuConfig.NUM_DPUS) {
		for (i <- j * dpuConfig.TEMP_WDITH until j * dpuConfig.TEMP_WDITH + dpuConfig.TEMP_WDITH) {
			when(tempOutputValidDly){
                weightBram.io.wrEn(i) := Delay(Delay(TempBlockCountOut.value,3) === j, 3)
            }
		}
	}

    // Bias init connection
	when(biasesToCaches(0).valid && io.doubleBuffLoad === 0) {
		biasRegs0(biasWrCounter) := biasesToCaches((U((dpuConfig.NUM_DPUS - dpuId - 1) % dpuConfig.TEMP_WDITH, log2Up(dpuConfig.TEMP_WDITH) bits)) @@ U(0, log2Up(dpuConfig.NUM_DPUS) bits)).payload
	}
    when(biasesToCaches(0).valid && io.doubleBuffLoad === 1) {
		biasRegs1(biasWrCounter) := biasesToCaches((U((dpuConfig.NUM_DPUS - dpuId - 1) % dpuConfig.TEMP_WDITH, log2Up(dpuConfig.TEMP_WDITH) bits)) @@ U(0, log2Up(dpuConfig.NUM_DPUS) bits)).payload
	}
  
    //weight init (Row Major)
    tempOutputValid := tempOutputReady
    tempOutputValidDly := Delay(tempOutputValid,3 + 3)
    
   	when(tempOutputValidDly) {
		weightRamAddrWeis2.increment()
	}
	when(weightRamAddrWeis2.willOverflow) {
        weightRamAddrSubAddr.increment()
    }
	when(weightRamAddrSubAddr.willOverflow) { 
        weightRamAddrGrps2.increment()
    } 
    
    
	when(tempOutputValid) {
		TempCountOut.increment()
        tempOutputValid := True
	}
    when(TempCountOut.willOverflow) {
        TempBlockCountOut.increment()
	    tempOutputValid := tempOutputReady
    }
	
	tempBram.io.oaddr := Cat(U(TempBlockCountOut(0), 1 bits), TempCountOut).asUInt
	tempBram.io.wrEn := Delay(weightsToRams(dpuConfig.NUM_DPUS - dpuId - 1).valid, 3 )
    tempBram.io.dataInVec.foreach(_ := 0)
    tempBram.io.iaddr.foreach(_ := 0)
	for (i <- 0 until dpuConfig.TEMP_WDITH) {
        tempBram.io.dataInVec(Delay(i + TempRowCountIn.value(log2Up(dpuConfig.TEMP_WDITH)-1 downto 0),3)) := Delay(weightsToRams((U(i % dpuConfig.TEMP_WDITH, log2Up(dpuConfig.TEMP_WDITH) bits)) @@ U(dpuConfig.NUM_DPUS - dpuId - 1, log2Up(dpuConfig.NUM_DPUS) bits)).payload ,3)
		tempBram.io.iaddr(Delay(i + TempRowCountIn.value(log2Up(dpuConfig.TEMP_WDITH)-1 downto 0),3)) :=	Delay(TempBlockCountIn @@ TempColCountIn @@ U(i, log2Up(dpuConfig.TEMP_WDITH) bits) ,3)
	}
//Update to always accept inputs (no need to label them):
        inDataToMults := io.IdataIn
        when(io.IdataIn(0).valid)(weightRamAddrWeis.increment())

        when(weightRamAddrWeis.willOverflow) {
          weightRamAddrGrps.increment()
        }




    // data input demux to one of dataIn, weights data or bias data
    switch(io.dataLabel) {
      weightsToRams.foreach(_ := zeroFlow)
      biasesToCaches.foreach(_ := zeroFlow)
	  tempInputValid := False	
	  tempOutputReady := False
      //input data (moved outside of switch to support load & exec at same time)
      //weight init (Col Major)
      is(U"3'b011") {
        when(io.WdataIn(0).valid)(weightRamAddrGrps3.increment())
        when(weightRamAddrGrps3.willOverflow) {
          dpuIdCounter.increment()
        }
        when(dpuIdCounter.willOverflow) {
          weightRamAddrWeis3.increment()
        }
        when(dpuIdCounter === dpuConfig.NUM_DPUS - dpuId -1) {
          weightsToRams := io.WdataIn
        }
      }
      //weight init (Row Major)
      is(U"3'b101") {
        when(io.WdataIn(0).valid) {
			weightsToRams := io.WdataIn
			TempColCountIn.increment()
			tempInputValid := True
		}
        when(TempColCountIn.willOverflow) {
          TempRowCountIn.increment()
        }
        when(TempRowCountIn.willOverflow) {
          TempBlockCountIn.increment()
		  tempOutputReady := True
        }
      }
      //bias init
      is(U"3'b100") {
        when(io.WdataIn(0).valid) {
          dpuIdCounterBias.increment()
        }
        when(dpuIdCounterBias.willOverflow) {
          biasWrCounter.increment()
        }
        when(dpuIdCounterBias === ((dpuConfig.NUM_DPUS - dpuId - 1) / dpuConfig.TEMP_WDITH)) {
          biasesToCaches := io.WdataIn
        }
      }
    }
  }
}

class DpuArrayTop(dpuConfig: DpuConfig) extends Component {
  val io = new Bundle {
    val softrstn = in Bool
    val WdataIn = Vec(slave Flow(UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_MULTS_PER_DPU)
    val IdataIn = Vec(slave Flow (UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_MULTS_PER_DPU * dpuConfig.NUM_ROWS)
    val dataOut = Vec(master Flow(UInt(dpuConfig.WORD_WIDTH bits)), dpuConfig.NUM_DPUS)
    val dataLable = in UInt(3 bits)
    val doubleBuffLoad = in UInt(1 bits)
    val doubleBuffOp = in UInt(1 bits)
    val dimConfig = new Bundle {
      val numWeiPerDpu = in UInt(log2Up(dpuConfig.MAX_NUM_WEI_PER_DPU) bits)
      val numGrpsVec = in UInt(log2Up(dpuConfig.MAX_NUM_GRPS) bits)
      val numWeixnumGrps = in UInt(log2Up(dpuConfig.WEIGHTS_RAM_DEPTH) bits)
    }
  }

  //Util 
  val zeroFlow = Flow(UInt(dpuConfig.WORD_WIDTH bits))
  zeroFlow.payload := 0
  zeroFlow.valid := False
 
  //DPUs
  val dpuCellsIndices: Array[Int] = (0 until dpuConfig.NUM_DPUS).toArray
  val dpuCells: Array[Dpu] =
    for (i <- dpuCellsIndices) yield new Dpu(dpuConfig, i)

  //Port connection
  for((dpu, idx) <- dpuCells.zipWithIndex) {
    dpu.io.softrstn <> io.softrstn
    //dpu.io.dimConfig <> io.dimConfig

    if(dpuConfig.IN_PIPESTAGE > 0) {
      val inDelay = DelayWithInit(io.WdataIn, dpuConfig.IN_PIPESTAGE) (
        (x: Vec[Flow[UInt]]) => when(!io.softrstn) (x.foreach(_.valid := False))
      )
      val inDelay2 = DelayWithInit(io.IdataIn, dpuConfig.IN_PIPESTAGE) (
        (x: Vec[Flow[UInt]]) => when(!io.softrstn) (x.foreach(_.valid := False))
      )
      val inDelayLabel = Delay(io.dataLable, dpuConfig.IN_PIPESTAGE)
      val inDelayBuffLoad = Delay(io.doubleBuffLoad, dpuConfig.IN_PIPESTAGE)
      val inDelayBuffOp = Delay(io.doubleBuffOp, dpuConfig.IN_PIPESTAGE)
      val numWeiPerDpuDly = Delay(io.dimConfig.numWeiPerDpu, dpuConfig.IN_PIPESTAGE)
      val numGrpsVecDly = Delay(io.dimConfig.numGrpsVec, dpuConfig.IN_PIPESTAGE)
      val numWeixnumGrpsDly = Delay(io.dimConfig.numWeixnumGrps, dpuConfig.IN_PIPESTAGE)

      dpu.io.WdataIn := inDelay
      dpu.io.IdataIn := inDelay2
      dpu.io.dataLabel := inDelayLabel
      dpu.io.doubleBuffLoad := inDelayBuffLoad
      dpu.io.doubleBuffOp := inDelayBuffOp
      dpu.io.dimConfig.numWeiPerDpu := Delay(io.dimConfig.numWeiPerDpu, dpuConfig.IN_PIPESTAGE)
      dpu.io.dimConfig.numGrpsVec := Delay(io.dimConfig.numGrpsVec, dpuConfig.IN_PIPESTAGE)
      dpu.io.dimConfig.numWeixnumGrps := Delay(io.dimConfig.numWeixnumGrps, dpuConfig.IN_PIPESTAGE)
    } else {
      dpu.io.WdataIn <> io.WdataIn
      dpu.io.dataLabel <> io.dataLable
      dpu.io.doubleBuffLoad <> io.doubleBuffLoad
      dpu.io.doubleBuffOp <> io.doubleBuffOp
      dpu.io.IdataIn <> io.IdataIn
      dpu.io.dimConfig <> io.dimConfig
    }

    if(dpuConfig.OUT_PIPESTAGE > 0) {
      val outDelay = DelayWithInit(dpu.io.dataOut, dpuConfig.OUT_PIPESTAGE) (
        (x: Flow[UInt]) => when(!io.softrstn) (x.valid := False)
      )
      io.dataOut(idx) := outDelay
    } else {
      io.dataOut(idx) := dpu.io.dataOut
    }
  }
}


object DpuArrayTopGener {
  val usage ="""
    |Usage: sbt "runMain DpuComponents.DpuArrayTopGener [num_mults_per_dpu] [num_dpus] [reset_kind] [mem_type] [num_rows]"
    |Usage: sbt "runMain DpuComponents.DpuArrayTopGener [num_mults_per_dpu] [num_dpus] [reset_kind] [mem_type] [max_num_wei_per_dpu] [max_num_grps] [num_rows]"
    |Usage: sbt "runMain DpuComponents.DpuArrayTopGener [num_mults_per_dpu] [num_dpus] [reset_kind] [mem_type] [max_num_wei_per_dpu] [max_num_grps] [input_pipe] [output_pipe] [num_rows]"
    |default settings:
    |  num_of_mults_per_dpu:  4       num_dpus:   8       max_num_wei_per_dpu:  32
    |  reset_kind:            async   mem_type:   block   max_num_grps:         256
    |  input_pipe:            0       output_pipe:0       num_rows:             2
    |PLEASE SPECIFY ALL PARAMETERS WHEN CUSTOMIZING YOUR DPU
    |""".stripMargin

  def main(args: Array[String]) {
    val spinalConfig = SpinalConfig(
      defaultConfigForClockDomains = ClockDomainConfig(
        resetKind = BOOT,
        clockEdge = RISING
      ),
      targetDirectory = "target/verilog_files"
    )

    if (args.length == 5) {
      val dpuConfig = DpuConfig(
        NUM_MULTS_PER_DPU = args(0).toInt,
        NUM_DPUS = args(1).toInt,
        SOFT_RST_KIND = if(args(2) == "async") ASYNC else SYNC,
        WMEM_TYPE = args(3),
        NUM_ROWS = args(4).toInt
      )

      spinalConfig.generateVerilog(new DpuArrayTop(dpuConfig))
    } else if (args.length == 7) {
      val dpuConfig = DpuConfig(
        NUM_MULTS_PER_DPU = args(0).toInt,
        NUM_DPUS = args(1).toInt,
        SOFT_RST_KIND = if(args(2) == "async") ASYNC else SYNC,
        WMEM_TYPE = args(3),
        MAX_NUM_WEI_PER_DPU = args(4).toInt,
        MAX_NUM_GRPS = args(5).toInt,
        NUM_ROWS = args(6).toInt
      )

      spinalConfig.generateVerilog(new DpuArrayTop(dpuConfig))
    } else if (args.length == 9) {
      val dpuConfig = DpuConfig(
        NUM_MULTS_PER_DPU = args(0).toInt,
        NUM_DPUS = args(1).toInt,
        SOFT_RST_KIND = if(args(2) == "async") ASYNC else SYNC,
        WMEM_TYPE = args(3),
        MAX_NUM_WEI_PER_DPU = args(4).toInt,
        MAX_NUM_GRPS = args(5).toInt,
        IN_PIPESTAGE = args(6).toInt,
        OUT_PIPESTAGE = args(7).toInt,
        NUM_ROWS = args(8).toInt
      )

      spinalConfig.generateVerilog((new DpuArrayTop(dpuConfig)))
    } else {
      println(usage)

      val dpuDefaultConfig = DpuConfig(
        NUM_MULTS_PER_DPU = 4,
        NUM_DPUS = 8,
        SOFT_RST_KIND = ASYNC,
        WMEM_TYPE = "block",
        NUM_ROWS = 2
      )
      spinalConfig.generateVerilog(new DpuArrayTop(dpuDefaultConfig))
    }
  }
}
