# The birthday book — a zbend walkthrough

Spivey's birthday book is the first example in *The Z Notation: A
Reference Manual* (chapter 1.2): a system that records people's
birthdays and issues reminders. This directory tells the zbend story
on it, in two versions of one `HUMAN.tex`:

1. **Version 1** (`v1/HUMAN.tex`, rendered as `v1/SPEC.pdf`): the book
   exactly as in Spivey, with `NAME` and `DATE` as given sets. From that
   file alone the AI derives a working command-line tool, proven against
   the spec.
2. **The twist**: a given set says nothing about dates, so the tool
   accepts `tomorrow` as a birthday. The human changes the Z, `DATE`
   becomes a schema with an invariant, and everything downstream is
   re-derived.

This directory holds only what a human writes: the two `HUMAN.tex`
versions, their PDFs, `zbend.conf`. Everything else, the Z the AI
inserts, the Bend code, the laws and proofs, the mutants and the tests,
is created when you run `/zbend` here, as in step 3 below. Your
derivation will differ in detail (names, line numbers, which lemma
proves what); the gate output has the same shape.

Every command below was run as shown; the output is real, trimmed only
where marked `...`. Read it like a screencast. The method itself is in
the [top-level README](../../README.md).

```sh
claude                                             # then /zbend, once
bend bbook.bend add alice 1990-03-25 find alice    # the tool
bend PROOF.bend                                    # ALL PROOFS CHECK
scripts/zbend-check                                # the gate
```

## Part 1 — from Spivey's Z to a proven tool

### 1. Create the project

```console
$ mkdir ~/bbook && cd ~/bbook
$ ~/zbend/scripts/zbend-init . --name bbook
zbend-init in /home/you/bbook (name: bbook)
  git    init
  add    scripts/zbend-check
  add    scripts/zbend-mapping
  add    scripts/zbend-init
  add    scripts/zbend-clean
  add    scripts/zbend-typecheck
  add    scripts/zbend-pdf
  add    scripts/zbend-next
  add    .claude/skills/zbend/SKILL.md
  add    czt.sty
  add    AGENTS.md
  add    HUMAN.tex
  add    .claude/settings.json
  add    zbend.conf

Done: scripts/zbend-init.
Where you are: HUMAN.tex written, nothing derived yet
Next steps:
    edit HUMAN.tex               your Z, the only file you write; one predicate per line, %% id: above it
 -> /zbend  (in Claude Code)     complete HUMAN.tex into SPEC.tex and derive oracles, code, laws, proofs, mutants
    scripts/zbend-typecheck      check HUMAN.tex and SPEC.tex with CZT (real exit code)
    scripts/zbend-pdf            render SPEC.pdf (SPEC.tex, else HUMAN.tex)
    scripts/zbend-mapping        regenerate MAPPING.md: one row per Z id, its tier, what kills it
    scripts/zbend-check          the gate: typecheck, sync, lint, proofs, mutants, mapping, lock, tests (--no-tests to skip)
    scripts/zbend-check --lock   your sign-off: freeze the pinned items in SPEC.lock (a human action)
    scripts/zbend-check (full)   all green: run the full gate with tests, then commit
    scripts/zbend-clean          remove everything derived, keep HUMAN.tex (-n previews, --tests drops tests too)
Recommended: the AI completes HUMAN.tex into SPEC.tex and derives oracles, code, laws, proofs, mutants
```

Every zbend command ends with that footer: where the project stands,
the common next steps, the recommended one marked. It is omitted from
the outputs below after this point.

```console
$ ls -A
.claude  .git  AGENTS.md  HUMAN.tex  czt.sty  mutants  scripts  tests  zbend.conf
```

`HUMAN.tex` is a skeleton (a small counter). Replace it with the
birthday book.

### 2. Write the spec

The file is `v1/HUMAN.tex` in this directory: Spivey's five schemas
with his explanations condensed into the prose between them. The zbend
additions are the comment lines, invisible to the Z typechecker and to
the PDF. `%% id:` names the predicate on the next line; `%% pinned`
makes it part of the contract. The state schema, for instance:

```latex
\begin{schema}{BirthdayBook}
  known : \power NAME \\
  birthday : NAME \pfun DATE
\where
%% id: BirthdayBook.inv
%% pinned
  known = \dom birthday
\end{schema}
```

Seven predicates get an id and are pinned: the invariant, the
initial state, the precondition and postcondition of `AddBirthday` and
of `FindBirthday`, and the postcondition of `Remind`. Nothing else is
specified; in particular `DATE` is a given set:

```latex
\begin{zed}
  [NAME, DATE]
\end{zed}
```

Check the Z and render it:

```console
$ scripts/zbend-typecheck
ok    HUMAN.tex (Schemas = 5)

$ scripts/zbend-pdf
ok    SPEC.pdf (3 pages)

$ scripts/zbend-mapping
MAPPING.md written (7 ids): 0 law, 0 bounded, 0 guard, 0 test, 7 doc
```

Seven ids, all at tier `doc`: nothing enforces them yet. Open
`SPEC.pdf` (here: `v1/SPEC.pdf`) to see what the reader of the spec
sees; the ids are not in it.

```console
$ git add -A && git commit -q -m "The birthday book, Spivey's version"
```

### 3. Derive

```console
$ claude
> /zbend
```

The skill reads `zbend.conf` and `HUMAN.tex` and writes, in this
order: `SPEC.tex` (your text verbatim plus seven inserted conjectures,
each marked `%% generated`: the initialisation theorem, "applies
exactly when" for both partial operations, three consequences of
`AddBirthday`, and `cards! \subseteq known`), `ORACLES.bend` (one
`Bool` function per id), `bbook_core.bend` (the pure book),
`bbook.bend` (the command line around it), `LAWS.bend` and
`PROOF.bend`, eleven `mutants/*.sed`, and six `tests/test_*.sh`. It
loops on the gate until only the lock step fails, then reports the tier
summary and ends with the footer, which now recommends the lock. It
never touches `HUMAN.tex`: the project's `.claude/settings.json` forbids
its edit tools on that file.

### 4. The gate

```console
$ scripts/zbend-check --no-tests
1. CZT typecheck
  ok    HUMAN.tex (Schemas = 5)
  ok    SPEC.tex (Schemas = 5, Conjectures = 7)
2. lint
  ok    SPEC.tex is HUMAN.tex plus insertions
  ok    no ?TODO / @unsafe
  ok    oracles and core are pure
3. bend PROOF.bend
  ok    ALL PROOFS CHECK
4. mutants
  ok    mutants/add_always_refuses.sed: Laws.AddBirthday.applies, Laws.AddBirthday.post, Laws.AddBirthday.inv, Laws.AddBirthday.known, Laws.AddBirthday.found fail
  ok    mutants/add_drops_entry.sed: AddBirthday.post.go, AddBirthday.inv.go, AddBirthday.known.go, AddBirthday.found.go fail
  ok    mutants/add_ignores_known.sed: Laws.AddBirthday.applies, Laws.AddBirthday.post, Laws.AddBirthday.inv, Laws.AddBirthday.known, Laws.AddBirthday.found fail
  ok    mutants/add_swaps_fields.sed: AddBirthday.post.go, AddBirthday.inv.go, AddBirthday.known.go, AddBirthday.found.go fail
  ok    mutants/find_answers_name.sed: Laws.FindBirthday.applies, Laws.FindBirthday.post fail
  ok    mutants/find_skips_first.sed: Laws.FindBirthday.applies, Laws.FindBirthday.post fail
  ok    mutants/init_not_empty.sed: Laws.InitBirthdayBook.inv fail
  ok    mutants/known_never.sed: Name.known.here, Name.known.there, FindBirthday.applies.go fail
  ok    mutants/names_drop_head.sed: Birthday.dom.is_names, AddBirthday.known.go, FindBirthday.applies.go, Laws.Remind.known fail
  ok    mutants/remind_everyone.sed: Book.due.is_cards, Laws.Remind.known fail
  ok    mutants/remind_nobody.sed: Book.due.is_cards, Laws.Remind.known fail
5. MAPPING.md
  ok    regenerated (mutant coverage changed; commit .zbend/mutants.json and MAPPING.md)
  ok    no pinned id at tier doc
  ok    every pinned law is killed by a mutant
6. SPEC.lock (pinned items)
  FAIL  no SPEC.lock: run scripts/zbend-check --lock once the pinned items are reviewed
7. tests/run.sh skipped (--no-tests)
GATE FAILED
```

Read step 4 slowly: each line is a one-line bug the AI planted in a copy
of the code, and the names after the colon are the proofs that bug
breaks. `add_drops_entry` (the new maplet is lost) breaks four laws;
`init_not_empty` breaks exactly the initialisation theorem. A law no
bug can break would prove nothing, and the gate would say so in step 5.

The gate fails for one reason: nobody has signed off.

### 5. Review

Three things to read. First the mapping, one row per id:

```console
$ head -14 MAPPING.md | tail -1
Summary: 14 law, 0 bounded, 0 guard, 0 test, 0 doc; 7 of 7 pinned law/bounded ids killed by a mutant
```

Fourteen ids: your seven (`pinned`) and the seven the AI inserted
(`generated`), all laws. Two rows, as the table shows them:

| id | marker | Z (SPEC.tex) | oracle | tier | enforced by | killed by |
|---|---|---|---|---|---|---|
| `BirthdayBook.inv` | pinned | `known = \dom birthday` | `BirthdayBook.inv` (ORACLES.bend:119) | **law** | law `InitBirthdayBook.inv`<br>law `AddBirthday.inv`<br>guard `Book.guard.inv` (bbook.bend:20)<br>test `test_add_refused.sh` | `add_always_refuses`<br>`add_drops_entry`<br>`init_not_empty`<br>`known_never`<br>`names_drop_head` ... |
| `AddBirthday.known` | generated | `\vdash? \forall AddBirthday @ known' = known \cup \{ name? \}` | `AddBirthday.known` (ORACLES.bend:175) | **law** | law `AddBirthday.known`<br>test `test_add_find.sh` | `add_always_refuses`<br>`add_drops_entry`<br>`add_ignores_known` ... |

The second row is Spivey's own example of a property "we can prove from
the specification": `known' = known ∪ {name?}`. He proves it on paper
from the two invariants and two laws of `dom`; here the AI inserted it
into `SPEC.tex` as a conjecture and the checker proves it against the
code. The invariant row also shows the shell re-checking it at run time
(`guard`) after every `add`: belt and braces.

Second, the oracles: the one piece of Bend you read, next to its Z
line.

```console
$ grep -n -A3 '^# Z: name? \\notin known' ORACLES.bend
143:# Z: name? \notin known
144-def AddBirthday.pre(entries: List<&2, Core.Entry>, name: String) -> Bool:
145-  Bool.not(Core.Name.known(Core.Book.names(entries), name))
```

Does line 145 say what line 143 says? `Book.names` is `dom birthday`,
`Name.known` is `\in`, `Bool.not` is `\notin`. Yes.

Third, the law, so you know what was proven:

```console
$ grep -n -B2 -A5 'law AddBirthday.known' LAWS.bend
46-# spec: AddBirthday.known
47-# Whenever AddBirthday applies, exactly the new name becomes known.
48:law AddBirthday.known:
49-  for +entries: List<&2, Core.Entry>
50-  for +name: String
51-  for date: String
52-  {Spec.AddBirthday.known(entries, name, Core.Book.add(Core.Book{entries}, name, date)) == True{} : Bool}
```

For every book, every name and every date, the oracle for
`AddBirthday.known` answers `True` on what `Book.add` returns. Note
`date: String` on line 51: `DATE` is a given set, so the code picked the
simplest thing. Remember that line.

### 6. Sign off

```console
$ scripts/zbend-check --lock
...
6. SPEC.lock (pinned items)
  ok    SPEC.lock rewritten (7 pinned ids)
7. tests/run.sh
  ok    Results: 6 passed, 0 failed, 0 skipped
GATE PASSED

$ cat SPEC.lock
AddBirthday.post	ae69383eb83b2826
AddBirthday.pre	989dfa4af39a5b6f
BirthdayBook.inv	942bdc9877bffe7a
FindBirthday.post	cd0f3702f85f621c
FindBirthday.pre	c778e0b5e3b12fc4
InitBirthdayBook.post	6b24b12d95022671
Remind.post	2d6881fb9701faf3

$ git add -A && git commit -q -m "Derived from the spec"
```

The lock fingerprints each pinned Z line together with the laws that
cite it. From now on the gate refuses if either changes without a
human re-running `--lock`.

### 7. Use it

Batch mode takes the commands as arguments:

```console
$ bend bbook.bend list add alice 03-25 add bob 12-20 add susan 12-20 find alice remind 12-20 add alice 01-01 find mike list
(empty)
added alice (03-25)
added bob (12-20)
added susan (12-20)
alice: 03-25
cards for 12-20: bob, susan
AddBirthday not applicable: alice is already known
FindBirthday not applicable: mike is not known
alice: 03-25
bob: 12-20
susan: 12-20
```

Two refusals, each naming the Z operation whose precondition failed.
Spivey's section 1.3 adds exactly these as a `REPORT` output; the shell
does it in prose. Without arguments the tool reads commands from
standard input:

```console
$ printf 'add john 03-25\nfind john\nquit\n' | bend bbook.bend
birthday book -- type help for the commands
> added john (03-25)
> john: 03-25
> bye

$ tests/run.sh
test_add_find.sh                PASS
test_add_refused.sh             PASS
test_compiles.sh                PASS
test_find_unknown.sh            PASS
test_interactive.sh             PASS
test_remind.sh                  PASS

Results: 6 passed, 0 failed, 0 skipped
```

The tests are black-box: they pipe commands in and compare the output.
They cover what no law can reach, the parsing and printing in
`bbook.bend`.

## Part 2 — the twist

### 8. The spec said nothing about dates, so neither does the tool

```console
$ bend bbook.bend add alice tomorrow add bob 99-99 find alice remind tomorrow
added alice (tomorrow)
added bob (99-99)
alice: tomorrow
cards for tomorrow: alice
```

Every law holds. Every test passes. `tomorrow` is a perfectly good
`DATE`, because `[NAME, DATE]` declared dates to be *anything*, and a
proof cannot know more than the spec. This is not a bug in the code; it
is a gap in the Z, and the way to close it is to write Z.

### 9. Change the Z

`DATE` becomes a schema: three numbers and an invariant. The simplest
possible one, deliberately: every month may have 31 days, there are no
leap years. The change to `HUMAN.tex`, in full (the rest of the file is
untouched):

```diff
 \begin{zed}
-  [NAME, DATE]
+  [NAME]
 \end{zed}
+
+\section{Dates}
+
+The first version of this specification left $DATE$ as a given set too,
+as Spivey does. That is right for a specification of the book, but it
+also means the specification says nothing about dates, so neither can
+the program: it accepted \texttt{tomorrow} as a birthday. ...
+
+\begin{schema}{DATE}
+  year, month, day : \nat
+\where
+%% id: Date.month
+%% pinned
+  month \in 1 \upto 12 \\
+%% id: Date.day
+%% pinned
+  day \in 1 \upto 31
+\end{schema}
```

Two new pinned ids. Now ask where things stand:

```console
$ scripts/zbend-next
Where you are: SPEC.tex is out of sync with HUMAN.tex
...
Recommended: HUMAN.tex changed (or SPEC.tex drifted): let the AI refresh SPEC.tex and what depends on it
```

and watch the gate refuse the old derivation against the new spec:

```console
$ scripts/zbend-check --no-tests
1. CZT typecheck
  ok    HUMAN.tex (Schemas = 6)
  ok    SPEC.tex (Schemas = 5, Conjectures = 7)
2. lint
    HUMAN.tex:24: The specification deals with people's names and with dates. For names
    HUMAN.tex:29: [NAME]
    HUMAN.tex:32: This names the set without saying what kind of objects it contains.
  FAIL  SPEC.tex out of sync with HUMAN.tex: re-run /zbend (never edit HUMAN.tex for the AI)
...
3. bend PROOF.bend
  ok    ALL PROOFS CHECK
...
GATE FAILED
```

The proofs still check: they prove the old spec. The gate knows the
spec moved because `SPEC.tex` is no longer `HUMAN.tex` plus insertions,
and it lists the first lines that differ.

### 10. Derive again

```console
$ claude
> /zbend
```

What moved, as `git status` shows it afterwards:

```console
$ git status --short
 M HUMAN.tex
 M LAWS.bend
 M ORACLES.bend
 M PROOF.bend
 M SPEC.tex
 M bbook.bend
 M bbook_core.bend
 D mutants/add_swaps_fields.sed
 D mutants/find_answers_name.sed
 M mutants/init_not_empty.sed
 M tests/test_add_find.sh
 M tests/test_add_refused.sh
 M tests/test_find_unknown.sh
 M tests/test_interactive.sh
 M tests/test_remind.sh
?? mutants/add_wrong_date.sed
?? mutants/date_any_day.sed
?? mutants/date_any_month.sed
?? mutants/date_never.sed
?? mutants/find_answers_head.sed
?? tests/test_date_invalid.sh
```

- `SPEC.tex`: the new `HUMAN.tex` verbatim, plus one more inserted
  conjecture, `Date.applies` (three numbers form a `DATE` exactly when
  month and day are in range).
- `ORACLES.bend`: two new oracles, one per Z line:

  ```console
  $ grep -n -A2 '^# Z: month\|^# Z: day' ORACLES.bend
  117:# Z: month \in 1 \upto 12
  118-def Date.month(+month: Nat) -> Bool:
  119-  Bool.and(Nat.is_le(1n, month), Nat.is_le(month, 12n))
  121:# Z: day \in 1 \upto 31
  122-def Date.day(+day: Nat) -> Bool:
  123-  Bool.and(Nat.is_le(1n, day), Nat.is_le(day, 31n))
  ```

- `bbook_core.bend`: a `Date` record and `Date.make`, the only
  constructor, which answers `None` when the invariant fails. Every
  `date: String` in the laws became `date: Core.Date`.
- `LAWS.bend`: two new laws. Whatever `Date.make` builds satisfies the
  `DATE` invariant (`Date.make.inv`), and it builds something exactly
  when the invariant holds (`Date.applies`).
- `mutants/`: three new bugs (`date_any_month`, `date_any_day`,
  `date_never`), each one line. This is `date_any_month.sed`:

  ```sed
  # file: bbook_core.bend
  # Date.make no longer checks the month. Breaks Z line month \in 1 \upto 12
  # (id Date.month) through Date.make.inv, and Date.applies.
  s/^  Bool.and(m, d)$/  d/
  ```

- `bbook.bend`: a `YYYY-MM-DD` parser, and a run-time guard re-checking
  the `DATE` invariant on every parsed date.
- `tests/`: `test_date_invalid.sh`, and dates in the other tests now
  have a year.

Then the gate:

```console
$ scripts/zbend-check --no-tests
1. CZT typecheck
  ok    HUMAN.tex (Schemas = 6)
  ok    SPEC.tex (Schemas = 6, Conjectures = 8)
2. lint
  ok    SPEC.tex is HUMAN.tex plus insertions
...
3. bend PROOF.bend
  ok    ALL PROOFS CHECK
4. mutants
...
  ok    mutants/date_any_day.sed: Date.valid.is_inv fail
  ok    mutants/date_any_month.sed: Date.valid.is_inv fail
  ok    mutants/date_never.sed: Laws.Date.make.inv, Laws.Date.applies fail
...
5. MAPPING.md
  ok    regenerated (mutant coverage changed; commit .zbend/mutants.json and MAPPING.md)
  ok    no pinned id at tier doc
  ok    every pinned law is killed by a mutant
6. SPEC.lock (pinned items)
    changed or missing: AddBirthday.post
    changed or missing: AddBirthday.pre
    changed or missing: BirthdayBook.inv
    changed or missing: Date.day
    changed or missing: Date.month
    changed or missing: Remind.post
  FAIL  pinned item edited: review, then scripts/zbend-check --lock
7. tests/run.sh skipped (--no-tests)
GATE FAILED
```

Step 6 is the lock doing its job. `Date.month` and `Date.day` are new.
The other four Z lines did not change, but the laws citing them did
(`date: String` became `date: Core.Date`), and a changed law is
something a human must look at. Review the new rows and the two new
oracles as in step 5, then:

```console
$ scripts/zbend-check --lock
...
6. SPEC.lock (pinned items)
  ok    SPEC.lock rewritten (9 pinned ids)
7. tests/run.sh
  ok    Results: 7 passed, 0 failed, 0 skipped
GATE PASSED

$ git add -A && git commit -q -m "DATE is a schema"
```

### 11. Use it again

```console
$ bend bbook.bend add alice tomorrow add bob 1990-13-01 add bob 1990-02-30 add bob 1990-12-20 find bob remind 1990-12-20
AddBirthday not applicable: tomorrow is not a date (YYYY-MM-DD, month 1-12, day 1-31)
AddBirthday not applicable: 1990-13-01 is not a date (YYYY-MM-DD, month 1-12, day 1-31)
added bob (1990-02-30)
AddBirthday not applicable: bob is already known
bob: 1990-02-30
cards for 1990-12-20: none
```

`tomorrow` and month 13 are refused, with the Z line's wording in the
message. The 30th of February gets in, because the Z says `day \in 1
\upto 31` and nothing else. The tool does exactly what the spec says,
including the part the spec gets wrong. That is the point: the place to
fix it is `HUMAN.tex`.

## Where to go from here

- **Month lengths and leap years.** One axiomatic definition `daysIn :
  1 \upto 12 \fun \nat` and `day \in 1 \upto daysIn(month)` instead of
  `31`; the leap-year rule adds a set `leap : \power \nat`. The oracle
  becomes a 12-way lookup; the law closes by enumeration.
- **Spivey's section 1.3.** A free type `REPORT ::= ok | already\_known
  | not\_known`, a `Success` schema, and `RAddBirthday == (AddBirthday
  \land Success) \lor AlreadyKnown`. Today the shell reports those
  cases in prose; after this change they are Z lines with ids, and the
  refusal messages are enforced output.
- **Start over.** `scripts/zbend-clean -n` lists everything derived;
  `scripts/zbend-clean` removes it; `/zbend` re-creates it from
  `HUMAN.tex`. `SPEC.lock` survives on purpose, so the gate stops at
  step 6 until you have reviewed the new derivation.

## Files

What is here, written by a human:

| File | What |
|---|---|
| `v1/HUMAN.tex`, `v1/SPEC.pdf` | version 1: Spivey's birthday book, `DATE` a given set; its rendering |
| `HUMAN.tex`, `SPEC.pdf` | version 2: `DATE` a schema with `Date.month`, `Date.day`; nine pinned ids; its rendering |
| `zbend.conf`, `AGENTS.md` | the file names (`bbook_core.bend`, `bbook.bend`, `tests`), the project notes |
| `scripts`, `czt.sty` | symlinks into the toolkit |

What `/zbend` creates, as it did in the walkthrough:

| File | What |
|---|---|
| `SPEC.tex` | `HUMAN.tex` verbatim plus eight inserted conjectures (`SPEC.pdf` then renders this) |
| `MAPPING.md`, `SPEC.lock` | the generated mapping (17 ids, all laws); the lock you write with `--lock` |
| `ORACLES.bend` | one `Bool` oracle per id |
| `LAWS.bend`, `PROOF.bend` | 12 laws and their proofs |
| `bbook_core.bend` | `Name`, `Date`, `Entry`, `Book`; `Book.add`, `Book.find`, `Book.remind` — pure |
| `bbook.bend` | the command line: parse, run, print, two run-time guards |
| `tests/` | `run.sh`, `lib.sh`, seven `test_*.sh` |
| `mutants/*.sed` | fourteen one-line bugs, each caught by a proof |
