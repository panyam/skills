---
name: reviewer-guide
description: "Write or upgrade the Reviewer's guide section of an existing PR so a cold reviewer can navigate the diff. Adds before/after mermaid diagrams when the change is structural. Works on any PR, not just ones opened via /start-pr. Closes with the anchor pass that turns backtick paths into PR-scoped diff links."
argument-hint: "[pr#] (current branch's PR if omitted)"
---

Follow the **PR description (review-ability)** section of `/start-pr` (`../start-pr/SKILL.md`) — same skeleton, same rule that file links must point to PR-scoped diffs, and the same **Voice** section (load `prose-pass` if it is installed, and run its `gate.sh` on the new body). Voice matters more on an upgrade pass than at create time: you are merging new prose into text the author already wrote, and a register mismatch between the two halves is obvious to anyone reading top to bottom.

Differences from start-pr's create-time invocation:

- **The PR already exists.** You're editing the existing body, not opening one. Fetch the current body first with `gh pr view <pr#> --json body --jq .body`, then merge — don't clobber prose the author wanted to keep. Write back with `gh pr edit <pr#> --body-file -` (or `--body-file <path>`).
- **No plan context is in memory.** Decision log, Out of scope, and Risk can't be inferred from the diff alone. Before drafting, **ask the user** for: (a) non-obvious choices a reviewer might second-guess, (b) anything intentionally deferred, (c) areas to pressure-test. Skip sections the user has nothing to add — don't pad with filler.
- **Single-pass anchor.** After the body update lands, run the `anchor-pr-files` skill (`/anchor-pr-files $ARGUMENTS`) to substitute backtick paths in the `## Reviewer's guide` section with PR-scoped diff URLs. Idempotent.
- **Mermaid before/after diagrams.** Follow the `### Mermaid diagrams (before / after)` guidance in the skeleton. You have an edge over create-time: the diff is finalized, so reconstruct a genuine before/after pair from it rather than settling for an "after"-only diagram. Place it under `## Before / after`, or add an `### Architecture delta` subsection inside `## Reviewer's guide` when the diagram is the thing that orients the reader.
- **Bring older bodies up to the current skeleton.** PRs written before the skeleton changed carry What changes and the ELI as paragraphs, no minimal example, and Before / after near the end. Convert both paragraphs to the skeleton's bullets (Problem then Change; analogy first, then its mapping), keeping the author's facts and wording where they survive the cut. Add the minimal example under What changes, built from the diff (a test fixture is usually the source), and move Before / after up to sit right after it, re-run on that same example where the existing artifact used a different input. Leave the file reading order alone.

If the PR is already in a polished state (Reviewer's guide section present, sections filled), treat this as an **upgrade pass** — surface what's missing or thin and propose targeted edits rather than rewriting wholesale.

For PRs you don't have edit rights on, skip the `gh pr edit` step and emit the proposed body as a fenced block in chat so the author can paste it in. Then run `/anchor_pr_files <pr#> --print` to hand them the `path → URL` table.

---

$ARGUMENTS
