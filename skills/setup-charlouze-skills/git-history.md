# Git history

How the agent shapes the git history of its pull requests, so that `main` tells the change, not its development. A **stack** is a sequence of pull requests, each one a **layer** based on the one below it, reviewed one by one and merged together; a single pull request is a stack of one layer, under the same rules.

## Whose history it is

The state of the pull request says who owns the history:

- **A branch without a pull request, or whose pull request is a draft**, is the agent's: rewrite it freely, pushed or already read. Reorder, split, squash, reword, fold a fix into the commit it fixes, then push with `--force-with-lease`.
- **A pull request ready for review** is the reviewer's: follow `During the review`.

**The one exception is a run's integration branch**, the branch where a run lays the commits of its tickets one after the other: while implementers work on it, nobody rewrites it, draft or not. Each only adds commits, pushed without force, and a correction of a commit already there is a `fixup!` or an `amend!`, folded at the end of the run.

Before a pull request becomes ready for review, its history is tidy: one commit per distinct change, each with its own message, and no commit that fixes another commit of the same pull request.

## Naming the ticket

Every ordinary commit that works on a ticket ends with `Refs #<ticket>`, among its trailers, and with one such line per ticket when it works on several. A `fixup!` carries none: it takes the ticket of the commit it targets. An `amend!` replaces that commit's message, so its own message keeps the `Refs` line.

## Folding a correction

To **fold** is to join a correction and the commit it targets into a single commit, without changing the final content of any file. Only the history that is yours is folded:

1. Commit each correction as `fixup! <subject of the commit it targets>`, or as `amend! <subject of that commit>` when it also corrects its message, then have the corrections tested and reviewed.
2. Note the current top, `<before>` (`git rev-parse HEAD`), and the commit the remote branch holds, `<pushed>`, when it is pushed. Fold without moving the commit the branch starts from:

   ```bash
   GIT_SEQUENCE_EDITOR=true git rebase --interactive --autosquash --keep-base origin/<trunk>
   ```

   `<trunk>` is the branch the pull request targets.

   Resolve a conflict toward the final content, which you know: that of `<before>`.
3. Check that the tree of the new top is the one of `<before>`: `git diff --exit-code <before> HEAD` shows nothing. Otherwise go back to it (`git reset --hard <before>`) and fold again. Check also that no `fixup!` or `amend!` is left: git leaves in place one whose target it does not find. Give it the subject of the commit it corrects, then fold again.
4. Push with `git push --force-with-lease=<branch>:<pushed> origin HEAD:<branch>`.

## During the review

These rules hold once the pull request is ready for review.

- **Never rewrite a layer ready for review**: no `rebase`, no `commit --amend`, no `push --force`. The reviewer then reviews only the commits added since their last pass.
- **A correction** of what a commit of the stack already does becomes a `fixup! <subject of that commit>`, or an `amend! <subject of that commit>` that also corrects its message. **A new change** becomes an ordinary commit. In your answer, to the review comment or to the human, say which of the two you chose.
- **A `fixup!` or `amend!` targets a commit of its own layer only**: the finalization folds the corrections layer by layer.
- **Propagate a correction up the stack** by a **propagation merge**, `git merge <parent branch>` and an ordinary push, but only in a layer that pushes anyway, because it has corrections of its own. An approved layer with nothing to change is only checked locally, by merging its parent without pushing: since the repository dismisses stale approvals, pushing the merge would cost the layer its approval.
- **Merge `main` into the stack only on a conflict**, by a merge into the bottom layer, reviewed like any other commit. Otherwise the finalization's rebase absorbs whatever `main` gained.
- **A misplaced fix moves during the review**, through visible commits (revert it in one layer, redo it in the right one), never during the finalization.

## Finalization

Only once the whole stack is approved, and only when the human asks for it, the **finalization** folds each correction into the commit it targets, drops the stack's merges while replaying the conflict resolutions they carry, and rebases onto the current `main`, without changing the diff of any layer: at the slightest difference, or at a conflict that no merge of the stack resolves, it gives up and pushes nothing. The human then merges the stack as a merge commit, titled by its top pull request: on `main`, `git log --first-parent` shows one line per stack.
