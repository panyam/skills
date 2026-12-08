---
name: automerge
description: "Drive an open PR all the way through without intervention: watch CI, fix merge conflicts and failing checks, merge when green, then run /checkpoint on main. Does not cut a release. Use when the user says \"automerge\", \"see this PR through\", \"land it\", or \"babysit this PR to merge\"."
argument-hint: "[PR number, default: current branch's PR]"
---

# automerge

The user invoked this skill to see a PR through to merge without routine prompts. Invoking it
pre-approves the "ok to proceed?" gates in this flow: pushing fix commits to the PR branch,
merging, and the checkpoint commit on main. Do not stop to confirm those. It never cuts a
release. The user runs `/release` separately when they want one.

It does not pre-approve decisions. When a step needs a design call, a scope change, or a choice
between real alternatives, stop and ask, as the underlying skills would. This includes the
questions `checkpoint` raises for a decision, such as a doc conflict between two merges. Asking and then continuing is fine. Guessing a design
to keep the run unattended is not.

## Hard stops

Stop, report the state, and ask the user when any of these happens:

- A fix would weaken the check instead of fixing the cause: skipping or deleting a test, loosening
  an assertion, disabling a linter rule, or raising a timeout with no root cause.
- The same check fails after 3 fix attempts, or the cause is outside this repo (infra outage, an
  expired secret, a flaky runner that fails on a retry too).
- A merge conflict needs a design call: both sides changed the same behavior, not just nearby
  lines.
- A CI fix needs a design change, or reaches beyond what the PR set out to do. Examples: changing
  a public API, adding a dependency, or reworking code the PR did not touch.
- A reviewer requested changes, or the PR is a draft.
- Branch protection blocks the merge for a reason other than pending checks. Never use `--admin`.
- Any step would force-push to the default branch or rewrite published history.

## Step 1: Resolve the PR

- `gh pr view $PR --json number,headRefName,baseRefName,isDraft,mergeable,mergeStateStatus,reviewDecision,statusCheckRollup`
- Work in the PR's head branch. If the current checkout has uncommitted changes this session
  did not make, use a worktree (`git worktree add ../<repo>-pr<N> <headRefName>`) instead of
  touching them.

## Step 2: Loop until green

Repeat until the PR is mergeable and every required check passes:

1. **Conflicts**: if `mergeable` is `CONFLICTING`, fetch the base and merge it into the head branch
   (`git merge origin/<base>`). Do not rebase, so the branch never needs a force-push. Resolve
   the conflicts, build, and run the tests locally before pushing.
2. **Wait for checks**: run `gh pr checks <N> --watch --fail-fast` in the background and let its
   exit wake you. Do not poll with sleep.
3. **Failures**: for each failed check, read the log with `gh run view <run-id> --log-failed`.
   Reproduce it locally when you can. Fix the cause, commit with a message that names the check,
   and push. A failure that looks flaky gets one `gh run rerun <run-id> --failed` before you treat
   it as real.
4. **Base moved**: if `mergeStateStatus` is `BEHIND` and the repo requires up-to-date branches,
   merge the base again and go back to 2.

Keep a short log of each round (check name, cause, fix commit) for the final report.

## Step 3: Merge

- Use the repo's usual merge method. Read it from recent merges (`gh pr list --state merged -L 5
  --json mergeCommit` plus `git log --merges` on the base) or the repo's allowed methods. Default
  to squash when unclear.
- `gh pr merge <N> --<method> --delete-branch`. If the repo has auto-merge enabled and checks are
  still settling, `--auto` is fine.
- Confirm the merge: `gh pr view <N> --json state,mergeCommit`.

## Step 4: Checkpoint on main

- Switch to the default branch and `git pull --ff-only`. In a worktree, do this in the main
  checkout only if it is clean. Otherwise make a fresh worktree on the default branch.
- Run the `checkpoint` skill. Its thread for the merged branch should close out: the work merged,
  with the PR link. It commits and pushes to the default branch on its own. If branch protection
  rejects a direct push, open a small PR for the checkpoint commit and run Step 2 and Step 3 on
  it.

## Final report

Keep it short:

- The PR number and its merge commit.
- Each CI round: the check, the cause, and the fix commit.
- The checkpoint commit.
- Anything skipped, and every hard stop hit, with the state left behind.
