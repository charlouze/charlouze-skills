# Placing the blocks

The project's instructions live in `AGENTS.md`, which `CLAUDE.md` imports, so that Claude Code and Codex both read them ([ADR 0010](../../docs/adr/0010-consignes-dans-agents-md.md)). This step moves there Matt's block, `## Agent skills`, and the plugin block, `## charlouze-skills`, with the human's yes.

## Planning the move

Plan it by the classification script's `placement` (step 4): the script alone tells where each block is and what to do with it. Apply each action as it is, without comparing again.

`placement` gives `file`, the instructions file once the move is made; for Matt's block, `agentSkills`, and for the plugin block, `pluginBlock`, the `files` that hold it, each with its `range`, `AGENTS.md` first, and its `action`; and `import`. Its actions:

- **`none`**: nothing. With no `files`, the block is in neither file: there is nothing to move, and step 4 adds the plugin block.
- **`move`**: delete the lines of its `range` from `CLAUDE.md`, with the blank line before them, and add them at the end of `AGENTS.md`, one blank line after its last line. Create `AGENTS.md` when it is missing. Matt's block goes before the plugin block.
- **`replace`**, for Matt's block only: its lines in `CLAUDE.md`, the newest since Matt's setup has just written them there, take the place of the lines of its `range` in `AGENTS.md`, and leave `CLAUDE.md` as a `move` does. The `### Domain docs` line Matt rewrites there is redone at step 4, by the layout rule of [matt-files.md](matt-files.md).
- **`remove`**, for the plugin block only: the one in `AGENTS.md` stays; delete the lines of its `range` from `CLAUDE.md`, with the blank line before them.
- **`import: add`**: the line `@AGENTS.md` goes at the top of `CLAUDE.md`, one blank line before what follows. Create `CLAUDE.md` with it when it is missing. A `CLAUDE.md` left with this line alone keeps it: without it, Claude Code does not read `AGENTS.md`.

Every line number is the file's as it stands: delete from the bottom of `CLAUDE.md` up, then add the import. The rest of `CLAUDE.md`, what the human wrote outside the two blocks, stays where it is, and an existing `AGENTS.md` loses nothing.

## Show and confirm

With every action `none`, there is nothing to move: go to step 4.

Otherwise, show the move, grouped by file: a unified diff of `CLAUDE.md`, and one of `AGENTS.md`, or its whole content when it is new. Ask for a yes to the move, on its own: a yes given earlier, with the command, leaves the files as they are.

- **With its yes**, write the move as shown, then go to step 4, whose classification reads the moved files.
- **Without it**, write nothing, and go to step 4, whose classification reads the blocks where they are. The report lists the move under **Left to you**, written out again, with its reason: Codex does not read instructions left in `CLAUDE.md`, and Claude Code does not read an `AGENTS.md` that `CLAUDE.md` does not import. The question comes back at each rerun.
