---
name: roadmap
description: Agree with the human on the project's roadmap, its objective and the issues that lead to it. Use when the human asks to create or revise the roadmap, or when an instruction says to run it.
argument-hint: "[closed map]"
---

# Roadmap

Agree on the roadmap with the human, from a complete proposal they correct. The same steps create it and revise it.

`docs/agents/roadmap.md` gives the form of the issue, what the path cites, the criteria of its order and its length; `docs/agents/issue-tracker.md` gives the operations. Run `gh` as your instructions say, through the identity wrapper they give, if any.

**The human's yes comes first**: nothing is written on the issue tracker before step 4.

## Steps

### 1. Read

- **The roadmap**: the open issue labelled `roadmap`, if there is one. When several carry the label, show them and ask which one to keep, saying that the others will close as its duplicates. Wait for the answer, then take into your proposal what the others hold that still matters.
- **The open issues**, all of them: raise the listing's limit when it cuts them short. Titles, labels and parents first, then the body of each one that could serve the objective.
- **The recent deliveries**: the issues closed and the pull requests merged in the last thirty days.
- **Each closed map**, given as argument or still cited by the path: its body, and each of its change specs, planned or written, with its state.

Done when there is one roadmap to start from, or none, every open issue is either ruled out by its title or read, the recent deliveries are listed, and you know the state of every change spec of each closed map.

### 2. Propose

Show the complete text of the issue, objective and path included. Start from the present roadmap when there is one, and keep what still holds; its path cites open issues only, in its lines and its waits.

Then ask the questions that remain, and only those, as `docs/agents/question-rounds.md` says. A question remains when its answer would change the text and nothing you read settles it:

- each point of `To discuss`;
- a path longer than `docs/agents/roadmap.md` allows: recommend one of the ways out it gives;
- what becomes of a closed map's objective, as **A closed map** says;
- any other choice you made that the human could reasonably make otherwise.

With no question, the text shown is the one of step 4: ask for the yes at once.

Done when the complete text is shown, and each point of the list above is asked, or settled by what you read.

### 3. Revise

Take each answer into the text. A point of `To discuss` leaves it once settled. When the objective changes, build the path again from the open issues and show it again, with the questions it raises.

Done when every question is answered and the text follows the answers, and when the path leads to the objective as it now stands and cites open issues only, in its lines and its waits, each line with its reason.

### 4. Write

1. Show the whole text, and ask for a yes on it. A correction brings the whole text back, for a new yes.
2. On the yes, read the issue again. When it changed since you read it, take the change in, and go back to 1.
3. Write the title and the body, on the same issue, or on a new one when there is none. Create the `roadmap` label when it is missing, and leave the issue with that label alone.
4. Close the other issues that carried the label, when step 1 found several, as duplicates of the one kept, as the `## Closing reasons` section of `docs/agents/triage-labels.md` says.

Done when the issue holds, word for word, the text that had the yes, and is the only open one labelled `roadmap`. Give its link.

## A closed map

For a closed `/wayfinder` map, given as argument or still cited by the path, the proposal also says what becomes of it:

- **Its objective.** Ask whether to merge it into the present objective, to put it in `Next`, or to put it ahead of the present one, which then goes to `Next`. Without a roadmap, propose one whose objective is the map's.
- **Its line** gives way to its change specs still open, planned or written, each at its place in the order.
- **Each wait on the map** moves to those of its change specs it depends on, and is dropped when they are all delivered.
