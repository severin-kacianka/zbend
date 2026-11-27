import Base
import ./counter_core.bend as C
import ./ORACLES.bend as Spec

# The IO shell: reads one command per line from standard input, runs the
# pure step from counter_core.bend, prints the output, and guards the
# state invariant at run time. "inc", "dec", "show", "quit"; a blank
# line or the end of input quits; anything else is reported and ignored.

# ---- Decoding a line of text into a command (Z: the input cmd?) ----

def Cmd.decode.pick3(+s: String) -> Maybe<&2, C.Cmd>:
  Bool.pick(Maybe<&2, C.Cmd>, String.eq(s, "quit"), Some{C.Quit{}}, None{})

def Cmd.decode.pick2(+s: String) -> Maybe<&2, C.Cmd>:
  Bool.pick(Maybe<&2, C.Cmd>, String.eq(s, "show"), Some{C.Show{}}, Cmd.decode.pick3(s))

def Cmd.decode.pick1(+s: String) -> Maybe<&2, C.Cmd>:
  Bool.pick(Maybe<&2, C.Cmd>, String.eq(s, "dec"), Some{C.Dec{}}, Cmd.decode.pick2(s))

def Cmd.decode(+s: String) -> Maybe<&2, C.Cmd>:
  Bool.pick(Maybe<&2, C.Cmd>, String.eq(s, "inc"), Some{C.Inc{}}, Cmd.decode.pick1(s))

# ---- One line's outcome, computed purely so the IO loop stays one def ----

type Outcome is Data:
  Finished{}
  Unknown{line: String}
  Violated{oracle: String}
  Next{state: C.State, out: Nat}

# guard: State.inv.max
def Outcome.guard(step: C.Step) -> Outcome:
  match step:
    case C.Stop{}:
      Finished{}
    case C.Next{+state, out}:
      Bool.pick(Outcome, Spec.State.inv(state), Next{state, out}, Violated{"State.inv"})

def Outcome.of(decoded: Maybe<&2, C.Cmd>, state: C.State, line: String) -> Outcome:
  match decoded:
    case None{}:
      Unknown{line}
    case Some{cmd}:
      Outcome.guard(C.Counter.step(cmd, state))

def Outcome.line(len: Nat, state: C.State, +line: String) -> Outcome:
  match len:
    case 0n:
      Finished{}
    case 1n+p:
      Outcome.of(Cmd.decode(line), state, line)

def Outcome.pick(-A: Type, o: Outcome, onDone: A, onUnknown: String -> A, onViolated: String -> A, onNext: C.State -> Nat -> A) -> A:
  match o:
    case Finished{}:
      onDone
    case Unknown{line}:
      onUnknown(line)
    case Violated{oracle}:
      onViolated(oracle)
    case Next{state, out}:
      onNext(state, out)

def State.continue(m: Maybe<&2, C.State>, onNone: IO(Unit), onSome: C.State -> IO(Unit)) -> IO(Unit):
  match m:
    case None{}:
      onNone
    case Some{state}:
      onSome(state)

# ---- Main loop: each iteration receives the last read_line result ----
#
# The line's outcome is printed and turned into Maybe<State> (None stops);
# one continuation then reads the next line, since a File is linear and
# may appear in only one branch.

def Loop.run(fuel: Nat, +state: C.State, pair: File & Result<&1, &1, U32 & String, String>) -> IO(Unit):
  match fuel:
    case 0n:
      IO.pure(Unit, Unit{})
    case 1n+f:
      (file, r) = pair
      IO.bind(String, Unit, IO.pass(String, r), +raw =>
        IO.bind(Maybe<&2, C.State>, Unit,
          Outcome.pick(IO(Maybe<&2, C.State>), Outcome.line(String.length(raw), state, String.trim(raw)),
            IO.pure(Maybe<&2, C.State>, None{}),
            line => IO.bind(Unit, Maybe<&2, C.State>, IO.print("unknown command: " ++ line), u =>
              IO.pure(Maybe<&2, C.State>, Some{state})),
            oracle => IO.bind(Unit, Maybe<&2, C.State>, IO.print("Invariant violated: " ++ oracle), u =>
              IO.pure(Maybe<&2, C.State>, None{})),
            state2 => out => IO.bind(Unit, Maybe<&2, C.State>, IO.print(Nat.show(out)), u =>
              IO.pure(Maybe<&2, C.State>, Some{state2}))),
          m => State.continue(m, IO.pure(Unit, Unit{}), state3 =>
            IO.bind(File & Result<&1, &1, U32 & String, String>, Unit, File.read_line(file, 64), next =>
              Loop.run(f, state3, next)))))

def main() -> IO(Unit):
  IO.bind(File, Unit, IO.try(File, File.open("/dev/stdin", "r")), file =>
    IO.bind(File & Result<&1, &1, U32 & String, String>, Unit, File.read_line(file, 64), pair =>
      Loop.run(1000000n, C.Counter.init(), pair)))
