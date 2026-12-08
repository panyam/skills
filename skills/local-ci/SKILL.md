---
name: local-ci
description: "Move a repo's CI onto panyam/ci-actions's local-ci, or work in a repo already on it. local-ci makes each GitHub workflow set up tools and call one `make ci-<group>`, with a check that fails if they drift, so a run on this machine and a run on GitHub execute the same targets. When GitHub can't run jobs, for example a private repo out of Actions minutes, `ci-mode local` moves CI onto the pre-push hook, which posts a ci/local status. Use when the user says \"migrate CI\", \"local CI\", \"make ci\", \"run CI locally\", \"out of Actions minutes\", \"jobs aren't starting\", \"CI_MODE\", or picks up a 'Move CI onto local-ci' ticket."
argument-hint: "[migrate | mode local|github | status]"
---

# local-ci

The guide is `local-ci/MIGRATING.md` in panyam/ci-actions, at the release the repo pins (or the
latest release, for a repo not on it yet). Read it first and follow its steps in order. It's the
source of truth, and this skill only adds the rules for an agent doing the work.

## Rules

- **Every new CI command goes in a make target, never in YAML.** A workflow job sets up tools
  (`uses:` steps) and runs one `make ci-<group>`. If a fix needs a new command in CI, add it to
  the script the group runs. `scripts/local-ci check-workflows` fails otherwise, and that's the
  point: it stops GitHub's run and the local run drifting.
- **Don't change `CI_MODE` without asking.** `scripts/local-ci ci-mode local|github` changes where
  CI runs for every push to the repo. Say what you'd switch and why, then wait. Reading it
  (`scripts/local-ci ci-mode`) is fine.
- **Leave GitHub-only workflows alone.** Publishing with OIDC, Pages, scorecard, vulncheck that
  files issues and release workflows stay as they are, with a `# local-ci: github-only. <why>`
  comment as their first line. If you can't tell whether a workflow is GitHub-only, ask.
- **Pin by commit, from git.** `rev` in `scripts/local-ci` is a ci-actions commit. Get it with
  `git -C <ci-actions checkout> rev-parse vX.Y.Z^{commit}`, or
  `gh api repos/panyam/ci-actions/commits/vX.Y.Z -q .sha`. Never type a hash.
- **Services start their own instance.** A group that needs a database emulator or a server
  starts its own on a free port, so it runs beside other sessions. Never reuse a shared container
  by name.
- **`make ci` leaves the tree as it found it.** Restore generated files it rewrites. The hook and
  `local-ci` refuse to run on uncommitted changes, so a dirty tree after `make ci` blocks the next
  push.

## Verifying a migration

Do all of these, and report each result:

1. `make ci` passes on a clean checkout, and `git status` is clean afterwards.
2. `scripts/local-ci check-workflows` passes. Plant a stray `run:` step in a workflow and it fails.
2a. `scripts/local-ci parity <base-ref>` exits 0, with `<base-ref>` the commit before the
   migration (v0.1.9+). Each `listed` line in `local-ci/parity.txt` names where the command went.
   Never list a command only to silence the check. Paste the output in the PR.
   Remove the stray step.
3. A push through the hook works in the repo's current mode. In `github` mode it runs
   `make prepush`, or nothing.
4. If the owner agrees to try local mode: switch, push, and check that the commit shows
   `ci/local: success` (`gh api repos/<owner>/<repo>/commits/<sha>/statuses`). Then switch back,
   unless the owner wants the repo to stay local.

## Known traps

- Git exports `GIT_DIR` to hooks. The hook unsets it, but a script that runs before the hook, or
  outside it, and calls git in another repo needs `unset $(git rev-parse --local-env-vars)`.
- From the pre-push hook, the commit isn't on GitHub yet, so `ci/local` appears a few seconds after
  the push lands, not during it.
- A make variable set with `:=` in the Makefile overrides the environment. Pass ports and similar
  settings as make arguments (`make exercise DS_PORT=8094`), not as environment variables.
