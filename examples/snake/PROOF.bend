import Base
import ./snake_core.bend as Game
import ./ORACLES.bend as Spec
import ./LAWS.bend as Laws

def Laws.Dir.is_opposite.sym(a, b):
  match a b:
    case Game.Up{} Game.Up{}:
      {==}
    case Game.Up{} Game.Down{}:
      {==}
    case Game.Up{} Game.Left{}:
      {==}
    case Game.Up{} Game.Right{}:
      {==}
    case Game.Down{} Game.Up{}:
      {==}
    case Game.Down{} Game.Down{}:
      {==}
    case Game.Down{} Game.Left{}:
      {==}
    case Game.Down{} Game.Right{}:
      {==}
    case Game.Left{} Game.Up{}:
      {==}
    case Game.Left{} Game.Down{}:
      {==}
    case Game.Left{} Game.Left{}:
      {==}
    case Game.Left{} Game.Right{}:
      {==}
    case Game.Right{} Game.Up{}:
      {==}
    case Game.Right{} Game.Down{}:
      {==}
    case Game.Right{} Game.Left{}:
      {==}
    case Game.Right{} Game.Right{}:
      {==}

def Laws.Dir.is_opposite.irrefl(d):
  match d:
    case Game.Up{}:
      {==}
    case Game.Down{}:
      {==}
    case Game.Left{}:
      {==}
    case Game.Right{}:
      {==}

def Laws.Snake.turn.no_reversal(pending, dir):
  match pending dir:
    case Game.Up{} Game.Up{}:
      {==}
    case Game.Up{} Game.Down{}:
      {==}
    case Game.Up{} Game.Left{}:
      {==}
    case Game.Up{} Game.Right{}:
      {==}
    case Game.Down{} Game.Up{}:
      {==}
    case Game.Down{} Game.Down{}:
      {==}
    case Game.Down{} Game.Left{}:
      {==}
    case Game.Down{} Game.Right{}:
      {==}
    case Game.Left{} Game.Up{}:
      {==}
    case Game.Left{} Game.Down{}:
      {==}
    case Game.Left{} Game.Left{}:
      {==}
    case Game.Left{} Game.Right{}:
      {==}
    case Game.Right{} Game.Up{}:
      {==}
    case Game.Right{} Game.Down{}:
      {==}
    case Game.Right{} Game.Left{}:
      {==}
    case Game.Right{} Game.Right{}:
      {==}

# ---- Coord.eq.refl, via U32.is_eq reflexivity (not provided by Base) ----

def Word.cmp.fin.same(hb: Bool) -> {Word.cmp.fin(hb, hb, EQ{}) == EQ{} : Cmp}:
  match hb:
    case False{}:
      {==}
    case True{}:
      {==}

def Word.cmp.refl(n: Nat, w: Word(n)) -> {Word.cmp(n, w, w) == EQ{} : Cmp}:
  match n:
    case 0n:
      match w:
        case WNil{}:
          {==}
    case 1n+p:
      match w:
        case WCon{hb, wt}:
          %Equal.sym(Cmp, Word.cmp(p, wt, wt), EQ{}, Word.cmp.refl(p, wt)) :
            {Word.cmp.fin(hb, hb, _) == EQ{} : Cmp}
          Word.cmp.fin.same(hb)

def U32.cmp.refl(a: U32) -> {U32.cmp(a, a) == EQ{} : Cmp}:
  match a:
    case U32{w}:
      Word.cmp.refl(32n, w)

def U32.is_eq.refl(a: U32) -> {U32.is_eq(a, a) == True{} : Bool}:
  %Equal.sym(Cmp, U32.cmp(a, a), EQ{}, U32.cmp.refl(a)) :
    {Cmp.is_eq(_) == True{} : Bool}
  {==}

def Laws.Coord.eq.refl(c):
  match c:
    case Game.Coord{x, y}:
      %Equal.sym(Bool, U32.is_eq(x, x), True{}, U32.is_eq.refl(x)) :
        {Bool.and(_, U32.is_eq(y, y)) == True{} : Bool}
      %Equal.sym(Bool, U32.is_eq(y, y), True{}, U32.is_eq.refl(y)) :
        {Bool.and(True{}, _) == True{} : Bool}
      {==}

# ---- eating grows, moving preserves length ----

# grown_body is a plain cons, so List.length's own definition unfolds
# both sides to the same term: no case split needed at all.
def Laws.Snake.grown_body.length(newHead, body):
  {==}

# moved_body re-derives List.take's own recursion, so this needs a real
# induction lemma: taking exactly |t| elements from h<>t always yields a
# list of length |t| (there's always one more element, h, to spare).
def List.cons_take_own_length(-h: Game.Coord, t: List<&2, Game.Coord>) ->
  {List.length(&2, Game.Coord, List.take(&2, Game.Coord, h <> t, List.length(&2, Game.Coord, t)))
    == List.length(&2, Game.Coord, t) : Nat}:
  match t:
    case Nil{}:
      {==}
    case h2 <> t2:
      %Equal.sym(Nat,
        List.length(&2, Game.Coord, List.take(&2, Game.Coord, h2 <> t2, List.length(&2, Game.Coord, t2))),
        List.length(&2, Game.Coord, t2),
        List.cons_take_own_length(h2, t2)) :
        {(1n + _ : Nat) == (1n + List.length(&2, Game.Coord, t2) : Nat) : Nat}
      {==}

def Laws.Snake.moved_body.length(newHead, body):
  List.cons_take_own_length(newHead, body)

# ---- Bool and equality toolkit ----

def Bool.disc(b: Bool) -> Type:
  match b:
    case False{}:
      Unit
    case True{}:
      Empty

def Bool.false_is_not_true(h: {False{} == True{} : Bool}) -> Empty:
  %h : Bool.disc(_)
  Unit{}

def Bool.and_true(-a: Bool, -b: Bool, ha: {a == True{} : Bool}, hb: {b == True{} : Bool}) -> {Bool.and(a, b) == True{} : Bool}:
  %Equal.sym(Bool, a, True{}, ha) : {Bool.and(_, b) == True{} : Bool}
  hb

def Bool.not_false(-a: Bool, ha: {a == False{} : Bool}) -> {Bool.not(a) == True{} : Bool}:
  %Equal.sym(Bool, a, False{}, ha) : {Bool.not(_) == True{} : Bool}
  {==}

def Dir.eq.refl(d: Game.Dir) -> {Spec.Dir.eq(d, d) == True{} : Bool}:
  match d:
    case Game.Up{}:
      {==}
    case Game.Down{}:
      {==}
    case Game.Left{}:
      {==}
    case Game.Right{}:
      {==}

def Nat.cmp.refl(n: Nat) -> {Nat.cmp(n, n) == EQ{} : Cmp}:
  match n:
    case 0n:
      {==}
    case 1n+p:
      Nat.cmp.refl(p)

def Nat.is_eq.refl(n: Nat) -> {Nat.is_eq(n, n) == True{} : Bool}:
  %Equal.sym(Cmp, Nat.cmp(n, n), EQ{}, Nat.cmp.refl(n)) : {Cmp.is_eq(_) == True{} : Bool}
  {==}

def Coord.list_eq.refl(xs: List<&2, Game.Coord>) -> {Spec.Coord.list_eq(xs, xs) == True{} : Bool}:
  match xs:
    case Nil{}:
      {==}
    case h <> t:
      Bool.and_true(Game.Coord.eq(h, h), Spec.Coord.list_eq(t, t), Laws.Coord.eq.refl(h), Coord.list_eq.refl(t))

# ---- Snake.init.inv, Step.reversible: closed terms, the checker computes them ----

def Laws.Snake.init.inv():
  {==}

def Laws.Step.reversible():
  {==}

# ---- Steer.post ----

def Steer.post.frame.refl(body: List<&2, Game.Coord>, dir: Game.Dir, food: Game.Coord, score: Nat) ->
  {Spec.Steer.post.frame(body, dir, food, score, body, dir, food, score) == True{} : Bool}:
  Bool.and_true(Spec.Coord.list_eq(body, body),
    Bool.and(Spec.Dir.eq(dir, dir), Bool.and(Game.Coord.eq(food, food), Nat.is_eq(score, score))),
    Coord.list_eq.refl(body),
    Bool.and_true(Spec.Dir.eq(dir, dir),
      Bool.and(Game.Coord.eq(food, food), Nat.is_eq(score, score)),
      Dir.eq.refl(dir),
      Bool.and_true(Game.Coord.eq(food, food), Nat.is_eq(score, score), Laws.Coord.eq.refl(food), Nat.is_eq.refl(score))))

def Laws.Steer.post(k, s):
  match k s:
    case None{} Game.Playing{body, dir, pending, food, score}:
      Bool.and_true(Spec.Steer.post.pending(None{}, dir, pending, pending),
        Spec.Steer.post.frame(body, dir, food, score, body, dir, food, score),
        Dir.eq.refl(pending),
        Steer.post.frame.refl(body, dir, food, score))
    case Some{d} Game.Playing{body, +dir, pending, food, score}:
      Bool.and_true(Spec.Steer.post.pending(Some{d}, dir, pending, Game.Snake.turn(d, dir)),
        Spec.Steer.post.frame(body, dir, food, score, body, dir, food, score),
        Dir.eq.refl(Game.Snake.turn(d, dir)),
        Steer.post.frame.refl(body, dir, food, score))

# ---- Advance.deadIffCrash: case split on the two Bool branches of advance ----

def Step.is_dead.eaten(ate: Bool, newHead: Game.Coord, -dir: Game.Dir, -body: List<&2, Game.Coord>, food: Game.Coord, -score: Nat) ->
  {Spec.Step.is_dead(Game.Snake.advance.eaten(ate, newHead, dir, body, food, score)) == False{} : Bool}:
  match ate:
    case False{}:
      {==}
    case True{}:
      {==}

def Step.is_dead.crashed(crashed: Bool, +newHead: Game.Coord, -dir: Game.Dir, -body: List<&2, Game.Coord>, +food: Game.Coord, -score: Nat) ->
  {Spec.Step.is_dead(Game.Snake.advance.crashed(crashed, newHead, dir, body, food, score)) == crashed : Bool}:
  match crashed:
    case True{}:
      {==}
    case False{}:
      Step.is_dead.eaten(Game.Coord.eq(newHead, food), newHead, dir, body, food, score)

def Laws.Advance.deadIffCrash(s):
  match s:
    case Game.Playing{+body, dir, +pending, food, score}:
      Step.is_dead.crashed(List.contains(~Game.Coord, ~Game.Coord.eq, body, Game.Dir.step(pending, Game.Snake.head_of(body))),
        Game.Dir.step(pending, Game.Snake.head_of(body)), pending, body, food, score)

# ---- Advance.post ----
#
# advance.pure branches on two computed Bools (crashed, ate). A match cannot
# scrutinize a computed value, so each branch is a lemma over a Bool
# parameter plus an equation tying it to the computed value, instantiated
# at the top with {==}.

def Advance.post.frame.refl(+pending: Game.Dir, food: Game.Coord) ->
  {Spec.Advance.post.frame(pending, food, pending, pending, food) == True{} : Bool}:
  Bool.and_true(Spec.Dir.eq(pending, pending),
    Bool.and(Spec.Dir.eq(pending, pending), Game.Coord.eq(food, food)),
    Dir.eq.refl(pending),
    Bool.and_true(Spec.Dir.eq(pending, pending), Game.Coord.eq(food, food), Dir.eq.refl(pending), Laws.Coord.eq.refl(food)))

# taking |t| elements of h<>t is the front of h<>t
def List.take_front(bt: List<&2, Game.Coord>, bh: Game.Coord) ->
  {Spec.Coord.list_eq(List.take(&2, Game.Coord, bh <> bt, List.length(&2, Game.Coord, bt)), Spec.Coord.list_front(bh <> bt)) == True{} : Bool}:
  match bt:
    case Nil{}:
      {==}
    case x <> xt:
      Bool.and_true(Game.Coord.eq(bh, bh),
        Spec.Coord.list_eq(List.take(&2, Game.Coord, x <> xt, List.length(&2, Game.Coord, xt)), Spec.Coord.list_front(x <> xt)),
        Laws.Coord.eq.refl(bh),
        List.take_front(xt, x))

def Move.post.body.holds(newHead: Game.Coord, bh: Game.Coord, bt: List<&2, Game.Coord>) ->
  {Spec.Move.post.body(newHead, bh <> bt, Game.Snake.moved_body(newHead, bh <> bt)) == True{} : Bool}:
  Bool.and_true(Game.Coord.eq(newHead, newHead),
    Spec.Coord.list_eq(List.take(&2, Game.Coord, bh <> bt, List.length(&2, Game.Coord, bt)), Spec.Coord.list_front(bh <> bt)),
    Laws.Coord.eq.refl(newHead),
    List.take_front(bt, bh))

def Advance.post.eaten(+bh: Game.Coord, +bt: List<&2, Game.Coord>, dir: Game.Dir, +pending: Game.Dir, +food: Game.Coord, score: Nat,
    e: {List.contains(~Game.Coord, ~Game.Coord.eq, bh <> bt, Game.Dir.step(pending, bh)) == False{} : Bool},
    ate: Bool,
    ea: {Game.Coord.eq(Game.Dir.step(pending, bh), food) == ate : Bool}) ->
  {Spec.Advance.post(Game.Playing{bh <> bt, dir, pending, food, score}, Game.Snake.advance.eaten(ate, Game.Dir.step(pending, bh), pending, bh <> bt, food, score)) == True{} : Bool}:
  match ate:
    case True{}:
      Bool.and_true(Bool.not(List.contains(~Game.Coord, ~Game.Coord.eq, bh <> bt, Game.Dir.step(pending, bh))), Bool.and(Game.Coord.eq(Game.Dir.step(pending, bh), food), Bool.and(Spec.Coord.list_eq(Game.Dir.step(pending, bh) <> bh <> bt, Game.Dir.step(pending, bh) <> bh <> bt), Bool.and(Spec.Advance.post.frame(pending, food, pending, pending, food), Nat.is_eq((1n + score : Nat), (1n + score : Nat))))),
        Bool.not_false(List.contains(~Game.Coord, ~Game.Coord.eq, bh <> bt, Game.Dir.step(pending, bh)), e),
        Bool.and_true(Game.Coord.eq(Game.Dir.step(pending, bh), food), Bool.and(Spec.Coord.list_eq(Game.Dir.step(pending, bh) <> bh <> bt, Game.Dir.step(pending, bh) <> bh <> bt), Bool.and(Spec.Advance.post.frame(pending, food, pending, pending, food), Nat.is_eq((1n + score : Nat), (1n + score : Nat)))),
          ea,
          Bool.and_true(Spec.Coord.list_eq(Game.Dir.step(pending, bh) <> bh <> bt, Game.Dir.step(pending, bh) <> bh <> bt), Bool.and(Spec.Advance.post.frame(pending, food, pending, pending, food), Nat.is_eq((1n + score : Nat), (1n + score : Nat))),
            Coord.list_eq.refl(Game.Dir.step(pending, bh) <> bh <> bt),
            Bool.and_true(Spec.Advance.post.frame(pending, food, pending, pending, food), Nat.is_eq((1n + score : Nat), (1n + score : Nat)),
              Advance.post.frame.refl(pending, food),
              Nat.is_eq.refl((1n + score : Nat))))))
    case False{}:
      Bool.and_true(Bool.not(List.contains(~Game.Coord, ~Game.Coord.eq, bh <> bt, Game.Dir.step(pending, bh))), Bool.and(Bool.not(Game.Coord.eq(Game.Dir.step(pending, bh), food)), Bool.and(Spec.Move.post.body(Game.Dir.step(pending, bh), bh <> bt, Game.Snake.moved_body(Game.Dir.step(pending, bh), bh <> bt)), Bool.and(Spec.Advance.post.frame(pending, food, pending, pending, food), Nat.is_eq(score, score)))),
        Bool.not_false(List.contains(~Game.Coord, ~Game.Coord.eq, bh <> bt, Game.Dir.step(pending, bh)), e),
        Bool.and_true(Bool.not(Game.Coord.eq(Game.Dir.step(pending, bh), food)), Bool.and(Spec.Move.post.body(Game.Dir.step(pending, bh), bh <> bt, Game.Snake.moved_body(Game.Dir.step(pending, bh), bh <> bt)), Bool.and(Spec.Advance.post.frame(pending, food, pending, pending, food), Nat.is_eq(score, score))),
          Bool.not_false(Game.Coord.eq(Game.Dir.step(pending, bh), food), ea),
          Bool.and_true(Spec.Move.post.body(Game.Dir.step(pending, bh), bh <> bt, Game.Snake.moved_body(Game.Dir.step(pending, bh), bh <> bt)), Bool.and(Spec.Advance.post.frame(pending, food, pending, pending, food), Nat.is_eq(score, score)),
            Move.post.body.holds(Game.Dir.step(pending, bh), bh, bt),
            Bool.and_true(Spec.Advance.post.frame(pending, food, pending, pending, food), Nat.is_eq(score, score),
              Advance.post.frame.refl(pending, food),
              Nat.is_eq.refl(score)))))

def Advance.post.crashed(+bh: Game.Coord, +bt: List<&2, Game.Coord>, dir: Game.Dir, +pending: Game.Dir, +food: Game.Coord, score: Nat,
    crashed: Bool,
    e: {List.contains(~Game.Coord, ~Game.Coord.eq, bh <> bt, Game.Dir.step(pending, bh)) == crashed : Bool}) ->
  {Spec.Advance.post(Game.Playing{bh <> bt, dir, pending, food, score}, Game.Snake.advance.crashed(crashed, Game.Dir.step(pending, bh), pending, bh <> bt, food, score)) == True{} : Bool}:
  match crashed:
    case True{}:
      e
    case False{}:
      Advance.post.eaten(bh, bt, dir, pending, food, score, e, Game.Coord.eq(Game.Dir.step(pending, bh), food), {==})

def Laws.Advance.post(body, dir, pending, food, score, hn):
  match body:
    case Nil{}:
      Empty.absurd({Spec.Advance.post(Game.Playing{[], dir, pending, food, score}, Game.Snake.advance.pure(Game.Playing{[], dir, pending, food, score})) == True{} : Bool}, Bool.false_is_not_true(hn))
    case +bh <> +bt:
      Advance.post.crashed(bh, bt, dir, pending, food, score, List.contains(~Game.Coord, ~Game.Coord.eq, bh <> bt, Game.Dir.step(pending, bh)), {==})

# ---- Advance.inv.proven ----

def Advance.inv.eaten(+bh: Game.Coord, +bt: List<&2, Game.Coord>, +pending: Game.Dir, food: Game.Coord, score: Nat,
    hs: {Spec.Snake.inv.score(bh <> bt, score) == True{} : Bool},
    ate: Bool) ->
  {Spec.Advance.inv.proven(Game.Snake.advance.eaten(ate, Game.Dir.step(pending, bh), pending, bh <> bt, food, score)) == True{} : Bool}:
  match ate:
    case True{}:
      hs
    case False{}:
      %Equal.sym(Nat, List.length(&2, Game.Coord, List.take(&2, Game.Coord, bh <> bt, List.length(&2, Game.Coord, bt))), List.length(&2, Game.Coord, bt), List.cons_take_own_length(bh, bt)) :
        {Nat.is_eq((1n + _ : Nat), (3n + score : Nat)) == True{} : Bool}
      hs

def Advance.inv.crashed(+bh: Game.Coord, +bt: List<&2, Game.Coord>, +pending: Game.Dir, +food: Game.Coord, score: Nat,
    hs: {Spec.Snake.inv.score(bh <> bt, score) == True{} : Bool},
    crashed: Bool) ->
  {Spec.Advance.inv.proven(Game.Snake.advance.crashed(crashed, Game.Dir.step(pending, bh), pending, bh <> bt, food, score)) == True{} : Bool}:
  match crashed:
    case True{}:
      {==}
    case False{}:
      Advance.inv.eaten(bh, bt, pending, food, score, hs, Game.Coord.eq(Game.Dir.step(pending, bh), food))

def Laws.Advance.inv.proven(body, dir, pending, food, score, hn, hs):
  match body:
    case Nil{}:
      Empty.absurd({Spec.Advance.inv.proven(Game.Snake.advance.pure(Game.Playing{[], dir, pending, food, score})) == True{} : Bool}, Bool.false_is_not_true(hn))
    case +bh <> +bt:
      Advance.inv.crashed(bh, bt, pending, food, score, hs, List.contains(~Game.Coord, ~Game.Coord.eq, bh <> bt, Game.Dir.step(pending, bh)))

# ---- Steer.inv.noReverse, Advance.inv.noReverse ----

def Laws.Steer.inv.noReverse(k, body, dir, pending, food, score, h):
  match k:
    case None{}:
      h
    case Some{d}:
      Bool.not_false(Game.Dir.is_opposite(Game.Snake.turn(d, dir), dir), Laws.Snake.turn.no_reversal(d, dir))

def Advance.inv.noReverse.eaten(ate: Bool, -newHead: Game.Coord, +pending: Game.Dir, -body: List<&2, Game.Coord>, -food: Game.Coord, -score: Nat) ->
  {Spec.Advance.inv.noReverse(Game.Snake.advance.eaten(ate, newHead, pending, body, food, score)) == True{} : Bool}:
  match ate:
    case True{}:
      Bool.not_false(Game.Dir.is_opposite(pending, pending), Laws.Dir.is_opposite.irrefl(pending))
    case False{}:
      Bool.not_false(Game.Dir.is_opposite(pending, pending), Laws.Dir.is_opposite.irrefl(pending))

def Advance.inv.noReverse.crashed(crashed: Bool, +newHead: Game.Coord, +pending: Game.Dir, -body: List<&2, Game.Coord>, +food: Game.Coord, -score: Nat) ->
  {Spec.Advance.inv.noReverse(Game.Snake.advance.crashed(crashed, newHead, pending, body, food, score)) == True{} : Bool}:
  match crashed:
    case True{}:
      {==}
    case False{}:
      Advance.inv.noReverse.eaten(Game.Coord.eq(newHead, food), newHead, pending, body, food, score)

def Laws.Advance.inv.noReverse(body, dir, pending, food, score):
  match body:
    case +bh <> +bt:
      Advance.inv.noReverse.crashed(List.contains(~Game.Coord, ~Game.Coord.eq, bh <> bt, Game.Dir.step(pending, bh)), Game.Dir.step(pending, bh), pending, bh <> bt, food, score)
    case Nil{}:
      Advance.inv.noReverse.crashed(List.contains(~Game.Coord, ~Game.Coord.eq, [], Game.Dir.step(pending, Game.Coord{0, 0})), Game.Dir.step(pending, Game.Coord{0, 0}), pending, [], food, score)
