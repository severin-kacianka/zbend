import Base

# The pure core of the game: types and logic with no IO. SPEC.tex is its Z
# specification, ORACLES.bend turns each Z predicate into a Bool oracle,
# LAWS.bend pins them as laws, and snake.bend wraps this core in IO.

# ---- Geometry ----

type Dir is Data:
  Up{}
  Down{}
  Left{}
  Right{}

type Coord is Data:
  Coord{x: U32, y: U32}

def Coord.eq(a: Coord, b: Coord) -> Bool:
  match a b:
    case Coord{ax, ay} Coord{bx, by}:
      Bool.and(U32.is_eq(ax, bx), U32.is_eq(ay, by))

def Dir.is_opposite(a: Dir, b: Dir) -> Bool:
  match a b:
    case Up{} Down{}:
      True{}
    case Down{} Up{}:
      True{}
    case Left{} Right{}:
      True{}
    case Right{} Left{}:
      True{}
    case _ _:
      False{}

def Dir.opposite(d: Dir) -> Dir:
  match d:
    case Up{}:
      Down{}
    case Down{}:
      Up{}
    case Left{}:
      Right{}
    case Right{}:
      Left{}

def Dir.step(d: Dir, c: Coord) -> Coord:
  match d c:
    case Up{} Coord{x, y}:
      Coord{x, U32.mod((y + 19 : U32), 20)}
    case Down{} Coord{x, y}:
      Coord{x, U32.mod((y + 1 : U32), 20)}
    case Left{} Coord{x, y}:
      Coord{U32.mod((x + 19 : U32), 20), y}
    case Right{} Coord{x, y}:
      Coord{U32.mod((x + 1 : U32), 20), y}

def Maybe.eq_coord(m: Maybe<&2, Coord>, c: Coord) -> Bool:
  match m:
    case None{}:
      False{}
    case Some{h}:
      Coord.eq(h, c)

# ---- Game state ----

type GameState is Data:
  Playing{body: List<&2, Coord>, dir: Dir, pending: Dir, food: Coord, score: Nat}

# One tick's outcome. Ate carries the state with the old food still in
# place: drawing new food is random, so the IO shell does it.
type Step is Data:
  Alive{state: GameState}
  Ate{state: GameState}
  Dead{score: Nat}

# ---- Steering ----

def Snake.head_of.pick(h: Maybe<&2, Coord>) -> Coord:
  match h:
    case None{}:
      Coord{0, 0}
    case Some{c}:
      c

def Snake.head_of(body: List<&2, Coord>) -> Coord:
  Snake.head_of.pick(List.head(&2, Coord, body))

def Snake.turn.pick(bad: Bool, pending: Dir, dir: Dir) -> Dir:
  match bad:
    case True{}:
      dir
    case False{}:
      pending

def Snake.turn(+pending: Dir, +dir: Dir) -> Dir:
  Snake.turn.pick(Dir.is_opposite(pending, dir), pending, dir)

# Key codes (from Reader.next_key in snake.bend): 1-4 are the arrows, 5 is
# quit, 0 is no key. The Z keyDir is partial, hence the Maybe.
def Reader.key_dir.pick4(+code: U32) -> Maybe<&2, Dir>:
  isLeft = U32.is_eq(code, 4)
  Bool.pick(Maybe<&2, Dir>, isLeft, Some{Left{}}, None{})

def Reader.key_dir.pick3(+code: U32) -> Maybe<&2, Dir>:
  isRight = U32.is_eq(code, 3)
  Bool.pick(Maybe<&2, Dir>, isRight, Some{Right{}}, Reader.key_dir.pick4(code))

def Reader.key_dir.pick2(+code: U32) -> Maybe<&2, Dir>:
  isDown = U32.is_eq(code, 2)
  Bool.pick(Maybe<&2, Dir>, isDown, Some{Down{}}, Reader.key_dir.pick3(code))

def Reader.key_dir(+code: U32) -> Maybe<&2, Dir>:
  isUp = U32.is_eq(code, 1)
  Bool.pick(Maybe<&2, Dir>, isUp, Some{Up{}}, Reader.key_dir.pick2(code))

# The Z operation Steer: a direction key turns (filtered by Snake.turn),
# no key leaves the state as it is.
def Snake.steer(k: Maybe<&2, Dir>, state: GameState) -> GameState:
  match k state:
    case None{} Playing{body, dir, pending, food, score}:
      Playing{body, dir, pending, food, score}
    case Some{d} Playing{body, +dir, pending, food, score}:
      Playing{body, dir, Snake.turn(d, dir), food, score}

def Snake.on_key(code: U32, state: GameState) -> GameState:
  Snake.steer(Reader.key_dir(code), state)

# ---- Advancing ----

def Snake.grown_body(newHead: Coord, body: List<&2, Coord>) -> List<&2, Coord>:
  newHead <> body

def Snake.moved_body(newHead: Coord, +body: List<&2, Coord>) -> List<&2, Coord>:
  List.take(&2, Coord, newHead <> body, List.length(&2, Coord, body))

def Snake.advance.eaten(ate: Bool, +newHead: Coord, +dir: Dir, +body: List<&2, Coord>, +food: Coord, +score: Nat) -> Step:
  match ate:
    case False{}:
      Alive{Playing{Snake.moved_body(newHead, body), dir, dir, food, score}}
    case True{}:
      Ate{Playing{Snake.grown_body(newHead, body), dir, dir, food, (1n + score : Nat)}}

def Snake.advance.crashed(crashed: Bool, +newHead: Coord, +dir: Dir, +body: List<&2, Coord>, +food: Coord, +score: Nat) -> Step:
  match crashed:
    case True{}:
      Dead{score}
    case False{}:
      Snake.advance.eaten(Coord.eq(newHead, food), newHead, dir, body, food, score)

# The Z operation Advance = Crash | Move | Eat, before the random food draw.
def Snake.advance.pure(state: GameState) -> Step:
  match state:
    case Playing{+body, dir, +pending, food, score}:
      +newHead = Dir.step(pending, Snake.head_of(body))
      Snake.advance.crashed(List.contains(~Coord, ~Coord.eq, body, newHead), newHead, pending, body, food, score)

def Snake.initial_state() -> GameState:
  Playing{[Coord{10, 10}, Coord{9, 10}, Coord{8, 10}], Right{}, Right{}, Coord{15, 10}, 0n}
