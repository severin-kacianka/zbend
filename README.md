# zbend — a Snake game specified in Z, proven in Bend

This repo is an experiment in combining two things:

- **Z notation**, the classic mathematical specification language, as the
  layer humans read and write;
- **[Bend](https://bend-lang.com)**, a new programming language whose
  type checker is also a proof checker (Lean-like proofs, C-like speed),
  as the layer where the specification is *enforced*.

The example is a terminal Snake game. A human writes what the game must
do in Z (`SPEC.tex`); an AI assistant derives the Bend code, the formal
laws, and their proofs; a gate script checks that every line of the Z
is backed by a proof, a run-time check, or a test — and says which.

## Getting started

You need Linux or macOS, a terminal, and about 20 minutes.

### 1. Install Bend

```sh
curl -fsSL https://bend-lang.com/install.sh | sh
bend version          # expect 2.0.40 or newer
```

### 2. Play the game

```sh
git clone git@github.com:severin-kacianka/zbend.git && cd zbend
bend snake.bend
```

The first run takes a few seconds while Bend compiles the game; then
the terminal switches to raw mode and the board appears:

```
....................
....................
.........@oo........
...............*....
Score: 0
```

- **Arrow keys** steer. The snake keeps moving on its own, one cell
  every ~200 ms; a key pressed against the current direction (a 180
  turn) is ignored.
- **`@`** is your head, **`o`** your body, **`*`** the food. Eating
  grows you by one segment and scores a point.
- The board **wraps around** at the edges: leave on the right, re-enter
  on the left.
- Running into yourself ends the game (`Game over! Score: N`).
- **`q`** or **Ctrl-C** quits at any time. The terminal is restored on
  exit either way; if it ever is not, type `stty sane`.

`python3 snake.py` plays the same game in Python, without the laws.

### 3. Check the proofs

```sh
bend PROOF.bend
```

prints `ALL PROOFS CHECK`. That one line means: every law in
`LAWS.bend` — "turning can never reverse the snake", "eating grows the
body by exactly one", "the game ends exactly when the head hits the
body", and eleven more — has a machine-checked proof against the actual
game code.

### 4. See a proof catch a bug

```sh
bend PROOF_buggy.bend --check-only
```

prints `SOME PROOFS FAIL` and points at `Laws.Snake.grown_body.length`.
`snake_buggy.bend` is the game with one bug (eating doesn't grow the
snake). It compiles and plays fine, and the black-box tests pass; only
the proof notices.

### 5. Read the specification

Open `SPEC.pdf`. It is the Z specification of the game: the board, the
state (`body`, `dir`, `pending`, `food`, `score`), what each operation
(`Steer`, `Move`, `Eat`, `Crash`, `Quit`) may and must do, and a list of
conjectures. Then open `MAPPING.md`: one row per predicate of the spec,
saying how it is enforced in Bend. That table is the point of the repo.

### 6. (Optional) Run the whole gate

This needs two more tools: the Z typechecker CZT and `tmux` (see
[Requirements](#requirements)).

```sh
scripts/zbend-check
```

ends with `GATE PASSED`.

## What is done here

### The problem

Formal specifications are only useful if the code obeys them. The usual
answers are either heavy (refinement calculi, hand-written proofs) or
weak (specs as documentation). Bend offers a third option: laws are
first-class and the checker proves them, so a spec *can* be enforced.
But Bend source is not meant to be read by humans, and Z is not
executable. This repo bridges the two.

### The method in one picture

```
 SPEC.tex (Z, human)            ORACLES.bend (one Bool per Z line)
   %% id: Eat.post.score   -->   def Eat.post.score(score, score2) -> Bool:
   score' = score + 1              Nat.is_eq(score2, 1n + score)
                                        |
                                        v
                                 LAWS.bend  (law Advance.post: ... == True)
                                 PROOF.bend (the proof, checked by `bend`)
                                        |
                                        v
                                 MAPPING.md
                                 | Eat.post.score | pinned | law | Advance.post |
```

1. **Every predicate line in the Z gets an id** (`%% id: <Name>`, a
   LaTeX comment, invisible to the typechecker and the PDF) and a
   marker: `%% pinned` means "this is my contract, lock it";
   `%% generated` means "the AI added this, review it".
2. **Every id gets an oracle**: a tiny Bend function returning `Bool`
   that says the same thing as the Z line, using only standard
   combinators. The oracle is the trust boundary — it is the one piece
   of Bend a human is expected to read, side by side with its Z line.
3. **Every id gets an enforcement tier**, the first that works:

   | Tier | Meaning | Example here |
   |---|---|---|
   | **law** | proven in `PROOF.bend` | steering changes nothing but `pending`; the game ends iff the head hits the body |
   | **bounded** | a law over a finite domain, computed by the checker | stepping back the way you came returns to the same cell (all 4 x 20 x 20 cases) |
   | **guard** | checked at run time; a violation ends the game naming the oracle | the body never overlaps itself (no proof found) |
   | **test** | covered by a black-box test only | quitting (it is IO; laws cannot reach it) |
   | **doc** | not enforced — a visible gap, forbidden for pinned ids | none at the moment |

4. **`MAPPING.md` is generated** from the comments in the files and lists
   every id with its tier. Current state: 23 ids — 19 law, 1 bounded,
   2 guard, 1 test, 0 doc.
5. **`scripts/zbend-check` is the gate.** It fails if the Z does not
   typecheck, if the mapping is stale, if a pinned id is unenforced, if
   a pinned Z line or a law citing it changed since the human last ran
   `--lock`, if a proof fails or cheats (`?TODO`, `@unsafe`), if a
   deliberate bug in `mutants/` is *not* caught by a law, or if a test
   fails.

### Who does what

| Step | Human | AI (`.claude/skills/zbend/SKILL.md`) | Gate |
|---|---|---|---|
| write the spec, possibly partial | `SPEC.tex`, mark `%% pinned` | — | `czt zedtypecheck` |
| fill the gaps | — | adds `%% generated` items | — |
| derive | — | oracles, code, laws, proofs, guards, tests, mutants | `bend PROOF.bend`, mutants |
| review | `MAPPING.md`, `ORACLES.bend`, generated items | — | mapping current, no pinned `doc` |
| sign off | `scripts/zbend-check --lock` | — | `SPEC.lock` |

The human creates exactly one file, `SPEC.tex`, and reads three
(`MAPPING.md`, `ORACLES.bend`, `LAWS.bend`). Everything else is derived
and trusted only through the gate.

### What the prototype showed

- Z invariants and pre/postconditions over concrete state (sequences,
  enumerations, small ranges) all became oracles and, here, mostly laws.
  Nondeterminism (the random food draw) and IO (quitting) cannot: they
  are visible as `test` tier.
- Proof effort went into frame conditions and reflexivity lemmas (Bend's
  Base library has few), not into game logic.
- Code shape matters for provability: a branch on a computed `Bool` has
  to be a helper taking that `Bool` as a parameter, or the proof cannot
  split on it. The spec drove two refactorings: keys decode to
  `Maybe<Dir>` (Z's `keyDir` is a partial function), and the pure step
  returns `Alive | Ate | Dead` so the food draw stays in IO.
- Mutants matter: a law that no plausible bug can break proves nothing.
  Each `mutants/*.sed` is a one-line bug that the gate requires to fail
  a proof.

## Files

| File | What |
|---|---|
| `SPEC.tex`, `SPEC.pdf` | the Z specification (CZT LaTeX markup) and its rendering; `czt.sty` is the unmodified CZT style file so the PDF builds from the repo alone |
| `SPEC.lock` | fingerprints of the pinned Z lines and their laws; refreshed only by a human via `scripts/zbend-check --lock` |
| `MAPPING.md` | generated by `scripts/zbend-mapping`: one row per Z id with its tier |
| `ORACLES.bend` | one `Bool` oracle per Z id, quoting its Z line |
| `LAWS.bend` | the laws, each tagged `# spec: <Id>, ...`; the original six (no reversal, `opposite` symmetric and irreflexive, coordinate equality reflexive, eating grows by one, moving keeps length) plus eight derived from the Z |
| `PROOF.bend` | the proofs, plus a small toolkit (`Bool.and_true`, `Bool.not_false`, reflexivity lemmas) |
| `snake_core.bend` | the game logic as pure functions — every Z operation is one of them |
| `snake.bend` | the IO shell: rendering, raw terminal mode via `stty`, key reading, the random food draw, and the run-time guards (`# guard:` tags) |
| `scripts/zbend-check`, `scripts/zbend-mapping`, `scripts/zbend-init` | the gate, the mapping generator, and the new-project setup |
| `zbend.conf` | the file names the scripts read (`spec`, `oracles`, `laws`, `proof`, `core`, `shell`, `tests`) |
| `mutants/*.sed` | deliberate one-line bugs; each must make a proof fail |
| `tests/` | tmux-driven black-box suite: launches a game file in a real pty, sends keystrokes, inspects the screen; `tests/run.sh --file PATH` works for any `.bend` or `.py` implementation |
| `snake_buggy.bend`, `LAWS_buggy.bend`, `PROOF_buggy.bend` | frozen copy of the pre-Z single-file game with one bug, for the demo in Getting started |
| `snake.py`, `snake_buggy.py` | an independent Python port, validated by the same test suite; Python has no equivalent of laws |
| `.claude/skills/zbend/SKILL.md` | the AI-side procedure for deriving Bend from `SPEC.tex` |
| `AGENTS.md` | repo conventions for AI assistants (run `bend guide`, keep rules in `LAWS.bend`, run `bend PROOF.bend` before committing) |

## Requirements

- `bend` — tested against 2.0.40. Install: `curl -fsSL
  https://bend-lang.com/install.sh | sh`
- `czt` — the Community Z Tools typechecker, for `SPEC.tex` and the gate.
  Download `czt.jar` (the 2016-04-09 1.6.0 nightly from SourceForge) to
  `~/.czt/czt.jar`, install a JRE, and create a wrapper:
  ```sh
  printf '#!/bin/sh\nexec java -jar "$HOME/.czt/czt.jar" "$@"\n' > ~/.local/bin/czt
  chmod +x ~/.local/bin/czt
  czt zedtypecheck SPEC.tex
  ```
  Its exit code is 0 even on errors: read the output.
- `tmux` — for the test suite and the gate.
- `python3` (standard library only) — for `scripts/zbend-mapping`,
  `snake.py` and two test helpers.
- `pdflatex` with `texlive-latex-recommended`, `texlive-fonts-recommended`
  and `texlive-science` (for the `stmaryrd` symbols) — only to rebuild
  `SPEC.pdf`.
- (Optional) a Lean 4 toolchain via `elan` for `bend PROOF.bend
  --verdict`, the kernel-checked pass. As of Bend 2.0.40 it stops with
  "out of fuel" on this `PROOF.bend` and reports a known mismatch
  between its checker and the formalized kernel, so the gate uses
  `--check-only`.

## Commands

```sh
bend snake.bend                  # play
bend snake.bend --check-only     # type-check + termination-check the game
bend PROOF.bend                  # check the proofs -> ALL PROOFS CHECK
bend PROOF_buggy.bend            # the demo -> SOME PROOFS FAIL
czt zedtypecheck SPEC.tex        # typecheck the Z (read the output)
scripts/zbend-mapping            # regenerate MAPPING.md
scripts/zbend-check              # the whole gate (--no-tests to skip tmux)
scripts/zbend-check --lock       # human sign-off: refresh SPEC.lock
tests/run.sh                     # black-box suite (--file snake.py for the port)
pdflatex SPEC.tex                # rebuild SPEC.pdf
python3 snake.py                 # play the Python port
```

## Starting your own project

From an empty directory, with this repo cloned somewhere (say `~/zbend`):

```sh
mkdir myproject && cd myproject
~/zbend/scripts/zbend-init . --name myproject
```

That initialises git, copies the toolkit (`scripts/`, the `zbend` skill,
`czt.sty`, `AGENTS.md`), writes `zbend.conf` (the file names the scripts
use: here the core will be `myproject_core.bend` and the IO shell
`myproject.bend`), and drops a tiny `SPEC.tex` skeleton. Replace the
skeleton with your own Z, then:

```sh
czt zedtypecheck SPEC.tex        # read the output
scripts/zbend-mapping            # MAPPING.md: every id at tier doc, nothing derived yet
claude                           # then type: /zbend
```

The `/zbend` skill reads `zbend.conf` and `SPEC.tex`, fills spec gaps as
`%% generated`, and writes `ORACLES.bend`, the core and shell, `LAWS.bend`,
`PROOF.bend`, guards, tests and mutants, iterating on
`scripts/zbend-check --no-tests` until it passes everything but the lock.
Then you review `MAPPING.md` and `ORACLES.bend` and sign off:

```sh
scripts/zbend-check --lock       # freezes the pinned items in SPEC.lock
scripts/zbend-check              # the full gate
```

`tests/run.sh` is yours to write (the gate skips step 6 when it is absent);
snake's tmux-driven suite in this repo is one example of a black-box
harness.

## Writing Z for this method

- One predicate per line, ending in `\\`, with `%% id: <Name>` and
  `%% pinned` or `%% generated` directly above it. For a conjecture, put
  the id above `\begin{zed}`.
- Quantify over schema components and concrete state. A `\forall` over
  an infinite type, an `\exists`, or a nondeterministic postcondition
  will not get an oracle and lands on `test` or `doc` — the mapping
  says so.
- A pinned id at tier `doc` fails the gate: pin what can be enforced, or
  accept `guard`/`test` for it.
- Never edit pinned lines or the laws citing them without re-running
  `--lock`; the gate will refuse otherwise. That refusal is the feature.
