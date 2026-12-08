---
name: checkpoint
description: "Sync this session's learnings into the project's checked-in documentation and record where we left off in NEXTSTEPS.md. Updates CLAUDE.md and the project's other docs, prunes auto-memory, and updates this branch's thread in NEXTSTEPS.md. Use when the user says \"checkpoint\", \"save what we learned\", \"update the docs before we stop\", \"write a handoff\", \"save context for next time\", \"we're running out of context\", or is wrapping up a session. Use --quick to update only NEXTSTEPS.md."
argument-hint: "[--quick] [notes on what to carry forward]"
---

# checkpoint

Sync learnings from this session into the project's checked-in documentation, and record where
this session left off in `NEXTSTEPS.md` so the next session (in any clone, on any machine) can pick
it up cold.

With `--quick`, skip steps 2–7 and only do steps 1, 8 and 9. Use it near the context limit or
mid-task, when there is nothing durable to file yet.

## Steps

1. **Discover project docs**: Find CLAUDE.md and any documentation files (`.md`) in the project
   root and one level deep. Note which ones exist — don't create new doc files unless explicitly
   needed.

2. **Read current state**: Read CLAUDE.md (if it exists), MEMORY.md (auto-memory), and all
   discovered project docs.

3. **Identify new learnings from this session**: Look at what was discovered, built, or changed.
   Focus on:
   - New conventions or patterns established
   - Gotchas and operational lessons (things that broke and why)
   - New env vars, commands, scripts, or configuration
   - Bug fixes that reveal something non-obvious
   - Architectural decisions made

4. **Update or create CLAUDE.md**. It has a budget of 10,000 characters, with 6,000 as the target.
   Every session loads it, so it is a router and not a knowledge base.
   - Before adding a learning, decide where it lives. Ask whether every session in this repo
     needs it, whatever the session works on.
     - Yes: it may go in the root CLAUDE.md, as the rule plus one ticket link. Leave out how it
       was found, what it used to be, and which issue broke it first.
     - It matters only in one subsystem: put it in that subsystem's doc page, or in a CLAUDE.md
       inside that subdirectory. A subdirectory CLAUDE.md loads only when a session reads files
       there, and has the same budget. Add at most one pointer line to the root.
     - It is status, such as a mission, a waiting ticket or a date: put it in the issue or in
       NEXTSTEPS.md, never in CLAUDE.md.
   - If it doesn't exist, create it with the project's key conventions
   - Link to other project docs for detailed explanations (e.g. "See ARCHITECTURE.md for...")
   - Prioritize: build/test commands, checklists, env vars, traps that cost every session
   - After editing, measure every CLAUDE.md you touched (`wc -m`). If one is over 10,000, move
     facts out until it is under, before going on. Start with the longest section. A
     `claudemd-size.sh` hook reports the same number after each edit. Don't finish a checkpoint
     with a CLAUDE.md over the cap.
   - Structure sections to match what the project actually needs

5. **Update other project docs** (SUMMARY.md, ROADMAP.md, ARCHITECTURE.md, guides) — only the ones
   that exist or are clearly needed:
   - SUMMARY.md: what this folder is about, its purposes, architectural choices, and patterns
   - ROADMAP.md: long-term vision and roadmap
   - ARCHITECTURE.md: larger picture and design choices
   - May include user guides as README.md or XYZ_GUIDE.md
   - Do not include vendor folders like node_modules
   - NEXTSTEPS.md is handled in step 8, not here

6. **Check CONSTRAINTS.md**, if one exists: remove stale constraints, update verify patterns if
   code moved, and add new constraints from architectural corrections made during this session.

7. **Prune MEMORY.md**: remove entries now captured in checked-in docs. MEMORY.md should only keep
   working notes too granular or ephemeral for project docs.

8. **Update NEXTSTEPS.md** — see [NEXTSTEPS.md](#nextstepsmd) below for the format and rules.
   1. `git fetch` and read every remote branch's copy
      (`git show origin/<branch>:NEXTSTEPS.md` for each branch that has one), plus the local file.
      Other clones' threads live on their branches until those merge.
   2. **Prune** — every run, across the whole file, not just this session's thread. NEXTSTEPS.md
      must shrink as work closes; it is never a growing log. Pruning happens in this branch's
      copy; other branches' copies catch up on merge.
      - Remove a thread whose branch is merged or deleted on the remote, or whose PR is closed
        (`gh pr list --state all --head <branch>`).
      - Check each remaining line against reality: remove it if the linked issue is closed,
        the question has been decided (the decision goes in the docs if it's durable), the
        "next action" is already in the git log, or the files or commands it names no longer
        exist.
      - Apply the same checks to "Across threads". Remove anything no longer true.
      - If a thread hasn't been touched in 30+ days and its branch has no commits in that time,
        ask the user whether to drop it rather than carrying it forward silently.
   3. **Reconcile this branch's thread**: carry forward what is still open, drop what closed.
      Anything that turned durable goes into the docs (steps 4–6), not here. Anything that turned
      into work to be done becomes a GitHub issue (file it with `gh issue create`, or ask the user
      if scope is unclear) and the thread links to it.
   4. Rewrite this branch's thread from scratch against the format — don't append to it. Touch
      other branches' threads only to prune them. Edit "Across threads" only when this session
      changed something repo-wide.
   5. If there's nothing open on this branch, remove its thread.
   6. **Reconcile merge leftovers**. Union merges keep both sides of any line two clones changed,
      so after a merge a thread or "Across threads" can have duplicate or contradicting lines,
      and a pruned thread can reappear. Check `git log --merges -- NEXTSTEPS.md` since the last
      checkpoint commit to see which merges brought them in. For each:
      - Exact duplicates: keep one.
      - Two versions of the same field: keep the newer one by "Last touched", and fold in any
        open question or detail that only the older one has and that is still true.
      - A thread one side pruned and the other side edited: run the step 2 checks again. If it
        passes, keep it.
      - Contradictions that can't be settled from git, gh or the code: keep both, mark them
        `(conflict: A vs B)`, and ask the user.
   7. **The mission**, if the repo uses them (`../retriage/CONVENTIONS.md`): run
      `../retriage/queue.sh` and put the active mission, its progress, its next ready
      ticket and when its exercise last ran in "At a glance". Look at P0 and P1 only: is any stale,
      or did this session make one more or less urgent? Propose the change (a one-line comment on
      the issue when it's made). If several PRs merged since the last exercise, say so plainly.
      Don't re-triage everything here; that's `retriage`.
   8. **Regenerate "At a glance"** from scratch: one line per thread (branch, ticket, next
      action), plus a line for anything reconciled or dropped in this run, e.g. "merged in
      threads from feat/x (desktop); dropped fix/y (PR #88 merged)". Never append to it.

9. **Commit and push**:
   - Make sure `.gitattributes` contains `NEXTSTEPS.md merge=union` (add it if missing) so
     concurrent branch edits merge without conflicts.
   - Stage the changed `.md` files, `.gitattributes`, and NEXTSTEPS.md, and commit with message
     "Checkpoint: sync learnings to project docs" (or "Checkpoint: update NEXTSTEPS" with
     `--quick`).
   - If the branch has an upstream, push, so other clones can see the thread. If it doesn't, say
     so and leave pushing to the user.

## NEXTSTEPS.md

A committed, per-repo memory of where each line of work left off. It is **not a ticket tracker**:
work items live in GitHub issues, and NEXTSTEPS.md only points at them. It answers "what was I in
the middle of, and why?" for someone returning after a week, in a different clone or on another
machine.

If an existing NEXTSTEPS.md is a TODO list in the old style, offer to move its items into GitHub
issues before converting it to this format.

```markdown
# Next steps

Where each line of work left off. Work items live in GitHub issues; this file points at them.
Maintained by /checkpoint: one thread per branch, pruned when the branch merges.

## At a glance

- feat/foo — #123 — next: wire the retry path into `client.go`
- fix/bar — #140 — next: decide between options A and B (see thread)
- This run: merged in feat/foo from desktop; dropped fix/old (PR #88 merged)

## Across threads

- Repo-wide context every thread needs, e.g. "main is mid-migration to X; don't touch Y until
  #42 lands." Keep it short. Say it here once instead of repeating it in every thread.

## <branch-name>

- **Last touched**: 2026-09-28 14:05 (<host>:<clone path>)
- **Ticket**: #123 (PR #130 if one exists)
- **Why**: one line on what this thread is for, in terms of the ticket's goal.
- **Where it stopped**: what's done, and what's half-done or uncommitted.
- **Next action**: one concrete step to take first.
- **Open questions**: decisions still being weighed, with the options and any leaning. This is
  what gets forgotten first, so be specific.
```

Rules:

- One `##` section per branch, keyed by branch name, sorted by branch name. Clone path and host
  are informational only.
- Link issues and PRs; never restate their contents. If a line would be a task, it belongs in an
  issue.
- Write for a cold reader a week out: name the files, commands and decisions involved, and don't
  rely on what the current session knows.
- Only what is still open and still true. Closed or invalid items are deleted, not struck
  through, moved to a "done" section, or archived. Git history is the archive.
- Stay small: a thread is at most ~10 lines and "Across threads" at most ~5. If a thread runs
  over, the extra content is either an issue waiting to be filed or a fact that belongs in the
  docs. Move it there.
- If a fact would still be true after the thread closes, it belongs in CLAUDE.md or the docs, not
  here.

## Principles

- CLAUDE.md should be useful to any contributor (human or AI) on day one
- Prefer linking to existing docs over duplicating content
- Gotchas and checklists are the highest-value content. If something bit us, write it down in the place step 4 picks, which is often not the root CLAUDE.md
- Keep MEMORY.md lean — scratch space, not permanent docs
- Don't create doc files that don't already exist unless there's a clear need (NEXTSTEPS.md is the
  exception: create it when there is an open thread to record)

## Argument

`$ARGUMENTS` — optional `--quick` to skip the docs sync (steps 2–7) and only update NEXTSTEPS.md.
Any other text is notes from the user on what to carry forward; fold it into this branch's thread.
