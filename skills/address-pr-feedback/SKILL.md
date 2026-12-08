---
name: address-pr-feedback
description: "Read every unresolved review comment on a PR, explain each comment's impact before fixing it, apply the fixes, then reply to all comments in a single batch of `gh api` calls so the user can review and resolve them. Use when the user says \"address the PR feedback\", \"handle the review comments\", \"respond to the reviewer\", or points at a PR with outstanding comments."
---

# address-pr-feedback

Review feedback for this PR. Address the review comments in the PR. Minimize use of emojis.

Before addressing each comment, explain the comment, its impact, and how the fix will make a
difference.

After you address them, reply to each comment (in bulk if possible) with a summary — or an
explanation of why you rejected the comment — so the user can review your response and resolve
the PR comment.

**"Bulk" means one `gh api` call per comment, not one combined comment.** If there are 10 comments
to reply to, execute 10 separate `gh api .../comments POST` commands in one go instead of
prompting the user for each one individually.

## Steps

1. Fetch the PR's unresolved review comments/threads (e.g. via `gh api` GraphQL for review threads,
   or `gh pr view --json comments` for simpler cases).
2. For each comment, before touching code: state what the comment is asking for, why it matters
   (the impact if left unaddressed), and how the planned fix resolves it.
3. Apply the fixes.
4. Reply to every comment thread in one batch of `gh api` POST calls — one call per comment,
   issued back-to-back, not deferred or combined.
5. Leave threads unresolved for the user to review and resolve themselves; do not resolve threads
   on the user's behalf unless asked.

## Argument

`$ARGUMENTS` — optional PR number; defaults to the current branch's PR if omitted.
