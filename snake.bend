import Base
import ./snake_core.bend as Game
import ./ORACLES.bend as Spec

# The IO shell: rendering, raw terminal mode, key reading, the random food
# draw, and the run-time guards from MAPPING.md. All game logic is in
# snake_core.bend.

def Term.esc() -> String:
  String.from_list([Char.from_u32(27)])

def Term.nl() -> String:
  String.from_list([Char.from_u32(13), Char.from_u32(10)])

# ---- Rendering ----

def Grid.cell_char.pick3(isFood: Bool) -> String:
  match isFood:
    case True{}:
      "*"
    case False{}:
      "."

def Grid.cell_char.pick2(isBody: Bool, isFood: Bool) -> String:
  match isBody:
    case True{}:
      "o"
    case False{}:
      Grid.cell_char.pick3(isFood)

def Grid.cell_char.pick1(isHead: Bool, isBody: Bool, isFood: Bool) -> String:
  match isHead:
    case True{}:
      "@"
    case False{}:
      Grid.cell_char.pick2(isBody, isFood)

def Grid.cell_char(x: U32, y: U32, +body: List<&2, Game.Coord>, +food: Game.Coord) -> String:
  +here = {Game.Coord{x, y} : Game.Coord}
  isHead = Game.Maybe.eq_coord(List.head(&2, Game.Coord, body), here)
  isBody = List.contains(~Game.Coord, ~Game.Coord.eq, body, here)
  isFood = Game.Coord.eq(here, food)
  Grid.cell_char.pick1(isHead, isBody, isFood)

def Grid.render_row(fuel: Nat, +y: U32, +x: U32, +body: List<&2, Game.Coord>, +food: Game.Coord) -> String:
  match fuel:
    case 0n:
      ""
    case 1n+f:
      Grid.cell_char(x, y, body, food) ++ Grid.render_row(f, y, (x + 1 : U32), body, food)

def Grid.render_rows(fuel: Nat, +y: U32, +body: List<&2, Game.Coord>, +food: Game.Coord) -> String:
  match fuel:
    case 0n:
      ""
    case 1n+f:
      Grid.render_row(20n, y, 0, body, food) ++ Term.nl() ++ Grid.render_rows(f, (y + 1 : U32), body, food)

def Grid.render(state: Game.GameState) -> String:
  match state:
    case Game.Playing{body, dir, pending, food, score}:
      Grid.render_rows(20n, 0, body, food) ++ "Score: " ++ Nat.show(score) ++ Term.nl()

# ---- Terminal control ----

def Term.clear_home() -> String:
  Term.esc() ++ "[2J" ++ Term.esc() ++ "[H"

def Term.raw_on() -> IO(Unit):
  IO.bind(U32 & (String & String), Unit,
    IO.try(U32 & (String & String),
      Process.run("stty", ["-F", "/dev/tty", "raw", "-echo", "min", "0", "time", "2"], "", 4096, 2000)),
    res => IO.pure(Unit, Unit{}))

def Term.raw_off() -> IO(Unit):
  IO.bind(U32 & (String & String), Unit,
    IO.try(U32 & (String & String),
      Process.run("stty", ["-F", "/dev/tty", "sane"], "", 4096, 2000)),
    res => IO.pure(Unit, Unit{}))

def Term.open() -> IO(File):
  IO.try(File, File.open("/dev/tty", "r"))

# ---- Key reading ----
#
# Term.raw_on sets termios VMIN=0 VTIME=2: a read on /dev/tty always returns
# within ~200ms, with 0 bytes if no key arrived. This makes File.read_bytes
# safe to call directly and doubles as the game's own tick pacing -- no
# separate sleep/timer needed. (Two other approaches were tried and do NOT
# work on this Bend runtime (2.0.34): a plain File.read_bytes with no VTIME
# blocks indefinitely and stalls the *entire* event loop while outstanding,
# including unrelated Chan/IO.sleep-driven tasks, even under IO.within;
# and shelling out via Process.run to a subprocess reading /dev/tty gets the
# subprocess SIGTTIN-stopped forever, because Process.run's POSIX_SPAWN_SETSIGDEF
# flag resets the child's signal dispositions to default before exec.)

def Reader.read_byte.first(file2: File, bytes: List<&2, U32>) -> IO(File & U32):
  match bytes:
    case Nil{}:
      IO.pure(File & U32, (file2, 0))
    case h <> t:
      IO.pure(File & U32, (file2, h))

def Reader.read_byte.after(pair: File & Result<&1, &1, U32 & String, List<&2, U32>>) -> IO(File & U32):
  (file2, r) = pair
  IO.bind(List<&2, U32>, File & U32, IO.pass(List<&2, U32>, r),
    bytes => Reader.read_byte.first(file2, bytes))

def Reader.read_byte(file: File) -> IO(File & U32):
  IO.bind(File & Result<&1, &1, U32 & String, List<&2, U32>>, File & U32,
    File.read_bytes(file, 1),
    pair => Reader.read_byte.after(pair))

def Reader.decode_plain2(+b: U32) -> U32:
  isCtrlC = U32.is_eq(b, 3)
  Bool.pick(U32, isCtrlC, 5, 0)

def Reader.decode_plain(+b: U32) -> U32:
  isQ = U32.is_eq(b, 113)
  Bool.pick(U32, isQ, 5, Reader.decode_plain2(b))

def Reader.decode4(+b3: U32) -> U32:
  isLeft = U32.is_eq(b3, 68)
  Bool.pick(U32, isLeft, 4, 0)

def Reader.decode3(+b3: U32) -> U32:
  isRight = U32.is_eq(b3, 67)
  Bool.pick(U32, isRight, 3, Reader.decode4(b3))

def Reader.decode2(+b3: U32) -> U32:
  isDown = U32.is_eq(b3, 66)
  Bool.pick(U32, isDown, 2, Reader.decode3(b3))

def Reader.decode_arrow(+b3: U32) -> U32:
  isUp = U32.is_eq(b3, 65)
  Bool.pick(U32, isUp, 1, Reader.decode2(b3))

def Reader.next_key.esc3(pair2: File & U32) -> IO(File & U32):
  (file4, b3) = pair2
  IO.pure(File & U32, (file4, Reader.decode_arrow(b3)))

def Reader.next_key.esc2(pair: File & U32) -> IO(File & U32):
  (file3, b2) = pair
  IO.bind(File & U32, File & U32, Reader.read_byte(file3), pair2 => Reader.next_key.esc3(pair2))

def Reader.next_key.esc(file2: File) -> IO(File & U32):
  IO.bind(File & U32, File & U32, Reader.read_byte(file2), pair => Reader.next_key.esc2(pair))

def Reader.next_key.branch(isEsc: Bool, file2: File, b: U32) -> IO(File & U32):
  match isEsc:
    case False{}:
      IO.pure(File & U32, (file2, Reader.decode_plain(b)))
    case True{}:
      Reader.next_key.esc(file2)

def Reader.next_key.got(pair: File & U32) -> IO(File & U32):
  (file2, +b) = pair
  Reader.next_key.branch(U32.is_eq(b, 27), file2, b)

def Reader.next_key(file: File) -> IO(File & U32):
  IO.bind(File & U32, File & U32, Reader.read_byte(file), pair => Reader.next_key.got(pair))

# ---- Food ----

def Snake.spawn_food.draw() -> IO(Game.Coord):
  IO.bind(U32, Game.Coord, IO.try(U32, IO.random_u32()), rx =>
    IO.bind(U32, Game.Coord, IO.try(U32, IO.random_u32()), ry =>
      IO.pure(Game.Coord, Game.Coord{U32.mod(rx, 20), U32.mod(ry, 20)})))

def Snake.spawn_food(fuel: Nat, +body: List<&2, Game.Coord>) -> IO(Game.Coord):
  match fuel:
    case 0n:
      Snake.spawn_food.draw()
    case 1n+f:
      IO.bind(Game.Coord, Game.Coord, Snake.spawn_food.draw(), +c =>
        Bool.pick(IO(Game.Coord), List.contains(~Game.Coord, ~Game.Coord.eq, body, c),
          Snake.spawn_food(f, body), IO.pure(Game.Coord, c)))

def Snake.refeed(state: Game.GameState) -> IO(Game.GameState):
  match state:
    case Game.Playing{+body, dir, pending, food, score}:
      IO.bind(Game.Coord, Game.GameState, Snake.spawn_food(8n, body), newFood =>
        IO.pure(Game.GameState, Game.Playing{body, dir, pending, newFood, score}))

# ---- Guards (MAPPING.md tier "guard") ----
#
# Z predicates with no proven law are checked here at run time, after the
# pure step and before the state is used again. A violation ends the game
# with a message naming the oracle, so a bug can never go unnoticed.

type Checked is Data:
  Ok{step: Game.Step}
  Violated{oracle: String}

# guard: Snake.inv.nonempty, Snake.inv.nodup, Snake.inv.noReverse, Snake.inv.score, Advance.inv.nodup
def Snake.guard.inv(step: Game.Step) -> Checked:
  match step:
    case Game.Dead{score}:
      Ok{Game.Dead{score}}
    case Game.Alive{+state}:
      Bool.pick(Checked, Spec.Snake.inv(state), Ok{Game.Alive{state}}, Violated{"Spec.Snake.inv"})
    case Game.Ate{+state}:
      Bool.pick(Checked, Spec.Snake.inv(state), Ok{Game.Ate{state}}, Violated{"Spec.Snake.inv"})

# guard: Crash.pre, Move.post.body, Eat.post.body, Eat.post.score
def Snake.guard.post(+state: Game.GameState, +step: Game.Step) -> Checked:
  Bool.pick(Checked, Spec.Advance.post(state, step), Snake.guard.inv(step), Violated{"Spec.Advance.post"})

def Snake.advance.checked(+state: Game.GameState) -> Checked:
  Snake.guard.post(state, Game.Snake.advance.pure(state))

# ---- Main loop ----

type Next is Data:
  Continue{state: Game.GameState}
  Stop{}

def Next.pick(-A: Type, n: Next, onStop: A, onContinue: Game.GameState -> A) -> A:
  match n:
    case Stop{}:
      onStop
    case Continue{state}:
      onContinue(state)

def GameLoop.halt(message: String) -> IO(Next):
  IO.bind(Unit, Next, Term.raw_off(), u1 =>
    IO.bind(Unit, Next, IO.print(message), u2 => IO.pure(Next, Stop{})))

def GameLoop.on_step(step: Game.Step) -> IO(Next):
  match step:
    case Game.Dead{score}:
      GameLoop.halt("Game over! Score: " ++ Nat.show(score) ++ " -- press any key to exit.")
    case Game.Alive{state}:
      IO.pure(Next, Continue{state})
    case Game.Ate{state}:
      IO.bind(Game.GameState, Next, Snake.refeed(state), fed => IO.pure(Next, Continue{fed}))

def GameLoop.on_tick(checked: Checked) -> IO(Next):
  match checked:
    case Violated{oracle}:
      GameLoop.halt("Invariant violated: " ++ oracle ++ " -- press any key to exit.")
    case Ok{step}:
      GameLoop.on_step(step)

def GameLoop.step(isQuit: Bool, code: U32, state: Game.GameState) -> IO(Next):
  match isQuit:
    case True{}:
      GameLoop.halt("Bye!")
    case False{}:
      GameLoop.on_tick(Snake.advance.checked(Game.Snake.on_key(code, state)))

def GameLoop.on_key(+code: U32, state: Game.GameState) -> IO(Next):
  GameLoop.step(U32.is_eq(code, 5), code, state)

def GameLoop.run(fuel: Nat, +state: Game.GameState, pair: File & U32) -> IO(Unit):
  match fuel:
    case 0n:
      (file, code) = pair
      Term.raw_off()
    case 1n+f:
      (file, code) = pair
      IO.bind(Unit, Unit, IO.write(Term.clear_home() ++ Grid.render(state)), u =>
        IO.bind(Next, Unit, GameLoop.on_key(code, state), next =>
          Next.pick(IO(Unit), next, Term.raw_off(),
            s => IO.bind(File & U32, Unit, Reader.next_key(file), newPair => GameLoop.run(f, s, newPair)))))

def main() -> IO(Unit):
  IO.bind(Unit, Unit, Term.raw_on(), u1 =>
    IO.bind(File, Unit, Term.open(), tty =>
      IO.bind(File & U32, Unit, Reader.next_key(tty), pair =>
        GameLoop.run(4294967295n, Game.Snake.initial_state(), pair))))
