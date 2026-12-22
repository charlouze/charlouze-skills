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

Models: the model and effort of two subagent roles, declared in `docs/agents/models.md`, one line per role, `- <role>: <value>`; launch each subagent of a role with a fresh context, never forked from this conversation, with that role's model and effort. The roles, a closed list: `Grid review`, each grid subagent that `grid-review` launches, at every hook point; `Run exploration`, the optional exploration subagent of `/implement-spec`, launched with a subagent type that can write files, since it saves its notes. A role is added when a skill reads it, not before. A value is `session`, or one or more model names in order of preference, optionally followed by an effort (`low`, `medium`, `high`, `xhigh` or `max`), all separated by commas: `sonnet, gpt-5.5-mini, low`. One of these words is always an effort, since no model bears that name, and it comes last: `sonnet, low` is one model and its effort. A model name is written as a harness knows it; an alias, such as `sonnet`, `opus`, `haiku` or `fable`, follows its model's latest version. Whoever launches the subagent takes the first model of the list that its harness lists for a subagent launch, without counting on a refusal; when it lists none of them, or lists no models, the subagent runs on the session's model. The effort applies to the model taken, when the harness lets a launch set it; a model without an effort keeps the session's effort. A missing file, a missing role or `session` leave the subagent the session's model and effort. An unreadable line, with an unknown role, no model name, or a word after the effort, counts as missing; an unknown model name does not make a line unreadable, it is only never taken. Whoever reads the file says in one line of its final report each unreadable line, quoted, and in one line each role whose subagent did not run on the first model of its list, with the model that ran: `grid-review` at the end of its report, `/implement-spec` in its end-of-run report. Every other subagent, implementers, `code-review`'s axes and `/rework-stack`'s included, keeps the session's model and effort.

Commands: write each skill or plugin command you give the human in the form of the harness you run in. The plugin's texts give Claude Code's form (`/guided-review <PR>`, `claude plugin install …`, `/reload-plugins`): translate it when you run in another harness. `gh` and `git` commands stay as they are.

Setup version: <commit>

### Slicing with `to-tickets`

When you run `/to-tickets` on a change spec, keep its issue template and add the following.

- **Blocks.** The change spec's `Spec delta` holds the blocks (`D1`, `D2`…): the exact text to write in a context's functional spec, its glossary or the context map. Each ticket names, in *What to build*, the blocks it transcribes ("Transcribes D2 and D5", in the documents language). Each block goes to exactly one ticket. The template's rule against file paths spares block numbers: name them. Show each ticket's blocks in the breakdown you present.
- **Slicing rule.** Each ticket, merged alone after its blockers, leaves no user facing a half-delivered behaviour, and every user story of the change spec is delivered by at least one ticket. When the change spec cannot be sliced so without a flag it does not declare, say so and stop, publishing nothing: the change spec must be revised first.
- **A context without a functional spec**, new or existing: the ticket that transcribes the blocks opening its `SPEC.md` comes first in that context, as a blocker of every other ticket that touches it.
- **Each flag the change spec declares**: its gated tickets are those that deliver a part it gates. The first gated ticket, a blocker of every other gated ticket, transcribes the block that adds the gating sentence. The lift ticket removes the flag from the code, keeping the gated behaviour on, transcribes the block that removes the gating sentence, and is blocked by every gated ticket. When the flag outlives the change spec, lifted on a condition, the lift ticket states that condition too and stays open until it holds.
- **Publishing.** Create the label `context:<context>` for each context the change spec touches, when it is missing. For each context the change spec marks as existing, not adopted, also open an issue titled "Adopt <context>" in the documents language, labelled with the `needs-triage` role's label and `context:<context>`, saying that its functional spec describes only what this change touches, and to run `/adopt-context` to describe the rest.

### Autonomous triage with `triage`

When you run `/triage`, however the request is worded, triage on your own, without waiting for the human. This replaces what `/triage` leaves to the human: picking from the buckets, deciding after your recommendation, settling a conflict or an unusual transition of states, and being grilled on a request that needs fleshing out. Its quick state override ("move #42 to ready-for-agent") still applies as it stands. The states and categories below are triage roles, whose labels `docs/agents/triage-labels.md` gives.

- **Which tickets.** The tickets the human names. Without any, every ticket in the three buckets `/triage` shows as needing attention: the unlabelled tickets, those in `needs-triage`, and those in `needs-info` with a reply since the last triage notes.
- **What holds.** For each ticket, `/triage`'s checks: gather its context, search for an existing implementation by domain concept, read `.out-of-scope/`, and verify the claim (reproduce the bug, run the relevant tests). Then apply the outcome as `/triage` does, within the rules below.
- **Decide on what is written.** A state rests only on written sources: the ticket and its comments, the code, a functional spec, a glossary, an ADR, `.out-of-scope/`. When deciding would take a preference of the human's written in none of them, the ticket goes to `needs-info`. These cases go there in any event:
  - a bug you cannot reproduce, or whose report lacks the details to try;
  - a gap, a behaviour of the code that no functional spec describes: ask whether it is wanted, and leave it without a category, as the `Drift` section of `docs/agents/triage-labels.md` says;
  - written sources that contradict each other;
  - a conflict of state roles, or a transition `/triage` would flag as unusual: ask what `/triage` would have asked.

  A ticket that would have needed grilling goes to `needs-info` too, and the questions of the grilling become those of its notes.
- **`needs-info` notes.** `/triage`'s template, its questions specific and addressed to the human, without mentioning anyone: the author of a drift issue is often the agent itself, and triaging every bucket would otherwise send a notification per ticket.
- **`wontfix`** only for a ticket already implemented, pointing at where, or one that matches an existing entry of `.out-of-scope/`. A new rejection is a product decision: `needs-info`, asking whether to reject it.
- **Beyond a ticket.** A ticket that needs a change spec, as the `Launch` clause of ``Stacked delivery with `implement` `` in `docs/agents/stacked-delivery.md` defines it, goes to `ready-for-human`. Its comment says why, and points at the flow: `/grill-with-docs`, or `/wayfinder` when the change does not fit in one session, then `/to-spec`; say which of the two seems to fit. A violation stays a ticket for the agent.
- **Every ticket leaves decided**: with one category and a decided state, or in `needs-info`; none stays in `needs-triage`.
- **Your writes** are labels, comments and closed issues, on the issue tracker only: the repository stays as it is, with no block, functional spec, glossary, context map, ADR or `.out-of-scope/` entry.
- **Report.** Each triaged ticket gets its comment, opening with `/triage`'s disclaimer. End the session with one table: ticket, category, state, and the reason in one line, the `needs-info` tickets first.

### Domain docs through the change spec

The domain docs a grilling settles, the terms of the glossaries, functional specs and context map, and the ADRs, are born in a change spec only. This section completes the `Change spec` instructions and ``Slicing with `to-tickets` ``, which stay as they are: the whole format of a change spec, and of its slicing, is theirs and this section's together.

- **During a grilling**, whichever skill runs it (`/grill-with-docs`, a grilling ticket of `/wayfinder`), `domain-modeling` still challenges the terms, discusses scenarios and offers ADRs on its three criteria. What it settles stays in the conversation: this replaces its step that updates the glossary inline: the grilling leaves the repository as it found it, with no `GLOSSARY.md`, `GLOSSARY-MAP.md`, `SPEC.md` or ADR written.
- **At the end of a grilling**, list the terms and the ADRs it settled, and recall that only `/to-spec` writes them. A grilling ticket of `/wayfinder` carries this list in the comment that resolves it, where `/to-spec` rereads it, even in another session. After any other grilling, `/grill-with-docs` first among them, the list stays in the conversation, where `/to-spec` takes it up.
- **`/to-spec`** turns the settled terms into blocks of the `Spec delta`, on the glossary of their context, as the `Change spec` instructions say. It adds an `ADRs` section, right after `Spec delta`: for each new ADR, its title and its full text in the format of `domain-modeling`, without a number; for each amended ADR, its number, its file, and the exact change of its text in a `diff` fence, like a block. With no ADR, the section says `none`, and why.
- **Review.** At the `Review` step of the `Change spec` instructions, show the `ADRs` section in full right after the blocks. The change spec is published only once the human has accepted its ADRs.
- **`/to-tickets`** gives each ADR, new or amended, to exactly one ticket: the first whose code applies the decision, or the first of the slicing when no code applies it. The ticket names it in *What to build* ("Writes the ADR “…”", "Amends ADR 0004", in the documents language), and the breakdown you present shows each ticket's ADRs beside its blocks.
- **The ticket** writes the ADR in its layer, as the `ADRs` section gives it. A new ADR takes the number after the last ADR of its layer's base. At the rebase step of the `Layer cycle` of `docs/agents/stacked-delivery.md`, when a layer pushed meanwhile took that number, renumber the ADR, and every mention of its number in the layer.
- **Outside a change spec**, nothing changes: an adoption writes in its pull request the ADRs the human accepted, and a layer's point of attention comes with an ADR proposal when it meets the criteria of one.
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
- **`Setup version`** is the plugin commit whose instructions the last setup wrote, in full, from the classification script's `setupVersion`. It is no instruction: only this setup writes it, and it stays the block's last line, before its sections. A rerun compares each instruction with the plugin's text at that commit to tell an untouched instruction from an edit ([ADR 0009](../../docs/adr/0009-mise-en-place-met-a-jour-ses-consignes.md)).
- **`Models`** gives the model and effort of the grid and exploration subagents, from the project's declaration, which [models-file.md](models-file.md) plans. It is the only source of the reading rule, so that the plugin keeps it up to date in every project, and it completes `/implement-spec`'s exploration step without replacing it.
- **`Commands`** has every command of a skill or a plugin given to the human, by the plugin's skills and Matt's alike, written in the form of the harness the agent runs in. The plugin writes Claude Code's form, since the agent that runs in another harness knows its form, and a command translated wrong shows at once. The install commands alone, of this setup's report and the README, also give Codex's form: the agent could not guess the names of the marketplaces under Codex.
- **``Slicing with `to-tickets` ``** completes `/to-tickets` for a change spec written by the `Change spec` instructions.
- **``Autonomous triage with `triage` ``** has `/triage` triage on its own, the tickets of its buckets or those named, without waiting for the human or grilling them: it decides a state only on what is written, sends to `needs-info` whatever needs a preference of the human's, and writes nothing but labels, comments and closed issues.
- **`Domain docs through the change spec`** keeps the domain docs a grilling settles for the change spec: `domain-modeling` writes none of them while grilling, `/to-spec` gives the blocks and an `ADRs` section the human reviews right after the blocks, and `/to-tickets` gives each ADR to one ticket, which writes and numbers it in its layer. It completes the `Change spec` instructions and ``Slicing with `to-tickets` `` without rewriting them.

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
