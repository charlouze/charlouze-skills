# The plugin block

The plugin's instructions live in the plugin block, in the instructions file, the one the classification script reads (step 4). The plugin owns the block; the human may still edit its instructions, and an edited instruction holds until the human settles it.

## The block

The classification script reads this heading and the first code fence under it, in every version of the plugin: rename neither, and keep the block in that fence.

```markdown
## charlouze-skills

Language of produced documents: <language>

Grids: declared in `docs/agents/grids.md`, applied by `grid-review`.

Code review: whenever you run `code-review`, whoever asked for it, give its Standards axis the ADRs and the glossaries of the contexts the diff touches among its sources, and this text in its prompt, as it stands: "Names: list every name the diff introduces or renames, then hold each one, one by one, against the `_Code_:` and `_Avoid_` lines of the glossaries of the contexts it touches. A shortened name fails when what remains is, or reads as, another term of the glossary or of the code. Report only the names that fail." Then, unless the instruction or skill that runs the review asks for it without grids, also call the Skill tool with `grid-review` on the same fixed point, and report its `## Grids` section beside `## Standards` and `## Spec`.

Change spec: whenever you run `/to-spec`, also follow `docs/agents/change-spec.md`.

Git history: tidy your commits freely until a branch's first push; after it, rewrite nothing (no `rebase`, `commit --amend` or `push --force`) until the whole stack is approved, and correct with `fixup!` or `amend!` commits, propagated by merge. Follow `docs/agents/git-history.md`.

Stacked delivery: whenever you run `/implement-spec`, or `/implement` with two or more ticket references, also follow `docs/agents/stacked-delivery.md`.

Run: reserved zones declared in `docs/agents/run.md`, applied by `docs/agents/stacked-delivery.md`.

Slicing: whenever you run `/to-tickets` on a change spec, also follow `docs/agents/slicing.md`.

Triage: whenever you run `/triage`, however the request is worded, also follow `docs/agents/autonomous-triage.md`.

Domain docs in change specs: during any grilling, whichever skill runs it, and whenever you run `/to-spec`, `/to-tickets` or `/implement-spec`, also follow `docs/agents/domain-docs.md`.

Models: the model and effort of two subagent roles, declared in `docs/agents/models.md`, one line per role, `- <role>: <value>`; launch each subagent of a role with a fresh context, never forked from this conversation, with that role's model and effort. The roles, a closed list: `Grid review`, each grid subagent that `grid-review` launches, at every hook point; `Run exploration`, the optional exploration subagent of `/implement-spec`, launched with a subagent type that can write files, since it saves its notes. A role is added when a skill reads it, not before. A value is `session`, or one or more model names in order of preference, optionally followed by an effort (`low`, `medium`, `high`, `xhigh` or `max`), all separated by commas: `sonnet, gpt-5.5-mini, low`. One of these words is always an effort, since no model bears that name, and it comes last: `sonnet, low` is one model and its effort. A model name is written as a harness knows it; an alias, such as `sonnet`, `opus`, `haiku` or `fable`, follows its model's latest version. Whoever launches the subagent takes the first model of the list that its harness lists for a subagent launch, without counting on a refusal; when it lists none of them, or lists no models, the subagent runs on the session's model. The effort applies to the model taken, when the harness lets a launch set it; a model without an effort keeps the session's effort. A missing file, a missing role or `session` leave the subagent the session's model and effort. An unreadable line, with an unknown role, no model name, or a word after the effort, counts as missing; an unknown model name does not make a line unreadable, it is only never taken. Whoever reads the file says in one line of its final report each unreadable line, quoted, and in one line each role whose subagent did not run on the first model of its list, with the model that ran: `grid-review` at the end of its report, `/implement-spec` in its end-of-run report. Every other subagent, implementers, `code-review`'s axes and `/rework-stack`'s included, keeps the session's model and effort.

Commands: write each skill or plugin command you give the human in the form of the harness you run in. The plugin's texts give Claude Code's form (`/guided-review <PR>`, `claude plugin install …`, `/reload-plugins`): translate it when you run in another harness. `gh` and `git` commands stay as they are.

Setup version: <commit>
```

The block holds two forms: **lines**, then **sections**.

- **A line** is known by its label, the text before its colon, which stays in English in every project.
- **A section** is a `###` heading and everything under it, up to the next heading of level 3 or less outside a code fence. It is known by its heading, which stays in English in every project. Sections follow the last line of the block.

What each one is for:

- **`Language of produced documents`** is the language of the documents the agents produce in this project, for this plugin's skills and Matt's alike. `<language>` is the human's answer, which may come with the command; offer English as the default.
- **`Grids`** points at the project's declaration of its grids, which [grids-file.md](grids-file.md) plans.
- **`Code review`** strengthens the Standards axis of every review, on the names the diff introduces or renames and on the ADRs, and joins the Grids axis to every review its caller does not ask for without grids: Matt's `code-review` is completed, never replaced, so that `/implement` and `/implement-spec` get both as they are. It names no caller: each instruction or skill that wants a review without grids says so.
- **`Change spec`** points `/to-spec` at the instructions that complete it, which [instruction-files.md](instruction-files.md) plans.
- **`Git history`** states the policy in short, so that no session rewrites a pushed branch, and points at the whole policy, which [instruction-files.md](instruction-files.md) plans.
- **`Stacked delivery`** opens the stacked delivery of `/implement-spec`, and of `/implement` given two or more tickets. It needs the `gh stack` extension, which step 2 checks. Its text, which [instruction-files.md](instruction-files.md) plans, is too long for the block.
- **`Run`** points at the project's reserved zones, which [run-file.md](run-file.md) plans.
- **`Slicing`** completes `/to-tickets` for a change spec written by the `Change spec` instructions. Its text, which [instruction-files.md](instruction-files.md) plans, is too long for the block.
- **`Triage`** has `/triage` triage on its own, without waiting for the human. Its text, which [instruction-files.md](instruction-files.md) plans, is too long for the block.
- **`Domain docs in change specs`** keeps the domain docs a grilling settles for the change spec, from the grilling to the tickets that write them. It completes the `Change spec` instructions and the `Slicing` ones without rewriting them. Its text, which [instruction-files.md](instruction-files.md) plans, is too long for the block. Its label is not `Domain docs`, already the heading of a section of Matt's block.
- **`Setup version`** is the plugin commit whose instructions the last setup wrote, in full, from the classification script's `setupVersion`. It is no instruction: only this setup writes it, and it stays the block's last line, before its sections. A rerun compares each instruction with the plugin's text at that commit to tell an untouched instruction from an edit ([ADR 0009](../../docs/adr/0009-mise-en-place-met-a-jour-ses-consignes.md)).
- **`Models`** gives the model and effort of the grid and exploration subagents, from the project's declaration, which [models-file.md](models-file.md) plans. It is the only source of the reading rule, so that the plugin keeps it up to date in every project, and it completes `/implement-spec`'s exploration step without replacing it.
- **`Commands`** has every command of a skill or a plugin given to the human, by the plugin's skills and Matt's alike, written in the form of the harness the agent runs in. The plugin writes Claude Code's form, since the agent that runs in another harness knows its form, and a command translated wrong shows at once. The install commands alone, of this setup's report and the README, also give Codex's form: the agent could not guess the names of the marketplaces under Codex.

## Planning the change

Plan it by the entries of the classification script (step 4) whose `file` is the instructions file: the script alone tells where an instruction starts and ends, and what to do with it. Every instruction of the block has its entry; `Language of produced documents`, `Setup version` and the sections the plugin never carried, the human's own, have none and stay as they are.

- **No `## charlouze-skills` heading in the file**: plan the whole block, placed right after the `## Agent skills` section: after its last line, before the next `#` or `##` heading, or at the end of the file. One blank line separates it from its neighbours. Its `Setup version` line takes the script's `setupVersion`; with none, leave the line out.
- **The heading exists**: keep the block where it is, and plan each entry by its `action`:
  - `none`: nothing;
  - `update`: replace the lines of its `range` with its plugin text;
  - `add`: insert its plugin text after the line `after`, with one blank line before it; entries with the same `after` go in the order of the entries;
  - `remove`: delete the lines of its `range`, and the blank line before them;
  - `keep`: nothing; list it under **Kept** by its label or heading, with the commit of its edit or removal as the report says, and "the plugin's text" as the value this setup would have written, never its content;
  - `ask`: an instruction to settle, asked on its own at step 5; the answer writes as `update` (the merge or the plugin's version), `add` (put back), `remove`, or nothing (the project's version, which goes under **Kept**).

  Every line number is the file's as it stands: apply the entries from the bottom of the file up, so that no write moves the lines of another.
- **`Language of produced documents`**: a present line keeps its value, and its question is not asked. A missing one goes after the block's last line, before `Setup version` and the first section.
- **`Setup version`**: when this plan holds another of the plugin's changes or an `ask` entry, or the line is missing, plan the line `Setup version: <setupVersion>` in place of the present one, or as the block's last line, before its sections. The line is one of the plugin's changes, so it moves only with their yes, and only once every `ask` entry has its answer: an edit left unsettled would otherwise pass for kept at the next rerun. With no `setupVersion` from the script, plan nothing for it: the line keeps its value, and the report says why: the plugin's commit is not on GitHub, a checkout's unpushed `HEAD`, or could not be read.
