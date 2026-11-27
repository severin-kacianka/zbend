# bend

A repo for exploring the [Bend](https://bend-lang.com) programming
language — Lean-like formal proofs, C-like speed, CUDA-like
parallelism. The vehicle for exploring it is a terminal-playable Nokia-
style Snake game, built up alongside a few of Bend's formal proof
("law") features, plus a Python port for comparison.

## What's here

- **`snake_core.bend`** / **`snake.bend`** — the game itself. 20x20 grid,
  arrow-key steering, edge wraparound, growing on food, self-collision
  game over. The core holds all game logic as pure functions; the shell
  adds rendering, raw terminal mode (via `stty`, `q`/Ctrl-C to quit),
  the random food draw and the run-time guards. Run `bend snake.bend`.
- **`SPEC.tex`** / **`SPEC.pdf`** — the Z specification of the game
  (CZT LaTeX markup), the human-facing layer of the Z-driven method
  described below. `czt.sty` is the unmodified CZT style file so the
  PDF builds from the repo alone.
- **`ORACLES.bend`** / **`LAWS.bend`** / **`PROOF.bend`** /
  **`MAPPING.md`** — one Bool oracle per Z predicate, the laws that pin
  them, their proofs, and the generated table that says how each Z
  predicate is enforced. The original laws are still here:
  - turning can never point the snake straight back into itself
    (no instant-reversal suicide)
  - the "opposite direction" relation is symmetric and irreflexive
  - a coordinate always equals itself (underlies collision/food checks)
  - eating adds exactly one segment; moving alone changes nothing
  plus, derived from the Z: steering's frame condition, "the game ends
  exactly when the head hits the body", the Move/Eat postconditions,
  invariant preservation, and the wraparound being reversible.
- **`scripts/zbend-check`** / **`scripts/zbend-mapping`** /
  **`mutants/`** / **`SPEC.lock`** — the gate, the mapping generator,
  deliberate bugs each law must catch, and the lock on pinned items.
- **`snake_buggy.bend`** / **`LAWS_buggy.bend`** / **`PROOF_buggy.bend`** —
  a copy of the game with one deliberate bug (eating doesn't grow the
  snake), used to demonstrate that `bend PROOF_buggy.bend` catches the
  regression at check time even though the game still runs fine.
- **`snake.py`** — an independent Python port of `snake.bend`, written
  to be functionally equivalent and validated by the exact same test
  suite (see below), with no laws/proofs (Python has no equivalent
  toolchain for that).
- **`snake_buggy.py`** — the same deliberate bug as `snake_buggy.bend`,
  ported to Python, with no proof to catch it there either.
- **`tests/`** — a tmux-driven black-box test suite: launches a game
  file in a real pty, sends real keystrokes, inspects the rendered
  terminal output. `tests/run.sh --file PATH` points it at any `.bend`
  or `.py` file, not just the two above.
- **`AGENTS.md`** — repo conventions for working with Bend here (run
  `bend guide`, keep rules in `LAWS.bend`, gate commits on
  `bend PROOF.bend`).

## Requirements

- `bend` — tested against 2.0.40. Install: `curl -fsSL
  https://bend-lang.com/install.sh | sh`
- `czt` — the Community Z Tools typechecker, for `SPEC.tex`. `~/.czt/czt.jar`
  (the 2016-04-09 1.6.0 nightly from SourceForge) plus a wrapper
  `~/.local/bin/czt` running `java -jar "$HOME/.czt/czt.jar" "$@"`; needs a
  JRE. Note its exit code is 0 even on errors: read the output.
- `pdflatex` with `texlive-latex-recommended`, `texlive-fonts-recommended`
  and `texlive-science` (for the `stmaryrd` symbols) — only to rebuild
  `SPEC.pdf`.
- `python3` (standard library only) — for `snake.py` and a couple of
  test helpers.
- `tmux` — for the test suite.
- (Optional) a Lean 4 toolchain via `elan` — only needed for
  `bend PROOF.bend --verdict`'s stronger kernel-checked pass; ordinary
  `bend PROOF.bend` doesn't need it. As of Bend 2.0.40 `--verdict` stops
  with "out of fuel" on this PROOF.bend and reports a known mismatch
  between its checker and the formalized kernel, so the gate uses
  `--check-only`.

## Build / check

Bend has no separate build step for a program this size — `bend
<file>.bend` type-checks, termination-checks, and runs it in one go
(compiling to JS/Bun under the hood by default). `--check-only` does
the checking without running:

```sh
bend snake.bend --check-only     # type-check + termination-check the game
bend PROOF.bend                  # check the formal proofs -> ALL PROOFS CHECK
bend PROOF.bend --verdict        # stronger Lean-kernel-checked pass (needs elan/lean)
python3 -m py_compile snake.py   # syntax-check the Python port
czt zedtypecheck SPEC.tex        # typecheck the Z spec (read the output, not the exit code)
scripts/zbend-check              # the whole gate, see "Z-driven laws" below
pdflatex SPEC.tex                # rebuild SPEC.pdf
```

## Run

```sh
bend snake.bend      # play the Bend version
python3 snake.py      # play the Python version
```

Arrow keys steer, `q` or Ctrl-C quits. The terminal is switched to raw
mode while playing and restored on exit either way.

## Test

```sh
tests/run.sh                       # black-box suite against snake.bend
tests/run.sh --file snake.py       # the same suite against snake.py
tests/run.sh --file path/to.bend   # ...or any other .bend/.py file
tests/run.sh quit                  # only run tests matching "quit"
```

`--file` accepts any `.bend` or `.py` file, not just the two shipped
here — the suite only ever talks to it through a real pty (keystrokes
in, rendered text out), so it works against any implementation that
speaks the same terminal protocol.

## Z-driven laws

The experiment on top of the game: a human writes (possibly partial) Z,
an LLM derives the Bend, and a gate makes sure nothing in the Z is
silently unenforced. Only four files are meant for human eyes:

| File | Role |
|---|---|
| `SPEC.tex` | the Z. Every predicate line carries `%% id: <Id>` and either `%% pinned` (a human contract, locked) or `%% generated` (added by the LLM, awaiting review) |
| `MAPPING.md` | generated: one row per id — Z line, oracle, enforcement tier, where |
| `ORACLES.bend` | one small `Bool` function per id, quoting its Z line, Base combinators only. The trust boundary: if an oracle does not say what the Z says, nothing built on it counts |
| `LAWS.bend` | the laws, each tagged `# spec: <Id>, ...` |

Every id ends up on one tier, the first that works going down this
ladder:

1. **law** — proven in `PROOF.bend` (e.g. `Steer.post`, `Advance.post`,
   `Advance.deadIffCrash`, invariant preservation);
2. **bounded** — a law over an enumerated finite domain, computed by the
   checker (`Step.reversible`: all 4 x 20 x 20 cases);
3. **guard** — the oracle is checked at run time in `snake.bend`; a
   violation ends the game naming the oracle (`Snake.inv.nodup`: body
   never overlaps itself, which has no proof);
4. **test** — a `tests/*.sh` tagged `# spec:` (`Quit`, which is IO);
5. **doc** — not enforced, visible in the table, forbidden for pinned ids.

Current state (`scripts/zbend-mapping` prints it): 23 ids — 19 law,
1 bounded, 2 guard, 1 test, 0 doc.

`scripts/zbend-check` is the gate: CZT typecheck, `MAPPING.md` current and
no pinned id at `doc`, pinned Z lines and their laws unchanged against
`SPEC.lock` (only a human refreshes it with `--lock`), `bend PROOF.bend`
with no `?TODO`/`@unsafe`, every `mutants/*.sed` (a deliberate bug) still
compiles but makes a proof fail, and `tests/run.sh`. `--no-tests` skips
the slow tmux suite while iterating.

The LLM-side procedure lives in `.claude/skills/zbend/SKILL.md`.

What the prototype showed: Bend laws can take Z invariants and pre/post
conditions as long as each becomes a computable `Bool` over the concrete
state, which held for everything here except the nondeterministic food
draw and quitting (IO). Proof effort was in frame conditions and
reflexivity lemmas (Base has few), not in the game logic; the trick for
code that branches on a computed `Bool` is a lemma over a `Bool`
parameter plus an equation, instantiated with `{==}`.

## The buggy-law demo

```sh
bend PROOF_buggy.bend --check-only
```

prints `SOME PROOFS FAIL`, pointing at `Laws.Snake.grown_body.length` —
the law that eating must grow the snake by exactly one segment.
`snake_buggy.bend` still compiles and plays fine (score climbs, the
snake just never gets longer); `tests/run.sh` against it would still
pass, since none of the black-box tests check body length. Only the
formal proof catches this particular regression. (`snake_buggy.bend` is
a frozen copy of the pre-Z single-file game; the same bug is also
`mutants/eat_does_not_grow.sed`, which the gate applies to the current
core.)
