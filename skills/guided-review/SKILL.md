---
name: guided-review
description: Review a whole stack of PRs with the human in two phases, in a strict format: read every layer first; in the reading phase, present the trivial items in one line each, then in full each layer's points of attention and a rework's answers, and collect the human's verdicts in any order; then open the checking phase on a test plan, prepare and launch the test environments only once the human accepts it, and present the manual checks, each with its environment, the human's gesture and what to look at; then show the submission of the whole stack and post one GitHub review per layer, bottom up, under the human's name, when they say so.
argument-hint: "[a PR of the stack]"
disable-model-invocation: true
---

# Guided review

A **stack** is a sequence of PRs, each based on the one below, reviewed one by one and merged together; each PR is a **layer**. The human runs the **guided review** in a fresh session after a run or a rework, to judge with you the **items** the stack submits to them: its **points of attention**, the human's threads a rework answered, and its **manual checks**. The review runs in two phases. In the **reading phase**, the human judges on the diff the points of attention and the threads. In the **checking phase**, opened once each of these has a verdict, they make the manual checks in the **test environments** you prepare, at the top of the layers reviewed, once they accept your **test plan**. You list the **trivial** items, those you propose to accept because nothing is left to decide, in one line each; for each other item you give its **stake**, what a wrong verdict costs, your **opinion**, and a **proposed verdict**; the human gives their **verdict**: accept it, ask for a change, or leave it **deferred**; a manual check may also be **postponed** to the next guided review, or be **moot**. Once every item has one, you show the **submission**, one review per layer, and post it under the human's name when they say so, so that `/rework-stack`, run afterwards in any session, reads it like any other review.

Write in the project's documents language, except the format's fixed marks and words, written exactly as below whatever that language: a bb plugin reads them to show the review (ADR 0007). The human reads them too: keep to them even outside bb.

## The script

`bash <this skill's directory>/scripts/guided-review.sh`, whose header gives its commands, outputs and codes. It is the only way the guided review reads the threads and posts the verdicts.

- `notes <PR>`: the stack, bottom to top, each layer either `skipped` or with its `source` and its `notes`, in one ranking: every **point of attention** of the layer, from its threads or its body, by `rank`, then a rework's answers to the human's threads (`answer`). A point is anchored (`note`, with its `path`, `start` and `line`) or free (`free`); an entry with an `id` is a **thread to judge**, one without lives in the body, its `text` given, with its `check`, the exact text of its unchecked box, when its line starts on `- [ ] `. A point whose box is checked is already accepted: `notes` leaves it out.
- `submit <PR> <file>`: posts one layer's review from a submission file.

**The script acts under the human's identity, always.** It drops `GH_TOKEN` and `GITHUB_TOKEN` itself, so `gh` falls back on the human's own account. Run it as your instructions run any `gh` command, identity wrapper included: the script overrides it. On **code 4**, the identity is not a user: tell the human to log in with `gh auth login`, in a `bash` block of its own, and stop.

**What you read yourself**, posting nothing: a layer's diff, by `git` (`git fetch`, then `git diff origin/<base>...origin/<head>`), and its PR body (`gh pr view <n> --json body`), for its manual checks, and for the mark and rank of a body point that has no `check`. The points of attention and a thread's messages come from `notes` only.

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

Done when you hold the numbered list of every item of the stack, with at least one.

### 2. Present the reading phase

Sort the reading phase's items first, so that the human's attention goes where it is needed. An item is **trivial** when you propose `ok`, you have checked what it says against the diff, a wrong verdict would cost next to nothing, and it leaves the human nothing to choose. A manual check is never trivial: only the human can do it. Never trivial either: a point that says not to merge, or that comes with an ADR proposal; a body point and a thread that may be the same point; a thread whose rework answered by a question or a disagreement. In doubt, it is not trivial.

Open on the trivial items, when there are any, those of the whole stack in one list, one line each, in the list's order:

```markdown
- 🔎 **E<n>** - **<title>** : <kind> · #<PR> · `<path>:<start>-<end>` ➡️ ok : <why it is trivial>
```

Then present every other item in full, in the list's order, each in this format, items separated by a line `---`:

````markdown
🔎 **E<n>** - **<title>** : <kind> · #<PR> · `<path>:<start>-<end>`

```diff
<the diff excerpt around the range>
```

- L<n> : <note>
- L<n>-<m> : <note>

**Enjeu** : <the stake>

**Avis** : <your opinion, and why>

➡️ <the proposed verdict>
````

- **The header**, the same in a trivial item's line, where it ends before the `➡️`. `<title>` is a few words of your own, bold alone, the number bold alone, a dash between them and a colon after. `<kind>` is one of `point ancré` (an anchored point), `point libre` (a free point, an old decision to settle included) or `fil` (a human's thread a rework answered). The ` · `<path>:<start>-<end>`` part, both line numbers even when equal, is for a `point ancré` or a `fil` only. Nothing else goes in the header.
- **A `point ancré` or a `fil`**: the excerpt of the layer's diff around the range (`path`, from `start` to `line`), in a code block, then your notes, each anchored to the line or the range of lines of the file it comments, `- L<n> : …` or `- L<n>-<m> : …`. What the item says goes first, in notes on its range, so that it reads apart from yours: each message of a thread, a `point ancré`'s included, in a note of its own that opens on its author, `- L<n>-<m> : **<author>** : <message>`, its mark and rank `🤖 <n>/<m>` kept; the `text` of a `point ancré` from the body, in a note that opens on its mark and rank, `- L<n>-<m> : 🤖 <n>/<m> <text>`. Your own notes carry neither author nor mark.
- **A `point libre`**: no excerpt and no notes; the `**Enjeu**` opens on what the point says, its mark and rank first, `**Enjeu** : 🤖 <n>/<m> <text>`, then gives your stake in a paragraph of its own. An old decision to settle has no mark: its `**Enjeu**` opens on its box's text.
- **The mark and rank** of a body point are those its `check` opens on, else those its line carries in the body, as written there: `🤖` alone when the point has no rank.
- **The proposed verdict** of an item in full, one paragraph on its `➡️` line: `➡️ ok`, or `➡️ Demander : « <the request, in the human's voice> »`. A refused point can make later ones pointless: say so in their `**Avis**`.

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

**The test plan.** Group the manual checks into the test environments they need, at the top of the layers reviewed, since that is what will be merged, and show the plan, in one block:

```markdown
🧪 **Plan de test**

- **<environment name>** : <the code tested, the top of the layers reviewed, #<PR>> · <what you will launch in it> · <what needs the human, or rien>
- …

Ordre : <name> : V<n>, V<m> · <name> : V<k>

➡️ Je prépare les environnements ?
```

The line `➡️ Je prépare les environnements ?` is fixed. Launch nothing before the human accepts the plan, by `oui` or any go-ahead: a message that does not accept it leaves the plan waiting; answer it, show the plan again when it changes, and take it up at the go-ahead. An environment whose checks are all proposed `reportée` or moot launches nothing: its line says so.

**The preparation.** At the go-ahead, prepare and launch, at the top of the layers reviewed, everything that needs neither the human's eyes nor their hands. How to run the product is yours to know, and so is where each environment lives: a worktree of its own, or the main repository when the product requires it. What cannot be prepared, a secret, a device, an account, is left to the human, in the `**À faire**` of its checks. An environment that fails to get ready: say so when you present its checks, and each either leaves the human the missing gesture in its `**À faire**`, or is proposed `reportée`.

**The main repository**, the checkout the worktrees hang from, when an environment must live there: note its branch. If it has changes, show its changed files and ask the human what to do with them: discard them (offer this first), set them aside in a stash named after the stack, `guided-review #<top PR>`, or keep them. Kept changes are never touched: nothing is prepared over them, and that environment's checks are postponed, without being presented, each with the verdict `reportée` and the reason `le dépôt principal a des modifications gardées`. At the end, step 7 brings the main repository back.

**The checks.** Present the checks of each environment once it is ready, in the plan's order, each in full, never in one line, items separated by a line `---`:

```markdown
🔎 **V<n>** - **<title>** : vérification · #<PR>

**Environnement** : <environment name>

**À faire** : <the human's gesture>

**À regarder** : <what must be looked at>

**Enjeu** : <the stake>

**Avis** : <your opinion, and why>

➡️ <the proposed verdict>
```

The header is that of an item, with `V<n>`, the kind `vérification` and the layer's PR, without a range. The proposed verdict, one paragraph on its `➡️` line:

- `➡️ ok si <what must be seen>`, the usual one;
- `➡️ reportée : <the change requested that touches it>`, when a verdict of the reading phase requests, on the check's layer, a change that touches what it checks;
- `➡️ ok : sans objet, #<PR> remplace ce comportement`, when a layer above replaced the behaviour it checks: the check is **moot**, and its `**Avis**` says what replaces it.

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
- **`body`** is never empty: when nothing goes there, a one-line summary of what was reviewed.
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

The test environments stay in place until the recap, so that the human can redo a check while reading the submission. Just before it, shut down and delete them. Then, when an environment lived in the main repository, switch it back to the branch noted in step 4, and apply the stash set aside then, if any, dropping it once applied; when it has changes by then, touch nothing.

End on this recap:

- each layer reviewed, with its review's link and event;
- the layers the human can approve now: nothing requested, refused, failed or postponed, when they did not approve them already;
- the postponed checks, each with its layer and its reason;
- the test environments shut down and deleted, what is left and why, and, when an environment lived in the main repository, its state: its branch, and the stash that still holds the changes set aside, if any;
- what failed after a submission, still to do by hand, and the layers left to post;
- the skipped layers, with their reason;
- next: `/rework-stack <PR>` when a posted review requests a change, `/finalize-stack <PR>` otherwise, in this session or another.

Done when each item above is given, or "nothing" for an empty one.
