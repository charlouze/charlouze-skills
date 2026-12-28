# Stacked delivery

This file is for the orchestrator, the session that runs the stacked delivery. What whoever builds a layer does is in `docs/agents/layer.md`, which holds the clauses `Layer cycle`, `Points of attention` and `Departing from the design` cited below.

The subagents you launch for the run do not inherit this conversation. Give each one the paths its role needs, and only those, with the order to read them before anything else:

- **An implementer**: `docs/agents/layer.md`; `docs/agents/git-history.md`, to read before its first commit, which the clauses below call `Git history`; `docs/agents/agent-check.md`, to read before its agent check; and the name of the skill that runs, `/implement-spec` or `/implement`, on which the variants of `docs/agents/layer.md` depend.
- **The stack fixer**: the same, and the `Stack corrections` and `Main repository` clauses of this file, to read alone, with the stash name of the run and what you have noted of the main repository, if anything.
- **The exploration subagent**: none of these files. Its prompt says what it must hand back.

## Stacked delivery with `implement-spec`

When you run `/implement-spec`, deliver the change spec as one stack of pull requests, one layer per ticket, instead of its integration branch. This replaces its steps 3, 4, 5, 7 and 8. The rest holds: the task graph, the frontier, `tdd`, and implementer subagents in parallel in their own worktrees, each launched with a fresh context, never forked from this conversation.

- **Launch.** One change spec per run. Its tickets are its open tickets labelled with the `ready-for-agent` role's label, or those the human names. Do not assign a ticket when it starts.
- **One stack.** One native stack per change spec: no integration branch, no merger subagent, no pull request for the whole change spec.
- **Reserved tickets.** A ticket is reserved when it touches a reserved zone, a path that only the main repository touches, the checkout the worktrees hang from. `docs/agents/run.md` declares the zones as globs. At launch, classify each ticket by matching against them the paths where the modules the change spec assigns it live in the code. A reserved ticket's draft layer is finished in the main repository too.
- **Main repository.** The checkout the worktrees hang from. You need it only when something in the run requires it: a reserved ticket about to start, an agent check or a correction that needs it. A reserved zone declared in `docs/agents/run.md` is not enough. The first time, once its changes are set aside, bring its branch up to date by fast-forwarding it to its upstream (`git merge --ff-only`), and leave it as it is when it cannot be. **Return** comes just before the report, when you used it.
  - **Note.** The first time you need the main repository, note its branch, or its commit when no branch is checked out. Note also any stash already named exactly `implement-spec #<change spec>`: an interrupted session left it there. Leave it as it is, and tell the human about it.
  - **Set aside.** Each time you are about to use it, or to have a subagent use it, and once more before the return, look for changes in it. When there are any, set them aside without asking, untracked files included, and say so: `git stash push --include-untracked -m "implement-spec #<change spec>"`. Note the stash's commit, the first in `git stash list --format='%H %gs'` whose message, after `On <branch>: `, is exactly that name, and find the stash again by that commit, never by its position: the worktrees share one list of stashes.
  - **Return.** At the end, an early stop included, switch back to what you noted, then apply the stashes you set aside, from the oldest to the newest, each by its commit (`git stash apply <commit>`), with `git add --all` after each one so that the next can touch the same files. Once they have all had their turn, unstage everything (`git reset`), then drop each one that applied, looking up its current `stash@{n}` from its commit just before each drop.
  - **A return in conflict.** When a stash does not apply cleanly, undo it before the next one: `git reset --hard`, delete the files still untracked among those it put back (`git stash show --only-untracked --name-only <commit>`), then apply again those that had applied, as **Return** says. Keep the stash, and give the human its name and its commit.
- **Start.** A ticket starts once all its blockers are pushed, in its own worktree, on a branch from the top of the stack (for the first layer, `origin/main`, fetched at launch). A reserved ticket starts in the main repository instead, one at a time, holding it until its layer is pushed or its ticket stopped.
- **A reserved zone found late.** When an implementer in a worktree hands back because it must touch a reserved zone, its ticket becomes reserved and resumes in the main repository on the same branch, once its worktree is removed: the ticket goes on.
- **One push at a time.** The orchestrator gives the turn to push. It resumes the implementers that announced their layer ready to push, each with its context kept, one at a time, in the order of the announcements, which never puts a layer below one of its blockers. It gives each one the current top of the stack, and resumes the next once that layer is pushed or its ticket stopped. When the time of the draft layers comes (`Draft layer`), it resumes the implementers of the stopped tickets the same way. A pushed layer is never rewritten (`Git history`).
- **Turns for the agent checks.** Agent checks run in parallel, except those whose implementer hands back asking for a turn: `Taking turns` of `docs/agents/agent-check.md`, to read alone, says when. You give these turns, each ending at the implementer's next hand-back, whatever its reason.
  - **Lending the main repository.** It goes to one ticket at a time, a reserved one or one whose agent check borrows it. Lend it as `Main repository` says; an agent check that waits for it goes before a reserved ticket not yet started. Borrowing it does not make a ticket reserved.
  - **A turn asked for during the rebase.** When you cannot give it at once, take back the layer's turn to push and let the others push meanwhile: a reserved ticket keeps the main repository until its own layer is pushed. Then resume the implementer with both turns and the current top of the stack, onto which it rebases again.
- **How to run the product.** When a subagent hands back how it ran the product, give it to every subagent you launch or resume afterwards.
- **A single ticket** gives an ordinary pull request to `main`: the stack is born with the second layer.
- **Stopping a ticket.** An implementer stops its ticket, and hands back, in the cases `Stopping a ticket` of `docs/agents/layer.md` gives. Its descendants wait; the other tickets go on.
- **Stack review.** Once every ticket the run starts is pushed or stopped (the descendants of a stopped ticket do not count), and before any draft layer is laid, so that it lies on a top already corrected, run `grid-review` once, at the review hook point, on the diff of the ready-for-review layers the run delivered, naming it as the diff of a stack. Its fixed point is the base of the lowest of these layers: `main` at the first launch; at a relaunch, what lies under the first layer finished or added. This alone keeps a layer from being judged twice. You launch it and receive its report, a run of a single layer included. With no ready-for-review layer, there is no stack review; with no remark returned, go straight to the draft layers, then to the report. The stack review is not run again after the corrections.
- **Stack corrections.** When the stack review returns remarks, launch a single stack fixer, a subagent with a fresh context, never forked from this conversation, with the report and the stack. Do not fix them yourself, nor resume the implementers: their context is long, and their cache most often expired. From the bottom up, locally and pushing nothing before step 4, the stack fixer:
  1. finds each remark's layer by the commit that wrote the code it targets, and splits by layer a remark that touches several;
  2. fixes each faulty layer by `fixup!` or `amend!` commits, as `Git history` says, and merges each layer into the one above it, up to the top, running the tests in each;
  3. runs `code-review` once, without grids, on the diff between the old top and the new one, and fixes what it raises by going through step 2 again, without a second review; then, at the top of the stack, runs one agent check, as `docs/agents/agent-check.md` says, on what its corrections change, and fixes what it finds the same way. It runs alone, so it takes no turn, even for the main repository;
  4. pushes from the bottom up, without force, each layer the corrections or the merges changed, as `Git history` allows for a stack review's corrections, checking with `git ls-remote` that each remote branch points at its local tip;
  5. gives each layer the points of attention of its added commits, and completes its *Evidence* and its *Manual checks*, as a relaunch does.

  What the stack fixer does not fix becomes a free point of attention of the layer it targets, with the remark, what fixing it would cost and what leaving it costs:
  - a remark whose fix would contradict a functional spec or an ADR;
  - a fix whose tests still fail, or that the agent check still shows to bring a defect, after three attempts: it withdraws it, since nothing is pushed.

  A fix that departs from the change spec's design is made, and becomes a point of attention, as `Departing from the design` says.

  A stack fixer running short of context stops during step 2, after a finished layer, pushing nothing and having nothing reviewed: it hands back its local branches, the remarks left, those it fixed or leaves as points of attention, and the design choices its fixes made, and a fresh stack fixer goes on, given all of it; the one that finishes the last layer alone runs steps 3 to 5.

  The stack fixer works in a worktree of its own, and in the main repository for a layer that touches a reserved zone or an agent check that shows only there. There it follows `Note` of `Main repository`, when you had noted nothing yet, and `Set aside`, and leaves the return to you: it hands the main repository back with no changes, and gives you what it noted and the commit of each stash it set aside.

  When done, the stack fixer hands back, for each grid, the remarks fixed and those turned into points of attention, an earlier stack fixer's included; any other point of attention it added; the layer of each point, and which are design choices; and the layers it pushed.
- **Draft layer.** A stopped ticket's partial work comes last. It waits until every other ticket the run starts is pushed or stopped, and until the stack corrections are done; then its implementer lays it, as `Draft layer` of `docs/agents/layer.md` says. Several stopped tickets give as many draft layers, one above the other. Only a draft layer stacks above a draft layer, so merging the stack stops below the lowest one.
- **Relaunch.** On a change spec whose stack is still open, first finish each draft layer, from the bottom up, whatever its ticket's label, each by an implementer, as `Relaunch` of `docs/agents/layer.md` says. The following tickets then stack on top. When the whole stack has been merged, start a new stack from `main`.
- **Report.** Once the stack corrections are done, end the run with one comment on the change spec, in two parts, each under its own heading in the documents language. First, what happened:
  - the stack, by the link `gh stack link` prints (a single ticket's pull request, by its own link), and each layer: its ticket's title and its pull request's link;
  - each point of attention, with its layer;
  - each layer with many points of attention, beyond about five, design choices not counted: its ticket was likely too big, or underspecified;
  - the lines `docs/agents/subagent-models.md` asks of the end-of-run report;
  - for each grid of the stack review: the remarks fixed, those turned into points of attention, the number discarded, and what its subagent says it did not read;
  - the stopped tickets: each one's question and its draft layer's link;
  - what became of the changes set aside in the main repository: put back, or the name and commit of each stash kept; and any stash an interrupted session left.

  Then, what comes next:
  - what holds back the merge: each half-delivered behaviour, as "do not merge without <ticket>", and each draft layer, with the stopped ticket whose question awaits its answer; or that nothing does;
  - the manual checks to make, each with its layer;
  - when a subagent found out how to run the product, the text you propose to write about it in the project's `AGENTS.md`, for the human to accept;
  - last, the next command to run, `/guided-review <top pull request>`, in a new session.

  Your final message points at that comment.

## Stacked delivery with `implement`

When you run `/implement` with two or more ticket references, a lot counting for its open sub-tickets, deliver those tickets as one stack of pull requests, one layer per ticket, as ``Stacked delivery with `implement-spec` `` says, instead of working them in the session and committing them to the current branch. This replaces `/implement`'s last step and its single agent; the rest of `/implement` holds: each ticket's title stated before starting, `tdd`, `code-review` as the layer cycle runs it. With a single ticket so counted, a spec or a description, this section does not apply, and `/implement` runs as it is, once `A lot that waits` is settled when the human named a lot.

- **A lot.** A ticket labelled `lot` (`docs/agents/triage-labels.md`, `## Kinds`) that the human names stands for its open sub-tickets, named in its place in the order of its body's numbered list, and counts for as many references: a lot of two open sub-tickets or more, named alone, starts the stack; with a single open sub-ticket, `/implement` runs as it is, on that sub-ticket. That order is their naming order, the one the "same code" blocker reads. A sub-ticket named both alone and through its lot counts once, at the first place it appears. The lot is not a layer, and no layer closes it by a keyword: `/finalize-stack` closes it with the stack.
- **A lot that waits.** At launch, before the exploration, read in the body of each lot the human names, one with a single open sub-ticket included, what it waits for, and check whether that wait is over. When it is over, or the body gives none, start. When it is not, or you cannot check it, show the human the wait and what you found, and ask whether to start the lot anyway, before anything starts. On a no, no sub-ticket named only through that lot starts. This is the only question this launch asks.
- **One implementer per ticket.** Each ticket is built by its own implementer subagent, launched with a fresh context, never forked from this conversation, which runs the whole layer cycle in its own worktree; you implement nothing in the session. A reserved ticket, one that touches a zone `docs/agents/run.md` declares, runs in the main repository instead, as ``Stacked delivery with `implement-spec` `` says.
- **Launch.** The run's tickets are those the human names, whatever their label. Do not assign a ticket when it starts. Not taken, each with its reason, given in the documents language:
  - a closed ticket;
  - a ticket named only through a lot that waits, when the human answers not to start it: reason, what the lot waits for;
  - a ticket whose parent carries the `change-spec` label: reason "`/implement-spec`";
  - a ticket that needs a change spec, because its fix would change a rule of a functional spec, a glossary or the context map, which only the blocks of a change spec change: reason "needs a change spec". A violation, whose fix brings the code back to its functional spec, is taken;
  - a ticket natively blocked by an open ticket outside the run, and the descendants of every ticket not taken.
- **Exploration.** At launch, an exploration subagent, the optional step of `/implement-spec`, mandatory here, launched with a fresh context, never forked from this conversation, on the session's model as `docs/agents/subagent-models.md` says, reads each ticket and the code it targets, and gives for each one the modules it will touch, what its fix needs, and whether it needs a change spec, by the definition `Launch` gives, which you put in its prompt.
- **Task graph.** Build the run's task graph so:
  - the native blockers between the run's tickets hold;
  - a "needs" blocker, inferred: A blocks B when B's fix builds on A's, without which B does not build or its tests fail;
  - a "same code" blocker, inferred: of two tickets that touch the same module, the one the human named first blocks the other, which lies on top of it instead of rebasing in conflict;
  - an inferred blocker that would contradict a native one, or close a cycle, is dropped.

  Do not write the graph on GitHub: the stack's order keeps its result, and a stopped ticket's comment what waits on it.
- **Show it, without waiting.** At launch, show the graph, each inferred blocker with its kind and its reason, and the tickets not taken, then start the frontier, the tickets with no blocker left, without waiting for an answer. A human who wants another order interrupts you, or declares native blockers and relaunches.
- **Read otherwise.** These clauses of ``Stacked delivery with `implement-spec` `` read otherwise, each named by its title; every other clause holds as it stands, and `docs/agents/layer.md` gives beside its own clauses what `/implement` changes in them:
  - **`Launch`**: replaced by this section's `Launch` and `Task graph`;
  - **`One stack`**: one native stack per run;
  - **`Reserved tickets`**: the modules the exploration gives a ticket stand for those the change spec assigns it;
  - **`Main repository`**: the stashes are named `implement #<ticket> #<ticket>…`, after the run's tickets, since there is no change spec to name them after;
  - **`Stopping a ticket`**: the stopped ticket's comment also lists each descendant waiting on it, with its blocker's kind and reason: add them to it, since you alone hold the graph;
  - **`Relaunch`**: when a ticket the human names has an open draft layer, whose link one of its comments gives, finish that layer first, as the clause says, then stack the other tickets on top; otherwise, start a new stack from `main`;
  - **`Report`**: your final message in the session, since no change spec can carry it, in the same two parts, the first also giving the inferred blockers and their reasons, and each ticket not taken, with its reason. The points of attention and the manual checks stay in the pull requests too, and a stopped ticket's question in its comment.
