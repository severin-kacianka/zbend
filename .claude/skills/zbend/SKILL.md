---
name: zbend
description: Derive Bend oracles, laws, proofs, guards and the MAPPING.md from a (partial) Z specification in HUMAN.tex, and run the zbend gate. Use when the user edits HUMAN.tex, asks to "sync the spec", "derive laws from Z", "fill in the spec", or "run the gate".
---

# zbend: Z as the human layer, Bend as the enforced layer

The human writes `HUMAN.tex` (Z, CZT LaTeX markup) and reads `MAPPING.md`,
`ORACLES.bend` and `LAWS.bend`. Everything else in Bend is derived and gated.
Start by reading `zbend.conf` for the file names of this project, then
`bend guide` once. In a fresh project (no `ORACLES.bend`/`LAWS.bend` yet)
create them from scratch following the table below; the toolkit lemmas
named in step 6 then have to be written too (copy them from the zbend
repo's `examples/snake/PROOF.bend`: `Bool.disc`, `Bool.false_is_not_true`, `Bool.and_true`,
`Bool.not_false`, `Nat.cmp.refl`, `Nat.is_eq.refl`).

## Files and their roles

| File | Who writes | What |
|---|---|---|
| `HUMAN.tex` | human only — **never edit it** | Z schemas, invariants, pre/postconditions, conjectures; predicate lines carry `%% id: <Id>` and optionally `%% pinned` |
| `SPEC.tex` | LLM | `HUMAN.tex` verbatim plus inserted Z (the gate diffs them: insertions only, never a changed or dropped human line, never `%% pinned` on an inserted line) |
| `ORACLES.bend` | LLM, human reviews | one `def <Id>(..) -> Bool` per id, Z line quoted above it, Base combinators only, no IO, one Z clause per conjunct in Z order |
| `LAWS.bend` | LLM, human reviews | one law per enforced id, preceded by `# spec: <Id>, ...` and optionally `# tier: bounded` |
| `PROOF.bend` | LLM | proofs; never `?TODO`, never `@unsafe` |
| `<core>` (`core=` in `zbend.conf`, e.g. `snake_core.bend`) | LLM | pure core: every Z operation is a pure function `State -> ... -> State/Step` |
| `<shell>` (`shell=` in `zbend.conf`, e.g. `snake.bend`) | LLM | IO shell + run-time guards, each guard def preceded by `# guard: <Id>, ...` |
| `tests/*.sh` | LLM | black-box tests, header line `# spec: <Id>, ...` |
| `mutants/*.sed` | LLM | one deliberate bug each (`# file:` header); the gate requires each to make a proof fail |
| `MAPPING.md` | `scripts/zbend-mapping` | generated; one row per id with its tier |
| `SPEC.lock` | `scripts/zbend-check --lock` | fingerprints of pinned Z lines + their laws; only the human refreshes it |
| `zbend.conf` | `scripts/zbend-init` | file names the scripts read (`spec`, `oracles`, `laws`, `proof`, `core`, `shell`, `tests`) |

## Procedure

1. **Read** `HUMAN.tex`; list every `%% id:` with its marker. Pinned items are a
   contract: never edit their Z text or the text of a law that cites them.
   Never edit `HUMAN.tex` at all; if it must change, tell the human.
2. **Complete the spec into `SPEC.tex`**: start from `HUMAN.tex` verbatim
   (every line, same order) and insert what is missing (invariants,
   initialisation theorem, preservation conjectures, frame conditions),
   each with its own `%% id:` and a `%% generated` comment for readers.
   Keep the Z idiomatic (`\forall Op @ ...`, `\exists S' @ Init`). On later
   runs refresh `SPEC.tex` the same way; a human-adopted item (now in
   `HUMAN.tex`) replaces the generated one. Check with
   `scripts/zbend-mapping --sync` and `scripts/zbend-typecheck`.
3. **Oracles**: for each id without a `def <Id>` in `ORACLES.bend`, write one.
   Rules: quote the Z line in the comment above; use only Base functions
   (`Bool.and/not`, `List.contains/all/length/take`, `Nat.is_eq`, `U32.is_eq`,
   ...) and other oracles; one conjunct per Z clause, same order; parameters
   are the schema components (or a `GameState`/`Step` dispatcher that
   destructures and calls the component-level oracle). Conjectures that are
   already stated over code functions (e.g. `Turn.noReversal`) need no oracle.
   A `\forall` over a finite domain with no structural proof in sight gets an
   enumerating oracle (`<Id>() -> Bool` over all cases) and tier `bounded`.
4. **Code**: make every operation schema a pure function in the core; keep
   nondeterminism and IO in the shell. If a Z partial function appears
   (`\pfun`), the input becomes `Maybe`. Prefer shapes the proofs can split
   on: a computed `Bool` that selects a branch must be a parameter of a
   helper def (`match` cannot scrutinize a computed value).
5. **Laws**: one per id or group of ids, `# spec:` listing all ids it
   enforces. State laws over schema components (`for body, for dir, ...`),
   take needed invariant clauses as hypotheses
   (`for h: {Spec.Snake.inv.x(..) == True{} : Bool}`), mark a binder `for +x`
   if the proof must use `x` more than once. Claim shape:
   `{Spec.<Oracle>(.., Game.<Op>(..)) == True{} : Bool}`.
6. **Proofs**, in `PROOF.bend`, with the toolkit already there:
   `Bool.and_true`, `Bool.not_false`, `Bool.false_is_not_true` + `Empty.absurd`
   (refute a `False == True` hypothesis; the goal type must be spelled out),
   `*.refl` lemmas, and the "computed-Bool lemma" pattern: a lemma over
   `b: Bool` plus `e: {computed == b}` instantiated at the top with `{==}`.
   Erased (`-x`) parameters cannot flow into non-erased arguments. The
   termination checker reads arguments left to right: put the shrinking one
   first. Retry a failing proof at most 3 times, then step down the ladder.
7. **Ladder** (record the outcome, never drop an id): law → bounded (enumerate
   a finite domain) → guard (check the oracle at run time in the shell, tag
   `# guard:`) → test (`# spec:` in a tests/*.sh) → doc (row stays, tier
   `doc`; forbidden for pinned ids).
8. **Mutants**: when a new law lands, add a `mutants/<name>.sed` that breaks
   exactly its behaviour, so the gate proves the law bites. The gate
   records which proofs each mutant breaks (`.zbend/mutants.json`, commit
   it) and fails on a pinned law/bounded id that no mutant kills; read the
   "killed by" column of `MAPPING.md` to see the gaps. Mutants must still
   compile.
9. **Cleaned projects**: after `scripts/zbend-clean`, `SPEC.lock` still
   holds the fingerprints of the previous laws, so the gate's lock step is
   expected to fail until the human reviews the new laws and re-locks.
   Never run `--lock` yourself.
10. **Gate**: `scripts/zbend-mapping` then `scripts/zbend-check` (add
   `--no-tests` while iterating). Report the tier summary line from
   `MAPPING.md` and every downgrade to the user. If the lock step fails
   because a pinned item changed, stop and ask: only the human runs
   `--lock`.
11. **End every run** with the gate's last lines, the tier summary, and
   the output of `scripts/zbend-next` quoted verbatim, so the user always
   sees where the project stands and what to do next.

## Known limits (do not fight them)

- Bend has no sets, relations or comprehension; Z `\power`, `\rel` over
  infinite types, `\exists` and nondeterminism (`spawn_food`) get no oracle:
  tier `test` or `doc`, and say so.
- `U32` arithmetic laws rarely prove (Base lacks lemmas); enumerate (bounded)
  or guard.
- `bend PROOF.bend --verdict` currently fails with "out of fuel" (kernel
  mismatch reported by Bend itself); the gate uses `--check-only`.
- Laws cannot talk about `IO`; anything that reads input, draws randomness
  or prints stays at tier test (in snake: `Quit` and the food draw).
