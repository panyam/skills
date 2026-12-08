---
name: release
description: "Cut a release — generate release notes from the diff since the last tag, bump the version, tag, and publish a GitHub Release. Repo-agnostic: auto-detects the version source, tagging mechanism, and multi-module layout. Use when the user says \"cut a release\", \"release vX.Y.Z\", \"do a version bump\", \"write release notes\", \"bump to X.Y.Z\", or \"tag a new version\". Works across any git repo, not just one project."
---

# release

Drive a release end to end: figure out the version, write the notes in the
three standard places, bump version metadata, tag, and publish. The notes are
model work (group commits into PR-level themed items, decide what's breaking,
write the prose); everything mechanical delegates to the repo's own tooling.

This skill is **repo-agnostic**. Detect each repo's conventions instead of
assuming a fixed layout. The mcpkit-style multi-module flow below is one
detected path, not a hardcoded requirement.

## When to fire

"cut a release", "release vX.Y.Z", "do a minor/patch/major version bump",
"bump to X.Y.Z", "write release notes", "tag a new version", "publish a
release". If the user names a version, use it; otherwise infer the bump type
from the change set and confirm.

## Step 0 — gather context (read-only)

Run these before deciding anything:

- Last release tag: `git describe --tags --abbrev=0` (fall back to
  `git tag --sort=-v:refname | head`). Note the tag prefix (`v` or none) and
  reuse it verbatim.
- Change set: `git log <lastTag>..HEAD --merges --oneline` for PR-level items,
  and `git log <lastTag>..HEAD --no-merges --format=%s` for the full list.
  `git diff --stat <lastTag>..HEAD | tail -1` for scale.
- If `gh` is available and authed, `gh pr list --state merged --search "merged:>=<date>"`
  enriches PR titles/numbers. Don't block on it.

## Step 1 — version + bump type

- If the user gave a version, use it. Otherwise infer: breaking/removed API →
  minor pre-1.0 or major post-1.0; new features → minor; fixes/docs only →
  patch. State your inference and confirm before writing.
- Detect where the version string lives, in this priority order, and update
  whichever exists: `VERSION` file → `package.json` "version" → a `## Version`
  block in `CAPABILITIES.md`/`README.md` → a version const in source → none
  (git tag is the only source of truth). Record which one you used.

## Step 2 — write the notes (the three places)

Output policy by bump type:

| Artifact | patch | minor / major |
|---|---|---|
| `CHANGELOG.md` entry (root) | always | always |
| `docs/releases/<tag>.md` (per-version) | skip unless notable | always |
| GitHub Release | always (reuse CHANGELOG entry) | always (use per-version file) |

- **`docs/releases/<tag>.md`** is the canonical source of truth and doubles as
  the GitHub Release body. Full PR-level write-up grouped by theme. Lead with a
  one-paragraph "why this bump". Sections as warranted: Breaking, Added,
  Changed, Fixed, plus domain groupings the repo uses. Breaking items get
  concrete before→after values and a migration line.
- **`CHANGELOG.md`** is cumulative at the repo root, [Keep a Changelog] +
  SemVer headings (Added / Changed / Fixed / Removed, plus a Breaking callout).
  Newest version on top. The entry links to `docs/releases/<tag>.md` when that
  file exists. Create `CHANGELOG.md` with the standard header if absent; don't
  back-fill prior tag-only releases (note that they were tag-only).
- Depth default: **one line per PR**, ~10–20 items, demo/prose churn folded
  into one bullet. Confirm depth with the user if the range is unusually large.

Cross-check PR→theme attribution against the merge list and any repo memory
(CLAUDE.md gotchas, design docs) before asserting a PR number.

## Step 3 — bump metadata + tidy

- Update the version-string file from Step 1.
- Multi-module repos: if `make bump-root V=<tag>` exists, run it (points
  sub-modules at the new root version + tidies). Otherwise skip.
- Sanity build (`make build` / `go build ./...` / `npm run build`) before tagging.

## Step 4 — commit, tag, publish

Commit the notes + version bump (separate commit from any unrelated fixes).
Then the **outward-facing** steps — confirm with the user before each push,
since tags and releases are public and hard to reverse:

- Tag: prefer the repo's own target (`make tag` / `make tag-push V=<tag>` —
  these handle multi-module tag sets). Otherwise `git tag -a <tag> -m <tag>`.
  For multi-module repos, check the tag set (e.g. `SUB_MODS_TO_TAG`) actually
  covers every importable sub-module before tagging — a lib missing from the
  list won't be `go get`-able at the new version.
- Push tags, then publish: `gh release create <tag> --notes-file docs/releases/<tag>.md`
  (or `--notes` with the CHANGELOG entry for a notes-file-less patch). Mark
  `--prerelease` if the version carries a pre-release suffix.

## Writing rules

- Plain-text GitHub refs in committed markdown and release bodies: `PR 813`,
  `issue 818`, or backtick `` `repo#347` ``. Do not fire fresh backlinks. (See
  the user's GitHub backlink hygiene rules.)
- Apply the user's prose rules: no em-dashes, no marketing cadence, plain
  declarative sentences.
- Describe what changed and the user-visible impact, not the commit mechanics.

## Confirmation gates

Read-only context gathering and writing the notes files need no gate. Stop and
confirm before: the version/bump-type decision (if inferred), pushing commits
to a shared branch, pushing tags, and creating the GitHub Release.
