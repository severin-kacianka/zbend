import Base
import ./counter_core.bend as C
import ./ORACLES.bend as Spec
import ./LAWS.bend as Laws

# ---- Toolkit (copied from examples/snake/PROOF.bend) ----

def Bool.disc(b: Bool) -> Type:
  match b:
    case False{}:
      Unit
    case True{}:
      Empty

def Bool.disc_inv(b: Bool) -> Type:
  match b:
    case False{}:
      Empty
    case True{}:
      Unit

def Bool.false_is_not_true(h: {False{} == True{} : Bool}) -> Empty:
  %h : Bool.disc(_)
  Unit{}

def Bool.true_is_not_false(h: {True{} == False{} : Bool}) -> Empty:
  %h : Bool.disc_inv(_)
  Unit{}

def Bool.and_true(-a: Bool, -b: Bool, ha: {a == True{} : Bool}, hb: {b == True{} : Bool}) -> {Bool.and(a, b) == True{} : Bool}:
  %Equal.sym(Bool, a, True{}, ha) : {Bool.and(_, b) == True{} : Bool}
  hb

def Nat.cmp.refl(n: Nat) -> {Nat.cmp(n, n) == EQ{} : Cmp}:
  match n:
    case 0n:
      {==}
    case 1n+p:
      Nat.cmp.refl(p)

def Nat.is_eq.refl(n: Nat) -> {Nat.is_eq(n, n) == True{} : Bool}:
  %Equal.sym(Cmp, Nat.cmp(n, n), EQ{}, Nat.cmp.refl(n)) : {Cmp.is_eq(_) == True{} : Bool}
  {==}

# n - 0 = n (Nat.sub recurses on both arguments, so this needs a case split)
def Nat.sub_zero(n: Nat) -> {Nat.sub(n, 0n) == n : Nat}:
  match n:
    case 0n:
      {==}
    case 1n+p:
      {==}

# a <= b and not a < b give a = b: all three are views of one Nat.cmp
def Cmp.le_not_lt_eq(c: Cmp, hle: {Cmp.is_le(c) == True{} : Bool}, hnlt: {Cmp.is_lt(c) == False{} : Bool}) -> {Cmp.is_eq(c) == True{} : Bool}:
  match c:
    case LT{}:
      Empty.absurd({Cmp.is_eq(LT{}) == True{} : Bool}, Bool.true_is_not_false(hnlt))
    case EQ{}:
      {==}
    case GT{}:
      Empty.absurd({Cmp.is_eq(GT{}) == True{} : Bool}, Bool.false_is_not_true(hle))

# ---- Closed laws: the checker computes them ----

def Laws.Init.inv():
  {==}

def Laws.Step.inv():
  {==}

def Laws.Step.total():
  {==}

# ---- Step.out ----

def Counter.inc.out(room: Bool, +count: Nat) -> {Spec.Step.out(C.Counter.inc(room, count)) == True{} : Bool}:
  match room:
    case True{}:
      Nat.is_eq.refl((1n + count : Nat))
    case False{}:
      Nat.is_eq.refl(count)

def Laws.Step.out(cmd, count):
  match cmd:
    case C.Inc{}:
      Counter.inc.out(Nat.is_lt(count, C.Counter.max()), count)
    case C.Dec{}:
      match count:
        case 0n:
          {==}
        case 1n+p:
          Nat.is_eq.refl(p)
    case C.Show{}:
      Nat.is_eq.refl(count)
    case C.Quit{}:
      {==}

# ---- Step.post ----
#
# Counter.step branches on the computed Bool Nat.is_lt(count, MAX); the
# lemma takes that Bool as a parameter plus the equation tying it to the
# computed value, and is instantiated with {==}.

def Counter.inc.post(room: Bool, +count: Nat,
    h: {Spec.State.inv.max(count) == True{} : Bool},
    +e: {Nat.is_lt(count, C.Counter.max()) == room : Bool}) ->
  {Spec.Step.post(C.Inc{}, count, C.Counter.inc(room, count)) == True{} : Bool}:
  match room:
    case True{}:
      %Equal.sym(Bool, Nat.is_lt(count, C.Counter.max()), True{}, e) :
        {Bool.pick(Bool, _,
          Bool.and(Spec.Increment.post(count, (1n + count : Nat)), Spec.Increment.out((1n + count : Nat), (1n + count : Nat))),
          Bool.and(Spec.AtMax.pre(count), Spec.AtMax.out(count, (1n + count : Nat), (1n + count : Nat)))) == True{} : Bool}
      Bool.and_true(Spec.Increment.post(count, (1n + count : Nat)), Spec.Increment.out((1n + count : Nat), (1n + count : Nat)),
        Nat.is_eq.refl((1n + count : Nat)), Nat.is_eq.refl((1n + count : Nat)))
    case False{}:
      %Equal.sym(Bool, Nat.is_lt(count, C.Counter.max()), False{}, e) :
        {Bool.pick(Bool, _,
          Bool.and(Spec.Increment.post(count, count), Spec.Increment.out(count, count)),
          Bool.and(Spec.AtMax.pre(count), Spec.AtMax.out(count, count, count))) == True{} : Bool}
      Bool.and_true(Spec.AtMax.pre(count), Spec.AtMax.out(count, count, count),
        Cmp.le_not_lt_eq(Nat.cmp(count, C.Counter.max()), h, e),
        Bool.and_true(Nat.is_eq(count, count), Nat.is_eq(count, count), Nat.is_eq.refl(count), Nat.is_eq.refl(count)))

def Counter.dec.post(+p: Nat) -> {Spec.Step.post(C.Dec{}, (1n + p : Nat), C.Counter.dec.at(p)) == True{} : Bool}:
  %Equal.sym(Nat, Nat.sub(p, 0n), p, Nat.sub_zero(p)) :
    {Bool.and(Nat.is_eq(p, _), Nat.is_eq(p, p)) == True{} : Bool}
  Bool.and_true(Nat.is_eq(p, p), Nat.is_eq(p, p), Nat.is_eq.refl(p), Nat.is_eq.refl(p))

def Laws.Step.post(cmd, count, h):
  match cmd:
    case C.Inc{}:
      Counter.inc.post(Nat.is_lt(count, C.Counter.max()), count, h, {==})
    case C.Dec{}:
      match count:
        case 0n:
          {==}
        case 1n+p:
          Counter.dec.post(p)
    case C.Show{}:
      Bool.and_true(Nat.is_eq(count, count), Nat.is_eq(count, count), Nat.is_eq.refl(count), Nat.is_eq.refl(count))
    case C.Quit{}:
      {==}
