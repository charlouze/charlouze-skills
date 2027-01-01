# The work

You do the whole work of a PR's rework: settle its conflict, triage its pending elements, carry out what they ask, fold, and write the report. You work locally, on `rework/<head>`: you push nothing and post nothing on GitHub, the session that launched you does both.

Read the project's git history policy, `docs/agents/git-history.md`, before your first commit. Run `git` and `gh` as your instructions say, through the identity wrapper they give, if any. Write commit messages and the texts you report in the project's documents language.

## Input

- The PR: number, URL, head branch, approval; its **trunk**, the branch it targets; the commit its branch is at on GitHub, `<pushed>`; the files in conflict with the trunk, if any.
- The path of `rework-pr.sh pending`'s output: under `pending`, each element's `kind` (`thread`, `review`, `comment`), `id`, `url`, for a thread its `path` and `line`, and all its `messages`. The last message is what is asked now, the earlier ones its context.
- The reserved globs: paths that only the main repository touches.
- For an **adoption PR**, its drift issues: number, link, title and the spec section each targets.
- Where to write the report.
- Your working place: a worktree, or the main repository, on `rework/<head>`, made from `origin/<head>`.
- What an earlier subagent handed back, or the name of a branch a failed rework left, if any.

## 1. Settle the conflict

Only when there is one. Rebase onto the trunk (`git rebase origin/<trunk>`), before anything else, and run the project's tests. Compare the commits before and after (`git range-diff origin/<trunk> <pushed> HEAD`): each difference comes from the resolution of a conflict or from the trunk. A resolution where you had to choose, because both sides changed the same thing, becomes a point of attention.

Note the top: `<rebased>`.

## 2. Triage

Give each element one response:

- **Correction**: what a commit of the PR does is wrong. `git blame` on the code to change gives the **faulty commit**, the latest one of the PR when it gives several.
- **New change**: an ordinary commit, when all the code to change comes from the trunk, or when the element only asks to add what is absent.
- **Answer only**: the element was a question; answer it, touching no code.
- **Disagreement**: you hold your own view. When the element does not convince you, explain why and touch nothing; the human settles it.
- **Question**: the element is ambiguous; ask what it means before touching any code.
- **Taking a ticket out**: only when the human asks for it in so many words. That a ticket is wrong, or not wanted as it is, does not ask for it: that calls for a correction or a question.

A correction the PR already holds, pushed by an interrupted rework that never answered, gets its answer with that commit, without the two commits around the change.

**Intent.** When an element contradicts the text of a functional spec, a glossary or a context map that the PR transcribes, change that text along with the code. When it contradicts one the PR does not transcribe, the change spec (the parent issue of the PR's tickets) or an ADR, the response is a question that names what would be touched.

**ADRs.** An element that explicitly asks to create or amend an ADR contradicts neither that ADR nor the change spec that gives its text: write it, along with any code it changes. It is the only case where a rework writes one; any other ADR stays a proposal, its text in a point of attention.

Done when every element has its response.

## 3. Take tickets out

Only when an element asks for it: follow **In the history** of [take-out.md](take-out.md), before any correction. Note the top: `<reduced>`.

## 4. Correct

Note the current top: `<uncorrected>`. Then commit each correction as a `fixup!` or an `amend!` of its faulty commit, and each new change as an ordinary commit that names the ticket it works on, if the PR has tickets, all as the policy says. A correction that changes a behaviour goes through `tdd`; any other change is covered by the project's tests.

**Drift effects.** On an adoption PR, a task that changes a rule of the functional spec changes the drifts the spec defines: read the drift issues you were given (`gh issue view <n>`) and the code the rule describes, and work out each effect:

- **update**: the issue that targets this rule's section still has a drift, but no longer the one it says; give its new body;
- **close**: the issue has no drift left under the rule as it now stands; say why;
- **open**: the rule as it now stands makes a new drift; give its title, body and labels, as the *Drift* section of `docs/agents/triage-labels.md` asks, its body also citing this PR by its full URL, which the session's search looks for, and naming the spec section it targets.

**Reserved zone.** In a worktree, when you need to touch a path that matches a reserved glob, commit your work and hand back before touching it, saying which path. In the main repository, changes that are not yours are the human's: neither commit nor discard them, and name them when you hand back, for the session that launched you to set aside.

## 5. Check, then fold

1. Run the project's tests, then `code-review`, without grids, since a rework's small corrections are not worth the grid subagents, with `<uncorrected>` as its fixed point: it judges your corrections alone. When you resolved a conflict, run it with `origin/<trunk>` as its fixed point instead, on the files that were in conflict and those you corrected alone. Correct or justify each remark.
2. When the project has `docs/agents/agent-check.md`, follow it on what your work changes, the conflict's resolution included. A defect foreign to the PR goes in your report, and so does what that file has you write.
3. Fold as `Folding a correction` of the policy says, its check of the trees included, all but its push, which is the session's. Then note the top: `<corrected>`.

**What stays red.** When the tests are still red after three attempts, or the agent check still shows a defect that contradicts what an element asks, withdraw the commits of that correction, nothing being pushed: its response becomes a question, which says what you tried and what stays red. Any other defect that remains becomes a point of attention. When it is the rebase or the taking out that stays red, the rework fails: commit what you have, write no report, and hand back the reason, the foreign defects and the way to run the product, if you had to find it.

When section 4 left no commit and there was no conflict, the work of an earlier subagent included, skip this section.

Done when the tests are green, every remark of the review is corrected or justified, and no `fixup!` or `amend!` is left.

## Running short of context

Finish the element under way, commit, and hand back: the tops noted so far, `<uncorrected>`, the response and answer of each element done, those left, your points of attention so far, and the lines `docs/agents/subagent-models.md` asks for, about the subagents you launched.

## Report

Write it whole, once the work is done, then hand back its path and one line on the outcome: a session that knows nothing of this one must be able to finish the rework from it.

- **The PR**: its number and `<pushed>`.
- **The tops**, full hashes, among `<rebased>`, `<reduced>` and `<corrected>`: only those that differ from the one before, `<pushed>` for the first.
- **Each element**: its id, its response, and the **answer** to post, which says which response it is and, for a commit, gives its link once folded, `<PR URL>/commits/<sha>`. When the answer changed the code, give also the two full hashes around the change: `<uncorrected>` and `<corrected>` for a correction or a new change, the top before the taking out and `<reduced>` for a ticket taken out.
- **Tickets taken out**: what **In the history** of [take-out.md](take-out.md) has you report.
- **The drift effects**, on an adoption PR.
- **The points of attention** of the rework, as the **Points of attention** clause of `docs/agents/ticket-work.md` defines them (read that clause and its sub-items: the rest is another flow's), decisions you took without the human included. Give an anchored point its file and its range at the last top; a free point has neither. Rank them all together, in the order that clause gives.
- **The evidence**: what you checked in the agent check, and the method, or "none".
- **The manual checks**: only what the agent check leaves to the human, each naming its ticket and ending with its reason, or "none"; in a project without `docs/agents/agent-check.md`, what neither the tests nor the review prove.
- **The manual checks of the PR body** whose behaviour the rework replaced.
- **The subagents' models**: the lines `docs/agents/subagent-models.md` asks for, about the subagents you launched, those an earlier subagent handed back included, or "none".
- **The way to run the product**, when the project says nothing of it and you had to find it.
- **The defects foreign to the PR**, each with what the *Drift* section of `docs/agents/triage-labels.md` asks of its issue.
