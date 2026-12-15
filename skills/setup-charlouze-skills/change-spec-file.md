# The change spec file

`docs/agents/change-spec.md` holds the instructions that complete `/to-spec`: the `Contexts`, `Spec delta` and `Risks` sections of a change spec, its flag by exception, the grids it goes through and the human's review of its blocks before publishing. The block's `Change spec` line points `/to-spec` at it.

## Planning the change

The file is one instruction: plan it by the entry of the classification script (step 3) whose `file` is `docs/agents/change-spec.md`, by its `action`, as [the CLAUDE.md block](claude-md-block.md#planning-the-change) plans its entries. Its plugin text is the content of [change-spec.md](change-spec.md), copied exactly; `add` creates the file with it, and `remove` deletes the file. Under **Kept**, name it by its path.
