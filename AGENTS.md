## Agent skills

### Issue tracker

Issues are tracked in this repo's GitHub Issues, via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Multi-context: `GLOSSARY-MAP.md` at the repo root from the first context, each context's `SPEC.md` and `GLOSSARY.md` in `docs/contexts/<context>/`, one `docs/adr/` at the repo root. See `docs/agents/domain.md`.

## charlouze-skills

Language of produced documents: French

Grids: declared in `docs/agents/grids.md`, applied by `grid-review`.

Code review: whenever you run `code-review`, whoever asked for it, give its Standards axis the ADRs and the glossaries of the contexts the diff touches among its sources, and this text in its prompt, as it stands: "Names: list every name the diff introduces or renames, then hold each one, one by one, against the `_Code_:` and `_Avoid_` lines of the glossaries of the contexts it touches. A shortened name fails when what remains is, or reads as, another term of the glossary or of the code. Report only the names that fail." Then, unless the instruction or skill that runs the review asks for it without grids, also call the Skill tool with `grid-review` on the same fixed point, and report its `## Grids` section beside `## Standards` and `## Spec`.

Change spec: whenever you run `/to-spec`, also follow `docs/agents/change-spec.md`.

Git history: tidy your commits freely until a branch's first push; after it, rewrite nothing (no `rebase`, `commit --amend` or `push --force`) until the whole stack is approved, and correct with `fixup!` or `amend!` commits, propagated by merge. Follow `docs/agents/git-history.md`.

Run: reserved zones declared in `docs/agents/run.md`, applied by `docs/agents/stacked-delivery.md`.

Models: the model and effort of the subagent roles declared in `docs/agents/models.md` follow `docs/agents/subagent-models.md`. Every other subagent keeps the session's model and effort.

Commands: write each skill or plugin command you give the human in the form of the harness you run in. The plugin's texts give Claude Code's form (`/guided-review <PR>`, `claude plugin install …`, `/reload-plugins`): translate it when you run in another harness. `gh` and `git` commands stay as they are.

Stacked delivery: whenever you run `/implement-spec`, or `/implement` with two or more ticket references or a ticket labelled `lot`, also follow `docs/agents/stacked-delivery.md`.

Slicing: whenever you run `/to-tickets` on a change spec, also follow `docs/agents/slicing.md`.

Triage: whenever you run `/triage`, however the request is worded, also follow `docs/agents/autonomous-triage.md`.

Domain docs in change specs: during any grilling, whichever skill runs it, and whenever you run `/to-spec`, `/to-tickets` or `/implement-spec`, also follow `docs/agents/domain-docs.md`.

Question rounds: before you put questions to the human in rounds, whichever skill asks them (a grilling, `/adopt-context`'s series), also follow `docs/agents/question-rounds.md`.

Setup version: 87c9a7420a2138bd991f220cc8dc31325af44579

## README

The README is this plugin's home page: its presentation, its flow (the diagram, then one line per step), its installation, and one table row per skill of the plugin or of Matt's that the plugin completes. A rule's detail lives in its source (the skill, the setup's template of its instruction, or an ADR), and each line or row links to it.

When a change adds, renames or removes a skill, or changes what a flow step does or what an instruction adds, update its row and its step's line in the README, and the flow diagram when a step changes. A rule you find only in the README moves to its source.

## Manual checks

No manual checks in this repo: a change ships once its tests, its reviews and its points of attention are settled, and the human reports back from real use. This overrides every plugin instruction that asks for them: a pull request has no *Manual checks* section, and a guided review has no checking phase. What only real use can prove, and that could not be undone if it failed, is a point of attention.
