---
name: dagbump
description: "Cascade releases across dependent repos in dependency order. The dagbump CLI finds the DAG, writes a dagbump.plan file, and applies it: dependency updates, tags, pushes, npm and GitHub releases. This skill fills the plan's data: the bump type and release notes for each unit. Use when the user says \"bump X and everything that depends on it\", \"cascade the release\", \"release the stack\", \"what needs a bump\", \"dagbump\", or names a library whose dependents need new versions. Invoked as /dagbump from inside any repo, it seeds the plan with that repo."
---

# dagbump

dagbump does the mechanics. You fill in data. The plan file `dagbump.plan`
sits between the two: `dagbump plan --write` creates it, you fill in `bump`
and `notes` per unit, and `dagbump apply` runs it. Don't run git tag, git
push, npm publish or gh release yourself, and don't hand-edit go.mod or
package.json. When dagbump cannot do a step, stop and tell the user. Don't
work around it.

## Setup check

- `which dagbump`. If it is missing: `go install github.com/panyam/devloop/cmd/dagbump@latest`.
- `dagbump manifest` shows which project list is in use. It comes from
  `$DAGBUMP_MANIFEST`, which each machine or shell sets. Say which list you
  are using when it is not that one. If the file is missing, run
  `dagbump discover <dirs holding your clones> --owner <github owner>`,
  show the user the clones it picked, then rerun with `--write`.
- Each repo's `.dagbump.yaml` says how it releases: units, versioning,
  version files, notes targets, publishing. `dagbump init <project>` proposes
  one. The fields are in [cmd/dagbump/README.md](https://github.com/panyam/devloop/blob/main/cmd/dagbump/README.md).
  A repo without the file releases through its make targets. A repo's file
  can `extends:` shared preset files, such as
  a shared `go-lib.yaml`. When several repos repeat the
  same `publish`, `hooks` or `notes` block, suggest a preset.
- The manifest can also set `release_windows`, `freeze`, and `hosts`
  (a `token_cmd` per host, or `forge: gitlab` for a self-hosted GitLab).
  Read it when a run stops on any of them.

## 1. Write the plan

Pick the seeds. Use the names the user gave. With none, and the session inside
a repo, seed with that repo: `git rev-parse --show-toplevel` gives its path,
and a path works as a seed when it is the clone the manifest lists. A
worktree path won't match, so use the project name from `dagbump list`
instead. With no names and no repo, ask, or offer `--changed`.

Work in the session scratchpad, not inside a repo:

```
dagbump plan <seeds...> --write      # or: dagbump plan --changed --write
```

A project name seeds all its units; `project/unit` seeds one. Use
`--exclude` for repos the user wants left out.

For a security release, `dagbump plan --vuln --write` seeds the plan from
govulncheck and npm, pnpm or yarn audit findings. It takes several minutes on
the full manifest. Each seeded unit gets a `security:` list, and apply fixes
those advisories in the unit's update. Tell the user about every
`not_scanned:` entry in the plan file: those folders were not checked. Also
pass on the notes the scan prints, such as standard library advisories for
libs, and yarn v1 advisories that need `resolutions`. Read `dagbump.plan`. Each
unit has an `action`: `release` needs data from you, `update` (apps) and
`none` need nothing. Check every unit's `warnings`:

- Uncommitted changes, or a clone off its default branch: apply refuses
  these. Ask the user to commit, stash or switch. Don't do it for them.
- A local replace or `link:` of another project: that repo builds against
  the local clone, so its build check proves nothing about the release.
  Tell the user.
- `has_config: false` on a release: dagbump runs that repo's make targets.
- A tool mismatch ("packageManager says pnpm, but the lockfile is npm's") or
  an enforcement refusal ("the manifest enforces pnpm"). Don't convert the
  lockfile yourself. Tell the user the fix the warning names (`pnpm import`),
  or the opt-out (`tools.npm` in that repo's `.dagbump.yaml`), and let them pick.
- `frozen until <date>`: a freeze in the manifest covers the unit, so apply
  will stop there. Tell the user. Only they can lift a freeze.
- A provenance warning: `publish.npm_provenance` only works from CI with
  OIDC. Tell the user before a local apply tries the publish.

Also tell the user about every `not_loaded:` entry. dagbump couldn't load
that project's clone or `.dagbump.yaml`, so the plan leaves it out, and a
library release won't cascade into it. The entry carries the error.

## 2. Fill in bump and notes

Every `release` unit needs `bump` (or `version`) and `notes`. Write them
yourself through dagbump, in a loop. Don't edit those fields in the plan file
by hand, since `--set` checks each reply:

```
dagbump notes --next                  # line 1: the unit; then its prompt
# answer the prompt, following the sections below
dagbump notes --set <unit> <<'NOTES'
---
bump: minor
---
<notes>
NOTES
```

Repeat until `--next` prints nothing. `--next` goes in wave order, so each
prompt's `planned_versions` already has the bumps of earlier waves. The
prompt carries the unit's commits, changed folders, diffstat, dependency
updates and `counted_commits`. `--set` refuses a bad bump, empty notes, or a
skipped or released unit. Fix the reply and send it again.

**A big wave.** When a wave has more than about 6 release units, hand them
out to subagents, one unit each, so the diffs don't fill your context. Give
each one the output of `dagbump notes --prompt <unit>` and the sections
below, and ask for the reply text only. Review each reply against the rules,
then run `--set` yourself. Finish a wave before starting the next, since
later prompts list the earlier bumps.

**From a terminal, with no agent driving.** `dagbump notes --agent 'claude -p
--permission-mode plan'` runs the same prompt in a subprocess per unit. If
the user ran that, review what it wrote, because you own the result.

### Notes that capture the change

The notes are what a user of this library reads to decide whether to upgrade.
A list of commit subjects doesn't tell them that. For each unit:

1. Read every entry in `commits`. When a subject doesn't say what changed for
   a caller ("fix", "wip", "cleanup", "address review"), read the diff with
   `git -C <path> show --stat <hash>` and then the files that matter. For a
   merge commit, read the PR body: `gh pr view <n> -R <owner/repo>`.
2. Sort each change into Breaking, Added, Changed, Fixed or Dependencies, by
   its effect on a caller. A refactor nobody outside can see goes in no
   section. Mention it in the opening paragraph only if it is most of the
   release.
3. Write one line per change. Say what a caller can now do or what no longer
   goes wrong, then the ref (PR 813, issue 818). Combine commits that make one
   change. Don't copy subjects verbatim.
4. A Breaking line says what to change: the old call, the new call.
5. Dependencies lists the units this release moves, with versions, taken
   from `updates`. Note a pre-1.0 minor jump, since it may break the build.
6. Open with one short paragraph on why the release exists. A
   dependency-only release says so in one line and stops there.

### Pick the bump

Start from the prompt's `counted_commits`. It counts the unit's commits but
leaves out dependency bumps (`deps: bump ...`) and commits whose subject
starts with `docs:` or `chore:`. Call that number N.

- **major**: a breaking change to a public API, at 1.0 or later.
- **minor**: new API or behaviour. Before 1.0, a breaking change is also minor.
  **Also minor when N is more than 10**, even if every change is a fix. That
  many changes deserve a version a user notices. Say in the summary that
  this rule picked minor.
- **patch**: fixes, docs and internal changes with N of 10 or fewer. A
  release whose only change is dependency updates is patch, unless an
  upstream breaking change shows in this unit's own API (re-exported types,
  changed signatures).
- An update across pre-1.0 minors (v0.1.36 to v0.3.2) can break the build.
  Say so in your summary.
- In a big lockstep unit whose change set touches one or two modules, ask
  the user whether to set `only: [dirs]` for this release.

A unit with `security:` exists to ship those fixes. Its notes open with
that, and a Security section comes first, one line per advisory ID with the
module and the fixed version. Pick patch unless other changes need more.

Write the notes in the `release` skill's style: one short paragraph on why
the release exists, then Breaking / Added / Changed / Fixed / Dependencies as
needed, one line per change, plain GitHub refs (PR 813). No heading above the
sections: dagbump adds the version heading in CHANGELOG and docs/releases.
No AI or Claude attribution.

If the session is in plan mode, you can't write the file yet. `dagbump plan
--json` shows the units, and `dagbump context <unit>` shows each one's
commits. Both are read-only. Put the bumps and notes in the plan you present.
Once the user approves, run `plan --write` and send each one with `--set`.

## 3. One approval

Run `dagbump apply` with no flags. It checks the file and prints the table:
wave, unit, action, current version, next version, only, status. Show that
table with a one-line reason per release. Tags, pushes and publishes are
public and hard to reverse, so get the user's explicit go-ahead. Changes to
versions or notes go back into the file, then the table again.

For a repo that has never gone through dagbump, run `dagbump apply --dry-run`
first and show its steps for that repo. A dry run also prints where a release
window or a freeze would stop a real run.

For a big cascade, offer `--max-releases N`. The run stops after N releases,
and a rerun goes on from the next unit. App updates don't count.

## 4. Apply

```
dagbump apply --yes
```

It runs the units in wave order. For each it refuses when the repo moved
since the plan, moves deps to the latest tags, waits for CI-published npm
versions, and releases with the plan's version and notes. It writes
`status`, `released`, `tags` and `error` back into the file after each unit.

After each release it waits, up to `--proxy-wait` (10m), until the Go proxy
serves the new tags. If it times out on a module the public proxy can't
fetch, that module belongs in the user's `GOPRIVATE`. Tell them that. Don't
rerun with `--proxy-wait 0` unless they say so.

If it stops, read the failed unit's `error`, report it, and leave the repos
as they are. Later waves depend on this one. After the cause is fixed, run
`dagbump apply --yes` again: done units are skipped.

Stops with a known cause:

- "outside every release window": the unit stays `pending`. Tell the user
  when the next window opens. Pass `--ignore-window` only when they say so.
- "frozen until": `--ignore-window` doesn't lift a freeze. The user either
  waits or edits `freeze` in the manifest.
- "hosts.<host>.token_cmd failed" or "printed no token": the user's token
  helper broke. Report it. Don't swap in another token.
- A failed signature on a tag or commit: `signing` in `.dagbump.yaml` asks
  for it, and git's key setup is the user's to fix.
- In PR mode on GitLab, a merge request and its pipeline take the place of
  the PR and its checks. A fast-forward-only GitLab project is refused.

When the error says a repo moved since the plan, or a preset changed since
the plan, rewrite the plan and carry the work over:

```
mv dagbump.plan old.plan
dagbump plan <same seeds> --write --carry old.plan
```

Read the `carry` lines it prints. A unit that carried with new commits has a
warning listing them, so extend its notes and recheck its bump against the
commit count. A unit marked "not carried" needs its notes written again.
Units the user skipped stay skipped, so don't ask about them again.
