---
name: guided-review
description: Review a PR with the human in two phases, in a strict format: in the reading phase, present the trivial items in one line each, then in full the points of attention and a rework's answers to the human's comments, and collect the human's verdicts in any order; then open the checking phase on a test plan, prepare and launch the test environments only once the human accepts it, and present the manual checks, each with its environment, the human's gesture and what to look at; prepare a test environment whenever the human asks for one; then show the submission, post it as a single GitHub review, under the human's name, when they say so, and merge the PR when that review approves it.
argument-hint: "[PR]"
disable-model-invocation: true
---

# Guided review

The human runs the **guided review** in a fresh session after a run or a rework, to judge with you the **items** a PR submits to them: its **points of attention**, a rework's answers to the human's comments, and its **manual checks**. The review runs in two phases. In the **reading phase**, the human judges on the diff the points of attention and the answers. In the **checking phase**, opened once each of these has a verdict, they make the manual checks in the **test environments** you prepare, at the PR's last commit, once they accept your **test plan**. Until the recap, they may also ask for a test environment to try what they want. You list the **trivial** items, those step 2 lets you propose to accept without presenting them in full, in one line each; for each other item you give its **stake**, what a wrong verdict costs, your **opinion**, and a **proposed verdict**; the human gives their **verdict**: accept it, ask for a change, or leave it **deferred**; a manual check may also be **postponed** to the next guided review. Once every item has one, you show the **submission**, a single review, and post it under the human's name when they say so, so that `/rework-pr`, run afterwards in any session, reads it like any other review. When that review approves the PR, you merge it, unless something holds the merge.

The **trunk** is the branch the PR targets.

Write in the project's documents language, except the format's fixed marks and words, written exactly as this skill writes them whatever that language: a bb plugin reads them to show the review (ADR 0007). The human reads them too: keep to them even outside bb.

## The script

`bash <this skill's directory>/scripts/guided-review.sh`, whose header gives its commands, outputs and codes. It is the only way the guided review reads the threads, posts the verdicts and merges the PR.

- `notes <PR>`: the PR, with its `draft`, its `approval`, its `source` and its `notes`, in one ranking: every **point of attention**, from its threads or its body, by `rank`, then the **answers** (`answer`), the threads where the human wrote and a rework answered. A point is anchored (`note`, with its `path`, `start` and `line`) or free (`free`), and gives its `tickets` when it names any; an answer gives `before` and `after`, the commits around what it changed, when it ends on the line that links them. An entry with an `id` is a **thread to judge**; one without lives in the body, its `text` given, with its `check`, the exact text of its unchecked box, when its line starts on `- [ ] `. A point whose box is checked is already accepted: `notes` leaves it out.
- `submit <PR> <file>`: posts the review from a submission file, and gives its link and its `event` as submitted.
- `merge <PR> <commit> [<ticket>…]`: waits for a CI under way, then merges the PR at that commit, unless something holds it, an awaited ticket still open included.

**The script acts under the human's identity, always.** It drops `GH_TOKEN` and `GITHUB_TOKEN` itself, so `gh` falls back on the human's own account. Run it as your instructions run any `gh` command, identity wrapper included: the script overrides it. On **code 4**, the identity is not a user: tell the human to log in with `gh auth login`, in a `bash` block of its own, and stop.

**What you read yourself**, posting nothing:

- the PR's diff, by `git` (`git fetch`, then `git diff origin/<trunk>...origin/<head>`);
- the PR's body (`gh pr view <PR> --json body`), for its manual checks, for the mark and rank of a body point that has no `check`, and for the tickets the merge awaits;
- the ADRs and the functional specs its items touch;
- the change spec, when there is one: the parent of the tickets the body closes, unless that parent is a lot. Without one, read those tickets: they stand for the change spec.

The points of attention and a thread's messages come from `notes` only.

**A conflict with the trunk** is found by a trial merge, after `git fetch`, not by the state GitHub shows, which lags:

```bash
git merge-tree --write-tree --name-only --no-messages origin/<trunk> origin/<head>
```

Code 0: no conflict. Code 1: a conflict, whose files it lists. Any other code: an error; show it.

## A test environment on request

At any time until the recap, in either phase or during the submission, whether or not the PR has manual checks, the human may ask, in their own words, for a test environment. The request is the go-ahead: prepare it at once, without a test plan, as **On request**, **The preparation** and **The main repository** of [checking-phase.md](checking-phase.md) say; read those three parts alone when the PR has no manual check. One already in place that suits the request serves again.

## Steps

### 1. Read the PR

Run `notes` on the PR the human names, else the PR of the current branch. Save its output to a file outside the repo. Right before it, `git fetch`, and note the full hash of `origin/<head>`, the **commit read**: the only one step 6 posts on, and step 7 merges.

**A draft or approved PR is not reviewed.** Say which it is, give what comes next, and stop:

- **A draft**, approved or not: a run or a rework is at work on it, or was interrupted. The review waits until the PR is ready for review; an interrupted run is relaunched by its own command, an interrupted rework by `/rework-pr <PR>`.
- **Approved**: `/rework-pr <PR>` when it conflicts with the trunk, otherwise the merge command, `gh pr merge <PR> --merge`, in a `bash` block of its own.

Otherwise read the PR's body, and list every item before presenting any, in two parts:

1. **The reading phase's items**, numbered `E1`, `E2`…:
   1. on a PR opened before points of attention absorbed decisions to settle, each unchecked box of its *To settle* section, under whatever title in the documents language, as a free point;
   2. the `notes`, in the order `notes` gives them: the points of attention, `free` ones included, then the `answer`s. Do not list the body's section of points of attention yourself: `notes` already gives every point of the body. An anchored point without `id` may restate a thread: compare it with the entries with an `id`, on the same `path`, by what they say, not by their rank or lines. When it restates one, make the two one item, the thread. When in doubt, keep both, and say in each one's `**Avis**` that they may be the same point.
2. Then **the manual checks**, numbered `V1`, `V2`…: each unchecked box, `- [ ] <text>`, of the body's section that holds them. The `#<ticket>`s its text opens on are its tickets.

A section written as plain text, without boxes, from a project whose instructions predate them: each of its items is an item of the review all the same, but nothing in it can be checked.

Then go on by what the list holds:

- **At least one `E<n>`**: step 2.
- **Manual checks only**: step 4, at once, without waiting for a message of the human's.
- **No item**: say in one line that there is no item to judge, then go straight to step 5. Neither phase opens.

Done when you hold the numbered list of every item of the PR, or know that it is empty.

### 2. Present the reading phase

Sort the reading phase's items first, so that the human's attention goes where it is needed. An item is **trivial** when you propose `ok`, you have checked what it says against the diff, and neither rule below keeps it in full. In doubt, it is not trivial.

- **Design choices.** Read `docs/agents/design-choices.md`, and hold each item yourself against its definition, whatever the item's text or its rank says of it.

  A design choice is trivial only when what its header names, one or more accepted ADRs or validated choices, **covers it whole**. As soon as the item adds or changes a design choice beyond them, or departs from an accepted ADR or a validated choice, it is presented in full, and its `**Avis**` says what is not covered. An addition internal to one module is no design choice: it does not keep the item from being trivial.
  - An **accepted ADR** is an ADR of the trunk, or one the PR writes because its change spec gives it. An ADR text only proposed in a point is not accepted, nor is an ADR that only a ticket standing for the change spec gives.
  - A validated choice covers by its validated text alone: what applies a correction written under it is not covered, and the header does not name that choice.
  - When the change spec, or the ticket that stands for it, holds a choice that is not validated, the `**Avis**` says so and cites the passage: the human may never have accepted it.
- **Never trivial**, even a design choice covered whole:
  - what changes the user's main path, can lose or expose data, acts under the human's name, or contradicts a functional spec or an ADR;
  - a point that says not to merge, or that comes with an ADR proposal;
  - a body point and a thread that may be the same point;
  - an answer that is a question or a disagreement;
  - a manual check: only the human can do it.

Open on the trivial items, when there are any, all in one list, one line each, in the list's order:

```markdown
- 🔎 **E<n>** - **<title>** : choix de conception, ADR <nnnn>, C<n> · [#<ticket>](<ticket link>) · `<path>:<start>-<end>` ➡️ ok : <why it is trivial>
```

Only a design choice carries the mention `choix de conception`; its reason says how the choice applies what the header names, without repeating the numbers.

Then present every other item in full, in the list's order, each in this format, items separated by a line `---`:

````markdown
🔎 **E<n>** - **<title>** : réponse à ton commentaire · choix de conception, ADR <nnnn>, C<n> · [#<ticket>](<ticket link>) · `<path>:<start>-<end>`

```diff
@@ -<old start>,<old count> +<new start>,<new count> @@
<the lines of the diff around the range>
```

- L<n> : <note>
- L<n>-<m> : <note>

**Enjeu** : <the stake>

**Avis** : <your opinion, and why>

➡️ <the proposed verdict>
````

- **The header**, the same in a trivial item's line, where it ends before the `➡️`. `<title>` is a few words of your own, bold alone, the number bold alone, a dash between them. After the title come a colon, then up to four parts, separated by ` · `, each only when it exists:
  1. `réponse à ton commentaire`, for an `answer`;
  2. `choix de conception`, for every design choice, trivial or in full, followed by `, ADR <nnnn>`, with its four-digit number, for each accepted ADR the choice applies, then by `, C<n>` for each validated choice it applies, these in increasing order of their numbers. An ADR or a validated choice that the item departs from is never named here;
  3. the item's tickets, separated by a space, each a link, `[#<ticket>](https://github.com/<owner>/<repo>/issues/<ticket>)`;
  4. the range, `` `<path>:<start>-<end>` ``, both line numbers even when equal, for an item that has one: an `E<n>` without a range is a free point.

  With none of them, the header ends on the title, without a colon. Nothing else goes in it:

  ```markdown
  🔎 **E4** - **<title>** : [#14](<ticket link>) · `src/a.ts:10-18`
  🔎 **E5** - **<title>** : [#12](<ticket link>) [#14](<ticket link>)
  - 🔎 **E6** - **<title>** : choix de conception, ADR 0001 · [#12](<ticket link>) · `src/b.ts:6-12` ➡️ ok : <how the choice applies the ADR>
  🔎 **E7** - **<title>** : choix de conception · [#14](<ticket link>) · `src/a.ts:208-208`
  🔎 **E8** - **<title>** : choix de conception, ADR 0001, ADR 0007 · [#14](<ticket link>) · `src/a.ts:12-20`
  🔎 **E9** - **<title>** : réponse à ton commentaire · [#14](<ticket link>) · `src/a.ts:30-34`
  🔎 **E10** - **<title>** : réponse à ton commentaire · choix de conception · [#14](<ticket link>) · `src/a.ts:40-44`
  🔎 **E11** - **<title>** : choix de conception, C3 · [#14](<ticket link>) · `src/a.ts:208-208`
  🔎 **E12** - **<title>** : choix de conception, ADR 0001, ADR 0007, C3, C5 · [#14](<ticket link>) · `src/a.ts:12-20`
  🔎 **E13** - **<title>** : réponse à ton commentaire · choix de conception, C3 · [#14](<ticket link>) · `src/a.ts:30-34`
  - 🔎 **E14** - **<title>** : choix de conception, C3 · [#12](<ticket link>) · `src/b.ts:6-12` ➡️ ok : <how the choice applies the validated choice>
  🔎 **V1** - **<title>** : [#12](<ticket link>)
  ```
- **The tickets** of a point are its `tickets`. Those of an answer are the ones that the commit carrying its lines names on its `Refs #<ticket>` lines: find it with `git blame -s -L <start>,<end> origin/<trunk>..<commit> -- <path>`, `<commit>` being the one the item's line numbers are those of, `<after>` or `origin/<head>`. A line that blame marks `^` comes from the trunk: it gives no ticket.
- **An anchored point or an answer** gets an excerpt of a diff around its range, in a code block, as one or more chunks, then your notes, each anchored to the line or the range of lines of the file it comments, `- L<n> : …` or `- L<n>-<m> : …`. What the item says goes first, in notes on its range, so that it reads apart from yours: each message of a thread, a point's included, in a note of its own that opens on its author, `- L<n>-<m> : **<author>** : <message>`, its mark and rank `🤖 <n>/<m>` kept; the `text` of an anchored point from the body, in a note that opens on its mark and rank, `- L<n>-<m> : 🤖 <n>/<m> <text>`. Your own notes carry neither author nor mark.
- **The diff of the excerpt.**
  - *A point*: the PR's diff, around its range (`path`, from `start` to `line`).
  - *An answer with `before` and `after`*: what the rework changed, `git diff <before> <after> -- <path>`, once both are fetched by their hash (`git fetch origin <before> <after>`), since no branch may hold them any more. Show the chunks that answer the comment, around the commented lines or elsewhere in the file. The line numbers are then those of `<after>`.
  - *Any other answer*: the PR's diff, and the `**Avis**` says so, with the reason: no link to a comparison, a commit that can no longer be fetched, or a change made in other files only, which it names.
- **The range of a thread** may be out of date: `notes` gives the lines GitHub knows, the original ones once the thread is outdated. Find the lines the thread comments in the file as the excerpt's diff ends on it, and use their numbers there everywhere: header, notes, `git blame`, submission.
- **A chunk** of the excerpt opens on its own header, `@@ -<old start>,<old count> +<new start>,<new count> @@`, both counts written even when equal to 1 and nothing after the second `@@`. Its numbers are those of the lines in the diff the excerpt comes from, and match the lines the chunk shows: when you trim one of git's hunks, work them out again rather than copy its header. A side the chunk shows no line of has count 0 and, as in git, the number of the line before. A chunk skips no line of the diff; to leave lines out, start a new chunk with its own header, never `[…]`. Every line a note cites, when the diff has it, is in a chunk.
- **A free point**: no excerpt and no notes; the `**Enjeu**` opens on what the point says, its mark and rank first, `**Enjeu** : 🤖 <n>/<m> <text>`, then gives your stake in a paragraph of its own. An old decision to settle has no mark: its `**Enjeu**` opens on its box's text.
- **The mark and rank** of a body point are those its `check` opens on, else those its line carries in the body, as written there: `🤖` alone when the point has no rank.
- **The proposed verdict** of an item in full, one paragraph on its `➡️` line: `➡️ ok`, or `➡️ Demander : « <the request, in the human's voice> »`. For a proposed ADR, new or amended, it is the request to write it: `ok` would close the point with nobody writing it. A refused point can make later ones pointless: say so in their `**Avis**`.

You may spread the items over several messages: they form one series until the human answers.

Every item keeps its number from step 1.

Done when every item of the reading phase is presented, in one line or in full, each design choice marked in its header.

### 3. Collect the verdicts

The human writes in these forms, in both phases, with `V<n>` for a manual check as with `E<n>`, and you understand them typed freely as well:

- **Verdicts**: a message whose lines are each `E<n> : <verdict>` or `V<n> : <verdict>`. `oui` adopts the proposed verdict; `en suspens` defers the item; any other text is the verdict itself. For a manual check, `reportée`, with or without a reason, postpones it, the human giving the reason themselves, `sans raison donnée` when they give none; `oui` on an `ok si` gives it passed, and any other text is what the human observed: draw from it the failure, in the human's voice, and confirm it by presenting the check again, its proposed verdict now that failure.
- **The trivial items**: once every item of the reading phase is presented, the human's first message of verdicts accepts each trivial item that is not reopened and that it does not name. When every item of the reading phase is trivial, any go-ahead does.
- **Reopening**: `Je rouvre E<n>`, on a trivial item, as long as the review is not posted; a discussion of a trivial item reopens it too, whatever comes out of it. Present it in full, under its number and exact title: it has no verdict until the human gives one.
- **Discussion**: `Sur E<n>, pas encore un verdict : <text>`. Answer in text. Present an item already shown in full again, under its number and exact title, only when the discussion changes your opinion or your proposed verdict.
- **Going back**: `Je reviens sur E<n> : <text>`, which replaces the item's verdict, as long as the review is not posted. Once it is posted, say so.
- **The state of the review**, whenever asked: the PR; the phase under way; the review, posted with its link and event, or not; each item with its verdict, sent or not; each test environment's state (planned, being prepared, ready, missing what, shut down and deleted).

In the reading phase, after each message of verdicts, present again, unchanged, each `E<n>` still without a verdict, until each has one, `en suspens` included. The human's verdict prevails over your opinion.

Done when every `E<n>` has a verdict, `en suspens` included.

### 4. The checking phase

Open it after the message of verdicts that leaves each `E<n>` with a verdict, `en suspens` included; with no `E<n>`, as soon as step 1 has listed the items. With no manual check, there is no checking phase: present again the deferred `E<n>`, as below, then go to step 5.

With at least one manual check, read [checking-phase.md](checking-phase.md) and follow it: the test plan, the preparation, the main repository, the checks.

**After the checks**, present again the deferred `E<n>`, unchanged, then, after each message of verdicts, each item still without a verdict or deferred, until every item has a verdict other than `en suspens`. `reportée` is one.

Done when every item has a verdict other than `en suspens`.

### 5. Show the submission

Turn the verdicts into the submission file, by this table:

| Item | Verdict | Submission |
|---|---|---|
| anchored point in a thread, or answer | ok | its id in `resolve` |
| anchored point in a thread, or answer | a change | the request in `replies`, `{"thread": "<id>", "body": "…"}` |
| free point, or anchored point from the body | ok | its `check` in `checks`; nothing without a `check` |
| free point, or anchored point from the body | a change | the request in `body`, quoting the point |
| box of an old *To settle* section | ok | its exact text in `checks` |
| box of an old *To settle* section | a change | the request in `body`, quoting the box |
| manual check | passed | its exact text in `checks` |
| manual check | failed | the failure in `body` |
| manual check | postponed | nothing: its box stays unchecked |

A thread that a body point restates: ok takes both rows, the thread in `resolve` and the point's `check`, if any, in `checks`, each with its line, or the point would come back alone; a change goes in `replies` only.

An item of a section without boxes gets no `checks` entry: its verdict goes to `body` when it asks for a change, and nowhere otherwise.

```json
{"event": "REQUEST_CHANGES", "body": "…",
 "replies": [{"thread": "<id>", "body": "…"}],
 "resolve": ["<thread id>"],
 "checks": ["<exact text of a box>"]}
```

- **The voice.** Every text is the human's: first person, in their words or in words they approved, never starting with `🤖`, which would make it read as yours. Your opinion that the human did not follow stays in the session.
- **`body`** is never empty: when nothing goes there, a one-line summary of what was reviewed. What the human wants changed after trying a test environment goes there too, as **On request** of [checking-phase.md](checking-phase.md) says.
- **The event.** `REQUEST_CHANGES` as soon as the review carries a request, a refusal or a failure, in `replies` or in `body`; `APPROVE` only when the human says so explicitly, and never with a request; `COMMENT` otherwise. When the human is the PR's author, the script submits `COMMENT` whatever you ask: say so.

Write the file outside the repo, and do not show it. Show the submission instead, in one message:

```markdown
📤 **Soumission** - **<event>** : [PR #<PR>](<PR link>)

**Message** : <the review's body>

- ↩ E<n> · `<path>:<start>-<end>` : « <the reply> »
- ✓ E<n> · résolu
- ☑ E<n> · cochée : <the box's exact text>
- ☑ V<n> · cochée : <the box's exact text>
- ✗ E<n> · refusé : <text>
- ✗ V<n> · échouée : <text>
- ⏸ V<n> · reportée : <the reason>
```

The link of the first line names the PR that will receive the review. `<event>` is `Commenter`, `Demander des changements` or `Approuver`, for `COMMENT`, `REQUEST_CHANGES` and `APPROVE`. One line per item the review carries, two for an accepted thread that a body point restates (`✓`, then `☑`): `↩` a reply in a thread, `✓` a resolved thread, `☑` a checked box, a passed check's included, `✗` a point refused or a check failed, which go in the message, `⏸` a postponed check, which goes nowhere on GitHub. An accepted point from the body gets its `☑` line, with its `check`; without a `check`, it gets no line.

A text the human wants changed, change it; whenever a text or a verdict changes after this message, show the submission again before posting it.

Done when the human has seen the submission as it will be posted.

### 6. Post

The human says when to post: `Poste la review`, or `Poste la review : <event>` to change the event, one of `Commenter`, `Demander des changements` or `Approuver`. Nothing is posted before every item has a verdict other than `en suspens`: asked earlier, name the items that lack one.

Right before `submit`, `git fetch`, and compare `origin/<head>` with the commit read. When they differ, post nothing: tell the human which commits arrived, then resume from step 1, through to a new submission that they say to post.

- An item already listed keeps its number, and its verdict too, unless the new commits change what it bears on; a new item takes the next number. Present only the items without a verdict.
- Bring the test environments in place to the PR's new last commit before a check is made in them.
- When step 1 finds the PR a draft or approved, say so as it does, then go to step 8 instead of stopping.

Then run `submit`, and note the review's link and event.

- **Code 1** with a `review` link: the review is posted, and `failed` names what was not done after it (a thread to resolve, the boxes to check): tell the human, who does it by hand. It holds no merge.
- **Code 5**, refused: fix what its reason names and show the submission again.
- **Code 1** without a link: nothing is posted; show the error. GitHub allows one pending review per person on a PR: when the human already has one, they submit or discard it, then they say to post again.

Done when the review is posted, or the error shown.

### 7. Merge

Only when the `event` that `submit` gave is `APPROVE`: the human's approval in this review is their go-ahead. After any other event, one asked as `APPROVE` and posted as `COMMENT` included, or with nothing posted, go to step 8. A postponed manual check holds nothing.

1. **The awaited tickets.** Read the PR's body again, and list the ticket that each point saying not to merge without a ticket waits for, in whatever words of the documents language, its box checked or not: accepting the point does not deliver the ticket. It is the ticket the text names, not those the point opens on after its rank. Leave out a ticket the PR itself closes, on a `Closes #<ticket>` line.
2. **A conflict with the trunk.** Look for one, as **The script** says. With a conflict, do not merge.
3. **The merge.** Run `merge` with the PR, the commit read, and the numbers of the awaited tickets, without their `#`. It lasts as long as the CI under way: tell the human you wait for it, and run it in the background when your harness limits how long a command runs. When the human no longer wants to wait, stop it: the PR stays unmerged.

Then, by what it gives:

- `merged` true: the PR is merged. False: GitHub took the merge but has not done it yet, a merge queue for instance: say so, never that the PR is merged.
- **Code 5**, held: its reason names what holds the merge.
- **Code 1**, failed: show the error, look again for a conflict, since the trunk may have moved during the wait, and read the PR's state (`gh pr view <PR> --json state`), since the failure may come after the merge.

Never merge in another way, nor try again without the human's word. The review stays posted in every case.

Done when the PR is merged, or you know what kept it from being merged.

### 8. Recap

The test environments stay in place until the recap, so that the human can redo a check while reading the submission. Just before it, shut down and delete them. Then, when you used the main repository, or set changes aside in it, bring it back as **Return** of [checking-phase.md](checking-phase.md) says, its last look for changes included.

End on this recap:

- the PR, with its review's link and event, or that nothing is posted, and why; then, after an approval, that it is merged, or what kept it from being merged;
- the postponed checks, each with its reason;
- the test environments shut down and deleted, what is left and why, and, when you set changes aside in the main repository, what became of them: put back, or the name and commit of each stash kept; and any stash an interrupted session left;
- what failed after the submission, still to do by hand;
- last, what comes next: nothing for a merged PR, or for one GitHub is about to merge. Otherwise, run `notes` again for the PR's `approval`, look again for a conflict with the trunk, then give the first that fits:
  1. `/rework-pr <PR>`, when the posted review, another reviewer's, or a comment the human makes by hand requests a change, or when the PR conflicts with the trunk;
  2. when the PR is approved and step 7 did not merge it, what to do about what held it: for a failed CI, run it again, or, when the code is at fault, request the change in a review by hand, which withdraws the approval, then `/rework-pr <PR>`; deliver the awaited ticket; look at the commit that arrived since; or settle the error shown. Then the merge command, for the human to run once that is done, `gh pr merge <PR> --merge --match-head-commit <commit>`, in a `bash` block of its own, `<commit>` being the commit read, or the one that arrived since, once they have looked at it;
  3. otherwise, what the approval still lacks: the review not posted, the human's own approval, when the review was posted as a comment, an earlier request for changes of theirs still standing included, or another reviewer's. GitHub refuses an author's approval of their own PR: when the human is its author, say so.

Done when each item above is given, or "nothing" for an empty one.
