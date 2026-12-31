---
name: new-ticket
description: Create a ticket from an idea or a bug. Use when the human asks to note one, or for a ticket before a grilling.
argument-hint: "<idea or bug>"
---

# New ticket

Capture what the human said as a ticket, in seconds. The human's words are your only source: leave the code unread, and the questions to the triage or the grilling that follows. Ask one question only when you cannot tell what the idea is.

`docs/agents/issue-tracker.md` gives the operations, and `docs/agents/triage-labels.md` the label of each role. Run `gh` as your instructions say, through the identity wrapper they give, if any.

## Steps

### 1. Look for a duplicate

Compare the idea with the titles of all the open tickets, raising the listing's limit when it cuts them short, and read only those that could say the same thing. When one does, create nothing: show its title, its content and its link, and go to step 3.

Done when one open ticket is shown as the duplicate, or none says the same thing.

### 2. Create the ticket

- **Title**: yours, short, naming the idea.
- **Body**: what the human said, and nothing they did not say: no cause, solution or criterion of your own.
- **Language**: the project's documents language (the `Language of produced documents` line of the instructions file).
- **Label**: one only, the `needs-triage` role's, or the `ready-for-human` role's when the message asks for a grilling right after. This holds for a bug too, and the `Drift` section does not apply: nothing is checked against a functional spec yet, and the category is the triage's to set.

Then show the title, the content and the link.

Done when the ticket exists with that one label, and the human has all three.

### 3. Follow up

- **The human discusses the ticket you created**: edit that same ticket, and show what changed. A duplicate stays as it is, unless the human asks you to change it or to start a grilling.
- **The message asks for a grilling**: start it now, on the ticket shown. When that ticket is a duplicate, first give it the `ready-for-human` role's label in place of its state role's, if any; its body and its other labels stay as they are.
- **Otherwise**, stop there.

Done when the ticket says what the human corrected, and the grilling asked for has started.
