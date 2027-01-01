# The whole-file instructions

Some instructions are a whole file of `docs/agents/`, whose plugin text is the file of this skill of the same name:

- `docs/agents/wayfinder.md`, [wayfinder.md](wayfinder.md): what completes `/wayfinder`, the ticket the map has for each change spec it leads to. The block's `Wayfinder` line points at it.
- `docs/agents/change-spec.md`, [change-spec.md](change-spec.md): the instructions that complete `/to-spec`, its start from a planned change spec of a `/wayfinder` map, the `Contexts`, `Spec delta`, `ADRs` and `Risks` sections of a change spec, its `Validated choices` subsection, its flag by exception, the grids it goes through and the human's review of its blocks, its ADRs and its design choices before publishing. The block's `Change spec` line points `/to-spec` at it.
- `docs/agents/git-history.md`, [git-history.md](git-history.md): the project's git history policy. The block's `Git history` line points at it.
- `docs/agents/delivery.md`, [delivery.md](delivery.md): the delivery of a run in a single pull request, by `/implement-spec` or by `/implement` given two or more tickets or a lot, as its orchestrator runs it. The block's `Delivery` line points at it.
- `docs/agents/ticket-work.md`, [ticket-work.md](ticket-work.md): what whoever writes the code of a run's ticket does, from its cycle to the pull request's body and its points of attention. No line of the block points at it: the orchestrator gives it to its subagents, and the orchestrator itself, `/rework-pr` and `/adopt-context` read its `Points of attention` clause.
- `docs/agents/agent-check.md`, [agent-check.md](agent-check.md): the agent check, the pass where the agent runs the product with its change, apart from the human's instance, and what it writes in *Evidence* and *Manual checks*. The block's `Agent check` line points at it, and the orchestrator of a run gives it to its subagents.
- `docs/agents/slicing.md`, [slicing.md](slicing.md): what completes `/to-tickets` on a change spec, the blocks each ticket transcribes, the ADRs it writes, the validated choices it applies and the slicing rule. The block's `Slicing` line points at it.
- `docs/agents/autonomous-triage.md`, [autonomous-triage.md](autonomous-triage.md): the triage `/triage` runs on its own, without waiting for the human. The block's `Triage` line points at it.
- `docs/agents/domain-docs.md`, [domain-docs.md](domain-docs.md): what a grilling does with the domain docs it settles, born in a change spec only. The block's `Domain docs in change specs` line points at it.
- `docs/agents/question-rounds.md`, [question-rounds.md](question-rounds.md): the questions of a series put to the human in rounds, all in one form and frozen once asked, whichever skill asks them. The block's `Question rounds` line points at it.
- `docs/agents/subagent-models.md`, [subagent-models.md](subagent-models.md): the rule that reads `docs/agents/models.md`, the subagent roles, their values and the report. The block's `Models` line points at it.
- `docs/agents/design-choices.md`, [design-choices.md](design-choices.md): what a design choice is, what each one gives, what a validated choice is and the form of its correction. No line of the block points at it: `docs/agents/change-spec.md`, `docs/agents/ticket-work.md` and `/guided-review` do, and the orchestrator of a run gives it to its subagents.

## Planning the change

Each file is one instruction: plan it by the entry of the classification script (step 4) whose `file` is its path, by its `action`, as [the plugin block](claude-md-block.md#planning-the-change) plans its entries. Its plugin text is the content of its file in this skill, copied exactly; `add` creates the file with it, and `remove` deletes the file. An entry whose path is not in the list above is an instruction the plugin dropped, such as one it renamed: plan it by its action like the others. Under **Kept**, name it by its path.
