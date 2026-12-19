package DpuComponents

import spinal.core._
import spinal.core.internals.Misc

class NewResetArea(reset: Bool, newResetKind: ResetKind, newResetActiveLevel: Polarity, cumulative: Boolean) extends Area with DelayedInit {

  val newReset: Bool = if (ClockDomain.current.config.resetActiveLevel == LOW) {
    if (cumulative && ClockDomain.current.hasResetSignal) (ClockDomain.current.readResetWire & !reset) else !reset
  } else {
    if (cumulative && ClockDomain.current.hasResetSignal) (ClockDomain.current.readResetWire | reset) else reset
  }

  val clockDomain = ClockDomain.current.copy(
    reset = newReset,
    config = ClockDomain.current.config.copy(resetKind = newResetKind, resetActiveLevel = newResetActiveLevel)
  )
  clockDomain.push()

  override def delayedInit(body: => Unit) = {
    body
    if ((body _).getClass.getDeclaringClass == this.getClass) {
      clockDomain.pop()
    }
  }
}
