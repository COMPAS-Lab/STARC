package XilInfrastructure

import spinal.core._
import spinal.lib.{IMasterSlave, Stream}

case class AxiStream(payloadWidth: Int) extends Bundle with IMasterSlave {
  val data = Stream(UInt(payloadWidth bits))
  val tkeep = UInt(payloadWidth / 8 bits)
  val tlast = Bool()

  override def asMaster(): Unit = {
    out(tkeep, tlast)
    data.asMaster()
  }

  override def asSlave(): Unit = {
    in(tkeep, tlast)
    data.asSlave()
  }
}
