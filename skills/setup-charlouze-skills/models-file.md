# The models file

`docs/agents/models.md` declares the model and effort of the project's subagents that have a role. `docs/agents/subagent-models.md` names the roles, the values and what a missing line means, and every reader follows it. The file holds the settings only, so that the rule stays in that file, which the plugin keeps up to date: a copied list of roles or values would age in a file this setup keeps as it is.

## The file

```markdown
# Models

The model and effort of the project's subagents, one line per role. The roles, the values and what a missing line means are in `docs/agents/subagent-models.md`.

- Implementer: <implementer value>
- Review: <review value>
- Grid review: <grid review value>
- Run exploration: <run exploration value>
```

## The proposed values

| Role | Proposed value | Why |
|---|---|---|
| `Implementer` | `sonnet` | writing a ticket that is already framed does not need the strongest model, and its reviewers have their own |
| `Review` | `opus` | the reviewers catch what the writing missed, whatever model wrote it and whatever the session's |
| `Grid review` | `opus` | in [the spike of #106](https://github.com/charlouze/charlouze-skills/issues/106#issuecomment-6714849067), `sonnet` missed a defect that `opus` had found, a term made ambiguous; lower it only when a new spike shows a lower setting finding the same defects |
| `Run exploration` | `sonnet` | reading the code and the documentation for the tickets of `/implement-spec` does not need the session's model |

## Planning the change

- **No `docs/agents/models.md`**: plan it with the file above and the proposed values, so the human can amend them before the yes.
- **The file exists**: its lines are the human's, whatever they hold. Leave each one as it is.
  - Plan the addition of a line, with its proposed value, for each role that no line names. An unreadable line still names its role: add no second one.
  - When one of the values present differs from the proposed one, list its path under **Kept**, with the proposed values as the value this setup would have written.
  - List under **Left to you** each of its lines that `docs/agents/subagent-models.md` makes unreadable, quoted, with what makes it so: an unknown role, no model name, or a word after the effort. An unknown model name does not make a line unreadable.
