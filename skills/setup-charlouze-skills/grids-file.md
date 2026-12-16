# The grids file

`docs/agents/grids.md` declares the grids that `grid-review` applies in this project: which skill judges, at which hook points, over which zone of the code, and the lines it leaves out. The setup writes the default declaration there in full, so that the human sees what they can change; the block's `Grids` line points at it.

## Planning the change

It is a declaration, yet it follows the default while it is identical to it. Plan it by the classification script's entry (step 3) whose `file` is `docs/agents/grids.md`, of kind `declaration`, by its `action`:

- `add`, no `docs/agents/grids.md`: plan it with the content of [default-grids.md](../grid-review/default-grids.md), copied exactly.
- `none`: nothing.
- `update`, identical to an old default: replace the whole file with the current default, among the plugin's changes.
- `keep`, adapted to the project: never touch it. List its path under **Kept**, with "the default declaration" as the value this setup would have written, never its content. When the entry has `commits`, the default changed since the file's `from`: say in a few words what it changed, from the diff between `texts.from` and `texts.plugin`, and cite each commit, short hash and title, so that the human judges what to take up.

`CODING_STANDARDS.md` never names a grid: the Standards axis of `code-review` would apply it a second time, as a hard rule. Plan nothing in it.
