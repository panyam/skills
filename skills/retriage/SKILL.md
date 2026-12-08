---
name: retriage
description: "Batch-groom a repo's GitHub issues into a priority queue aimed at missions: set up the labels, choose or switch the active mission, and give every open issue a priority, its mission links, its blockers, or park it. Owns CONVENTIONS.md, which start-pr, whatsnext, checkpoint and ghissue follow. Use when the user says \"retriage\", \"groom the backlog\", \"tickets are piling up\", \"reprioritize\", \"start a mission\", \"switch missions\", or asks what order the issues should be in."
argument-hint: "[optional: mission to start or switch to, or an issue range to focus on]"
---

# retriage

Turn a pile of issues into a queue that serves one mission at a time. Read
[CONVENTIONS.md](CONVENTIONS.md) first: it defines missions, the labels, blocked-by linking, how
the queue is computed and when priority changes. This skill is the batch pass; the other skills
keep the queue honest between passes.

`$ARGUMENTS` may name a mission to start or switch to ("mission: run status on a real PR"), or
narrow the pass ("only Stage 0"). Without it, retriage everything open.

## Steps

1. **Read the state.** `queue.sh` (this directory) for the report, and `queue.sh --json` for every
   open issue with its labels and links. Read NEXTSTEPS.md, the roadmap or milestone descriptions,
   and the last few weeks of merged PRs, enough to know what's actually in flight. Read an issue's
   body whenever its title doesn't settle where it goes.

2. **Labels.** If the repo lacks the labels in CONVENTIONS.md, propose creating them (the commands
   are idempotent). First time in a repo, say what each one means in a sentence.

3. **The missions.** At least one active mission; several are fine when each is worked in its
   own worktree or clone. Name each `mission_<slug>`, never M1/M2. If there's none, or `$ARGUMENTS` names one, draft
   it with the user: an outcome a person does with the product, the exercise command, and
   done-when, using the template in CONVENTIONS.md. Push for an exercise that runs today, even if
   it fails, and for a checked-in script or make target over prose. If one is active, ask whether
   it's still the one; switching moves `mission:active` and says what happens to the old mission's
   open tickets (stay linked, so they resume when it does).

4. **The triage table.** Draft one row per open issue, grouped: P0, then the active mission's
   tickets, other missions', parked (`waiting`), epics, close candidates, and orphans last.

   | # | Title | Now | Proposed | Mission | Blocked by | Why |
   |---|---|---|---|---|---|---|

   - **Proposed** is `P0`–`P3`, `waiting` (name the trigger), `epic`, or `close` (say what made it
     done or moot, with a link: a merged PR, a superseding issue).
   - **Mission** is which mission(s) it serves. For each orphan, either find its mission or park it.
     Never invent a mission to house orphans; propose one only when several orphans add up to an
     outcome the user would want to exercise.
   - **Blocked by** only for real ordering (B can't start until A merges), not "related". Read
     prose sequences in issue bodies ("1. #75, 2. #98 …") and turn them into links.
   - Respect the P1 cap (5). If more want P1, rank them and push the rest to P2 with a reason.
   - Check that the active mission's first ticket makes the exercise runnable. If none does, add one.

   For more than about 30 issues, publish the table as an artifact the user can mark up, and give
   the link; otherwise show it in the terminal. Either way, **don't apply anything yet**.

5. **Agree.** The user changes rows. Priority is their call; your job is a defensible draft and
   the reasons. Done issues don't need keeping around: a close candidate whose "done" is a fact
   (a merged PR delivered it, another issue superseded it) closes on the user's general go-ahead.
   Ask individually only where "done" is a judgement call, such as a design question nobody
   answered or a feature that shipped in part.

6. **Apply.** With `gh`: labels (`gh issue edit N --add-label P1 --remove-label P2`), the mission
   issue (create or edit), blocked-by and sub-issue links (`link.sh`), closes (with a comment
   saying why, naming the PR or issue that did it), a comment on each newly `waiting` issue naming
   its trigger when the body doesn't, and a one-line comment on each issue whose priority changed
   (`P2 → P1: <reason>`). A first assignment needs no comment; the label is the record.
   Batch where you can, and report what was done.

7. **Show the queue.** Run `queue.sh` again and show it. Then add the convention to the repo:
   a short "Issues and missions" note in CLAUDE.md pointing at the active mission and saying that
   new issues get a priority and a mission link or `waiting` when filed. If the repo has
   NEXTSTEPS.md, put the active mission and its next ready ticket in "At a glance".

## Re-running

A later retriage is the same pass, faster: start from the hygiene section of `queue.sh` (orphans,
no priority, P1 over the cap, missions without an exercise logged recently) and the issues filed
since the last pass, rather than re-litigating every row. Say what moved and why.

Two checks on every re-run, from CONVENTIONS.md § Fold before filing:

- **Merge near-duplicates.** If several issues filed since the last pass cover one area, propose
  merging them into one, closing the rest with a pointer.
- **Close leftovers.** Close tickets held open over a single leftover item, moving the item to
  where it belongs.

Report burn-down as each mission's open count, with `waiting` excluded, rather than repo-wide
opened against closed.

## What not to do

- Don't rank by recency. A fresh follow-up from the last PR isn't urgent because it's fresh;
  it's urgent if the active mission's exercise needs it.
- Don't let the queue replace using the product. If the active mission's exercise hasn't run in
  several merged PRs, the first recommendation is to run it, and its result reorders the queue.
- Don't create a GitHub Project board unless the user asks; labels and links are enough to
  compute the order, and every agent can read them.
