---
name: anchor-pr-files
description: "Run scripts/anchor_pr_files on the current branch's PR (or specified #) to rewrite backtick file paths inside the \"## Reviewer's guide\" section into PR-scoped diff anchors. Enforces the section heading."
argument-hint: "[pr#] [--scaffold|--print] (current branch's PR if omitted)"
---

`scripts/anchor_pr_files` rewrites backtick file paths inside a section titled exactly `## Reviewer's guide` to PR-scoped diff anchor URLs. One-click jump from a backticked path in the PR body to its diff. Idempotent.

The script errors hard if the heading is missing. Section structure convention is in `/start-pr`.

```bash
scripts/anchor_pr_files $ARGUMENTS
```

Modes:
- no args — current branch's PR
- `123` — PR #123
- `--print` — dry-run; emit `path → URL` table, no PR mutation
- `123 --scaffold` — generate the section from the changed-file list when missing; annotate before pushing

Run after `gh pr create` (the create-then-anchor two-pass flow), after Reviewer's guide edits, or when the user asks to "anchor the PR" / "make file paths clickable." Requires `gh` auth; set `GH_TOKEN` for org repos with separate tokens.

---

$ARGUMENTS
