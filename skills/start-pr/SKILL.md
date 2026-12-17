---
name: start-pr
description: "Plan a unit of work (PR / phase / task) before implementing. Produces a plan; optionally creates a branch and opens a PR. Does NOT start coding until the plan is approved. Use when the user says \"start a PR\", \"plan this out\", \"let's start_pr this\", or wants a work item scoped and planned before any code is written."
argument-hint: "[scope description], append \"plan\" or \"pr\" to pick the mode"
---

# start-pr

The scope description (`$ARGUMENTS`) describes the work and the desired output. Two modes:

- **plan** (default if unspecified — ASK the user before proceeding) — produce the plan, no code,
  no branch, no PR
- **pr** — after plan approval: create the branch and implement one commit at a time. Open the
  PR as a draft right after the first commit, and push each later commit as it lands. Mark it
  ready for review only when the last commit is in and the description is complete (see
  "Commits and the draft PR")

## Cold-start context (skip if already loaded this session)

Read `CONSTRAINTS.md` if it exists, plus any project guides not already covered by the global
ARCHITECTURE/SUMMARY/ROADMAP/NEXTSTEPS rule. Before designing scope, look for existing plans, gap
docs, README exercises, or failing acceptance tests — don't reinvent what's already defined.

## Shared checkouts (pr mode)

Other sessions may be working in the same checkouts, especially sibling repos at fixed paths (a
fork the project points at, a `../<name>` dependency). Before editing any checkout this session
didn't create, run `git status` in it. Modified files you didn't write belong to another session:
don't edit, stage, stash or revert them. Do the work in a worktree of your own (`git worktree add
../<repo>-<ticket> -b <branch> <base>`) and push from there. Never leave two sessions' changes in
one working tree, because the next `git add` from either session takes both. Follow the repo's
notes for how to point its tooling at your worktree.

## Mission (if the repo uses missions)

If the repo has a `mission:active` issue, the work is judged against it. The conventions are in
`../retriage/CONVENTIONS.md`; `../retriage/queue.sh` prints the active
mission and its queue, and `link.sh` beside it makes the links.

- **Planning.** Open the plan with one line: which mission this serves, and how it moves the
  mission's exercise. If it serves none, say so plainly and ask whether to go ahead anyway, park
  it, or take the mission's next ready ticket instead (name it). *Why: follow-ups from the last
  PR feel urgent because they're fresh; the mission is what was actually wanted.*
- **Opening the PR.** Make sure the issue it closes blocks the mission (`link.sh block <mission>
  <issue>`), and say in the PR body which mission it serves.
- **Filing follow-ups.** Fold before filing (CONVENTIONS.md § Fold before filing): fold small
  adjacent findings into this PR, add related ones to an existing issue, and file only what's
  left, batched into one issue per PR. Each new issue gets a priority and either a mission link or
  `waiting` with its trigger. Don't drop work on a mission without asking.
- **Closing.** A PR that finishes all but one item of its ticket closes the ticket and moves the
  item to the issue it belongs with, or one new issue. Don't leave the ticket open over a leftover.
- **After merge** (when the user says it merged): run the mission's exercise, then post the
  mission log comment on the mission issue (the format is in CONVENTIONS.md): what merged,
  progress, next ready ticket, the exercise result and any friction. "Could not run: <why>" is a
  result, and its reason becomes a ticket on the mission. *Why: progress counts tickets; only
  running the product shows whether the mission is any closer.*

## Plan structure

Present the plan as a short checklist: files to touch, tests to write, verification steps. List
the commits you expect to make, one line each, in order (see "Commits and the draft PR"). When
multiple approaches exist, show tradeoffs (pros/cons + recommendation) — don't bury the
alternatives. *Why: the user knows constraints better; give them enough to override.*

**Open questions get a concrete example.** Each one shows the smallest input in the repo's idiom,
what it does today (run it, don't guess), and what each answer would make it do. A question
like "can a default refer to a sibling field?" isn't answerable until the reader sees
`param Headroom = self.Size` come out as 10 when the parent passed `Size = 50`. *Why: an
abstract question asks the reader to build the example in their head first, and the
developer has to answer it before the plan can move.*

## Commits and the draft PR (pr mode)

The reviewer reads the PR one commit at a time, often while later commits are still being
written. So each commit carries one intent, and the PR opens as a draft as soon as the first one
exists.

**One intent per commit.** A reviewer opens a commit and asks one question: does this do what its
message says? A commit that renames a type and also changes behaviour makes them answer two
questions at once, and the rename's 40 lines hide the 3 that matter. Split by intent, in an order
a reviewer can follow:

1. Preparatory refactors with no behaviour change (renames, moves, extracting a function).
2. New code or contracts that nothing calls yet (a type, an interface, a schema field).
3. The behaviour change itself, with its tests.
4. Wiring and call-site updates.
5. Docs.

Skip the steps a change doesn't have. Each commit builds and passes the tests on its own, so a
bisect never lands on a broken one. A test written red-before-green goes in the same commit as
the change that turns it green, and the PR body names that commit for the red run. A test for
existing behaviour goes in its own commit ahead of the refactor it guards.

**Generated files get their own commit.** Protobuf and gRPC stubs, compiled patterns, lockfiles,
snapshots, vendored templates, a formatter's rewrite: each goes in a commit of its own, right
after the source change that produced it. Its message names the command that regenerates it, so a
reviewer can rerun the command and skip the diff:

```
Regenerate protos for the Lease field

make protos
```

Sometimes the source alone fails to build without its generated output, for example when the
build compiles the stubs. Then keep them in one commit, and say in its message which paths are
generated.

**Draft PR after the first commit.** Once the first commit is in, push the branch and run `gh pr
create --draft` with the description as it stands: What changes, the planned commit list, and
placeholders for the rest. Push each later commit as you make it, so the reviewer can read them
while you work. Keep the commit list in the body current. When the last commit is in and the body
is complete, run `gh pr ready`.

**Don't rewrite pushed commits.** The reviewer may already have read them. Fix a mistake in a new
commit. A `fixup!` commit can be squashed into its target before `gh pr ready`, and only if nobody
has commented yet (`GIT_SEQUENCE_EDITOR=: git rebase --autosquash <base>`, since interactive
rebase isn't available). A force-push after review starts loses the reviewer's place.

**Stage explicit paths.** `git add -A` mixes intents and sweeps up other sessions' files. Use
`git add <paths>`. When one file holds two intents, make the first edit, commit it, then make the
second.

## Testing discipline

- **Red-before-green.** Each new test must fail before the change and pass after. *Why: confirms
  the test exercises the change, not just decorates it.*
- **Never relax existing assertions.** Before committing, count added vs removed/weakened
  assertions and report both numbers. *Why: passing by loosening checks silently erodes coverage.*
- **CI-integrated by default**, not opt-in. *Why: tests that aren't run create false confidence.*
- **Doc-comment a test only when its name + assertions don't already convey intent.** Aligns with
  the global "default to no comments" rule — test intent IS the non-obvious why, but don't comment
  when the name already says it.
- **List integration / e2e candidates explicitly**, even if deferred to a follow-up.
- **Reference-impl comparison.** If a canonical implementation exists in another language or repo,
  plan a behavioral or wire-format check. *Why: spec compliance is verified by interop, not unit
  tests.*

## Documentation discipline

The global "default to no comments" rule governs *internal* code — readers can study the
implementation. Public API is the inverse: callers shouldn't have to. Before committing, audit
every public symbol the PR adds or substantially changes.

- **Every exported method, function, type, and package-level var/const that callers from another
  package can reach gets a doc comment.** Especially: interface implementations, constructors,
  error sentinels, and anything whose contract is non-obvious from the signature (error-mapping
  rules, nil-handling, idempotency, ordering guarantees, concurrency promises).
- **Doc the WHY of the contract, not the WHAT of the code.** Restating the signature is noise.
  Capture: which error sentinels map to which conditions, what "absent" / "missing" / "empty"
  means, why a method does a Get-then-Delete (or similar non-obvious dance), what invariants the
  caller can rely on. *Why: implementation details change; contracts shouldn't, and the doc
  anchors the contract.*
- **Match the project's most-polished precedent, not the closest one.** If `stores/fs/` and
  `stores/gorm/` document every interface method but `stores/gae/` doesn't, the new file in
  `stores/gae/` follows the documented precedent — sparse local style isn't a license to ship
  undocumented public API. *Why: the documented backends are the contract surface other devs read
  first.*
- **Spotted undocumented neighbors during the audit?** Don't fold them: this is the one exception
  to folding small adjacent finds. List them in the PR's single follow-up issue (or on an existing
  docs issue) rather than one issue each, and don't expand the PR scope. *Why: same as the test-relaxation rule — drive-by docs sweeps bury the
  actual change.*

## Pushdown / splitdown (only if the project depends on shared sibling libs)

Build a table per work item: `Item | Project-specific? | Pushdown candidate? | Target lib |
Rationale`. Consider splitdowns (contract in shared lib, impl here) — pushing a contract is cheap
and enables reuse. Plan cross-repo merge order: target merges and releases first, consumer bumps
the dep second. *Why: unreleased deps require workarounds that break CI and fresh clones.*

For multi-module repos: bump shared deps in lock-step across all modules. Only bump to tagged
releases, never to merged commits.

## PR description (review-ability)

When writing or editing the PR description, structure it so a cold reviewer can navigate it. Use
this skeleton — fill the sections that apply, omit the ones that don't.

```
## What changes
<succinct bullets, not a paragraph. Problem first, then the delta. The user-visible or
behavioral change, not a file list.>
- Problem: <what is wrong or missing today, one line>
- <why it matters / who hits it, if not obvious>
- Change: <what this PR does about it>
- <second behavioral delta, if any>

Minimal example:
<The smallest concrete input that shows the problem, in the repo's own idiom. See "Minimal
example" below the skeleton.>
- Today: <what this input does on the base branch: the wrong output, error, or behavior>
- Expected: <what it should do, i.e. what it does after this PR>

<Optional: 1-2 more examples, same shape, only when the problem has a distinctly different
flavor the first one doesn't cover.>

## Before / after (default for any observable change — show it, don't just describe it)
<Run the minimal example above on the base branch, then the PR branch, and show both, so the
reader sees the same case go from wrong to right. Choose the artifact TYPE that best fits this
change — there is no single required format:
  - behavioral/CLI change -> paste the real command/tool output, before vs after;
  - data/schema change -> the actual values or a small table, before vs after;
  - perf change -> the numbers;
  - structural change -> a mermaid diagram;
  - visual/rendering change -> a rendered image pair (and only here: use PNG, since many
    hosts incl. GitHub sanitize SVG in PR bodies).
Capture it by running on the base branch, then the PR branch. Prefer real captured output
over prose. Only omit when the change is genuinely non-observable (a pure internal refactor
with identical behavior). Project-specific artifact conventions may live in the repo's
CLAUDE.md — follow them.>

## Try it (only when the repo has a by-hand try command and the PR changes what it shows)
<The one command a reviewer runs to see the change for themselves, such as agni's
`make try JOURNEY=find-a-part UNTIL=4`. Name the journey this PR adds or changes, and the step
to stop before when the change is in a later step.>

## Prerequisite knowledge (include whenever the repo has docs, guides, or tutorials to point at)
- [page title](link) — <clause saying what it supplies for this change>.
- [page title](link) — <clause>.

## Reviewer's guide
<The ELI, as 3-5 succinct bullets: the load-bearing idea carried by one concrete everyday
analogy. Not a summary of the diff; the thing a reader has to understand before the diff makes
sense. See the note below the skeleton.>
- <the analogy, stated in one line>
- <how it maps onto this change: which part is which>
- <the constraint or edge case the analogy explains>
- <so the PR had to: ...>

Read in this order:
1. [path/to/file_a](PR-DIFF-URL) — start here. <one line: what to look for, phrased in the
   analogy's terms where that earns its keep>
2. [path/to/file_b_test](PR-DIFF-URL) — acceptance for the above.
3. [path/to/file_c](PR-DIFF-URL) — wiring / mechanical.

Skim or skip: <generated, snapshots, fixtures, lockfiles>.

## Commits (read one at a time, in order)
1. [<short sha> <subject>](PR-COMMIT-URL) — <one line: the intent, and what to check>
2. [<short sha> Regenerate protos](PR-COMMIT-URL) — generated by `make protos`; skip.
<Link each as https://github.com/OWNER/REPO/pull/N/commits/<full sha>. While the PR is a
draft, list the commits still to come as plain lines marked "(next)".>

## How it works (pseudocode walkthrough) — include when the core logic isn't obvious from the diff
<Language-agnostic pseudocode of the main flow (parse -> transform -> emit, the key loop,
the non-obvious algorithm), so a cold reviewer follows the logic without reading every line.
Keep this in the PR description, NOT as comments in the code — it respects the repo's
"default to no comments" rule while still explaining the "how". Fold the one or two things a
reviewer would otherwise pause on into the pseudocode. Omit for trivial or purely mechanical
changes that have no algorithm worth narrating.>

## Decision log
- Chose X over Y because <reason>. (Preempt the obvious "why didn't you just…" question.)

## Risk / blast radius
- Affects: <consumers, paths, services>
- Tests covering this: <which>
- Be paranoid about: <areas a reviewer should pressure-test>

Also as you write this section quickly go through past tickets and see what it might affect or be
affected by

## Out of scope (deliberately deferred)
- <thing> → <issue link or "filed as #N">
```

### Voice (applies to the PR body, the commit messages, and the plan)

Before writing the body, load the **`prose-pass` skill**, if it is installed, and follow its
**Short forms** section. Write the title and body to a file, run its `gate.sh` on the file, fix
every finding, then send it with `--body-file`. Without it, apply the tells listed below. PR text is where those concentrate hardest, because a description is mostly claims about
a change, and the tells are all shapes for making a claim sound significant.

Five to watch. None is caught by any word-list grep, and all five read as machine-written:

- **Waiting.** "Workflows that run on `release: published` had no concurrency group." The reader
  holds a six-word subject before the verb arrives. Put subject and verb first: "No workflow on
  `release: published` had a concurrency group." The same goes for a long opener before the main
  clause and for an aside between a subject and its verb.

- **Negation-reversal.** "This is not a refactor. It is a rewrite of the placement path." Assert
  the positive and subordinate the correction: "This rewrites the placement path rather than
  refactoring it."
- **Appositive stacking to a payoff.** "One resolver, one code path, one place to change the
  policy." Keep the apposition that carries information and cut the rest.
- **Copular importance-assertion.** "The lease is the thing detection time depends on." Say what
  it does, with a verb: "The lease sets detection time."
- **Imperative-conditional.** "Drop the flag and the resolver falls back to the memory floor." Fine
  once, grinding by the fifth. One or two per section.

Plus the standing rules from the project's global instructions: no em-dashes, no colon-definitions
("The result: X"), no hype adjectives, no "not just X but Y", vary sentence length. Conversational
hedges ("quite", "pretty", "fairly", "actually") are voice and stay.

The ELI bullets and the Decision log carry the most risk, since both invite exactly the register
that makes a change sound momentous. Say what changed and what it breaks or slows.

### Prerequisite knowledge

Include this section whenever the repo has documentation worth pointing at: doc pages, a guide, a
tutorial ladder, architecture notes, a course. Name the two to four pages a reviewer would need to
have read to evaluate this change, each with a clause saying what it supplies. Not a link dump, and
not a table of contents for the whole doc tree.

- **Pick the page that explains WHY, over the page that lists WHAT.** A generated catalog entry
  tells a reviewer the name of the thing; the chapter or design note tells them why it exists,
  which is what makes the diff arguable rather than just readable.
- **Order it the way you would hand it to someone.** Domain background first, then the design
  rationale for the subsystem, then the tool-usage page if the PR changes something a user drives
  directly.
- **Say so when nothing covers the change.** "No page covers X yet" is the useful entry, and it is
  often the seed of the next docs PR. Finding that out is half the point of the section.
- **Omit the section entirely when nothing genuinely applies** — a build fix, a typo, a dependency
  bump. A forced entry is worse than none.
- **Repo-specific conventions win.** If the repo's CLAUDE.md names its doc tree and what each part
  is for, follow it.

### Minimal example (inside What changes, whenever the problem can be shown)

After the What changes bullets, show the smallest concrete input that hits the problem, written
in the repo's own idiom. What counts as an input depends on the repo: a Datalog query for Jaala,
a query or circuit pattern for Agni, a PR or code-search query for Declaire, a JSON-RPC request
for mcpkit, a CLI invocation for a tool.

- **Minimal means minimal.** Strip anything that still reproduces the problem without it. If it
  needs more than ~10 lines, it is probably not reduced yet.
- **Say what it does today and what is expected.** Right under the example, one line each:
  `Today:` what it does on the base branch (the wrong output, the error, the missing behavior)
  and `Expected:` what it should do. Keep both short and concrete (actual values, the actual
  error text) so the reader can read the What changes bullets through the example.
- **Extra examples only for a different flavor.** If the problem shows up in one or two
  genuinely different ways (a different input shape, a different failure mode, an edge case the
  first example doesn't hit), add one or two more examples, each with its own Today / Expected.
  Never more than three in total, and never variations that fail the same way for the same reason.
- **It is the input to Before / after.** That section runs the first example on base and on the
  PR branch, so the reader follows one case from problem to fix. Today / Expected is the short
  claim; Before / after is the captured proof. Show the extra examples there only if their
  output differs in an interesting way. Don't introduce a new example there.
- **Real, not illustrative.** It should actually run (or parse) against the repo. A test fixture
  from the PR is often the right source.
- **Omit when there is nothing to show**: a build fix, a dependency bump, a pure refactor.

### The ELI bullets (required on every PR, inside the Reviewer's guide)

Three to five succinct bullets, opening the Reviewer's guide, before the numbered reading order.
Lead with the analogy in one line, then map it onto the change. A reviewer who reads them should
understand *why the change is shaped the way it is* before meeting a single file path, and then
walk the files with that idea in hand.

- **One analogy, concrete and everyday.** Fire extinguishers, library card catalogs, game mods,
  floor plans. Pick the one that carries the load-bearing insight and commit to it; three shallow
  analogies are worse than one good one.
- **Explain the IDEA, not the diff.** "What changes" already says what moved. This says why that
  was the interesting choice: the constraint that made the obvious approach wrong, the distinction
  two things collapse into if you squint, the failure mode that is invisible.
- **Weave it through the reading order.** The analogy is not decoration parked at the top. Where a
  file's one-line note is clearer in the analogy's terms, write it that way, so the idea is still
  doing work by step 3. Where it is not, drop the analogy for that line rather than forcing it.
- **Aim it at a smart reader with no context** — not on this codebase, not in this domain. If the
  PR touches a specialist field, these bullets are what make it approachable; the domain-specific
  primer (e.g. a hardware-context section) is a *different*, more technical thing and does not
  replace it.
- **The analogy must survive pressure.** If a reviewer pushes on it and it breaks, it taught them
  something false. Test it against the actual edge case in the diff before shipping it.
- **Never condescending.** The point is removing assumed context, not simplifying the reader. No
  "basically", no "just", no baby talk.
- **Five bullets at most, one line each where possible.** If the idea needs more, either it is not
  yet reduced to its load-bearing part or the change wants splitting. Keep the analogy in its own
  bullet rather than chopping it across several.

Good sign you have one: you could read them aloud to someone who does not work here and they would
correctly predict what the PR had to do.

### Mermaid diagrams (before / after)

When the change reshapes structure or flow that prose can't cheaply convey, add a `mermaid`
diagram under `## Before / after` so the reviewer sees the shape of the change, not just the file
list.

- **When to add one.** The change alters control flow, data flow, call sequence,
  module/dependency wiring, a state machine, or a schema relationship. Skip cosmetic edits,
  single-file leaf changes, and purely additive changes with no structural effect. Don't force a
  diagram onto a PR that doesn't have a shape worth drawing.
- **Before / after.** Prefer a before/after pair (two fenced blocks, or two labelled subgraphs in
  one block) so the delta is visible at a glance. Diff the topology: draw the nodes the PR touches
  plus enough neighbours to orient, not the whole system. When you can't cheaply reconstruct the
  "before" (common at create-time, before the diff is finalized), a single "after" diagram is
  fine.
- **Pick the type that fits.** `flowchart`/`graph` for wiring and control flow, `sequenceDiagram`
  for call ordering across components, `stateDiagram-v2` for lifecycle/state changes, `erDiagram`
  for schema shape.
- **Verify it renders.** GitHub renders fenced ` ```mermaid ` blocks. Confirm the syntax parses
  before pushing: mismatched brackets, unquoted labels with special characters, and a bare
  lowercase `end` node all break the render.

### Screenshots (hosting)

A visual change gets its images in the PR body, not just in chat. `gh` can't upload images, so
they go on an assets branch that's never merged, and the body links them as
`https://github.com/OWNER/REPO/blob/<branch>/<path>?raw=true`.

- **Use the repo's existing layout.** Run `git ls-remote origin 'refs/heads/pr-assets*'` first.
  One `pr-assets` branch with a `pr-<N>/` folder per PR (sdl) means commit to it. Orphan
  `pr-assets/<N>` branches (notation) mean push a new one. The two layouts can't share a repo,
  because a branch named `pr-assets` blocks any `pr-assets/<N>`. With neither, create orphan
  `pr-assets/<N>` branches, and note the convention in the repo's CLAUDE.md.
- **Never touch the working checkout.** Commit from a temporary worktree or a scratch repo, push,
  then remove it.
- **Check the link** returns `image/png` (`curl -sL -o /dev/null -w '%{content_type}'`) before
  editing the body.
- Capture with Playwright from a scratch server on a spare port, cropped to the part of the page
  the PR changes.

**File links must point to the PR-scoped diff**, not to the file on the branch (the branch view
shows the whole file including unchanged content — useless for review). The correct form is:

```
https://github.com/OWNER/REPO/pull/N/files#diff-<sha256(filepath)>
```

The PR number `N` doesn't exist until after `gh pr create`, so PR creation in `pr` mode is a
**two-pass flow**:

**Pass 1 — create.** After the first commit, open the PR with `gh pr create --draft` and the
description in its initial form: file paths in plain
backticks (e.g. `` `src/foo.go` ``), no links yet. Capture the PR number from `gh pr create`
output, or read it back with `gh pr view --json number --jq .number`.

**Pass 2 — anchor.** Substitute the placeholder paths in the `## Reviewer's guide` section with
proper diff-anchored markdown links (`https://github.com/OWNER/REPO/pull/N/files#diff-<sha256(path)>`)
and push the updated body via `gh pr edit`. Idempotent — safe to rerun. Rerun it after each
commit you push, along with the commit list, so the draft stays readable as it grows.

If anything in the diff would surprise a cold reader (non-obvious choice, subtle edge case,
intentional weirdness), leave a self-comment on that line in the PR before requesting review.
Anchors the explanation to the actual code instead of burying it in the description.

## Follow-ups (delegate, don't reinvent)

- Deferred work or latent bugs spotted in passing → fold before filing (CONVENTIONS.md):
  1. fold it into this PR if it's adjacent and small,
  2. otherwise comment it onto an existing issue,
  3. otherwise put it in a single follow-up issue per PR, with a priority and a mission link or
     `waiting` (see "Mission" above).

  Never drop a finding silently. *Why: forgetting is a liability, but a ticket per finding
  outruns the burn-down, and an unranked follow-up jumps the queue by being the freshest thing in
  view.*
- Doc / roadmap / changelog updates after merge → run the `checkpoint` skill.
- Constraint validation against `CONSTRAINTS.md` → read the file and check each rule, running the
  `Verify` command where a rule specifies one.

---

`$ARGUMENTS`
