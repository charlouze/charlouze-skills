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

Run: reserved zones declared in `docs/agents/run.md`, applied by ``Stacked delivery with `implement-spec` ``.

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

### Stacked delivery with `implement-spec`

When you run `/implement-spec`, deliver the change spec as one stack of pull requests, one layer per ticket, instead of its integration branch. This replaces its steps 3, 4, 5, 7 and 8. The rest holds: the task graph, the frontier, `tdd`, and implementer subagents in parallel in their own worktrees, each launched with a fresh context, never forked from this conversation.

- **Launch.** One change spec per run. Its tickets are its open tickets labelled with the `ready-for-agent` role's label, or those the human names. Do not assign a ticket when it starts.
- **One stack.** One native stack per change spec: no integration branch, no merger subagent, no pull request for the whole change spec. Of `gh stack`, use `link` only, never `submit`, `sync`, `rebase` or `merge`. Create branches and push with `git`.
- **Reserved tickets.** A ticket is reserved when it touches a reserved zone, a path that only the main repository touches, the checkout the worktrees hang from. `docs/agents/run.md` declares the zones as globs. At launch, classify each ticket by matching against them the paths where the modules the change spec assigns it live in the code. A reserved ticket's implementer leaves the main repository with no changes when it hands back, pushed or stopped: its work is committed on its branch. A reserved ticket's draft layer is finished in the main repository too.
- **Main repository at launch.** When `docs/agents/run.md` declares a reserved zone, note the main repository's branch. If it has changes, show its changed files and ask the human what to do with them: discard them (offer this first), set them aside in a stash named after the change spec, or keep them and take no reserved ticket. Then, when it has no changes, bring its branch up to date: fast-forward it to its upstream (`git merge --ff-only`), and leave it as it is when it cannot be.
- **Start.** A ticket starts once all its blockers are pushed, in its own worktree, on a branch from the top of the stack (for the first layer, `origin/main`, fetched at launch). A reserved ticket starts in the main repository instead, one at a time, and only when the main repository has no changes: during the run, never touch a main repository with changes, and the reserved tickets are then not taken, nor their descendants.
- **A reserved zone found late.** An implementer in a worktree that finds it must touch a reserved zone hands back before touching it, with its work committed. Its ticket becomes reserved and resumes in the main repository on the same branch, once its worktree is removed: the ticket goes on, since this is none of the cases of `Stopping a ticket`.
- **Layer cycle.** Each implementer subagent runs its layer's whole cycle:
  1. build the ticket with `tdd`;
  2. review the layer alone, its diff against the layer below, with `code-review` without grids: the layer review. No grid runs before the stack review;
  3. fix in the layer what the review raises, then tidy its commits as the git history policy says before the first push. Then wait for this layer's turn to push;
  4. rebase onto the current top of the stack: nothing of the layer is pushed yet, so `Git history` allows it. Rerun the tests, and the layer review too, without grids, when the rebase had conflicts;
  5. push, check with `git ls-remote` that the remote branch points at your local tip, then open a ready-for-review pull request whose base is the layer below (`main` for the first), and give it its points of attention;
  6. from the second layer on, link the stack with `gh stack link`, giving the pull request numbers from bottom to top so that it pushes nothing.
- **One push at a time.** Layers are pushed one at a time, in the order their tickets reach the end of step 3, which never puts a layer below one of its blockers. A pushed layer is never rewritten (`Git history`).
- **A single ticket** gives an ordinary pull request to `main`: the stack is born with the second layer.
- **Stopping a ticket.** Stop a ticket in four cases only:
  1. a block of the change spec cannot be transcribed as it stands, or the code shows that the change spec is wrong;
  2. an ADR or a constraint of the change spec cannot be held;
  3. the tests still fail after three attempts at fixing them;
  4. a human action is needed: an access, an account, a secret.

  Comment on the stopped ticket with the question and what was tried, and swap its `ready-for-agent` role's label, if it has one, for the `needs-info` role's. Its descendants wait; the other tickets go on.
- **Stack review.** Once every ticket the run starts is pushed or stopped (the descendants of a stopped ticket do not count), and before any draft layer is laid, so that it lies on a top already corrected, run `grid-review` once, at the review hook point, on the diff of the ready-for-review layers the run delivered, naming it as the diff of a stack. Its fixed point is the base of the lowest of these layers: `main` at the first launch; at a relaunch, what lies under the first layer finished or added. This alone keeps a layer from being judged twice. You launch it and receive its report, a run of a single layer included. With no ready-for-review layer, there is no stack review; with no remark returned, go straight to the draft layers, then to the report. The stack review is not run again after the corrections.
- **Stack corrections.** When the stack review returns remarks, launch a single stack fixer, a subagent with a fresh context, never forked from this conversation, with the report and the stack. Do not fix them yourself, nor resume the implementers: their context is long, and their cache most often expired. From the bottom up, locally and pushing nothing before step 4, the stack fixer:
  1. finds each remark's layer by the commit that wrote the code it targets, and splits by layer a remark that touches several;
  2. fixes each faulty layer by `fixup!` or `amend!` commits, as `Git history` says, and merges each layer into the one above it, up to the top, running the tests in each;
  3. runs `code-review` once, without grids, on the diff between the old top and the new one, and fixes what it raises by going through step 2 again, without a second review;
  4. pushes from the bottom up, without force, each layer the corrections or the merges changed, as `Git history` allows for a stack review's corrections, checking with `git ls-remote` that each remote branch points at its local tip;
  5. gives each layer the points of attention of its added commits, as a relaunch does.

  What the stack fixer does not fix becomes a free point of attention of the layer it targets, with the remark, what fixing it would cost and what leaving it costs:
  - a remark whose fix would contradict a functional spec or an ADR;
  - a fix whose tests still fail after three attempts: it withdraws it, since nothing is pushed;
  - a remark that needs a reserved zone touched while the main repository has changes.

  A fix that departs from the change spec's design is made, and becomes a point of attention, as `Departing from the design` says.

  A stack fixer running short of context stops during step 2, after a finished layer, pushing nothing and having nothing reviewed: it hands back its local branches and the remarks left, and a fresh stack fixer goes on; the one that finishes the last layer alone runs steps 3 to 5.

  The stack fixer works in a worktree of its own, and in the main repository for a layer that touches a reserved zone, when the main repository has no changes.
- **Draft layer.** A stopped ticket's partial work comes last. It waits until every other ticket the run starts is pushed or stopped, and until the stack corrections are done, then tidies its commits, then runs steps 4 to 6 of the layer cycle, opening a draft pull request without `Closes`; its review waits for the relaunch. Several stopped tickets give as many draft layers, one above the other. Only a draft layer stacks above a draft layer, so merging the stack stops below the lowest one.
- **Relaunch.** On a change spec whose stack is still open, first finish each draft layer, from the bottom up, whatever its ticket's label. The layer is pushed, so it changes by added commits only (`Git history`):
  1. when the layers below it have moved, merge its parent into it: `main` once the human has merged them, since the finalization rewrote them, or the lower draft layer once that one has gained commits;
  2. run steps 1 to 3 of the layer cycle, without tidying;
  3. push, check with `git ls-remote` that the remote branch points at your local tip, mark its pull request ready for review, give it the points of attention of the added commits, complete its *Manual checks*, and add `Closes #<ticket>` to its body.

  The following tickets then stack on top. When the whole stack has been merged, start a new stack from `main`.
- **Pull request body.** The template of `pr`, plus a *Points of attention* section, when `Points of attention` puts any point in the body, and a *Manual checks* section, each titled in the documents language. *Manual checks* lists what the human checks by hand: what neither the tests nor the review prove, as checkboxes, `- [ ] <text>`, one per check: a checked box marks a check done. The body ends with `Closes #<ticket>`, except in a draft layer: from the start in the first layer, and in the others only once `gh stack link` has run, since GitHub ignores closing keywords in a pull request based on another branch than `main` outside a stack.
- **Points of attention.** A point of attention is what the implementer submits to the reviewer's judgement: a place where the reviewer, reading the diff alone, could miss something or disagree (a non-obvious choice, a fragile spot, a departure from the change spec's design, an assumption made for want of information), or a decision the implementer took without the human. A routine decision, or what the tests prove, is none. A point is **anchored** when it bears on a range of one or more lines of a file of the diff, **free** otherwise. Approving the pull request settles it.
  - **A decision** comes with its reason and what it costs if it is wrong, and with an ADR proposal when it would meet the criteria of an ADR (`domain-modeling`). A decision that is not a point of attention is recorded in its commit message alone.
  - **A half-delivered behaviour** found during the run is a free point, ranked first, as "do not merge without <ticket>", and the ticket carries on.
  - **One ranking.** Rank all the points, anchored and free, from the most to the least important, without a cap. Each opens with the mark `🤖` and its rank (`🤖 3/5`), the mark by which the agent's skills tell its messages from those of the humans.
  - When your instructions have you act on GitHub under an identity of your own, distinct from the human's, post the anchored points under it: one review with the `COMMENT` event, one comment per point on its range, a multi-line comment when the range spans several lines. The pull request's author is then you, which tells your comments from those of its reviewers. The free points go in the body's *Points of attention* section.
  - Otherwise, all the points go in the body's *Points of attention* section, in rank order, an anchored point with a permalink to its range at the layer's tip.
  - **In the body**, each point is one checkbox on a single line, in the format `/guided-review` reads: `- [ ] 🤖 <n>/<m> <text>` for a free point, `- [ ] 🤖 <n>/<m> [<path>:<start>-<end>](<permalink>) <text>` for an anchored one. Write each box unchecked: a checked box marks a point the human accepted.
- **Departing from the design.** An implementer may depart from the change spec's design, as a point of attention. When the departure touches what a later ticket depends on, it also corrects the design in the change spec, where later implementers read it.
- **Off the ticket.** A drift spotted outside the ticket becomes at once an issue, as the `Drift` section of `docs/agents/triage-labels.md` says, and the pull request cites it. The layer keeps to its ticket: the issue is worked after the run.
- **Main repository at the end.** When you noted its branch at launch, switch it back to that branch, and apply the stash set aside then, if any, dropping it once applied. When it has changes by then, touch nothing.
- **Report.** Once the stack corrections are done, end the run with one comment on the change spec, in two parts, each under its own heading in the documents language. First, what happened:
  - the stack, by the link `gh stack link` prints (a single ticket's pull request, by its own link), and each layer: its ticket's title and its pull request's link;
  - each point of attention, with its layer;
  - each layer with many points of attention, beyond about five: its ticket was likely too big, or underspecified;
  - for each grid of the stack review: the remarks fixed, those turned into points of attention, the number discarded, and what its subagent says it did not read;
  - the stopped tickets: each one's question and its draft layer's link;
  - each ticket not taken, with its reason, and its branch when it holds work;
  - when the main repository was left with changes at the end: the branch it is on, and the stash that holds the changes set aside at launch, if any.

  Then, what comes next:
  - what holds back the merge: each half-delivered behaviour, as "do not merge without <ticket>", and each draft layer, with the stopped ticket whose question awaits its answer; or that nothing does;
  - the manual checks to make, each with its layer;
  - last, the next command to run, `/guided-review <top pull request>`, in a new session.

  Your final message points at that comment.

### Stacked delivery with `implement`

When you run `/implement` with two or more ticket references, deliver those tickets as one stack of pull requests, one layer per ticket, as ``Stacked delivery with `implement-spec` `` says, instead of working them in the session and committing them to the current branch. This replaces `/implement`'s last step and its single agent; the rest of `/implement` holds: each ticket's title stated before starting, `tdd`, `code-review` as the layer cycle runs it. With a single ticket, a spec or a description, this section does not apply, and `/implement` runs as it is.

- **One implementer per ticket.** Each ticket is built by its own implementer subagent, launched with a fresh context, never forked from this conversation, which runs the whole layer cycle in its own worktree; you implement nothing in the session. A reserved ticket, one that touches a zone `docs/agents/run.md` declares, runs in the main repository instead, as ``Stacked delivery with `implement-spec` `` says. A stash set aside at launch is named after the run's ticket numbers, since there is no change spec to name it after.
- **Launch.** The run's tickets are those the human names, whatever their label. Do not assign a ticket when it starts. Not taken, each with its reason, given in the documents language:
  - a closed ticket;
  - a ticket whose parent is a change spec: reason "`/implement-spec`";
  - a ticket that needs a change spec, because its fix would change a rule of a functional spec, a glossary or the context map, which only the blocks of a change spec change: reason "needs a change spec". A violation, whose fix brings the code back to its functional spec, is taken;
  - a ticket natively blocked by an open ticket outside the run, and the descendants of every ticket not taken.
- **Exploration.** At launch, an exploration subagent, the optional step of `/implement-spec`, mandatory here, launched with a fresh context, never forked from this conversation, reads each ticket and the code it targets, and gives for each one the modules it will touch, what its fix needs, and whether it needs a change spec.
- **Task graph.** Build the run's task graph so:
  - the native blockers between the run's tickets hold;
  - a "needs" blocker, inferred: A blocks B when B's fix builds on A's, without which B does not build or its tests fail;
  - a "same code" blocker, inferred: of two tickets that touch the same module, the one the human named first blocks the other, which lies on top of it instead of rebasing in conflict;
  - an inferred blocker that would contradict a native one, or close a cycle, is dropped.

  Do not write the graph on GitHub: the stack's order keeps its result, and a stopped ticket's comment what waits on it.
- **Show it, without waiting.** At launch, show the graph, each inferred blocker with its kind and its reason, and the tickets not taken, then start the frontier, the tickets with no blocker left, without waiting for an answer. A human who wants another order interrupts you, or declares native blockers and relaunches.
- **Read otherwise.** These clauses of ``Stacked delivery with `implement-spec` `` read otherwise, each named by its title; every other clause holds as it stands:
  - **`Launch`**: replaced by this section's `Launch` and `Task graph`;
  - **`One stack`**: one native stack per run;
  - **`Reserved tickets`**: the modules the exploration gives a ticket stand for those the change spec assigns it;
  - **`Stopping a ticket`**: case 1, the change spec's, reads: the ticket cannot be done as it is written, the code or a functional spec shows it wrong, or it turns out to need a change spec; case 2, the ADR's, reads: an ADR cannot be held. The stopped ticket's comment also lists each descendant waiting on it, with its blocker's kind and reason;
  - **`Departing from the design`**: depart from the ticket's text, as a point of attention; there is no design to correct;
  - **`Draft layer`**: its body names its ticket without a closing keyword, and once it is open, comment its link on the stopped ticket: that is how the relaunch finds it;
  - **`Relaunch`**: when a ticket the human names has an open draft layer, finish that layer first, as the clause says, then stack the other tickets on top; otherwise, start a new stack from `main`;
  - **`Report`**: your final message in the session, since no change spec can carry it, in the same two parts, the first also giving the inferred blockers and their reasons. The points of attention and the manual checks stay in the pull requests too, and a stopped ticket's question in its comment.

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
- **Beyond a ticket.** A ticket that needs a change spec, as the `Launch` clause of ``Stacked delivery with `implement` `` defines it, goes to `ready-for-human`. Its comment says why, and points at the flow: `/grill-with-docs`, or `/wayfinder` when the change does not fit in one session, then `/to-spec`; say which of the two seems to fit. A violation stays a ticket for the agent.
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
- **The ticket** writes the ADR in its layer, as the `ADRs` section gives it. A new ADR takes the number after the last ADR of its layer's base. At the rebase step of the `Layer cycle` of ``Stacked delivery with `implement-spec` ``, when a layer pushed meanwhile took that number, renumber the ADR, and every mention of its number in the layer.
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
- **`Run`** points at the project's reserved zones, which [run-file.md](run-file.md) plans.
- **`Setup version`** is the plugin commit whose instructions the last setup wrote, in full, from the classification script's `setupVersion`. It is no instruction: only this setup writes it, and it stays the block's last line, before its sections. A rerun compares each instruction with the plugin's text at that commit to tell an untouched instruction from an edit ([ADR 0009](../../docs/adr/0009-mise-en-place-met-a-jour-ses-consignes.md)).
- **`Models`** gives the model and effort of the grid and exploration subagents, from the project's declaration, which [models-file.md](models-file.md) plans. It is the only source of the reading rule, so that the plugin keeps it up to date in every project, and it completes `/implement-spec`'s exploration step without replacing it.
- **`Commands`** has every command of a skill or a plugin given to the human, by the plugin's skills and Matt's alike, written in the form of the harness the agent runs in. The plugin writes Claude Code's form, since the agent that runs in another harness knows its form, and a command translated wrong shows at once. The install commands alone, of this setup's report and the README, also give Codex's form: the agent could not guess the names of the marketplaces under Codex.
- **``Slicing with `to-tickets` ``** completes `/to-tickets` for a change spec written by the `Change spec` instructions.
- **``Stacked delivery with `implement-spec` ``** has `/implement-spec` deliver the tickets of a change spec as one native stack, one layer per ticket, in place of its integration branch. It runs a ticket that touches a reserved zone in the main repository, and links the stack through the `gh stack` extension, which step 2 checks.
- **``Stacked delivery with `implement` ``** has `/implement`, given two or more tickets, deliver them as one native stack in an order it infers from the tickets and the code, by reference to ``Stacked delivery with `implement-spec` ``, whose clauses it rereads by their titles.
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
