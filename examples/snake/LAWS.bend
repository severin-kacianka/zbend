import Base
import ./snake_core.bend as Game
import ./ORACLES.bend as Spec

# The player-facing safety guarantee: turning can never point the snake
# straight back into the segment it just came from. If this law were
# false, tapping the opposite arrow key would be an instant, unavoidable
# suicide move.
# spec: Turn.noReversal
law Snake.turn.no_reversal:
  for pending: Game.Dir
  for dir: Game.Dir
  {Game.Dir.is_opposite(Game.Snake.turn(pending, dir), dir) == False{} : Bool}

# "Opposite" should be a well-behaved relation: symmetric (order of the
# two directions doesn't matter) and irreflexive (no direction is its own
# opposite). Snake.turn.no_reversal doesn't strictly need these, but a
# broken is_opposite would make the game's steering silently inconsistent.
# spec: Opposite.sym
law Dir.is_opposite.sym:
  for a: Game.Dir
  for b: Game.Dir
  {Game.Dir.is_opposite(a, b) == Game.Dir.is_opposite(b, a) : Bool}

# spec: Opposite.irrefl
law Dir.is_opposite.irrefl:
  for d: Game.Dir
  {Game.Dir.is_opposite(d, d) == False{} : Bool}

# Every self-collision and food-eaten check hinges on Coord.eq correctly
# recognizing a coordinate as equal to itself.
law Coord.eq.refl:
  for c: Game.Coord
  {Game.Coord.eq(c, c) == True{} : Bool}

# Eating food must make the snake longer: Snake.grown_body is exactly the
# function Snake.advance.eaten calls when the head lands on the food, and
# it must always add one segment, never zero and never more than one.
# spec: Eat.grows
law Snake.grown_body.length:
  for newHead: Game.Coord
  for body: List<&2, Game.Coord>
  {List.length(&2, Game.Coord, Game.Snake.grown_body(newHead, body))
    == (1n + List.length(&2, Game.Coord, body) : Nat) : Nat}

# The complement: moving without eating must NOT change the snake's
# length -- otherwise it could grow (or shrink) for free every tick.
# spec: Move.keepsLength
law Snake.moved_body.length:
  for newHead: Game.Coord
  for body: List<&2, Game.Coord>
  {List.length(&2, Game.Coord, Game.Snake.moved_body(newHead, body))
    == List.length(&2, Game.Coord, body) : Nat}

# ---- Laws derived from SPEC.tex (see MAPPING.md) ----
#
# Each law below pins one or more Z predicates of SPEC.tex through their
# oracles in ORACLES.bend; the "# spec:" line names the ids. Laws over the
# state quantify over the schema components, as the Z does, and take the
# state invariant clauses they need as hypotheses.

# spec: Snake.init.inv
# The initial state satisfies the whole state invariant (closed term: the
# checker computes it).
law Snake.init.inv:
  {Spec.Snake.inv(Game.Snake.initial_state()) == True{} : Bool}

# spec: Steer.post.pending, Steer.post.frame
# Steering sets pending as Z says and changes nothing else.
law Steer.post:
  for k: Maybe<&2, Game.Dir>
  for s: Game.GameState
  {Spec.Steer.post(k, s, Game.Snake.steer(k, s)) == True{} : Bool}

# spec: Advance.deadIffCrash, Crash.pre
# The game ends exactly when the new head lands on the old body.
law Advance.deadIffCrash:
  for s: Game.GameState
  {Spec.Step.is_dead(Game.Snake.advance.pure(s)) == Spec.Crash.pre(s) : Bool}

# spec: Step.reversible
# tier: bounded
# The oracle enumerates every direction and cell (4 x 20 x 20).
law Step.reversible:
  {Spec.Step.reversible() == True{} : Bool}

# spec: Crash.pre, Move.post.body, Eat.post.body, Eat.post.score
# Every advance from a non-empty body is a Crash, a Move, or an Eat as Z
# defines them (Advance.post dispatches on the Step constructor).
law Advance.post:
  for body: List<&2, Game.Coord>
  for dir: Game.Dir
  for +pending: Game.Dir
  for +food: Game.Coord
  for score: Nat
  for hn: {Spec.Snake.inv.nonempty(body) == True{} : Bool}
  {Spec.Advance.post(Game.Playing{body, dir, pending, food, score},
    Game.Snake.advance.pure(Game.Playing{body, dir, pending, food, score})) == True{} : Bool}

# spec: Advance.inv.proven, Snake.inv.nonempty, Snake.inv.score
# Advancing keeps the body non-empty and the score equal to its length - 3.
# Advance.inv.nodup has no law; snake.bend guards it at run time.
law Advance.inv.proven:
  for body: List<&2, Game.Coord>
  for dir: Game.Dir
  for +pending: Game.Dir
  for +food: Game.Coord
  for score: Nat
  for hn: {Spec.Snake.inv.nonempty(body) == True{} : Bool}
  for hs: {Spec.Snake.inv.score(body, score) == True{} : Bool}
  {Spec.Advance.inv.proven(Game.Snake.advance.pure(Game.Playing{body, dir, pending, food, score})) == True{} : Bool}

# spec: Snake.inv.noReverse, Steer.inv.noReverse
# Steering never leaves pending pointing back into dir (from Turn.noReversal).
law Steer.inv.noReverse:
  for k: Maybe<&2, Game.Dir>
  for body: List<&2, Game.Coord>
  for dir: Game.Dir
  for pending: Game.Dir
  for food: Game.Coord
  for score: Nat
  for h: {Spec.Snake.inv.noReverse(dir, pending) == True{} : Bool}
  {Spec.Snake.inv.noReverse.of(Game.Snake.steer(k, Game.Playing{body, dir, pending, food, score})) == True{} : Bool}

# spec: Snake.inv.noReverse, Advance.inv.noReverse
# Advancing sets dir' = pending' = pending, never opposite to itself (from
# Opposite.irrefl).
law Advance.inv.noReverse:
  for body: List<&2, Game.Coord>
  for dir: Game.Dir
  for +pending: Game.Dir
  for +food: Game.Coord
  for score: Nat
  {Spec.Advance.inv.noReverse(Game.Snake.advance.pure(Game.Playing{body, dir, pending, food, score})) == True{} : Bool}
