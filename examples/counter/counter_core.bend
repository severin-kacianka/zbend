import Base

# The pure core of the counter: types and the Step operation of SPEC.tex,
# with no IO. counter.bend reads commands and prints outputs around it.

def Counter.max() -> Nat:
  10n

type Cmd is Data:
  Inc{}
  Dec{}
  Show{}
  Quit{}

type State is Data:
  State{count: Nat}

# One command's outcome: the next state and the output line, or the end
# of the session.
type Step is Data:
  Next{state: State, out: Nat}
  Stop{}

def Counter.init() -> State:
  State{0n}

# Z: Increment when count < MAX, AtMax otherwise.
def Counter.inc(room: Bool, +count: Nat) -> Step:
  match room:
    case True{}:
      Next{State{(1n + count : Nat)}, (1n + count : Nat)}
    case False{}:
      Next{State{count}, count}

def Counter.dec.at(+p: Nat) -> Step:
  Next{State{p}, p}

# Z: Decrement when count > 0, AtMin otherwise.
def Counter.dec(count: Nat) -> Step:
  match count:
    case 0n:
      Next{State{0n}, 0n}
    case 1n+p:
      Counter.dec.at(p)

# Z: Step = Increment | AtMax | Decrement | AtMin | Show; Quit is Stop.
def Counter.step(cmd: Cmd, state: State) -> Step:
  match cmd state:
    case Inc{} State{+count}:
      Counter.inc(Nat.is_lt(count, Counter.max()), count)
    case Dec{} State{count}:
      Counter.dec(count)
    case Show{} State{+count}:
      Next{State{count}, count}
    case Quit{} State{count}:
      Stop{}
