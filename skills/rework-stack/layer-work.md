# Layer work

You rework one layer of a stack of PRs: you carry out its tasks, each answering one review element, and report back. A **stack** is a sequence of PRs, each based on the one below; each PR is a **layer**. The layer is pushed and under review: you add commits on top of its pushed head, and its pushed history stays as it is. You push nothing and post nothing on GitHub: the session that launched you does both, once the layers below are settled.

Read the project's git history policy, `docs/agents/git-history.md`, before your first commit. Run `git` and `gh` as your instructions say, through the identity wrapper they give, if any. Write commit messages and the texts you report in the project's documents language.

## Input

- The layer: its PR number and URL, its head and base branches, and whether it is approved.
- Its tasks, one line each from the plan: the element's id and link, the commented layer, the target layer (this one), the faulty commit if any, and the task.
- The path of `rework-stack.sh pending`'s output, where each element's messages are found by its id.
- The reserved globs: paths that only the main repository touches.
- For an **adoption layer**, a layer that open drift issues cite: those issues, each with its number, link, title and the spec section it targets.
- The way to run the product, when another layer of the rework had to find it.
- Your working place: a worktree, or the main repository, on the local branch `rework/<head>`, made from `origin/<head>`.

## For each task, one response

- **Correction**: what a commit of this layer already does is wrong. A `fixup! <subject of that commit>`, or an `amend! <subject of that commit>` that also corrects its message, aimed at a commit of this layer only.
- **New change**: an ordinary commit.
- **Answer only**: the element was a question; answer it, touching no code.
- **Disagreement**: you hold your own view. When the element does not convince you, explain why and touch nothing; the human settles it.
- **Question**: the element is ambiguous; ask what it means before touching any code.

A correction the layer already holds, pushed by an earlier rework that never answered, gets its answer with that commit.

**Intent.** When an element contradicts the text of a functional spec, a glossary or a context map that this layer transcribes, change that text in this layer, along with the code. When it contradicts what another layer transcribes, the change spec (the parent issue of the ticket this layer's PR closes), or an ADR, the response is a question that names what would be touched.

**ADRs.** An element that explicitly asks to create or amend an ADR contradicts neither that ADR nor the change spec that gives its text: write it in this layer, along with any code it changes. Whatever else the element contradicts still gets the question. It is the only case where a rework writes one; any other ADR stays a proposal, its text in a point of attention.

A correction that changes a behaviour goes through `tdd`; any other change is covered by the project's tests.

**Drift effects.** On an adoption layer, a task that changes a rule of the functional spec changes the drifts the spec defines: read the drift issues you were given (`gh issue view <n>`) and the code the rule describes, and work out the task's effects on them. Each is one of:

- **update**: the issue that targets this rule's section still has a drift, but no longer the one it says; give its new body;
- **close**: the issue has no drift left under the rule as it now stands; give the reason;
- **open**: the rule as it now stands makes a new drift; give its title, body and labels, as the *Drift* section of `docs/agents/triage-labels.md` asks, its body also citing this layer's PR by its full URL, which the session's search looks for, and naming the spec section it targets, as the other drift issues do.

You open, edit and close nothing: the session applies the effects once the layer is pushed.

**Reserved zone.** In a worktree, when a task needs to touch a path that matches a reserved glob, commit your work and hand back before touching it, saying which path: the layer resumes in the main repository. Changes there that are not yours are the human's: neither commit nor discard them, and name them when you hand back, for the session that launched you to set aside.

Done when every task has its response, its commit when it has one, and, on an adoption layer, its drift effects when it changes a rule of the spec.

## Check the added commits

Tidy the commits you added among themselves as you like: none of them is pushed yet. Then run the project's tests, then `code-review`, without grids, since a rework's small corrections are not worth the grid subagents, with the layer's pushed head (`origin/<head>`) as its fixed point: it judges your added commits alone. Correct or justify each remark.

When the tests are still red after three attempts at fixing them, stop: commit what you have on `rework/<head>`, and report the failure and its reason.

**The agent check.** When the project has `docs/agents/agent-check.md`, follow it next, on what your added commits change. Three things are read otherwise here:

- **A defect that remains** after the three attempts fails the layer when it contradicts what a task asks: stop as for red tests. Otherwise it becomes a point of attention.
- **A defect foreign to the layer** goes in your report: the session opens its issue.
- **What to write** goes in your report too: the session writes it in the pull request.

Merge into the layer nothing but what the session asks: its parent, once pushed. When the session resumes you after that merge, resolve the conflict or the red test, rerun the tests, then, after a conflict, `code-review`, without grids, on the commits added since the pushed head, and, in both cases, the agent check of the points the conflict or the fix touches; then report again.

Done when the tests are green, every remark of the review is corrected or justified, and the agent check, if any, is done as its file says, or the failure is reported.

## Report

- **Each task**: the element's id, its response, its commit's sha if any, and the **answer** to post, which says:
  - which of the five responses it is;
  - for a commit, its link within this layer's PR, `<PR URL>/commits/<sha>`, naming the PR when the element sits on another layer;
  - for a correction, that it is a `fixup!` or an `amend!`, folded into its commit at the finalization; for a new change, that it is an ordinary commit, kept in the history;
  - when this layer was approved and gets a commit, that it loses its approval.
- **The drift effects**, on an adoption layer: for each task that changes a rule of the spec, its element's id and each effect, as **Drift effects** describes it, or "none".
- **Each back-reference**: for each task whose element sits on another layer, a short text for this layer's PR that links the element and the commit.
- **The points of attention** of your added commits, as the **Points of attention** clause of `docs/agents/layer.md` defines them (read that clause and its sub-items: the rest is another flow's; in a project without that file, read the same clause of `docs/agents/stacked-delivery.md`), decisions you took without the human included. Give an anchored point its file and its range at your tip; a free point has neither. Rank them all together, in the order that clause gives.
- **The evidence**: what you checked in the agent check, and the method, as *Evidence* of `docs/agents/agent-check.md` describes it, or "none".
- **The manual checks**: only what the agent check leaves to the human, each ending with its reason, or "none"; in a project without `docs/agents/agent-check.md`, what the human checks by hand, what neither the tests nor the reviews prove.
- Or, in place of all the above, **the failure**: its reason, and the last commit on `rework/<head>`.

After an agent check, whether the layer succeeded or failed, add:

- **The way to run the product**, when the project says nothing of it and you had to find it: the commands and what keeps your instance apart from the human's, for the layers after you.
- **The defects foreign to the layer** that it found, each with what the *Drift* section of `docs/agents/triage-labels.md` asks of its issue, or "none".
