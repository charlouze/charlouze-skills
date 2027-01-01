# Wayfinder

These instructions complete `/wayfinder`. Its modes, its map and its decision tickets hold; this file adds a ticket for each change spec the map leads to.

## The change specs of the map

A **planned change spec** is a child issue of the map that stands for one change spec to write: it carries neither a `wayfinder:` label nor the `change-spec` one. `/to-spec <ticket>` writes the change spec in that same ticket, which carries the `change-spec` label from then on: it is no longer planned, but **written**.

- **When.** Create one per change spec as soon as you know which change specs the map leads to, while charting or after a resolution, even when there is little to say yet. Until you know, the split stays in the map's **Not yet specified**.
- **What it says.** Its title names the change spec; its body says what the change spec will cover, in a few lines.
- **Its label** is the `ready-for-human` role's (`docs/agents/triage-labels.md`). This replaces, for these tickets only, `/wayfinder`'s rule that a map's tickets never carry a triage label.
- **What it waits for.** Each decision ticket of the map it waits for is its native blocker. A wait that no decision ticket carries goes in its body, and is over:
  - for fog, once it has left the map's **Not yet specified**;
  - for another change spec, once that one is written, or, when the body says it waits for its delivery, once its ticket is closed.

Create, attach and block them by the operations of `docs/agents/issue-tracker.md`, or by their fallbacks, in the same two passes as the decision tickets.

## Off the frontier

A change spec, planned or written, is no decision. The **frontier** is made of the children that carry a `wayfinder:<type>` label: add that filter to the frontier query. `/wayfinder` neither claims nor resolves one. When the human names a planned one, leave it as it is and give them the command that takes it: `/to-spec <ticket>`, after `/grill-with-docs <ticket>` when it still has something to settle.

The map is done when no decision ticket is open and no fog remains, even with change specs, planned or written, still open.

## Closing an issue

Every issue `/wayfinder` closes takes its reason from the `## Closing reasons` section of `docs/agents/triage-labels.md`: a resolved decision ticket closes as completed, one ruled out of scope as not planned.

## After each decision

When you record a resolution, or rule a ticket out of scope, hold that decision against every change spec of the map, planned or written:

- **It changes the split, or what a change spec waits for**: bring the planned ones up to date, title, body and blockers; create the missing ones; close each one that no longer has a purpose as not planned, or as a duplicate of the change spec that takes it over, with a comment saying why. A decision ticket you add in this session blocks each planned change spec that waits for it.
- **It touches a written change spec**: leave its text as it is, comment on its ticket what the decision changes, with the link to the decision, and say so in one line of your last message.

Done when every planned change spec matches the split and the waits as they now stand, and every written one the decision touches has its comment.
