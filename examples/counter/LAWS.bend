import Base
import ./counter_core.bend as C
import ./ORACLES.bend as Spec

# Laws derived from SPEC.tex (see MAPPING.md). Each law pins one or more
# Z predicates through their oracles in ORACLES.bend; the "# spec:" line
# names the ids. Laws over the state quantify over its components, as
# the Z does, and take the invariant as a hypothesis where they need it.

# spec: Init.inv, State.inv.max
# The initial state satisfies the invariant (closed term, computed).
law Init.inv:
  {Spec.State.inv(C.Counter.init()) == True{} : Bool}

# spec: Step.inv, State.inv.max
# tier: bounded
# Every step from every state in 0..MAX keeps the counter in 0..MAX. The
# invariant makes the state space finite, so enumeration is complete.
law Step.inv:
  {Spec.Step.inv.all(11n, 0n) == True{} : Bool}

# spec: Step.total
# tier: bounded
# Every command but quit is handled in every state in 0..MAX.
law Step.total:
  {Spec.Step.total.all(11n, 0n) == True{} : Bool}

# spec: Step.out, Increment.out, Decrement.out, AtMax.out, AtMin.out, Show.out
# Every step answers with the counter's new value.
law Step.out:
  for cmd: C.Cmd
  for +count: Nat
  {Spec.Step.out(C.Counter.step(cmd, C.State{count})) == True{} : Bool}

# spec: Increment.post, AtMax.pre, Decrement.post, AtMin.pre, Show.out, Quit.ends
# From any state within the invariant, the step taken for a command is
# exactly the schema Z names for it, and only quit ends the session.
law Step.post:
  for cmd: C.Cmd
  for +count: Nat
  for h: {Spec.State.inv.max(count) == True{} : Bool}
  {Spec.Step.post(cmd, count, C.Counter.step(cmd, C.State{count})) == True{} : Bool}
