# The checking phase

What step 4 of [the guided review](SKILL.md) does with the stack's manual checks, from the test plan to their presentation.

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

**The main repository**, the checkout the worktrees hang from, when an environment must live there: note its branch. If it has changes, show its changed files and ask the human what to do with them: discard them (offer this first), set them aside in a stash named after the stack, `guided-review #<top PR>`, or keep them. Kept changes are never touched: nothing is prepared over them, and that environment's checks are postponed, without being presented, each with the verdict `reportée` and the reason `le dépôt principal a des modifications gardées`. At the end, step 7 of the skill brings the main repository back.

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
