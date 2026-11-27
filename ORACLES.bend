import Base
import ./snake_core.bend as Game

# One Bool oracle per Z predicate id in SPEC.tex (see MAPPING.md). This is
# the one Bend file a human reads: each oracle quotes its Z line and uses
# only Base combinators and other oracles, one Z clause per conjunct, in
# the same order, so the two can be compared side by side. No IO here.

# ---- Equality helpers (Z '=' on each type) ----

def Dir.eq(a: Game.Dir, b: Game.Dir) -> Bool:
  match a b:
    case Game.Up{} Game.Up{}:
      True{}
    case Game.Down{} Game.Down{}:
      True{}
    case Game.Left{} Game.Left{}:
      True{}
    case Game.Right{} Game.Right{}:
      True{}
    case _ _:
      False{}

def Coord.list_eq(xs: List<&2, Game.Coord>, ys: List<&2, Game.Coord>) -> Bool:
  match xs ys:
    case Nil{} Nil{}:
      True{}
    case x <> xt y <> yt:
      Bool.and(Game.Coord.eq(x, y), Coord.list_eq(xt, yt))
    case _ _:
      False{}

# Z: xs in iseq COORD (no cell occurs twice)
def Coord.list_nodup(xs: List<&2, Game.Coord>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case +h <> +t:
      Bool.and(Bool.not(List.contains(~Game.Coord, ~Game.Coord.eq, t, h)), Coord.list_nodup(t))

# Z: front s (all but the last element; front of the empty sequence is empty)
def Coord.list_front(xs: List<&2, Game.Coord>) -> List<&2, Game.Coord>:
  match xs:
    case Nil{}:
      Nil{}
    case h <> +t:
      match t:
        case Nil{}:
          Nil{}
        case x <> xt:
          h <> Coord.list_front(t)

# Z: status' = gameOver
def Step.is_dead(step: Game.Step) -> Bool:
  match step:
    case Game.Dead{score}:
      True{}
    case Game.Alive{state}:
      False{}
    case Game.Ate{state}:
      False{}

# ---- Schema Snake: state invariant ----

# Z: body \neq \langle \rangle
def Snake.inv.nonempty(body: List<&2, Game.Coord>) -> Bool:
  Bool.not(List.is_empty(&2, Game.Coord, body))

# Z: body \in \iseq COORD
def Snake.inv.nodup(body: List<&2, Game.Coord>) -> Bool:
  Coord.list_nodup(body)

# Z: (pending, dir) \notin opposite
def Snake.inv.noReverse(dir: Game.Dir, pending: Game.Dir) -> Bool:
  Bool.not(Game.Dir.is_opposite(pending, dir))

# Z: score = # body - 3
def Snake.inv.score(body: List<&2, Game.Coord>, score: Nat) -> Bool:
  Nat.is_eq(List.length(&2, Game.Coord, body), (3n + score : Nat))

# Z: (pending, dir) \notin opposite, read off a state
def Snake.inv.noReverse.of(state: Game.GameState) -> Bool:
  match state:
    case Game.Playing{body, dir, pending, food, score}:
      Snake.inv.noReverse(dir, pending)

def Snake.inv(state: Game.GameState) -> Bool:
  match state:
    case Game.Playing{+body, dir, pending, food, score}:
      Bool.and(Snake.inv.nonempty(body),
        Bool.and(Snake.inv.nodup(body),
          Bool.and(Snake.inv.noReverse(dir, pending),
            Snake.inv.score(body, score))))

# ---- Schema Steer: k is keyDir(key?) when key? \in \dom keyDir, else None ----

# Z: (key? \in \dom keyDir => pending' = turn(keyDir key?, dir)) and
#    (key? \notin \dom keyDir => pending' = pending)
def Steer.post.pending(k: Maybe<&2, Game.Dir>, dir: Game.Dir, pending: Game.Dir, pending2: Game.Dir) -> Bool:
  match k:
    case Some{d}:
      Dir.eq(pending2, Game.Snake.turn(d, dir))
    case None{}:
      Dir.eq(pending2, pending)

# Z: body' = body and dir' = dir and food' = food and score' = score
def Steer.post.frame(body: List<&2, Game.Coord>, dir: Game.Dir, food: Game.Coord, score: Nat,
    body2: List<&2, Game.Coord>, dir2: Game.Dir, food2: Game.Coord, score2: Nat) -> Bool:
  Bool.and(Coord.list_eq(body2, body),
    Bool.and(Dir.eq(dir2, dir),
      Bool.and(Game.Coord.eq(food2, food),
        Nat.is_eq(score2, score))))

def Steer.post(k: Maybe<&2, Game.Dir>, state: Game.GameState, state2: Game.GameState) -> Bool:
  match state state2:
    case Game.Playing{body, +dir, pending, food, score} Game.Playing{body2, dir2, pending2, food2, score2}:
      Bool.and(Steer.post.pending(k, dir, pending, pending2),
        Steer.post.frame(body, dir, food, score, body2, dir2, food2, score2))

# ---- Schemas Crash, Move, Eat (newHead = step(pending, head body)) ----

# Z: newHead \in \ran body
def Crash.pre(state: Game.GameState) -> Bool:
  match state:
    case Game.Playing{+body, dir, pending, food, score}:
      List.contains(~Game.Coord, ~Game.Coord.eq, body, Game.Dir.step(pending, Game.Snake.head_of(body)))

# Z: body' = \langle newHead \rangle \cat front body
def Move.post.body(newHead: Game.Coord, body: List<&2, Game.Coord>, body2: List<&2, Game.Coord>) -> Bool:
  Coord.list_eq(body2, newHead <> Coord.list_front(body))

# Z: body' = \langle newHead \rangle \cat body
def Eat.post.body(newHead: Game.Coord, body: List<&2, Game.Coord>, body2: List<&2, Game.Coord>) -> Bool:
  Coord.list_eq(body2, newHead <> body)

# Z: score' = score + 1
def Eat.post.score(score: Nat, score2: Nat) -> Bool:
  Nat.is_eq(score2, (1n + score : Nat))

# Z: dir' = pending and pending' = pending and food' = food (Move, Eat)
def Advance.post.frame(+pending: Game.Dir, food: Game.Coord, dir2: Game.Dir, pending2: Game.Dir, food2: Game.Coord) -> Bool:
  Bool.and(Dir.eq(dir2, pending),
    Bool.and(Dir.eq(pending2, pending),
      Game.Coord.eq(food2, food)))

# Z: Move: newHead \notin \ran body and newHead \neq food and body' = ... and score' = score
def Move.post(state: Game.GameState, state2: Game.GameState) -> Bool:
  match state state2:
    case Game.Playing{+body, dir, +pending, +food, score} Game.Playing{body2, dir2, pending2, food2, score2}:
      +newHead = Game.Dir.step(pending, Game.Snake.head_of(body))
      Bool.and(Bool.not(List.contains(~Game.Coord, ~Game.Coord.eq, body, newHead)),
        Bool.and(Bool.not(Game.Coord.eq(newHead, food)),
          Bool.and(Move.post.body(newHead, body, body2),
            Bool.and(Advance.post.frame(pending, food, dir2, pending2, food2),
              Nat.is_eq(score2, score)))))

# Z: Eat: newHead \notin \ran body and newHead = food and body' = ... and score' = score + 1
def Eat.post(state: Game.GameState, state2: Game.GameState) -> Bool:
  match state state2:
    case Game.Playing{+body, dir, +pending, +food, score} Game.Playing{body2, dir2, pending2, food2, score2}:
      +newHead = Game.Dir.step(pending, Game.Snake.head_of(body))
      Bool.and(Bool.not(List.contains(~Game.Coord, ~Game.Coord.eq, body, newHead)),
        Bool.and(Game.Coord.eq(newHead, food),
          Bool.and(Eat.post.body(newHead, body, body2),
            Bool.and(Advance.post.frame(pending, food, dir2, pending2, food2),
              Eat.post.score(score, score2)))))

# Z: Advance = Crash | Move | Eat; Dead is Crash (status' = gameOver), Alive is
# Move, Ate is Eat. Conjecture Advance.deadIffCrash is the Dead row of this.
def Advance.post(+state: Game.GameState, step: Game.Step) -> Bool:
  match step:
    case Game.Dead{score}:
      Crash.pre(state)
    case Game.Alive{state2}:
      Move.post(state, state2)
    case Game.Ate{state2}:
      Eat.post(state, state2)

# Z: Advance.inv, the clauses with a proven law: status' = playing =>
#    body' \neq \langle \rangle and score' = # body' - 3
# (body' \in \iseq COORD is the guard-tier clause, checked by Snake.inv)
def Advance.inv.proven.of(state: Game.GameState) -> Bool:
  match state:
    case Game.Playing{+body, dir, pending, food, score}:
      Bool.and(Snake.inv.nonempty(body), Snake.inv.score(body, score))

def Advance.inv.proven(step: Game.Step) -> Bool:
  match step:
    case Game.Dead{score}:
      True{}
    case Game.Alive{state}:
      Advance.inv.proven.of(state)
    case Game.Ate{state}:
      Advance.inv.proven.of(state)

# Z: Advance.inv.noReverse: status' = playing => (pending', dir') \notin opposite
def Advance.inv.noReverse(step: Game.Step) -> Bool:
  match step:
    case Game.Dead{score}:
      True{}
    case Game.Alive{state}:
      Snake.inv.noReverse.of(state)
    case Game.Ate{state}:
      Snake.inv.noReverse.of(state)

# ---- Conjectures over geometry ----

# Z: step(opposite d, step(d, c)) = c
def Step.reversible.at(+d: Game.Dir, +c: Game.Coord) -> Bool:
  Game.Coord.eq(Game.Dir.step(Game.Dir.opposite(d), Game.Dir.step(d, c)), c)

# The same, enumerated over all of DIR x COORD (4 x 20 x 20 cases), so the
# conjecture becomes a closed Bool a law can state and the checker computes.
def Step.reversible.row(fuel: Nat, +d: Game.Dir, +x: U32, +y: U32) -> Bool:
  match fuel:
    case 0n:
      True{}
    case 1n+f:
      Bool.and(Step.reversible.at(d, Game.Coord{x, y}), Step.reversible.row(f, d, (x + 1 : U32), y))

def Step.reversible.rows(fuel: Nat, +d: Game.Dir, +y: U32) -> Bool:
  match fuel:
    case 0n:
      True{}
    case 1n+f:
      Bool.and(Step.reversible.row(20n, d, 0, y), Step.reversible.rows(f, d, (y + 1 : U32)))

def Step.reversible() -> Bool:
  Bool.and(Step.reversible.rows(20n, Game.Up{}, 0),
    Bool.and(Step.reversible.rows(20n, Game.Down{}, 0),
      Bool.and(Step.reversible.rows(20n, Game.Left{}, 0),
        Step.reversible.rows(20n, Game.Right{}, 0))))
