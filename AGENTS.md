This repo is the zbend toolkit plus examples:

- `scripts/`, `templates/`, `.claude/skills/zbend/` are the toolkit; keep them
  free of anything example-specific, and keep `scripts/zbend-init` working
  from the templates.
- `examples/snake/` is a complete zbend project. Work inside it as in any
  zbend project: `SPEC.tex` is the human layer, `scripts/zbend-check` is the
  gate (`--no-tests` while iterating), and it must pass before committing
  changes there.

When using Bend:
- run `bend guide` to learn it
- keep important rules as laws in `LAWS.bend`, tagged `# spec: <Id>`
- run `bend PROOF.bend` before committing
- parallelize the code whenever possible
