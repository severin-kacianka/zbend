# zbend — specify in Z, enforce in Bend

# tl;dr

[Bend](https://bend-lang.com) is a new language that puts a new spin on code
generation: it has LAWS, similar to lean theorems, that can be proven by bend's
type checker. These laws are not touched by the LLM; so no matter what
code the LLM generates, the laws are checked. The idea is that we as humans only
have to check a few laws and not the whole code. 

[Z-Notation](https://en.wikipedia.org/wiki/Z_notation) is an ancient formal
specification language that I learned in my bachelor's and liked a lot. The idea
is that you specify the state space of your main data structures and operations.
A Z specification is the formal notation in latex plus human readable Text to
describe what the specification is supposed to do. This is a bit similar to
[Literate Programming](https://en.wikipedia.org/wiki/Literate_programming) by
Donald Knuth. So in contrast to bend laws it is much more readable. Also on a
formal level, Z is based on set theory while bend is based on dependent type
theory, meaning we cannot express all of Z in laws.

The idea now is to combine those two ideas: 
1. The human writes the core of their data structures and transformations in Z.
1. claude generates any missing Z.
1. The user reviews the final SPEC.tex and its mapping to bend and signs them
off. 
1. Claude generates bend LAWS from Z.
1. For everything that cannot be expressed as LAWS, Claude generates Tests. 
1. For every law there is a mutant that checks it is useful. 
1. Claude then generates bend code for the application.
1. Over time new LLM generated code might get added for UI, IO, etc. 
1. All the while the core data structures, expressed in Z, stay constant and
serve as an oracle for the LLM to understand what 'correct' looks like. 
1. Changes to the core need to be done by a human. 
1. The hope is that 
	1. Users only ever have to touch the Z.
	1. The Z guides the LLM code generation. 
	1. zbend is easier to read than bend, but leverages the full power of bend. 


Please note: it has been a long time since I worked on formal methods. The very
idea and all of this code might be fundamentally wrong. I am happy for all and
every pointers to errors in my thinking:) 


# claude docs

zbend turns a Z specification into an enforced Bend program. A human
writes what the program must do in **Z notation**, the classic
mathematical specification language, in `HUMAN.tex` — the only file
they ever edit. An AI assistant completes it into `SPEC.tex` (the
human's text verbatim plus what was missing) and derives the code, the
formal laws, and their proofs in **[Bend](https://bend-lang.com)**, a
language whose type checker is also a proof checker. A gate script then
shows, for every single line of the Z, how it is enforced — by a
machine-checked proof, a run-time check, or a test — and refuses
anything that would leave a line silently unenforced. The human reads
Z and one table; nobody reads Bend source.

## The idea

Formal specifications are only worth writing if the code obeys them.
The usual options are either heavy (refinement calculi, proofs written
by hand) or weak (a spec that is really documentation). Bend offers a
third: *laws* are first-class, and `bend PROOF.bend` either proves them
against the actual code or fails. Two things stand in the way. Bend
source is written for the checker, not for people; and Z is a
mathematical notation, not a program — sets, relations, quantifiers over
infinite types. zbend is the bridge, built on three rules.

**1. Every Z predicate gets an id and an oracle.** Each predicate line in
the Z carries a comment `%% id: <Name>` (invisible to the Z typechecker
and the PDF). For each id the AI writes an *oracle*: a tiny
Bend function returning `Bool` that says the same thing as the Z line,
using only standard combinators, one Z clause per conjunct, in Z order.
The oracle is the trust boundary and the one piece of Bend a human is
expected to read, side by side with its Z line.

**2. Every id gets an enforcement tier, and nothing is dropped.** The
AI tries the strongest tier first and steps down the ladder when it has
to; the outcome is recorded, never hidden. A law only counts once a
deliberate bug in `mutants/` makes it fail: the mapping's "killed by"
column, and the gate rejects a pinned law that no mutant kills. A law no
bug can break proves nothing — a lesson from the Forge mutation campaign
(arXiv 2606.22413), where 134 of 186 mutants survived three verifiers.

| Tier | Meaning | Typical case |
|---|---|---|
| **law** | proven in `PROOF.bend` against the code | a postcondition; an invariant preserved by every operation |
| **bounded** | a law over an enumerated finite domain, computed by the checker | a property quantified over a small board or an enumeration |
| **guard** | the oracle is evaluated at run time; a violation stops the program naming the oracle | an invariant for which no proof was found |
| **test** | covered by a black-box test only | an operation that does IO or draws randomness |
| **doc** | not enforced — a visible gap, forbidden for pinned ids | a `\forall` over an infinite type |

**3. Human versus generated, by file.** `HUMAN.tex` is written only by
the human; the AI writes `SPEC.tex`, which must be `HUMAN.tex` verbatim
plus insertions — the gate diffs the two, so every line's provenance is
mechanical, not a matter of markers. A partial `HUMAN.tex` is fine: the
AI inserts what is missing (invariants, the initialisation theorem,
preservation conjectures, frame conditions), and those ids show as
**generated** in the mapping. Within `HUMAN.tex`, `%% pinned` marks the
predicates that are the contract: their Z text and the laws citing them
are fingerprinted in `SPEC.lock`, and the gate refuses any change until
the human re-locks. Nobody copies Z between files: to adopt a generated
item, the human writes it into `HUMAN.tex` in their own words.

Files, and who writes them. The pure core is what the laws reach; the
shell adds the IO around it and is covered by guards and tests —
together they are the program:

```mermaid
flowchart TB
  subgraph you [you write]
    H["HUMAN.tex<br/>your Z, %% id: and %% pinned"]
  end
  subgraph ai [the AI derives]
    S["SPEC.tex<br/>HUMAN.tex verbatim + inserted Z"]
    O["ORACLES.bend<br/>one Bool per Z line"]
    C["core.bend<br/>pure operations: State -> State"]
    P["LAWS.bend + PROOF.bend<br/>one law per id, proven"]
    M["mutants/*.sed<br/>one bug per law"]
    IO["shell.bend<br/>read input, print, randomness,<br/>run-time guards"]
    T["tests/<br/>black-box, for what laws cannot reach"]
  end
  subgraph gate [the gate]
    G{{"scripts/zbend-check"}}
    MAP["MAPPING.md<br/>id → oracle → tier → killed by"]
    LK["SPEC.lock<br/>your sign-off (--lock)"]
  end
  H -- "insertions only" --> S
  S --> O
  S --> C
  O --> P
  C --> P
  P --> M
  C -- "called by" --> IO
  O -. "guard tier" .-> IO
  IO --> T
  S --> G
  P --> G
  M --> G
  T --> G
  G --> MAP
  MAP -. "review, then" .-> LK
  LK --> G
```

The pipeline for one Z line:

```
 HUMAN.tex (Z, human) ─ AI ─> SPEC.tex (verbatim + insertions)
                                 ORACLES.bend (one Bool per Z line)
   %% id: Eat.post.score   -->   def Eat.post.score(score, score2) -> Bool:
   score' = score + 1              Nat.is_eq(score2, 1n + score)
                                        |
                                        v
                                 LAWS.bend  (law Advance.post: ... == True)
                                 PROOF.bend (the proof, checked by `bend`)
                                        |
                                        v
                                 MAPPING.md
                                 | Eat.post.score | pinned | law | Advance.post | eat_scores_twice |
```

`MAPPING.md` is generated from the comments in the files: one row per
id with its Z text, whether it is pinned, human or generated, its
oracle, its tier, what enforces it, and which deliberate bug kills it.
That table is what a human reviews.

`scripts/zbend-check` is the gate. It fails if the Z does not typecheck,
if `SPEC.tex` is not `HUMAN.tex` plus insertions, if the mapping is
stale, if a pinned id is at tier `doc`, if a pinned Z line or a law
citing it changed since the last `--lock`, if a proof fails or cheats
(`?TODO`, `@unsafe`), if oracles or core do IO, if a deliberate bug in
`mutants/` is *not* caught by a law or a pinned law is caught by *no*
bug, or if a test fails. Every tool runs under a timeout.

## Who does what

| Step | Human | AI (`.claude/skills/zbend/SKILL.md`) | Gate |
|---|---|---|---|
| write the spec, possibly partial | `HUMAN.tex`, mark `%% pinned` | — | `scripts/zbend-typecheck` |
| complete the spec | — | `SPEC.tex` = `HUMAN.tex` + inserted Z | diff: insertions only |
| derive | — | oracles, code, laws, proofs, guards, tests, mutants | `bend PROOF.bend`, mutants |
| review | `MAPPING.md`, `ORACLES.bend`, the generated rows | — | mapping current, no pinned `doc` |
| sign off | `scripts/zbend-check --lock` | — | `SPEC.lock` |

The human creates exactly one file, `HUMAN.tex`, and reads three
(`MAPPING.md`, `ORACLES.bend`, `LAWS.bend`). Everything else is derived
and trusted only through the gate.

## Getting started

Install Bend, and for the gate the Z typechecker CZT and `tmux` (see
[Requirements](#requirements)), and clone this repo somewhere:

```sh
curl -fsSL https://bend-lang.com/install.sh | sh
git clone git@github.com:severin-kacianka/zbend.git ~/zbend
```

The walkthrough below builds a small project called `counter`.

### 1. Create the project

```sh
mkdir ~/counter && cd ~/counter
~/zbend/scripts/zbend-init . --name counter
```

You get a git repo with `scripts/` (check, mapping, typecheck, pdf,
clean, next, init), the `zbend` skill and a `.claude/settings.json` that
forbids the AI's edit tools on `HUMAN.tex`, `czt.sty`, `AGENTS.md`, empty
`mutants/` and `tests/`, `zbend.conf` (which names `counter_core.bend`
and `counter.bend` as the files to derive), and a `HUMAN.tex` skeleton: a
counter bounded by 10, with one invariant, one operation and an
initialisation conjecture.

### 2. Write the spec

Replace the skeleton with your Z, or start by editing it. One predicate
per line ending in `\\`; `%% id: <Name>` directly above every line you
want tracked; `%% pinned` under the id for the ones that are your
contract. Leave gaps: the AI fills them in `SPEC.tex`, never here.

```sh
scripts/zbend-typecheck          # CZT typecheck with an honest exit code
scripts/zbend-pdf                # optional: render SPEC.pdf
scripts/zbend-mapping            # MAPPING.md: every id at tier doc, nothing derived yet
git add -A && git commit -m "Spec"
```

### 3. Derive

```sh
claude                           # then type: /zbend
```

The skill reads `zbend.conf` and `HUMAN.tex`, writes `SPEC.tex` (your
text verbatim plus the Z it adds), then `ORACLES.bend`,
`counter_core.bend`, `counter.bend`, `LAWS.bend`, `PROOF.bend`,
`mutants/*.sed`, and tests if you have a harness, looping on
`scripts/zbend-check --no-tests` until only the lock step fails. It
reports the tier summary and every downgrade — a law it could not prove
and turned into a run-time guard, for instance — and ends, like every
zbend command, with `scripts/zbend-next`: where the project stands and
what to do next.

### 4. Review

Read three things:

- `MAPPING.md` — one row per id. Is each pinned id at a tier you accept?
  A pinned id at `doc` fails the gate.
- `ORACLES.bend` — does each oracle say what its quoted Z line says?
  This is the only Bend you have to read.
- the **generated** rows — the Z the AI added in `SPEC.tex`. Agree? Then
  write it into `HUMAN.tex` yourself (and pin it) so it becomes yours;
  disagree? Say so, and the AI drops it on the next run.

### 5. Sign off

```sh
scripts/zbend-check --lock       # writes SPEC.lock from the pinned items
scripts/zbend-check              # the full gate -> GATE PASSED
git add -A && git commit -m "Derived from spec"
```

From here on, every change to the spec is step 2, then `/zbend`, then 4
and 5. After you edit `HUMAN.tex` the gate reports `SPEC.tex` out of
sync until `/zbend` has refreshed it, and it refuses if a pinned line or
a law citing it changed without a re-lock.

`tests/run.sh` is yours to write (the gate skips that step while it is
absent); snake's tmux-driven suite in `examples/snake/tests/` is one
example of a black-box harness. The first `/zbend` in a new project also
recreates the small proof toolkit (`Bool.and_true` and friends), which
the skill copies from `examples/snake/PROOF.bend`.

### Starting over

Everything except the spec is derived, so it can be thrown away and
re-created at any time — after a large change to `HUMAN.tex`, to try a
different AI, or just to check that the method is reproducible:

```sh
scripts/zbend-clean -n           # preview: SPEC.tex, the oracles, code, laws, proof, MAPPING.md, mutants
scripts/zbend-clean              # delete them (--tests drops the test cases too)
claude                           # /zbend re-derives everything from HUMAN.tex
```

What survives a clean: `HUMAN.tex`, `SPEC.pdf`, `SPEC.lock`, `README.md`,
`zbend.conf`, the toolkit, and any file `zbend.conf` does not name.
`SPEC.lock` is kept on purpose: it still fingerprints the *previous*
laws, so after the re-derivation the gate stops at its lock step until
you have reviewed the new `LAWS.bend` and `ORACLES.bend` and run
`scripts/zbend-check --lock` again. That stop is the review.

## The examples

### birthday book

`examples/bbook/` is the one to read first. It takes Spivey's birthday
book, the classic first Z example, through the whole method twice, as
a step-by-step console walkthrough: version 1 (`v1/HUMAN.tex`, `DATE` a
given set) is derived into a proven command-line tool; then the tool
accepts `tomorrow` as a birthday, because the Z said nothing about
dates, so `DATE` becomes a schema with an invariant and everything
downstream is re-derived. Its [README](examples/bbook/README.md) shows
every command and its output, including the gate refusing the stale
derivation and the lock catching the changed laws.

The directory holds only the two spec versions; everything else is
derived when you run it:

```sh
cd examples/bbook && claude      # then: /zbend
```

### snake

`examples/snake/` is a complete zbend project: a terminal Snake game.
Its `SPEC.tex` has 23 predicate ids (17 from `HUMAN.tex`, 6 added by
the AI); today 19 are laws, 1 is bounded, 2 are guards, 1 is a test,
0 are unenforced. Three commands worth running inside `examples/snake`:

```sh
bend snake.bend                  # play it (arrow keys, q quits)
bend PROOF.bend                  # ALL PROOFS CHECK: 14 laws proven against the code
bend PROOF_buggy.bend --check-only   # SOME PROOFS FAIL: a one-line bug the tests miss
```

Then open `SPEC.pdf` and `MAPPING.md` side by side — that is the method
in one view. The example's own [README](examples/snake/README.md) lists
its files, tests, and the Python port.

What building it showed:

- Z invariants and pre/postconditions over concrete state (sequences,
  enumerations, small ranges) all became oracles and, there, mostly laws.
  Nondeterminism (a random draw) and IO (quitting) cannot: they are
  visible at tier `test`.
- Proof effort went into frame conditions and reflexivity lemmas (Bend's
  Base library has few), not into the program's logic.
- Code shape matters for provability: a branch on a computed `Bool` has
  to be a helper taking that `Bool` as a parameter, or a proof cannot
  split on it. The spec drove the shape of the code, not the other way
  round.
- Mutants matter: a law that no plausible bug can break proves nothing.
  Each `mutants/*.sed` is a one-line bug the gate requires to fail a
  proof.

### counter

`examples/counter/` is the I/O example: a counter between 0 and 10
driven by `inc`, `dec`, `show`, `quit` on standard input. It shows where
I/O goes in a zbend project: the Z names the input `cmd?` and the output
`out!` but specifies only the pure transition, which is a law; reading,
decoding and printing live in the shell and are covered by piped-input
tests. 15 ids: 13 law, 2 bounded — the bounded ones enumerate the whole
finite state space, so they are complete proofs. Its
[README](examples/counter/README.md) has the details.

```sh
cd examples/counter
printf 'inc\ninc\nshow\ndec\nquit\n' | bend counter.bend     # 1 2 2 1
```

What the split buys. The Z specifies the core once; the laws, proofs and
mutants belong to the core and do not change when a front end is added.
A new shell — a TUI, a GUI, a web API — is a thin IO layer that calls
the same `Counter.step` and runs the same `State.inv` guard:

```mermaid
flowchart TB
  subgraph spec [specified once, in Z]
    H["HUMAN.tex<br/>State, Increment, AtMax, Decrement, AtMin, Show, Quit"]
  end
  subgraph fixed [proven once, never changes with the front end]
    C["counter_core.bend<br/>Counter.step : Cmd × State → Step"]
    O["ORACLES.bend"]
    P["LAWS.bend + PROOF.bend<br/>Step.post, Step.out, Step.inv, ..."]
    M["mutants/"]
  end
  subgraph shells [any number of shells, each a thin IO layer]
    S1["counter.bend<br/>stdin/stdout (today)"]
    S2["a TUI or GUI<br/>keys, a window"]
    S3["a web API<br/>HTTP requests"]
  end
  subgraph check [what checks what]
    G["laws: the core"]
    R["guards: every shell, at run time, via the oracles"]
    T["tests: each shell's own black-box suite"]
  end
  H --> C
  H --> O
  C --> P
  O --> P
  P --> M
  C --> S1
  C --> S2
  C --> S3
  O -. "State.inv" .-> S1
  O -. "State.inv" .-> S2
  O -. "State.inv" .-> S3
  P --> G
  O --> R
  S1 --> T
  S2 --> T
  S3 --> T
```

The laws guarantee the core, not the shell: a GUI that calls
`Counter.step` wrongly is caught by the guard (wrong state) or its tests
(wrong display), never by a proof. That is why each shell carries its
own black-box suite.

## Writing Z for zbend

- Write only `HUMAN.tex`. One predicate per line, ending in `\\`, with
  `%% id: <Name>` and optionally `%% pinned` directly above it. For a
  conjecture, put the id above `\begin{zed}`.
- Quantify over schema components and concrete state. A `\forall` over
  an infinite type, an `\exists`, or a nondeterministic postcondition
  will not get an oracle and lands on `test` or `doc` — the mapping
  says so.
- A pinned id at tier `doc` fails the gate: pin what can be enforced, or
  accept `guard`/`test` for it.
- Never edit pinned lines or the laws citing them without re-running
  `--lock`; the gate will refuse otherwise. That refusal is the feature.

## Toolkit layout

```
scripts/     zbend-check (the gate), zbend-mapping, zbend-init, zbend-clean, zbend-typecheck, zbend-pdf, zbend-next
templates/   what zbend-init puts into a new project (czt.sty, AGENTS.md, HUMAN.tex skeleton, zbend.conf, settings.json)
.claude/     the zbend skill: the AI-side procedure
examples/    bbook/ (the walkthrough), snake/ (a terminal game) and counter/ (stdin I/O), three complete zbend projects
```

## Commands

Inside any zbend project:

```sh
scripts/zbend-typecheck          # typecheck the Z with CZT (exit 1 on errors, unlike czt itself)
scripts/zbend-pdf                # render SPEC.pdf (pdflatex in a temp dir, no .aux/.log litter)
scripts/zbend-mapping            # regenerate MAPPING.md
scripts/zbend-check              # the whole gate (--no-tests to skip the test suite)
scripts/zbend-check --lock       # human sign-off: refresh SPEC.lock
scripts/zbend-clean              # remove every derived file, keep HUMAN.tex; -n previews, --tests drops tests too
scripts/zbend-next               # where the project stands and what to do next
bend PROOF.bend                  # just the proofs -> ALL PROOFS CHECK
```

Every command ends with the output of `scripts/zbend-next`: the common
next steps, one line each, the recommended one marked.

## Requirements

- `bend` — tested against 2.0.40. Install: `curl -fsSL
  https://bend-lang.com/install.sh | sh`
- `czt` — the Community Z Tools typechecker, for the Z and the gate.
  Download `czt.jar` (the 2016-04-09 1.6.0 nightly from SourceForge) to
  `~/.czt/czt.jar`, install a JRE, and create a wrapper:
  ```sh
  printf '#!/bin/sh\nexec java -jar "$HOME/.czt/czt.jar" "$@"\n' > ~/.local/bin/czt
  chmod +x ~/.local/bin/czt
  czt zedtypecheck HUMAN.tex
  ```
  Its exit code is 0 even on errors; `scripts/zbend-typecheck` wraps it
  with a real one.
- `tmux` — for snake's test suite and therefore its gate (counter's
  piped-input tests need none).
- `python3` (standard library only) — for `scripts/zbend-mapping` and
  the gate's mutant bookkeeping.
- `pdflatex` with `texlive-latex-recommended`, `texlive-fonts-recommended`
  and `texlive-science` (for the `stmaryrd` symbols) — only to rebuild
  `SPEC.pdf`.
- (Optional) a Lean 4 toolchain via `elan` for `bend PROOF.bend
  --verdict`, the kernel-checked pass. As of Bend 2.0.40 it stops with
  "out of fuel" on the example's `PROOF.bend` and reports a known
  mismatch between its checker and the formalized kernel, so the gate
  uses `--check-only`.
