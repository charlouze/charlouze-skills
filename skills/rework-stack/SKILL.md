---
name: rework-stack
description: Rework a stack of PRs after a review pass: answer every pending review thread, review body and PR comment, correct each layer by added commits without rewriting history, push the layers one at a time from the bottom up, and request the review again.
argument-hint: "[a PR of the stack]"
disable-model-invocation: true
---

# Rework stack

A **stack** is a sequence of PRs, each based on the one below, reviewed one by one and merged together; each PR is a **layer**, and a single PR is a stack of one layer. The human runs the **rework** once they have finished a review pass. It reads the stack's pending elements on GitHub, triages each one to the layer where its answer belongs, works those layers in parallel, pushes them one at a time from the bottom up, and answers every element. The pushed history stays as it is: the rework adds commits and merges, and pushes without force. The only merge it makes into a layer is its parent's, once this rework has pushed the parent; the trunk stays out of the stack, for the finalization to absorb. The rework leaves every thread unresolved: the human judges the answers and resolves the threads. Feedback given in the terminal is ordinary work, outside the rework.

Read the project's git history policy, `docs/agents/git-history.md`, before starting: every commit of the rework follows its "During the review" rules.

Run `git`, `gh` and the script as your instructions say, through the identity wrapper they give, if any: the script has no identity of its own. Write answers, PR bodies and commit messages in the project's documents language.

## The script

`bash <this skill's directory>/scripts/rework-stack.sh`, whose header gives its commands, outputs and codes. It is the only way the rework reads the stack's exchanges and posts its answers and back-references, since it alone holds the rule of what is pending, and marks what it posts with the agent's mark.

- `pending <PR>`: the stack, bottom to top, each layer with its past `reviewers` and either the reason it is `skipped` (`approved`, `draft`, `above draft`) or its `pending` elements.
- `reply <element> <body>`: answers an element where it was posted.
- `comment <PR> <body>`: posts a comment of the agent's on a PR.

**The agent's mark.** A message of the agent's is one that starts with `🤖`, whatever identity posts it: the script recognizes the agent's messages by this mark alone, never by their author. It adds the mark to what it posts. Start with it everything else you post on the stack, the points of attention included: an unmarked message of yours reads as the human's, and its thread as pending.

**An element** is what `pending` lists: an unresolved review thread, a review body or a PR comment, whose last message is not the agent's. **A task** is what the triage gives a layer to do for one element. **The main repository** is the checkout the worktrees hang from. **The agent check** is the pass `docs/agents/agent-check.md` describes; in a project without that file, the rework has none, and what is said of it below does not apply.

**An answer names its element.** A review body or a PR comment stops being pending only once `reply` has answered it, by a PR comment that opens with its link; any other comment of the agent's, a `comment` included, answers nothing. A rework stopped halfway through its answers thus leaves pending exactly what it had not answered yet.

## Steps

### 1. Prepare the main repository

Read `docs/agents/run.md`: its `## Reserved zones` lists, one glob per line from the repo root, the paths only the main repository touches. When it declares any, you need the main repository from now on: once its changes are set aside, fast-forward its branch to its upstream (`git merge --ff-only`), and leave it as it is when it cannot be. Otherwise, you need it only when something in the rework requires it.

- **Note.** The first time you need the main repository, note its branch, or its commit when no branch is checked out. Note also any stash already named exactly `rework-stack #<PR>`: an interrupted session left it there. Leave it as it is, and tell the human about it.
- **Set aside.** Each time you are about to use it, or to have a subagent use it, and once more before the return, look for changes in it. When there are any, set them aside without asking, untracked files included, and say so: `git stash push --include-untracked -m "rework-stack #<PR>"`. Note the stash's commit, the first in `git stash list --format='%H %gs'` whose message, after `On <branch>: `, is exactly that name, and find the stash again by that commit, never by its position: the worktrees share one list of stashes.
- **Return.** At the end, an early stop included, switch back to what you noted, then apply the stashes you set aside, from the oldest to the newest, each by its commit (`git stash apply <commit>`), with `git add --all` after each one so that the next can touch the same files. Once they have all had their turn, unstage everything (`git reset`), then drop each one that applied, looking up its current `stash@{n}` from its commit just before each drop.
- **A return in conflict.** When a stash does not apply cleanly, undo it before the next one: `git reset --hard`, delete the files still untracked among those it put back (`git stash show --only-untracked --name-only <commit>`), then apply again those that had applied, as **Return** says. Keep the stash, and give the human its name and its commit.

Done when `run.md` declares no reserved zone, or what **Note** asks is noted and the main repository's changes, if any, are set aside.

### 2. Read the stack

`git fetch`, then run `pending` from the PR the human names, else the PR of the current branch. Save its output to a file outside the repo; the steps below read it.

- **Code 3**, the stack forks: name the two PRs, ask the human which one belongs to the stack, and stop: `pending` reads only a stack that does not fork.
- **No layer has a pending element**: say so, name the skipped layers, and stop.

Done when you hold `pending`'s output, with at least one element.

### 3. Triage

Launch one subagent with a fresh context, never forked from this conversation, with [triage.md](triage.md) as its brief and the path of `pending`'s output. It returns the **plan**, one line per element: its id, its link, the commented layer, the target layer, the faulty commit if any, and its task in one line. Keep the plan alone: leave the threads and diffs to the subagents.

Check that every element of `pending` appears in the plan exactly once, and that each target layer is the commented layer or one below it.

Then classify each target layer: it is **reserved** when a path of its diff against its base (`git diff --name-only origin/<base>...origin/<head>`), or a path its tasks name, matches a reserved glob.

Then find the **adoption layers**. A layer is one when open drift issues cite it, and by these issues alone: issues that follow the *Drift* section of `docs/agents/triage-labels.md`. For each target layer, search `gh issue list --state open --search '"<PR URL>" in:body' --limit 200 --json number,title,url,body`, and keep the issues whose body links that PR and names the functional spec section it targets; an "Audit <part>" issue targets no section and is not one. Note each adoption layer's drift issues: number, link, title and targeted section.

Done when every element has its line, every target layer its class, and every adoption layer its drift issues.

### 4. Work the layers

Track each layer's state from here to the end: **pushed** (with its new head), **failed** (with its reason), or **unchanged**.

For each layer with tasks, all at once, launch one subagent with a fresh context, never forked from this conversation, with [layer-work.md](layer-work.md) as its brief, and give it: the layer (PR number and URL, head and base branches, whether it is approved), its lines of the plan, the path of `pending`'s output, the reserved globs, for an adoption layer its drift issues, and its working place:

- **A layer that is not reserved**: a worktree of its own, outside the main repository's working tree, on a local branch `rework/<head>` made from `origin/<head>`, the layer as it is pushed.
- **A reserved layer**: the main repository, on the same `rework/<head>` branch, one reserved layer at a time.

A subagent that hands back because it must touch a reserved zone has committed its work: remove its worktree, and resume the layer in the main repository on the same branch, as a reserved layer.

**The agent check's turns.** A subagent that hands back asking for an agent check turn waits for it: give these turns as the `Taking turns` section of `docs/agents/agent-check.md` says (read that section alone), here and in step 5. A reserved layer holds the main repository from its subagent's launch to its report: its own agent check turn comes before any that needs the main repository. After a turn there, switch the main repository back to where it was.

**The way to run the product.** When a subagent reports one it found because the project says nothing of it, give it to each subagent you launch or resume afterwards. No layer writes it down: the recap proposes it.

Each subagent reports, for each task, its response, its commit if any and the text of its answer; the back-references; the points of attention, the evidence and the manual checks of its added commits; for an adoption layer, the drift effects of its tasks; or its failure and the reason. In both cases, it also reports the way to run the product, if it had to find it, and the defects foreign to its layer that its agent check found. Keep each subagent at hand: step 5 may resume it, with its context.

Done when every layer with tasks has its subagent's report.

### 5. Push, one layer at a time, bottom up

Settle the layers from the bottom up. A layer's turn comes once the layer below it is settled, and, when it has tasks, once its subagent has reported. Its parent **moved** when it was pushed by this rework.

- **A layer with tasks whose subagent succeeded.** In its working place, on `rework/<head>`, when its parent moved, merge it: `git fetch`, then `git merge origin/<parent head>`, a propagation merge. Run the project's tests. On a conflict or a red test, resume the layer's subagent with its context to resolve it, rerun the tests, then, after a conflict, the review, and, in both cases, the agent check of the points the conflict or the fix touches; these count toward its three attempts. Then `git push origin rework/<head>:<head>`, without force, and check that `git ls-remote origin refs/heads/<head>` gives your local tip. The layer is pushed: remove its worktree (in the main repository, switch back to what **Note** of step 1 had you note instead), then its local branch. A refused push, when the branch moved on GitHub during the rework, makes the layer failed.
- **A layer with tasks whose subagent added no commit**, having only answers to post, is pushed nothing: remove its worktree (in the main repository, switch back to what **Note** of step 1 had you note instead), then its local branch, which has no commit of its own. It then settles as a layer without tasks, below.
- **A failed layer.** Its work stays on its local branch `rework/<head>`; remove its worktree, or, in the main repository, switch back to what **Note** of step 1 had you note.
- **A layer without tasks whose parent moved**, approved or not: check it locally. In a temporary worktree, on `rework/<head>` made from `origin/<head>`, merge its parent and run the project's tests, pushing nothing. Green: the layer is unchanged; remove the worktree and its branch. Red: the layer gets a task, "make the layer green on its parent", answering no element; work it as in step 4, in that worktree, then take its turn as a layer with tasks.
- **A layer whose parent did not move**, unchanged or failed, merges nothing; without tasks, it stays unchanged.

A failed layer does not hold back the layers above it.

Done when every layer is pushed, failed or unchanged.

### 6. Answer

1. Run `pending` again. Each element it gives that the plan lacks arrived during the rework: note it, with its layer and kind.
2. Answer every element of the plan once, by `reply`, from the bottom layer up:
   - a task of a layer whose subagent succeeded, pushed or unchanged: the answer its subagent wrote;
   - a task of a failed layer: "failed, nothing pushed", with the reason and the local branch `rework/<head>`.
3. For each task of a pushed layer whose element sits on another layer, post on the target layer `comment <PR> <back-reference>`: the back-reference its subagent wrote, linking the element and the commit.
4. For each pushed adoption layer, apply the **drift effects** its subagent reported, through `gh`: edit each issue to update with its new body (`gh issue edit <n> --body-file`), close each issue with no drift left with a comment giving the reason and the commit (`gh issue close <n> --comment`), and create each new drift issue with its title, body and labels (`gh issue create`). Then update the section of its PR body that lists its drift issues, creating it when missing, titled in the documents language, so that it lists exactly its drift issues, by kind: the new ones join it, and each closed one stays, struck through and marked closed, its closing comment giving the reason. Keep the section's other text as it is, such as its reminder that closing the PR unmerged means closing the issues it lists, and the rest of the body too.
5. For each pushed layer, post its **points of attention** as the **Points of attention** clause of `docs/agents/layer.md` posts them (read that clause and its sub-items: the rest is another flow's; in a project without that file, read the same clause of `docs/agents/stacked-delivery.md`), at its new head; those it puts in the body go in a section titled in the documents language and naming this rework. Add its **evidence**, if any, to the body's *Evidence* section, and its **manual checks**, if any, to the body's section that holds them, as checkboxes, `- [ ] <text>`, one per check, on a single line that ends with the check's reason when it has one. Mark each addition as coming from this rework, and create a section only when it is missing and you have something to put in it, the manual checks' titled in the documents language. Keep the rest of the body as it is.
6. For each pushed layer, with your own GitHub identity, request the review again (`gh pr edit <n> --add-reviewer <logins>`) from the authors of the elements its tasks answered and from its past `reviewers`, less the agent and the PR's author. Without one, request nothing: GitHub refuses to request a review from the PR's author, who is then the human.
7. Open an issue for each defect foreign to its layer that a subagent's agent check found, a failed layer's included, as the *Drift* section of `docs/agents/triage-labels.md` says.

Done when every element of the plan has its answer's link, every back-reference its link, every foreign defect its issue's link, every drift effect of a pushed adoption layer its issue's link, and every pushed layer its points of attention, body additions and review request.

### 7. Restore the main repository

When you used the main repository, or set changes aside in it, bring it back as **Return** of step 1 says, its last look for changes included.

Done when the main repository is back on what you noted, and each stash you set aside is put back and dropped, or kept because of a conflict.

### 8. Recap

End on this recap, in your final message only, with no report comment on GitHub:

- each pushed layer, with its PR;
- the elements by response (correction, new change, answer only, disagreement, question), with their links;
- the questions and disagreements now waiting for the human, with their links;
- for each pushed adoption layer, its drift issues updated, closed and opened, counted, with their links; the drift effects not applied, a failed `gh` call's or those of a layer not pushed, with their layer;
- the layers that lost their approval;
- the layers checked locally, and those whose check failed;
- each failed layer, with its reason and its local branch;
- the layers skipped as draft or above a draft;
- the issues opened for the defects foreign to their layer, with their links;
- the way to run the product, when a subagent had to find it: the text you propose to add to the project's `AGENTS.md`, for the human to decide;
- the elements that arrived during the rework, which wait for the next one;
- when the review was not requested again, why;
- what became of the changes set aside in the main repository: put back, or the name and commit of each stash kept; and any stash an interrupted session left.

Done when each item above is given, or "nothing" for an empty one.
