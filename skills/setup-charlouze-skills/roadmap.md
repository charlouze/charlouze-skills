# Roadmap

The **roadmap** is the project's reminder of what to do next: one GitHub issue, always open, that gives the **objective** and the **path** to it, the issues that lead there, in order. It is a reminder, not an inventory: an issue that does not serve the objective stays off it, and the human may take any other issue without changing it.

## The issue

- **Its label** is `roadmap`, fixed, and its only one: no triage role, no category. An open issue that carries it is the roadmap.
- **Its title** is "Roadmap" in the documents language (in French: "Feuille de route").
- **Who writes what.** `/roadmap` alone writes the objective, `Next` and the order of the path, with the human. Whoever else writes in this issue leaves them as they stand.

## The body

Tools read this form: keep the headings, `Done when:`, `Why:`, `After:`, `After framing:` and `none` in English, as they are, and write the rest in the documents language.

```markdown
## Objective

<one or two sentences>

Done when: <what shows that it is reached>

## Path

1. #527 <title>
   - Why: <reason>
2. #523 <title>
   - Why: <reason>
   - After: #526
   - After framing: #527, #531

## Next

- <a later objective, in one line>

## To discuss

- <a point to call into question, with its issues>
```

- **`Objective` and `Path`** are always there; an empty path says `none`. **`Next` and `To discuss`** are there only when they hold something.
- **`Why`** is on every line of the path.
- **`After`** waits for the delivery of the issues it cites, **`After framing`** for their framing: that they carry the `ready-for-agent` role's label (`docs/agents/triage-labels.md`). Each is there only when there is such a wait, and stays in this body: declare no native blocker for it.

## What the path cites

Each parent already orders what it holds, so a line cites the parent:

- a change spec, a lot, a ticket without a parent, or an open `/wayfinder` map, whose single line stands for all it holds, its change specs included;
- never a sub-ticket, with one exception: a change spec, planned or written, of a closed map.

## The order

An issue comes after what it waits for. Then, from the first criterion to the last:

1. it leads to the objective;
2. it unblocks other issues;
3. it is a bug that gets in the way of use, or the continuation of recent work;
4. it is the oldest.

A path of more than ten lines or so means an objective too wide: tighten it, or split it and move the rest to `Next`. The human may keep the long path.
