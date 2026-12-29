---
name: guided-review
description: Review a whole stack of PRs with the human in two phases, in a strict format: read every layer first; in the reading phase, present the trivial items in one line each, then in full each layer's points of attention and a rework's answers, and collect the human's verdicts in any order; then open the checking phase on a test plan, prepare and launch the test environments only once the human accepts it, and present the manual checks, each with its environment, the human's gesture and what to look at; prepare a test environment whenever the human asks for one; then show the submission of the whole stack and post one GitHub review per layer, bottom up, under the human's name, when they say so.
argument-hint: "[a PR of the stack]"
disable-model-invocation: true
---

# Guided review

A **stack** is a sequence of PRs, each based on the one below, reviewed one by one and merged together; each PR is a **layer**. The human runs the **guided review** in a fresh session after a run or a rework, to judge with you the **items** the stack submits to them: its **points of attention**, the human's threads a rework answered, and its **manual checks**. The review runs in two phases. In the **reading phase**, the human judges on the diff the points of attention and the threads. In the **checking phase**, opened once each of these has a verdict, they make the manual checks in the **test environments** you prepare, at the top of the layers reviewed, once they accept your **test plan**. Until the recap, they may also ask for a test environment to try what they want. You list the **trivial** items, those step 2 lets you propose to accept without presenting them in full, in one line each; for each other item you give its **stake**, what a wrong verdict costs, your **opinion**, and a **proposed verdict**; the human gives their **verdict**: accept it, ask for a change, or leave it **deferred**; a manual check may also be **postponed** to the next guided review, or be **moot**. Once every item has one, you show the **submission**, one review per layer, and post it under the human's name when they say so, so that `/rework-pr`, run afterwards in any session, reads it like any other review.

Write in the project's documents language, except the format's fixed marks and words, written exactly as this skill writes them whatever that language: a bb plugin reads them to show the review (ADR 0007). The human reads them too: keep to them even outside bb.

## The script

`bash <this skill's directory>/scripts/guided-review.sh`, whose header gives its commands, outputs and codes. It is the only way the guided review reads the threads and posts the verdicts.

- `notes <PR>`: the stack, bottom to top, each layer either `skipped` or with its `source` and its `notes`, in one ranking: every **point of attention** of the layer, from its threads or its body, by `rank`, then a rework's answers to the human's threads (`answer`). A point is anchored (`note`, with its `path`, `start` and `line`) or free (`free`); an entry with an `id` is a **thread to judge**, one without lives in the body, its `text` given, with its `check`, the exact text of its unchecked box, when its line starts on `- [ ] `. A point whose box is checked is already accepted: `notes` leaves it out.
- `submit <PR> <file>`: posts one layer's review from a submission file.

**The script acts under the human's identity, always.** It drops `GH_TOKEN` and `GITHUB_TOKEN` itself, so `gh` falls back on the human's own account. Run it as your instructions run any `gh` command, identity wrapper included: the script overrides it. On **code 4**, the identity is not a user: tell the human to log in with `gh auth login`, in a `bash` block of its own, and stop.

**What you read yourself**, posting nothing: a layer's diff, by `git` (`git fetch`, then `git diff origin/<base>...origin/<head>`), and its PR body (`gh pr view <n> --json body`), for its manual checks, and for the mark and rank of a body point that has no `check`; the ADRs and the functional specs its items touch; and the change spec, when there is one: the parent of the ticket the layer's body names, unless that parent is a lot. Without one, read that ticket: it stands for the change spec. The points of attention and a thread's messages come from `notes` only.

## A test environment on request

At any time until the recap, in either phase or during the submission, whether or not the stack has manual checks, the human may ask, in their own words, for a test environment. The request is the go-ahead: prepare it at once, without a test plan, as **On request**, **The preparation** and **The main repository** of [checking-phase.md](checking-phase.md) say; read those three parts alone when the stack has no manual check. One already in place that suits the request serves again.

## Steps

### 1. Read the stack

Run `notes` from the PR the human names, else the PR of the current branch. Save its output to a file outside the repo.

- **Code 3**, the stack forks: name the two PRs, ask the human which one belongs to the stack, and stop.
- **No layer to review**, every one `skipped`: say so, name the skipped layers with their reason, and stop.

Then read the body of each layer to review, and list every item of the stack before presenting any, in two parts:

1. **The reading phase's items**, numbered `E1`, `E2`… across the whole stack, **layer by layer, bottom up**:
   1. on a PR opened before points of attention absorbed decisions to settle, each unchecked box of its *To settle* section, under whatever title in the documents language, as a free point;
   2. the layer's `notes`, in the order `notes` gives them: its points of attention, `free` ones included, then its `answer`s. Do not list the body's section of points of attention yourself: `notes` already gives every point of the body. An anchored point without `id` may restate a thread: compare it with the layer's threads, the entries with an `id`, on the same `path`, by what they say, not by their rank or lines. When it restates one, make the two one item, the thread. When in doubt, keep both, and say in each one's `**Avis**` that they may be the same point.
2. Then **the manual checks**, of every layer, bottom up, numbered `V1`, `V2`… across the whole stack: each unchecked box, `- [ ] <text>`, of the body's section that holds them.

A section written as plain text, without boxes, from a project whose instructions predate them: each of its items is an item of the review all the same, but nothing in it can be checked.

**No item in the whole stack**: say in one line that there is no item to judge, then go straight to step 5. Neither phase opens.

Done when you hold the numbered list of every item of the stack, or know that it is empty.

### 2. Present the reading phase

Sort the reading phase's items first, so that the human's attention goes where it is needed. An item is **trivial** when you propose `ok`, you have checked what it says against the diff, and neither rule below keeps it in full. In doubt, it is not trivial.

- **Design choices.** Hold each item yourself against this definition, whatever its text or its rank says of it:

  **A design choice** is a choice of structure that a module other than the one that carries it must know or depends on, and to which there was another credible solution: a split into modules, an interface, the direction of a dependency, the shape of stored or exchanged data, a library, a pattern others will have to follow. A detail internal to one module is none. In instructions, a file or a skill counts as a module: the file a rule lives in, who reads it and when, and a format that another reads are design choices; a text moved without changing who reads it is none.

  A design choice is trivial only when it applies an **accepted ADR**, which its line names in the reason: an ADR of the trunk, or one the stack writes because its change spec gives it. An ADR text only proposed in a point is not accepted, nor is an ADR that only a ticket standing for the change spec gives. Any other design choice is presented in full, one that departs from an ADR included. When the change spec, or the ticket that stands for it, holds the choice, its `**Avis**` says so and cites the passage: the human may never have approved it.
- **Never trivial**, even a design choice that applies an accepted ADR:
  - what changes the user's main path, can lose or expose data, acts under the human's name, or contradicts a functional spec or an ADR;
  - a point that says not to merge, or that comes with an ADR proposal;
  - a body point and a thread that may be the same point;
  - a thread whose rework answered by a question or a disagreement;
  - a manual check: only the human can do it.

Open on the trivial items, when there are any, those of the whole stack in one list, one line each, in the list's order:

```markdown
- 🔎 **E<n>** - **<title>** : <kind> · #<PR> · `<path>:<start>-<end>` ➡️ ok : <why it is trivial>
```

Then present every other item in full, in the list's order, each in this format, items separated by a line `---`:

````markdown
🔎 **E<n>** - **<title>** : <kind> · #<PR> · `<path>:<start>-<end>`

```diff
@@ -<old start>,<old count> +<new start>,<new count> @@
<the lines of the layer's diff around the range>
```

- L<n> : <note>
- L<n>-<m> : <note>

**Enjeu** : <the stake>

**Avis** : <your opinion, and why>

➡️ <the proposed verdict>
````

- **The header**, the same in a trivial item's line, where it ends before the `➡️`. `<title>` is a few words of your own, bold alone, the number bold alone, a dash between them and a colon after. `<kind>` is one of `point ancré` (an anchored point), `point libre` (a free point, an old decision to settle included) or `fil` (a human's thread a rework answered). The ` · `<path>:<start>-<end>`` part, both line numbers even when equal, is for a `point ancré` or a `fil` only. Nothing else goes in the header.
- **A `point ancré` or a `fil`**: the excerpt of the layer's diff around the range (`path`, from `start` to `line`), in a code block, as one or more chunks, then your notes, each anchored to the line or the range of lines of the file it comments, `- L<n> : …` or `- L<n>-<m> : …`. What the item says goes first, in notes on its range, so that it reads apart from yours: each message of a thread, a `point ancré`'s included, in a note of its own that opens on its author, `- L<n>-<m> : **<author>** : <message>`, its mark and rank `🤖 <n>/<m>` kept; the `text` of a `point ancré` from the body, in a note that opens on its mark and rank, `- L<n>-<m> : 🤖 <n>/<m> <text>`. Your own notes carry neither author nor mark.
- **A chunk** of the excerpt opens on its own header, `@@ -<old start>,<old count> +<new start>,<new count> @@`, both counts written even when equal to 1 and nothing after the second `@@`. Its numbers are those of the lines in the layer's real diff, and match the lines the chunk shows: when you trim one of git's hunks, work them out again rather than copy its header. A side the chunk shows no line of has count 0 and, as in git, the number of the line before. A chunk skips no line of the diff; to leave lines out, start a new chunk with its own header, never `[…]`. Every line a note cites, when the diff has it, is in a chunk.
- **A `point libre`**: no excerpt and no notes; the `**Enjeu**` opens on what the point says, its mark and rank first, `**Enjeu** : 🤖 <n>/<m> <text>`, then gives your stake in a paragraph of its own. An old decision to settle has no mark: its `**Enjeu**` opens on its box's text.
- **The mark and rank** of a body point are those its `check` opens on, else those its line carries in the body, as written there: `🤖` alone when the point has no rank.
- **The proposed verdict** of an item in full, one paragraph on its `➡️` line: `➡️ ok`, or `➡️ Demander : « <the request, in the human's voice> »`. For a proposed ADR, new or amended, it is the request to write it: `ok` would close the point with nobody writing it. A refused point can make later ones pointless: say so in their `**Avis**`.

You may spread the items over several messages, by layer for instance: they form one series until the human answers.

Every item keeps its number from step 1.

Done when every item of the reading phase is presented, in one line or in full.

### 3. Collect the verdicts

The human writes in these forms, in both phases, with `V<n>` for a manual check as with `E<n>`, and you understand them typed freely as well:

- **Verdicts**: a message whose lines are each `E<n> : <verdict>` or `V<n> : <verdict>`. `oui` adopts the proposed verdict; `en suspens` defers the item; any other text is the verdict itself. For a manual check, `reportée`, with or without a reason, postpones it, the human giving the reason themselves, `sans raison donnée` when they give none; `oui` on an `ok si` gives it passed, and any other text is what the human observed: draw from it the failure, in the human's voice, and confirm it by presenting the check again, its proposed verdict now that failure.
- **The trivial items**: once every item of the reading phase is presented, the human's first message of verdicts accepts each trivial item that is not reopened and that it does not name. When every item of the reading phase is trivial, any go-ahead does.
- **Reopening**: `Je rouvre E<n>`, on a trivial item, as long as its layer is not posted; a discussion of a trivial item reopens it too, whatever comes out of it. Present it in full, under its number and exact title: it has no verdict until the human gives one.
- **Discussion**: `Sur E<n>, pas encore un verdict : <text>`. Answer in text. Present an item already shown in full again, under its number and exact title, only when the discussion changes your opinion or your proposed verdict.
- **Going back**: `Je reviens sur E<n> : <text>`, which replaces the item's verdict, as long as its layer is not posted. On a posted layer, say so.
- **The state of the review**, whenever asked: the stack; the phase under way; each layer's state (skipped and why, review posted with its link and event, to review); each item with its verdict, sent or not; each test environment's state (planned, being prepared, ready, missing what, shut down and deleted).

In the reading phase, after each message of verdicts, present again, unchanged, each `E<n>` still without a verdict, until each has one, `en suspens` included. The human's verdict prevails over your opinion.

Done when every `E<n>` has a verdict, `en suspens` included.

### 4. The checking phase

Open it after the message of verdicts that leaves each `E<n>` with a verdict, `en suspens` included. With no manual check in the stack, there is no checking phase: present again the deferred `E<n>`, as below, then go to step 5.

With at least one manual check, read [checking-phase.md](checking-phase.md) and follow it: the test plan, the preparation, the main repository, the checks.

**After the checks**, present again the deferred `E<n>`, unchanged, then, after each message of verdicts, each item still without a verdict or deferred, until every item has a verdict other than `en suspens`. `reportée` is one.

Done when every item of the stack has a verdict other than `en suspens`.

### 5. Show the submission

For each layer to review, turn its items' verdicts into its submission file, by this table:

| Item | Verdict | Submission |
|---|---|---|
| `point ancré` in a thread, or `fil` | ok | its id in `resolve` |
| `point ancré` in a thread, or `fil` | a change | the request in `replies`, `{"thread": "<id>", "body": "…"}` |
| `point libre`, or `point ancré` from the body | ok | its `check` in `checks`; nothing without a `check` |
| `point libre`, or `point ancré` from the body | a change | the request in `body`, quoting the point |
| box of an old *To settle* section | ok | its exact text in `checks` |
| box of an old *To settle* section | a change | the request in `body`, quoting the box |
| manual check | passed | its exact text in `checks` |
| manual check | moot | its exact text in `checks`, and why in `body` |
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

Write the files outside the repo, and do not show them. Show the submission instead, in one message, one section per layer to review, bottom up:

```markdown
📤 **#<PR>** - **<event>**

**Message** : <the review's body>

- ↩ E<n> · `<path>:<start>-<end>` : « <the reply> »
- ✓ E<n> · résolu
- ☑ E<n> · cochée : <the box's exact text>
- ☑ V<n> · cochée : <the box's exact text>
- ✗ E<n> · refusé : <text>
- ✗ V<n> · échouée : <text>
- ⏸ V<n> · reportée : <the reason>
```

`<event>` is `Commenter`, `Demander des changements` or `Approuver`, for `COMMENT`, `REQUEST_CHANGES` and `APPROVE`. One line per item the review carries, two for an accepted thread that a body point restates (`✓`, then `☑`): `↩` a reply in a thread, `✓` a resolved thread, `☑` a checked box, a passed or moot check's included, `✗` a point refused or a check failed, which go in the message, `⏸` a postponed check, which goes nowhere on GitHub. An accepted point from the body gets its `☑` line, with its `check`; without a `check`, it gets no line.

A text the human wants changed, change it; whenever a text or a verdict changes after this message, show that layer's section again before posting it.

Done when the human has seen the submission of every layer to review.

### 6. Post

The human says when to post, with each layer's event when they change it: `Poste les reviews : #<PR> <event> · #<PR> <event>`. Post the layers bottom up, one `submit` each, and note each review's link and event.

- **Code 1** with a `review` link: the review is posted, and `failed` names what was not done after it (a thread to resolve, the boxes to check): tell the human, who does it by hand.
- **Any failure** stops the posting there: say what is left to post. **Code 5**, refused: fix what its reason names and show that layer's section again. **Code 1** without a link: nothing of the layer is posted; show the error. GitHub allows one pending review per person on a PR: when the human already has one on this layer, they submit or discard it, then they say to post again.

When the human asks, post one layer before the end, once each of its items has a verdict other than `en suspens`. A posted layer no longer changes.

Done when every layer to review is posted, or the posting stopped.

### 7. Recap

The test environments stay in place until the recap, so that the human can redo a check while reading the submission. Just before it, shut down and delete them. Then, when you used the main repository, or set changes aside in it, bring it back as **Return** of [checking-phase.md](checking-phase.md) says, its last look for changes included.

End on this recap:

- each layer reviewed, with its review's link and event;
- the layers the human can approve now: nothing requested (a comment made by hand included), refused, failed or postponed, when they did not approve them already;
- the postponed checks, each with its layer and its reason;
- the test environments shut down and deleted, what is left and why, and, when you set changes aside in the main repository, what became of them: put back, or the name and commit of each stash kept; and any stash an interrupted session left;
- what failed after a submission, still to do by hand, and the layers left to post;
- the skipped layers, with their reason;
- next: `/rework-pr <PR>` when a posted review, or a comment the human makes by hand, requests a change, otherwise, once the PR is approved, the merge command, `gh pr merge <PR> --merge`, in a `bash` block of its own.

Done when each item above is given, or "nothing" for an empty one.
