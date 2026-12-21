---
name: setup-charlouze-skills
description: Prepare this repo for the charlouze-skills plugin, on top of Matt's setup: the plugin block, in your instructions, moved with Matt's to AGENTS.md, the project's plugin settings, the GitHub settings of the git history policy, and a report of what is left to do. Safe to rerun.
argument-hint: "[documents language]"
disable-model-invocation: true
---

# Setup charlouze-skills

Prepare the repo for the plugin on top of what `/setup-matt-pocock-skills` left. Work in the working tree, and on GitHub only for the repository settings the human accepts.

## Rules

These hold at every step.

- **Matt's setup comes first.** This setup completes it and never stands in for it: when a prerequisite fails, stop with every file as it was.
- **Idempotent.** Add what is missing, update an instruction no human has edited, and settle an edited instruction with the human. An instruction is a text of the plugin this setup writes to complete a skill; the classification script (step 4) tells, for each one, whether it is untouched, edited, missing, removed by the human or dropped by the plugin, and what to do with it ([ADR 0009](../../docs/adr/0009-mise-en-place-met-a-jour-ses-consignes.md)). A declaration, a choice of the project, already present in a file is the human's, even when it differs from what this setup would write: keep it, and list it under **Kept** in the report. `docs/agents/grids.md` alone follows the default declaration while it is identical to an old one, as [grids-file.md](grids-file.md) says. Compare values, never bytes: formatting, key order and indentation are not changes.
- **Commands for the human.** Each command you give the human to run, a failed prerequisite's or the report's, goes in a `bash` block of its own, below its line, its values filled in. A command of a skill or a plugin follows the `Commands` line of the block ([claude-md-block.md](claude-md-block.md)), even before the block exists.
- **Show before writing.** Every change is shown to the human, then written only after its yes (steps 3 and 5).
- **Scope.** The working tree ends with the changes steps 3 and 4 planned and the human confirmed, uncommitted, and nothing more. On GitHub, only the repository settings the human confirmed change. Contexts (`GLOSSARY-MAP.md`, `docs/contexts/`) and their labels are created by the change that needs them, and other skills are the human's to run.

## Steps

### 1. Check the prerequisites

Check each one, then stop if any fails, listing every failure and what to do about it.

- **Matt's setup.** `CLAUDE.md` or `AGENTS.md`, at the repo root, holds an `## Agent skills` block, and `docs/agents/` holds `issue-tracker.md`, `domain.md` and `triage-labels.md`. What to do: run `/setup-matt-pocock-skills` (its triage section adds `triage-labels.md`), then rerun this setup.
- **GitHub tracker.** `docs/agents/issue-tracker.md` sends issues to GitHub. What to do: rerun `/setup-matt-pocock-skills` and pick GitHub; the plugin has no other tracker.
- **GitHub remote.** A remote of the repo points at `github.com`. Read the `[remote …]` sections of `.git/config`; when `.git` is a file, follow its `gitdir:` line, then that directory's `commondir`, to the config. What to do: create the GitHub repo if needed, add it as a remote (`git remote add origin https://github.com/<owner>/<repo>.git`), then rerun.

- **The plugin's history.** Run the classification script as step 4 says: exit code 3 means it needed the plugin's history, to compare the project's instructions with the plugin's past texts, and could not read it. What to do: `gh auth login`, or reconnect the network, then rerun; or rerun from a checkout of the plugin (`claude --plugin-dir`).

Done when every prerequisite holds. **The instructions file**, for the next steps, is the one the classification script reads: the `file` of its entries of the plugin block, at step 4.

### 2. Gather the signals

Signals inform the report; they stop nothing and change no file.

- **`gh`.** Run `gh auth status`. When it fails, or no shell is available to run it, the report asks for `gh auth login`: the plugin's skills write to GitHub through `gh`.
- **`gh stack`.** Run `gh extension list`. When no line names `github/gh-stack`, or no shell is available to run it, the report asks for the extension: the block's ``Stacked delivery with `implement-spec` `` and ``Stacked delivery with `implement` `` sections link the stack through it. The rest of the plugin works without it.
- **Competing flow plugins.** Find each enabled plugin of a competing flow, by the "Competing flow plugins" section of [competing-flows.md](competing-flows.md).
- **Missing grids.** Read the grids declaration that `grid-review` reads: `docs/agents/grids.md`, or [the default declaration](../grid-review/default-grids.md) when that file is missing. A declared grid is missing when none of your available skills bears its skill's short name, bare or after a `<plugin>:` prefix: `clean-code` is found as `clean-code` or as `code-craftsmanship:clean-code`. Note each missing grid's skill, and whether the default declaration names that skill too.

Done when every signal is known.

### 3. Place the blocks

Run the classification script as step 4 says, then plan, show and write the move of Matt's block and the plugin block to `AGENTS.md` by [place-blocks.md](place-blocks.md), with a yes of its own, before planning the rest.

Done when the move is written, refused, or there is nothing to move.

### 4. Plan the changes

First run the classification script, which reads the project and the plugin and writes nothing:

```bash
bash <this skill's directory>/scripts/classify-instructions.sh <repo root> <this skill's directory>/../..
```

When step 3 wrote the move, run it again. It prints a JSON document: `setupVersion`, the plugin commit the `Setup version` line may take, or `null`; `placement`, which step 3 reads; and one entry per instruction and for `docs/agents/grids.md`, with its `file`, its `kind` (`line` or `section` of the block, `tagged` for a tagged section, `file` for a file that is one instruction, or `declaration` for `docs/agents/grids.md`; a whole file has no `name`) and `name`, its `state`, its `action` (`none`, `update`, `add`, `remove`, `keep` or `ask`), its `from`, the plugin version it starts from, its `texts` (`from`, `project`, `plugin`), the plugin `commits` that changed its text since `from`, the `projectCommits` that edited or removed it in the project, both oldest first, for an instruction to settle that is edited and changed by the plugin since its `merge` (`text`, from `git merge-file`, its conflicts marked as they are, and the number of `conflicts`), and its `range` in the file, or for an absent one the line `after` which it goes. The files below apply each entry's action as it is, without comparing again; a file the script gives no entry for plans by its own rules. Exit code 3 stops the setup as step 1 says; any other failure too, with its message.

Then read each file below and plan its change by it, in this order.

- [claude-md-block.md](claude-md-block.md): the plugin block in the instructions file, its lines and its sections.
- [matt-files.md](matt-files.md): the plugin's tagged sections in Matt's `docs/agents/domain.md` and `triage-labels.md`, and the multi-context layout in `domain.md` and the instructions file.
- [grids-file.md](grids-file.md): the project's declaration of its grids, `docs/agents/grids.md`.
- [change-spec-file.md](change-spec-file.md): the instructions that complete `/to-spec`, `docs/agents/change-spec.md`.
- [git-history-file.md](git-history-file.md): the project's git history policy, `docs/agents/git-history.md`.
- [run-file.md](run-file.md): the project's reserved zones, `docs/agents/run.md`.
- [models-file.md](models-file.md): the model and effort of the project's grid and exploration subagents, `docs/agents/models.md`.
- [project-settings.md](project-settings.md): the project's plugin settings, `.claude/settings.json`.
- [github-settings.md](github-settings.md): the repository settings the git history policy needs, on GitHub.
- [competing-flows.md](competing-flows.md): a removal or a rewording for each instruction of `CLAUDE.md` or `AGENTS.md` that contradicts the flow.

Done when each file has its planned change, or "nothing to add".

### 5. Show and confirm

When step 4 planned no change, say the repo is already set up and go to step 7.

Otherwise show every planned change, then ask for a yes on each part below, separately. An answer the human already gave stands; ask only what is still open.

- **The plugin's changes**: the block, Matt's files, the grids file, the change spec file, the git history file, the run file, the models file and the settings, grouped by file: a unified diff for an existing file, the whole content for a new one. Under the diff of each instruction updated, added or removed, cite the plugin commits of its entry: short hash and title. One yes covers them all, including a yes the human gave with the command; the human may drop or amend any of them.
- **The GitHub settings**: the commands [github-settings.md](github-settings.md) planned, each with the settings it changes and what it changes beyond them. They change the repository for everyone, so only a yes given to them after they were shown applies them; the human may drop any of them.
- **Each instruction to settle**, an entry whose action is `ask`, on its own. It is the human's edit, so only an answer given to this question after it was shown settles it. A yes given earlier, with the command or to the plugin's changes, leaves the instruction as it is.
  - **Edited, changed by the plugin since** (`edited-stale`): show the edit, as a unified diff from `texts.from` to `texts.project`, under it its `projectCommits`; the plugin's change, as a unified diff from `texts.from` to `texts.plugin`, under it its `commits`; and the merge in full, its `merge.text` with each conflict resolved by you and flagged as resolved by you, never left marked. Recommend one of the merge, the project's version and the plugin's, with your reason. The answer chosen replaces the lines of its `range`; the project's version writes nothing.
  - **Removed** (`removed`): cite the project commit of its removal, the last of its `projectCommits`, show its plugin text, and ask whether to put it back, after the line `after`.
  - **Edited, dropped by the plugin** (`edited-obsolete`): show the edit, as a unified diff from `texts.from` to `texts.project`, under it its `projectCommits`, then the plugin `commits` that dropped it, and ask whether to remove it, so that the human can move what the edit holds elsewhere first.
- **Each contrary-instruction proposal**, on its own, shown as [competing-flows.md](competing-flows.md) says. It is the human's own text, so only a yes given to this proposal after it was shown applies it. A yes given earlier, with the command or to the plugin's changes, leaves the instruction as it is.

A part without its yes stays unwritten: carry on to step 6 with the rest, and the report lists it as proposed.

### 6. Write

Apply the changes that have their yes exactly as shown, with targeted edits that leave every other line of the file as it was. A write the session refuses stays unwritten: list it under **Left to you** with the content to write.

Apply the GitHub settings that have their yes as [github-settings.md](github-settings.md) says.

A contrary-instruction proposal that gets its yes after the report is applied the same way, then reported in one line.

### 7. Report

End on this report. Write each heading, and under it one line per item; write "nothing" under an empty heading.

- **Written**: the move of the blocks to `AGENTS.md`, when step 3 wrote it; each file created or changed, with the instructions added, updated and removed, apart, and each GitHub setting applied. Say which commit the `Setup version` line moved to, or why it did not move: the plugin's changes had no yes, or the script gave no `setupVersion`.
- **Kept**: each value and each edited instruction left as the human set it, and the value this setup would have written. An edited or removed instruction cites the commit of its edit, the last of its `projectCommits`: short hash and title, or "not committed yet" when it has none.
- **Left to you**:
  - Install the plugins for this project, since the project settings alone do not install `mattpocock-skills` (it lives outside its marketplace): in a terminal at the repo root, `claude plugin marketplace add charlouze/charlouze-skills` if that marketplace is unknown, then `claude plugin install charlouze-skills@charlouze-skills --scope project`, which pulls `mattpocock-skills` as a dependency; or the same through `/plugin` in a session. Then `/reload-plugins`. Each collaborator runs the install once. Under Codex, give Codex's commands instead: add Matt's marketplace, `mattpocock/skills`, and ours, `charlouze/charlouze-skills`, each if Codex does not know it yet, then install both plugins, `mattpocock-skills@mattpocock` first, since our Codex manifest declares no dependency, then `charlouze-skills@charlouze-skills`. Codex installs a plugin for the user, not for a project: the project's plugin settings stay Claude Code's.
  - `gh auth login`, when step 2 found `gh` disconnected or could not check it.
  - `gh extension install github/gh-stack`, when step 2 found the extension missing or could not check it: until then, `/implement-spec`, and `/implement` given several tickets, cannot link their stack.
  - When your instructions have you act on GitHub under the human's identity, offer the agent one of its own, as an option:
    - what to create: a GitHub App for the agent, and a wrapper that runs a `git` or `gh` command with the App's token and as its author, which the human's instructions make the agent use for every such command;
    - what it brings: the human can approve the pull requests the agent opens, whereas GitHub lets no one approve their own; the anchored points of attention land on their ranges; the history tells the agent's commits from the human's;
    - where to declare it: in the human's own instructions, never in the project's, since each human of the repository runs their own agent. Name the file: `~/.codex/AGENTS.md` when you run under Codex, or when `~/.claude/CLAUDE.md` imports it; otherwise `~/.claude/CLAUDE.md`. Read `~/.claude/CLAUDE.md` only to look for that import, and write neither file.
  - Each GitHub setting still missing, declined, unapplied for want of rights, or unread: its command written out in full, from [github-settings.md](github-settings.md).
  - Each missing grid step 2 found, by its skill. When the default declaration names it, its skill is one of wondelai's: add the command that installs that skill alone, `npx skills add https://github.com/wondelai/skills --skill <skill>`, written out in full for each missing one. Never point to wondelai's plugins, which bring many skills that are not grids. Any other missing grid is the human's to install, or to drop from `docs/agents/grids.md`. This setup installs nothing.
  - For each competing flow plugin step 2 found: the file that enables it, `/plugin disable <plugin>@<marketplace>`, then `/reload-plugins`.
  - Each instruction to settle left without an answer: its question written out again in full, with the merge as step 5 showed it, conflicts resolved, never a pointer to where step 5 showed it.
  - Each contrary instruction still in `CLAUDE.md` or `AGENTS.md`, kept by the human or awaiting its yes: quote it, with its proposal written out again (the removal, or the reworded text), never a pointer to where step 5 showed it.
  - The move of the blocks to `AGENTS.md`, when step 3 found one to make and it had no yes: its diff written out again, and its reason, as [place-blocks.md](place-blocks.md) says.
  - Review, then commit the changed files. This setup never commits.
- **Cloud sessions**: they do not install the plugins a repo declares; there, the flow is complete only through organisation (server-managed) settings.
- **Next**: work as usual with Matt's flow; once you have reviewed a stack delivered by `/implement-spec`, or by `/implement` given several tickets, run `/rework-stack` to have your review comments answered. On a project that already has code, run `/adopt-context` to give its existing contexts their functional spec. A new context, its functional spec and its `context:<name>` label are created by the change that needs them, never by this setup. Rerun this setup after the plugin changes or after a rerun of `/setup-matt-pocock-skills`.
