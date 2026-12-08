---
name: whatsnext
description: "Work out what to pick up next in this repo. Reads any roadmap or todo markdown, the GitHub issue list, and enough of the codebase to rank the priority list. Use when the user says \"what's next\", \"what should we work on\", \"what's on the todo list\", or \"where did we leave off\"."
---

# whatsnext

Figure out what is next on the todo list for this repo.

## Missions first

If the repo has a `mission:active` issue (conventions: `../retriage/CONVENTIONS.md`),
run `../retriage/queue.sh` and lead with it: the active mission, its progress, when
its exercise last ran and how many PRs merged since, then its next ready ticket. If the exercise
hasn't run in a few merged PRs, recommend running it before picking anything else, since its
result decides what's next. Off-mission work comes after, and only as an option for the user to
pick. If the repo has no missions and the issue list is long or unranked, suggest `retriage`.

## Steps

1. Read `NEXTSTEPS.md` for where each line of work left off: the local copy, plus every remote
   branch's copy (`git fetch`, then `git show origin/<branch>:NEXTSTEPS.md`), since other clones'
   threads live on their branches until they merge. Start from its "At a glance" section. Then consult any roadmap or todo markdown
   (e.g. `ROADMAP.md`, `TODO.md`, `SUMMARY.md`) — read whichever exist.
2. Check the GitHub issue list for this repo, if any (`gh issue list`), for open items.
3. Get a thorough understanding of the current state of the repo — recent commits, in-progress
   work, obviously incomplete code — enough to sanity-check the written plans against reality.
4. Rank the resulting candidates into a priority list, explaining the reasoning briefly for the
   top few, and note anything that looks stale or already done. With missions, the order is
   `queue.sh`'s, and your job is to sanity-check it against the repo (a ticket that's already done,
   a blocker that's missing) and say where it looks wrong rather than quietly re-ranking.
