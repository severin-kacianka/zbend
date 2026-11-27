import Base
import ./counter_core.bend as C

# One Bool oracle per Z predicate id in SPEC.tex (see MAPPING.md). Each
# oracle quotes its Z line and uses only Base combinators and other
# oracles, one Z clause per conjunct, in the same order. No IO here.

# ---- Schema State ----

# Z: count \leq MAX
def State.inv.max(count: Nat) -> Bool:
  Nat.is_le(count, C.Counter.max())

def State.inv(state: C.State) -> Bool:
  match state:
    case C.State{count}:
      State.inv.max(count)

# ---- Operations (count is the state before, count2 after, out the output) ----

# Z: count' = count + 1
def Increment.post(count: Nat, count2: Nat) -> Bool:
  Nat.is_eq(count2, (1n + count : Nat))

# Z: out! = count'
def Increment.out(count2: Nat, out: Nat) -> Bool:
  Nat.is_eq(out, count2)

# Z: count = MAX
def AtMax.pre(count: Nat) -> Bool:
  Nat.is_eq(count, C.Counter.max())

# Z: out! = count  (and \Xi State: count' = count)
def AtMax.out(+count: Nat, count2: Nat, out: Nat) -> Bool:
  Bool.and(Nat.is_eq(count2, count), Nat.is_eq(out, count))

# Z: count' = count - 1
def Decrement.post(count: Nat, count2: Nat) -> Bool:
  Nat.is_eq(count2, Nat.sub(count, 1n))

# Z: out! = count'
def Decrement.out(count2: Nat, out: Nat) -> Bool:
  Nat.is_eq(out, count2)

# Z: count = 0
def AtMin.pre(count: Nat) -> Bool:
  Nat.is_eq(count, 0n)

# Z: out! = count  (and \Xi State: count' = count)
def AtMin.out(+count: Nat, count2: Nat, out: Nat) -> Bool:
  Bool.and(Nat.is_eq(count2, count), Nat.is_eq(out, count))

# Z: out! = count  (and \Xi State: count' = count)
def Show.out(+count: Nat, count2: Nat, out: Nat) -> Bool:
  Bool.and(Nat.is_eq(count2, count), Nat.is_eq(out, count))

# ---- Step = Increment | AtMax | Decrement | AtMin | Show, by command ----

# Z: Increment when count < MAX, AtMax when count = MAX
def Step.post.inc(+count: Nat, +count2: Nat, +out: Nat) -> Bool:
  Bool.pick(Bool, Nat.is_lt(count, C.Counter.max()),
    Bool.and(Increment.post(count, count2), Increment.out(count2, out)),
    Bool.and(AtMax.pre(count), AtMax.out(count, count2, out)))

# Z: Decrement when count > 0, AtMin when count = 0
def Step.post.dec(+count: Nat, +count2: Nat, +out: Nat) -> Bool:
  Bool.pick(Bool, Nat.is_gt(count, 0n),
    Bool.and(Decrement.post(count, count2), Decrement.out(count2, out)),
    Bool.and(AtMin.pre(count), AtMin.out(count, count2, out)))

def Step.post.next(cmd: C.Cmd, count: Nat, count2: Nat, out: Nat) -> Bool:
  match cmd:
    case C.Inc{}:
      Step.post.inc(count, count2, out)
    case C.Dec{}:
      Step.post.dec(count, count2, out)
    case C.Show{}:
      Show.out(count, count2, out)
    case C.Quit{}:
      False{}

def Cmd.is_quit(cmd: C.Cmd) -> Bool:
  match cmd:
    case C.Quit{}:
      True{}
    case _:
      False{}

# Z: the step taken for cmd? from count is the schema Z names for it;
#    Quit is the only command that ends the session (Stop).
def Step.post(cmd: C.Cmd, count: Nat, step: C.Step) -> Bool:
  match step:
    case C.Next{state2, out}:
      match state2:
        case C.State{count2}:
          Step.post.next(cmd, count, count2, out)
    case C.Stop{}:
      Cmd.is_quit(cmd)

# Z: out! = count'
def Step.out(step: C.Step) -> Bool:
  match step:
    case C.Next{state2, out}:
      match state2:
        case C.State{count2}:
          Nat.is_eq(out, count2)
    case C.Stop{}:
      True{}

# Z: count' \leq MAX
def Step.inv(step: C.Step) -> Bool:
  match step:
    case C.Next{state2, out}:
      State.inv(state2)
    case C.Stop{}:
      True{}

# ---- Enumerations over the finite state space 0..MAX (tier "bounded") ----

def Step.inv.cmds(+count: Nat) -> Bool:
  Bool.and(Step.inv(C.Counter.step(C.Inc{}, C.State{count})),
    Bool.and(Step.inv(C.Counter.step(C.Dec{}, C.State{count})),
      Bool.and(Step.inv(C.Counter.step(C.Show{}, C.State{count})),
        Step.inv(C.Counter.step(C.Quit{}, C.State{count})))))

# Z: \forall Step @ count' \leq MAX, for every count in 0..MAX and every cmd
def Step.inv.all(fuel: Nat, +count: Nat) -> Bool:
  match fuel:
    case 0n:
      True{}
    case 1n+f:
      Bool.and(Step.inv.cmds(count), Step.inv.all(f, (1n + count : Nat)))

def Step.is_stop(step: C.Step) -> Bool:
  match step:
    case C.Next{state2, out}:
      False{}
    case C.Stop{}:
      True{}

# Z: \pre Step holds: the step taken is one of the five schemas, i.e. a Next
def Step.total(step: C.Step) -> Bool:
  Bool.not(Step.is_stop(step))

def Step.total.cmds(+count: Nat) -> Bool:
  Bool.and(Step.total(C.Counter.step(C.Inc{}, C.State{count})),
    Bool.and(Step.total(C.Counter.step(C.Dec{}, C.State{count})),
      Step.total(C.Counter.step(C.Show{}, C.State{count}))))

def Step.total.all(fuel: Nat, +count: Nat) -> Bool:
  match fuel:
    case 0n:
      True{}
    case 1n+f:
      Bool.and(Step.total.cmds(count), Step.total.all(f, (1n + count : Nat)))
