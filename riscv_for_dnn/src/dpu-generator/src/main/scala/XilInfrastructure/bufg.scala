package XilInfrastructure

import spinal.core._
import spinal.lib._

class BUFG extends BlackBox {
  val io = new Bundle {
    val I = in Bool
    val O = out Bool
  }

  noIoPrefix()
}
