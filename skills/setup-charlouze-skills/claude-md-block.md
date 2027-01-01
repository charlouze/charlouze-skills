# The plugin block

The plugin's instructions live in the plugin block, in the instructions file, the one the classification script reads (step 4). The plugin owns the block; the human may still edit its instructions, and an edited instruction holds until the human settles it.

## The block

The classification script reads this heading and the first code fence under it, in every version of the plugin: rename neither, and keep the block in that fence.

```markdown
## charlouze-skills

Language of produced documents: <language>

Code review: whenever you run `code-review`, whoever asked for it, give its Standards axis the ADRs and the glossaries of the contexts the diff touches among its sources, and this text in its prompt, as it stands: "Names: list every name the diff introduces or renames, then hold each one, one by one, against the `_Code_:` and `_Avoid_` lines of the glossaries of the contexts it touches. A shortened name fails when what remains is, or reads as, another term of the glossary or of the code. Report only the names that fail." Then, unless the instruction or skill that runs the review asks for it without grids, also call the Skill tool with `grid-review` on the same fixed point, and report its `## Grids` section beside `## Standards` and `## Spec`.

Wayfinder: whenever you run `/wayfinder`, also follow `docs/agents/wayfinder.md`.

Change spec: whenever you run `/to-spec`, also follow `docs/agents/change-spec.md`.

Git history: before you commit, rebase or push, follow `docs/agents/git-history.md`. A pull request ready for review is neither rewritten nor added to until you make it a draft again; an approved one is merged as it stands.

Delivery: whenever you run `/implement-spec`, or `/implement` with two or more ticket references, a ticket labelled `lot`, or a single ticket whose comments link the branch of its stopped or taken-out work, also follow `docs/agents/delivery.md`.

Agent check: whenever `/implement` works outside a run (a single ticket that `Delivery` does not name, a lot with one open sub-ticket, a description), also follow `docs/agents/agent-check.md`.

Slicing: whenever you run `/to-tickets` on a change spec, also follow `docs/agents/slicing.md`.

Triage: whenever you run `/triage`, however the request is worded, also follow `docs/agents/autonomous-triage.md`.

Roadmap: whenever you run `/roadmap` or `/triage`, or write in the issue labelled `roadmap`, also follow `docs/agents/roadmap.md`.

Domain docs in change specs: during any grilling, whichever skill runs it, also follow `docs/agents/domain-docs.md`.

Question rounds: before you put questions to the human in rounds, whichever skill asks them (a grilling, `/adopt-context`'s series, `/roadmap`), also follow `docs/agents/question-rounds.md`.

Models: the model and effort of the subagent roles declared in `docs/agents/models.md` follow `docs/agents/subagent-models.md`. Every other subagent keeps the session's model and effort.

Commands: write each skill or plugin command you give the human in the form of the harness you run in. The plugin's texts give Claude Code's form (`/guided-review <PR>`, `claude plugin install …`, `/reload-plugins`): translate it when you run in another harness. `gh` and `git` commands stay as they are.

Setup version: <commit>
```

The block holds **lines** only. A line is known by its label, the text before its colon, which stays in English in every project. An instruction that completes a skill with a long text lives in a file of `docs/agents/`, and its line says when to read it ([ADR 0011](../../docs/adr/0011-bloc-du-plugin-ne-porte-que-des-lignes.md)).

A project's block may still hold **sections** after its last line, those an older version of the setup wrote or the human's own: a `###` heading and everything under it, up to the next heading of level 3 or less outside a code fence, known by its heading. The classification script still reads them, so that a rerun removes those the plugin carried.

Two lines carry a value this setup fills in:

- **`Language of produced documents`** is the language of the documents the agents produce in this project, for this plugin's skills and Matt's alike. `<language>` is the human's answer, which may come with the command; offer English as the default.
- **`Setup version`** is the plugin commit whose instructions the last setup wrote, in full, from the classification script's `setupVersion`. It is no instruction: only this setup writes it, and it stays the block's last line, before any section. A rerun compares each instruction with the plugin's text at that commit to tell an untouched instruction from an edit ([ADR 0009](../../docs/adr/0009-mise-en-place-met-a-jour-ses-consignes.md)).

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
- **`Language of produced documents`**: a present line keeps its value, and its question is not asked. A missing one goes after the block's last line, before `Setup version` and any section.
- **`Setup version`**: when this plan holds another of the plugin's changes or an `ask` entry, or the line is missing, plan the line `Setup version: <setupVersion>` in place of the present one, or as the block's last line, before any section. The line is one of the plugin's changes, so it moves only with their yes, and only once every `ask` entry has its answer: an edit left unsettled would otherwise pass for kept at the next rerun. With no `setupVersion` from the script, plan nothing for it: the line keeps its value, and the report says why: the plugin's commit is not on GitHub, a checkout's unpushed `HEAD`, or could not be read.
