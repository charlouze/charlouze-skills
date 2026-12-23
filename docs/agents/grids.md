# Grids

The grids `grid-review` applies in this project, one per `##` section. Change any of them to fit the project. A grid whose skill is not installed is reported missing, and the others still run.

## DDD strategic

- **Skill**: `domain-driven-design`
- **Hook points**: spec, design, review
- **Zone**: all code
- **Excluded lines**:
  - 3 (aggregates), 4 (behaviour), 5 (events): this repo has no domain objects, only documents and scripts.
  - 6 (translation), 7 (core subdomain) at review: the context map settles them, at spec and design.
- **Condition**:
  - At spec: the draft creates or moves a context, or touches a glossary or the context map.
- **Focus**:
  - At spec: on the context map and the glossaries as the draft leaves them, check that every borrowed term has its relationship on the map and every relationship a borrowed term behind it, and that one or two contexts at most are `core`.
  - At review: hold every name the diff introduces or renames against the `_Code_:` lines of its context's glossary, found by the layout of `docs/agents/domain.md`.

## Clean architecture

- **Skill**: `clean-architecture`
- **Hook points**: design, review
- **Zone**: `**/*.sh`, `**/*.bats`, `**/*.bash`, `scripts/fake-gh/gh`

## Software design philosophy

- **Skill**: `software-design-philosophy`
- **Hook points**: design, review
- **Zone**: `**/*.sh`, `**/*.bats`, `**/*.bash`, `scripts/fake-gh/gh`
- **Focus**:
  - Word every remark in the vocabulary of `codebase-design`: module, interface, implementation, depth, seam, adapter, leverage, locality.

## Clean code

- **Skill**: `clean-code`
- **Hook points**: review
- **Zone**: `**/*.sh`, `**/*.bats`, `**/*.bash`, `scripts/fake-gh/gh`

## Writing for agents

- **Skill**: `writing-for-agents`
- **Hook points**: review
- **Zone**: `skills/**/*.md`, `docs/agents/*.md`, `AGENTS.md`
- **Focus**:
  - This skill has no diagnostic: the checks below stand in for its lines. Give no score, and judge only what the diff adds or changes.
  - The setup's templates in `skills/setup-charlouze-skills/` and their installed copies, in `docs/agents/` and in the `## charlouze-skills` block of `AGENTS.md`, are one text: judge the template, and never report the copy as a duplication.
  - Load: does each line added to an always-loaded text (a line of `AGENTS.md` or of the plugin block, the description of a skill the model may invoke) have to be there on every turn, in as few words?
  - Pointers: does each pointer or description name its material and give one trigger per branch, with no synonym and nothing the body already says?
  - Hierarchy: does every branch need what the diff adds inline? What only some branches need goes behind a pointer.
  - Completion: does each step end on a criterion the agent can check, and that covers every item?
  - Single source: does the diff restate a meaning another text holds, or a lookup the environment gives cheaply?
  - Positive wording: is each prohibition a guardrail that has no positive wording, with the wanted behaviour beside it?
  - No-ops: which sentences would the model obey anyway? Report them as suspicions, never as deletions to make.
