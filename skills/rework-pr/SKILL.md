---
name: rework-pr
description: Rework a PR after a review pass: answer every pending review thread, review body and PR comment, settle a conflict with the trunk, take a ticket out when the human asks, fold the corrections into the commits they target, and make the PR ready for review again.
argument-hint: "[PR]"
disable-model-invocation: true
---

# Rework PR

The human runs the **rework** once they have finished a review pass, or when the PR conflicts with its **trunk**, the branch it targets. One subagent does the triage and the work, locally; you push, answer and make the PR ready for review again, its history already final. The rework leaves every thread unresolved: the human judges the answers and resolves the threads. Feedback given in the terminal is ordinary work, outside the rework.

Read the project's git history policy, `docs/agents/git-history.md`, before starting: it says whose history it is, when to draft the PR and how to fold.

Run `git`, `gh` and the script as your instructions say, through the identity wrapper they give, if any: the script has no identity of its own. Write answers, PR bodies and commit messages in the project's documents language.

## The script

`bash <this skill's directory>/scripts/rework-pr.sh`, whose header gives its commands, outputs and codes. It is the only way the rework reads the PR's exchanges and posts its answers, since it alone holds the rule of what is pending.

- `pending <PR>`: the PR, with its `draft`, its `approval`, its past `reviewers` and its `pending` elements, none on an approved PR.
- `reply <element> <body> [<before> <after>]`: answers an element where it was posted. Given the full hashes of two commits, it ends the answer on the line that links their comparison, which the guided review reads.

**The agent's mark.** A message of the agent's is one that starts with `🤖`, whatever identity posts it. The script adds the mark to what it posts. Start with it everything else you post on the PR, the points of attention included: an unmarked message of yours reads as the human's, and its thread as pending.

**An element** is what `pending` lists: an unresolved review thread, a review body or a PR comment, whose last message is not the agent's. **The main repository** is the checkout the worktrees hang from. **The agent check** is the pass `docs/agents/agent-check.md` describes; in a project without that file, the rework has none.

**The report** is the file where the subagent writes what it did and everything left to post: `rework-pr-<PR>.md`, in the directory `git rev-parse --git-common-dir` gives, which every worktree shares. It lets a new session finish an interrupted rework, and lasts until the PR is ready again.

## Steps

### 1. Read the PR

`git fetch`, then run `pending` on the PR the human names, else the PR of the current branch. Save its output to a file outside the repo. Note `<pushed>`, the commit of `origin/<head>`. Then look for a conflict with the trunk by a trial merge, not by the state GitHub shows, which lags:

```bash
git merge-tree --write-tree --name-only --no-messages origin/<trunk> origin/<head>
```

Code 0: no conflict. Code 1: a conflict, whose files it lists. Any other code: an error; show it and stop.

Take the first case that fits:

- **The report exists**: an earlier rework was interrupted. When `origin/<head>` is at the last of its tops, or when it gives none, go on at the clean-up that ends step 4, then at step 5. When `origin/<head>` is at an earlier top, or at its `<pushed>`, go on at step 4 with the tops not pushed yet. In both cases, do only what GitHub does not show already. When `origin/<head>` is anywhere else, the branch has moved since: delete the report, and read the cases below.
- **A draft**: a run may still be at work on it, and its integration branch is not yours to rewrite. Say what you found, and ask the human whether a run is under way. On a yes, stop. On a no, go on; with neither a pending element nor a conflict, go straight to step 6.
- **A pending element or a conflict**: go on, on an approved PR too.
- **Neither, on an approved PR**: say so, give the merge command, `gh pr merge <PR> --merge`, in a `bash` block of its own, and stop.
- **Neither, otherwise**: say so and stop.

Done when you hold `pending`'s output and know whether there is a conflict.

### 2. Prepare the work

- **The working place.** Read the `## Reserved zones` of `docs/agents/run.md`, one glob per line from the repo root: the paths only the main repository touches. When a path of the PR's diff (`git diff --name-only origin/<trunk>...origin/<head>`) matches one, the whole work goes to the main repository; otherwise to a worktree of its own, outside the main repository's working tree. Either way it is done on a local branch `rework/<head>` made from `origin/<head>`. When that branch already exists, a failed rework left it: rename it, and give its new name to the subagent.
- **The main repository**, when the work needs it, here or later: read [main-repository.md](main-repository.md) before its first use, follow its **Note** then, and its **Set aside** before each use. That first time, once its changes are set aside, fast-forward its branch to its upstream (`git merge --ff-only`), and leave it as it is when it cannot be.
- **The drift issues.** Search `gh issue list --state open --search '"<PR URL>" in:body' --limit 200 --json number,title,url,body`, and keep the issues that follow the *Drift* section of `docs/agents/triage-labels.md`, link this PR and name the functional spec section they target; an "Audit <part>" issue targets none and is not kept. When some are kept, the PR is an **adoption PR**.

Done when the working place is ready, and you hold the reserved globs and the drift issues, or know that there are none.

### 3. Have the work done

Launch a single subagent, with a fresh context, never forked from this conversation, with [work.md](work.md) as its brief. Give it: the PR (number, URL, head branch and trunk, approval), `<pushed>`, the path of `pending`'s output, the conflicting files if any, the reserved globs, the drift issues, and its working place. Leave the threads and the diff to it.

It writes the report, and pushes and posts nothing. It may hand back before the end:

- **It must touch a reserved zone**, with its work committed: remove its worktree, and resume it in the main repository on the same branch, for all the rest of the work.
- **It asks for a turn for its agent check**: give it as the `Taking turns` section of `docs/agents/agent-check.md` says (read that section alone).
- **It runs short of context**, with its work committed: launch a fresh one, with the same brief and what the first handed back.
- **It fails**, writing no report: push nothing and answer nothing, so that every element stays pending. Its work stays on `rework/<head>`; remove its worktree, or, in the main repository, switch back to what **Note** had you note. Open an issue for each foreign defect it hands back, as step 5 does, then go to step 7.

Done when the report is written, and every element of `pending` appears in it exactly once.

### 4. Push

With no top in the report, nothing changed the code: only clean up, as the end of this step says.

The report gives up to three **tops**, in this order, each a commit: `<rebased>`, after the conflict; `<reduced>`, once tickets are taken out; `<corrected>`, once the corrections are folded. Each is pushed on its own, so that GitHub holds both ends of each comparison.

1. For a ticket taken out, first push its branch, as `Tickets taken out` of the report gives it (`git push origin <commit>:refs/heads/<branch>`): its work is safe before it leaves the PR.
2. Make the PR a draft, unless it is one: `gh pr ready <PR> --undo`.
3. Push each top in turn, `git push --force-with-lease=<head>:<previous> origin <top>:refs/heads/<head>`, `<previous>` being `<pushed>`, then the top pushed just before.
4. Check that `git ls-remote origin refs/heads/<head>` gives the last top.

**A refused push**: the branch moved during the rework. Push nothing more, and never force past it. The rework has failed: answer nothing, keep `rework/<head>`, which holds the work, and remove its worktree or switch the main repository back. When no top was pushed, make the PR ready again unless it was a draft at step 1; otherwise leave it a draft. Go to step 7.

**The clean-up**, once the last top is pushed: remove the worktree, or switch the main repository back, then delete the local branches the rework made. When the main repository is still on `rework/<head>` and an interrupted session took its **Note** with it, switch to the trunk's local branch, and tell the human.

Done when `origin/<head>` is the last top, and the worktree and the local branches are gone.

### 5. Update the PR, then answer

1. When tickets were taken out, follow **On GitHub** of [take-out.md](take-out.md), first of all: until then, merging the PR would close them.
2. On an adoption PR, once the work is pushed, apply the **drift effects** of the report, through `gh`: edit each issue to update with its new body (`gh issue edit <n> --body-file`), close each issue with no drift left as not planned, as the *Closing reasons* section of `docs/agents/triage-labels.md` says, with a comment saying why and giving the commit (`gh issue close <n> --reason "not planned" --comment`), and create each new drift issue with its title, body and labels (`gh issue create`). Then update the section of the PR body that lists its drift issues, creating it when missing, titled in the documents language, so that it lists exactly its drift issues, by kind: the new ones join it, and each closed one stays, struck through and marked closed. Keep the section's other text as it is.
3. Complete the PR body, keeping the rest as it is:
   - the report's **evidence** goes in *Evidence*, and its **manual checks** in the section that holds them, each an unchecked box on a single line. Mark each addition as coming from this rework; create a section only when it is missing and you have something to put in it, titled in the documents language;
   - a manual check whose behaviour the rework replaced goes;
   - an anchored point of attention left in the body follows its lines to the new top, range and permalink.
4. Post the report's **points of attention**, in a ranking of their own, as the **Points of attention** clause of `docs/agents/ticket-work.md` says (read that clause and its sub-items: the rest is another flow's), at the new top.
5. Open an issue for each foreign defect of the report, as the *Drift* section of `docs/agents/triage-labels.md` says.
6. Run `pending` again. Each element the report lacks waits for the next rework: note it for the recap. It arrived during the rework, or the approval hid it.
7. Answer every element of the report once, by `reply`, with the text the report gives. An answer that changed the code takes the two commits the report gives for it; any other takes none.

Done when every element of the report has its answer's link, and the body, the points, the issues and the tickets taken out are up to date.

### 6. Make it ready

When the PR is a draft, `gh pr ready <PR>`. Then, when something was pushed and you act under a GitHub identity of your own, request the review again (`gh pr edit <PR> --add-reviewer <logins>`) from the authors of the elements and the past `reviewers`, less the agent and the PR's author. Without such an identity, request nothing: GitHub refuses to request a review from the PR's author, who is then the human.

Then delete the report.

Done when the PR is ready for review, its review requested or the reason why not noted, and the report gone.

### 7. Recap

When you used the main repository, or set changes aside in it, first bring it back as **Return** of [main-repository.md](main-repository.md) says, its last look for changes included.

End on this recap, in your final message only, with no report comment on GitHub:

- the PR, by its link, and its state; or, when the rework failed, the reason, that its elements are still pending, and what the local branch `rework/<head>` holds;
- the conflict settled, and that the PR has to be approved again when it was approved, even if GitHub still shows the old approval;
- the elements by response (correction, new change, answer only, disagreement, question, ticket taken out), with their links;
- the questions and disagreements now waiting for the human, with their links;
- each ticket taken out, why, the link to its branch, and the command that relaunches it: `/implement-spec <change spec>`, `/implement <lot>`, or `/implement <ticket>` for a ticket of neither;
- on an adoption PR, its drift issues updated, closed and opened, with their links, and the effects not applied;
- the issues opened for foreign defects, with their links;
- the lines `docs/agents/subagent-models.md` asks for, about the subagents that the rework's subagent launched, as it gave them;
- the way to run the product, when the subagent had to find it: the text you propose to add to the project's `AGENTS.md`, for the human to decide;
- the elements that wait for the next rework, with their links;
- when the review was not requested again, why;
- what became of the changes set aside in the main repository: put back, or the name and commit of each stash kept; and any stash an interrupted session left;
- next, when the PR is ready: `/guided-review <PR>`, in a new session.

Leave out an item with nothing to say.
