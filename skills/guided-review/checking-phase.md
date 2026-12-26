# The checking phase

What step 4 of [the guided review](SKILL.md) does with the stack's manual checks, from the test plan to their presentation. **On request** holds for a test environment the human asks for, manual checks or not, with **The preparation** and **The main repository**.

**The test plan.** Group the manual checks into the test environments they need, at the top of the layers reviewed, since that is what will be merged, and show the plan, in one block:

```markdown
🧪 **Plan de test**

- **<environment name>** : <the code tested, the top of the layers reviewed, #<PR>> · <what you will launch in it> · <what needs the human, or rien>
- …

Ordre : <name> : V<n>, V<m> · <name> : V<k>

➡️ Je prépare les environnements ?
```

The line `➡️ Je prépare les environnements ?` is fixed. Launch nothing for these checks before the human accepts the plan, by `oui` or any go-ahead: a message that does not accept it leaves the plan waiting; answer it, show the plan again when it changes, and take it up at the go-ahead. An environment whose checks are all proposed `reportée` or moot launches nothing: its line says so.

**The preparation.** At the go-ahead, prepare and launch, at the top of the layers reviewed, everything that needs neither the human's eyes nor their hands. How to run the product is yours to know, and so is where each environment lives: a worktree of its own, or the main repository when the product requires it. What cannot be prepared, a secret, a device, an account, is left to the human, in the `**À faire**` of its checks. An environment that fails to get ready: say so when you present its checks, and each either leaves the human the missing gesture in its `**À faire**`, or is proposed `reportée`.

**The main repository**, the checkout the worktrees hang from: you need it only when an environment must live there. **Return** comes at step 7 of the skill.

- **Note.** The first time you need the main repository, note its branch, or its commit when no branch is checked out. Note also any stash already named exactly `guided-review #<top PR>`: an interrupted session left it there. Leave it as it is, and tell the human about it.
- **Set aside.** Each time you are about to use it, or to have a subagent use it, and once more before the return, look for changes in it. When there are any, set them aside without asking, untracked files included, and say so: `git stash push --include-untracked -m "guided-review #<top PR>"`. Note the stash's commit, the first in `git stash list --format='%H %gs'` whose message, after `On <branch>: `, is exactly that name, and find the stash again by that commit, never by its position: the worktrees share one list of stashes.
- **Return.** At the end, an early stop included, switch back to what you noted, then apply the stashes you set aside, from the oldest to the newest, each by its commit (`git stash apply <commit>`), with `git add --all` after each one so that the next can touch the same files. Once they have all had their turn, unstage everything (`git reset`), then drop each one that applied, looking up its current `stash@{n}` from its commit just before each drop.
- **A return in conflict.** When a stash does not apply cleanly, undo it before the next one: `git reset --hard`, delete the files still untracked among those it put back (`git stash show --only-untracked --name-only <commit>`), then apply again those that had applied, as **Return** says. Keep the stash, and give the human its name and its commit.

**On request.** What a test environment the human asks for adds:

- **Your reply** is free text, outside the strict format: how to reach the environment once it is ready, or what keeps it from being ready, and the gestures left to the human.
- **The review goes on where it was.** A test plan that is waiting still waits for its own go-ahead.
- **What the human observes there and wants changed** goes in the `body` of the review of the layer that brings the behaviour; ask which one when you cannot tell. It is no item: it gets no number, and the submission shows it in the `**Message**`.
  - **That layer is `skipped`, or its review already posted**: use the nearest layer above whose review is still to post, naming in the text the layer that brings the behaviour: `/rework-stack` does not read an approved layer's comments, but takes a request down to the layer it concerns.
  - **No such layer is left**: say so. The human comments it themselves, on the PR of that layer or of the nearest one above it, neither approved, draft nor above a draft, or else keeps it for after the merge.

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
