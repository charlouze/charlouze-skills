# The whole-file instructions

Some instructions are a whole file of `docs/agents/`, whose plugin text is the file of this skill of the same name:

- `docs/agents/change-spec.md`, [change-spec.md](change-spec.md): the instructions that complete `/to-spec`, the `Contexts`, `Spec delta` and `Risks` sections of a change spec, its flag by exception, the grids it goes through and the human's review of its blocks before publishing. The block's `Change spec` line points `/to-spec` at it.
- `docs/agents/git-history.md`, [git-history.md](git-history.md): the project's git history policy. The block's `Git history` line points at it.
- `docs/agents/stacked-delivery.md`, [stacked-delivery.md](stacked-delivery.md): the stacked delivery, of `/implement-spec` and of `/implement` given two or more tickets. The block's `Stacked delivery` line points at it, and its `Run` line names it.

## Planning the change

Each file is one instruction: plan it by the entry of the classification script (step 4) whose `file` is its path, by its `action`, as [the plugin block](claude-md-block.md#planning-the-change) plans its entries. Its plugin text is the content of its file in this skill, copied exactly; `add` creates the file with it, and `remove` deletes the file. Under **Kept**, name it by its path.
