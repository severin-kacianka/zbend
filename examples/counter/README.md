# Counter — the I/O example

A counter between 0 and 10 driven by commands on standard input: `inc`,
`dec`, `show`, `quit`. Every command prints the counter's value
afterwards; `inc` at 10 and `dec` at 0 answer without changing anything;
`quit`, a blank line or the end of input ends the session; anything else
is reported and ignored.

```sh
printf 'inc\ninc\nshow\ndec\nquit\n' | bend counter.bend     # 1 2 2 1
bend PROOF.bend                  # ALL PROOFS CHECK
scripts/zbend-check              # the whole gate
tests/run.sh                     # piped-input tests
```

## What it shows

This example is about where I/O goes in a zbend project. The Z
(`HUMAN.tex`) names the input `cmd?` and the output `out!` in every
operation schema, as Z does, but specifies only the pure transition
from `count` to `count'`. That transition is `Counter.step` in
`counter_core.bend`, and every Z line about it is a law. Reading a line
of text, decoding it into a `CMD`, printing `out!`, and stopping on
`quit` live in `counter.bend`, the shell, which no law reaches: that
link is covered by the piped-input tests in `tests/`.

`MAPPING.md`: 15 ids, 13 law, 2 bounded, 0 guard, 0 test, 0 doc. The
two bounded laws (`Step.inv`, `Step.total`) enumerate the whole state
space 0..10 times every command; because the invariant makes the state
space finite, enumeration is a complete proof here, not a sample.

Things the proofs needed that the snake example did not:

- `AtMax` in Z requires `count = MAX`, while the code takes the `else`
  branch of `count < MAX`. Closing that gap needs the invariant
  `count <= MAX` as a hypothesis of the law (`Step.post`) and a small
  `Cmp` lemma: not less-than and less-or-equal give equal.
- `count' = count - 1` is literally `Nat.sub(count, 1n)` in the oracle;
  `Nat.sub(p, 0n)` does not compute on an open `p`, so a one-line
  `Nat.sub_zero` lemma rewrites it.
- A `File` is linear in Bend: the read loop keeps it in one continuation
  and turns each line's outcome into `Maybe<State>` first.

## Files

| File | What |
|---|---|
| `HUMAN.tex` | the human's Z: `State`, `Init`, `CMD`, the operations `Increment`, `AtMax`, `Decrement`, `AtMin`, `Show`, `Quit`, and one conjecture |
| `SPEC.tex`, `SPEC.pdf` | the AI-completed spec: `HUMAN.tex` verbatim plus three inserted conjectures, and its rendering |
| `SPEC.lock`, `MAPPING.md`, `zbend.conf` | the lock on the 12 pinned ids, the generated mapping, the file names |
| `ORACLES.bend` | one `Bool` oracle per id, plus the enumerations for the bounded laws |
| `LAWS.bend`, `PROOF.bend` | 5 laws and their proofs, with the toolkit lemmas copied from snake |
| `counter_core.bend` | `Cmd`, `State`, `Step`, `Counter.step` — pure |
| `counter.bend` | the stdin loop: decode, step, guard the invariant, print |
| `tests/` | `run.sh`, `lib.sh` (`expect INPUT OUTPUT`), seven `test_*.sh` |
| `mutants/*.sed` | three one-line bugs the gate requires a law to catch |
| `scripts`, `czt.sty` | symlinks into the toolkit |
