# Taking a ticket out

What [the rework](SKILL.md) does when the human asks to take a ticket out of the PR: its work is kept on a branch of its own, and nothing of it stays in the PR. The subagent follows **In the history**; the session, **On GitHub**.

## In the history

1. **Which tickets.** The one the human names, and those of the PR that build on it: a ticket it blocks (`gh api repos/<owner>/<repo>/issues/<n>/dependencies/blocking --jq '.[].number'`), or one whose commits do not apply, or fail the tests, without it. When no ticket would be left in the PR, take none out: the response is a question.
2. **Which commits.** Those whose `Refs #<ticket>` lines name them. Split a commit that also names a ticket that stays, each part naming its own ticket.
3. **Put them last.** By a rebase that does not move the commit the branch starts from, order the commits so: first those that stay, then those that go out, grouped by ticket, each ticket after the ones it builds on. The tree of the new top is the one from before, as when folding: check it with `git diff --exit-code <top before> HEAD`.
4. **Give each ticket its branch.** Each ticket's branch ends at the last of its commits, named `<head>-out-<ticket>`, or another name when `origin` already has it. It also holds the tickets under it: a relaunch replays only the ticket's own commits.
5. **Cut.** Reset `rework/<head>` to the last commit that stays, then run the project's tests. A failure there most often means that another ticket builds on those taken out: go back to step 1 with it. Otherwise what stays needs a fix: make it as a correction, in the next section of [the work](work.md).

An element of the PR on the code of a ticket taken out gets as its answer that its ticket is out, with the request carried over to it.

**Report**, for each ticket taken out: its number, its branch and that branch's commit; why it is out (asked, or built on which ticket); and the requests of the review that bear on it, with their links, for whoever takes it up.

## On GitHub

1. **The body.** Take out what names only tickets that are out: their `Closes #<ticket>` line, their evidence, their points of attention and their manual checks. What also names a ticket that stays keeps that one alone, if it still holds. Take out too the `Closes` of a parent that has a ticket out, and make the title, the *Summary* and the *Merge Danger* say only what the PR still delivers. Then check the links: `gh pr view <PR> --json closingIssuesReferences --jq '.closingIssuesReferences[].number'` no longer gives them.
2. **The points posted in threads.** For each point of the agent's that names only tickets that are out: when nobody answered it, delete it (`gh api -X DELETE repos/<owner>/<repo>/pulls/comments/<id>`), its text kept by the next step; otherwise leave the thread, whose answer says that its ticket is out.
3. **The ticket.** Comment on each ticket taken out, so that a relaunch finds it: that it is out of the PR, by its link, and why; the link to its branch; the requests that bear on it; and the points of attention and manual checks taken out of the PR, as they were written; and that its relaunch follows the `Relaunch` clause of `docs/agents/delivery.md`. Leave it open, its labels as they are.
