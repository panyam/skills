# Missions and the priority queue

The conventions `retriage`, `start-pr`, `whatsnext`, `checkpoint` and `ghissue` share. Everything
lives in GitHub (labels, issues, blocked-by links) plus one exercise command in the repo, so it
works in any repo and any session, and the order is computed rather than remembered.

The failure this exists to prevent: start on a mission, file a follow-up from each PR, work the
follow-ups because they're fresh, and weeks later have merged a lot without once running the
product the way a user would. Two rules carry the weight. Work is ranked by the mission it serves,
not by how recently it was filed. And the mission's exercise runs at every merge, so the product
gets used and its failures pick the next work.

## Labels

| Label | Meaning |
|---|---|
| `mission` | The issue is a mission (below). Title starts with `Mission:`. |
| `mission:active` | A mission work is aimed at now. Several may be active, one per worktree or clone. |
| `mission_<slug>` | Names one mission, on the mission issue and each of its tickets, so a worktree can filter by it (`gh issue list -l mission_<slug>`). |
| `P0` | Broken, or blocking work in flight. Drop everything. |
| `P1` | Next up for an active mission. **At most 5 open per active mission** (the cap makes promotion cost a demotion). |
| `P2` | Planned and has a consumer, not urgent. |
| `P3` | Someday, or a later-phase design item. |
| `waiting` | Parked until a named trigger exists (the body says what). Not in the queue. |
| `in-progress` | Being worked in another session or worktree. Listed apart and offered by nothing. Goes with the PR that closes it, or comes off if the work stops. |
| `epic` | A tracker whose children carry the work (sub-issues). Never in the queue itself. |

Every open issue that isn't a `mission` or an `epic` has exactly one of `P0`–`P3`, or `waiting`.
Milestones keep whatever meaning the repo gives them (phases, releases); priority is the labels.

Create them idempotently (`--force` updates colour and description):

```bash
gh label create mission         --force --color 5319e7 --description "A user-visible outcome, with an exercise"
gh label create mission:active  --force --color 8a2be2 --description "A mission being worked now (one per worktree)"
gh label create P0              --force --color b60205 --description "Broken, or blocking work in flight"
gh label create P1              --force --color d93f0b --description "Next up for an active mission (cap 5 per mission)"
# one per mission:
gh label create mission_<slug>  --force --color d4c5f9 --description "Serves the <slug> mission"
gh label create P2              --force --color fbca04 --description "Planned, has a consumer, not urgent"
gh label create P3              --force --color c5def5 --description "Someday, or a later phase"
gh label create waiting         --force --color ededed --description "Parked until the trigger in its body exists"
gh label create in-progress     --force --color 0e8a16 --description "Being worked in another session or worktree"
gh label create epic            --force --color 0e8a16 --description "Tracker: its sub-issues carry the work"
```

## A mission

Missions are named by a short slug, `mission_<slug>` (`mission_revision_audit`), never a number
like M1, and the slug is the label its tickets carry. Several can be active at once when each is
worked in its own worktree or clone; `MISSION=mission_<slug> queue.sh` is that worktree's queue.
Blocked-by links stay the source of truth for what a mission needs, and the label is the filter.

An issue labelled `mission` and `mission_<slug>`, titled `Mission: <outcome>`, stating something a person does with
the product, not something we build. "Run `declaire status` on a real diffpp PR and get the right
rechecks", not "add receiver facts". Its body:

```markdown
## Outcome
<one paragraph: who does what with the product, and what they should see>

## Exercise
<the exact command(s), runnable by a person without an agent, against real input; prefer a
checked-in script or `make exercise` so it can't rot in prose>

What to look at: <how to judge the output by eye>

## Done when
<the exercise passes and its output is right; anything else that must hold>

## Not in this mission
<tempting adjacent work, with where it went: an issue at P2/P3, or `waiting`>

## Later
<parked issues, one `- #N title` line each; see "Parking" below>
```

The mission's tickets are linked as **blocked-by**: the mission is blocked by each ticket it needs.
GitHub sub-issues allow one parent, blocked-by allows many, so a ticket can serve two missions,
and a mission can't look done while its tickets are open.

**The exercise lives with what it drives.** When a mission's outcome is in a consumer (another
repo's app showing this one's answers), its exercise is a target in the consumer's repo, using this
repo only through its public surface (CLI, API). The mission issue names the command and the repo,
and the log quotes its output. A provider's scripts never learn a consumer's env vars, RPCs or
response shapes; that couples them backwards and breaks the provider when the consumer changes.

**The exercise comes first.** A mission's first PR makes the exercise runnable, even if it fails
at step one. Each failure it shows becomes a ticket on the mission. When running it is a chore
(a toolchain missing from PATH, a manual setup step, a fixture to fetch by hand), that friction
is itself a P1 ticket: an exercise nobody can run easily won't get run.

## Linking

```bash
# Issue node ids for GraphQL.
id() { gh issue view "$1" --json id -q .id; }
# <mission or ticket> is blocked by <ticket>
gh api graphql -f query='mutation($a:ID!,$b:ID!){addBlockedBy(input:{issueId:$a,blockingIssueId:$b}){clientMutationId}}' -f a="$(id 120)" -f b="$(id 117)"
# remove: removeBlockedBy, same input
# <epic> gains a sub-issue
gh api graphql -f query='mutation($a:ID!,$b:ID!){addSubIssue(input:{issueId:$a,subIssueId:$b}){clientMutationId}}' -f a="$(id 97)" -f b="$(id 73)"
```

A mission can be blocked by an issue in **another repo** (a consumer that has to call the
product, say). `addBlockedBy` takes any issue's node id, so link it the same way with the other
repo's id (`gh issue view N -R owner/other --json id`). `queue.sh` lists such blockers under the
mission as "in other repos", since their priority and readiness live in that repo's queue.

`link.sh` in this directory wraps the first two: `link.sh block <issue> <blocker>...`,
`link.sh unblock <issue> <blocker>`, `link.sh sub <epic> <child>...`.

A ticket ranked above `P3` (or unranked) that blocks no mission, and isn't an `epic` or
`waiting`, is an **orphan**. Orphans aren't wrong, but each one is a question for `retriage`:
which mission needs it, or should it drop to `P3`, be parked, or close? `P3` work may serve no
mission; that's what "someday" means.

## The queue

`queue.sh` in this directory computes it with one GraphQL query per 100 issues; nothing about
the order is kept anywhere else. **Ready** means open, not `mission`/`epic`/`waiting`, and every
blocked-by issue closed. Next is, in order:

1. Ready `P0`, anywhere.
2. Ready tickets blocking the active mission(s), by priority, then by how many open issues each
   unblocks, then oldest first.
3. When an active mission has nothing ready: what blocks its tickets (the blocker chain), then
   other missions' ready tickets.
4. Off-mission work only when the user picks it, never by default.

With `MISSION=<number or mission_<slug>>` it narrows steps 2 and 3 to that mission, for a worktree
working one mission. It also reports each active mission's progress (blocked-by closed of total),
its last exercise and how many PRs merged since, and hygiene: orphans, issues with no priority,
P1 over the cap on a mission, P1 serving no mission, and zero active missions.

## When priority changes

Ready and blocked change by themselves as issues close. Priority is judgement and moves with
context, at four points:

- **Filing.** A new issue gets a priority relative to the current P1s, and a mission link or
  `waiting` with its trigger. If it's P1, say which P1 it displaces. File only what survives
  **Fold before filing** below.
- **Consumers.** When a consumer becomes active (an integration starts, a user asks), its blockers
  move up; when a mission closes, its leftovers move down or get parked.
- **Checkpoints.** A quick look at P0 and P1 only: stale, or made more or less urgent by this
  session's work?
- **Retriage.** The batch pass over everything.

Each change gets a one-line comment on the issue ("P2 → P1: the exercise fails here"), so the
timeline says why it moved.

## Parking

A `waiting` issue may be parked to keep the open count down. Parking closes it as not planned, keeps
its `waiting` label and its trigger, and adds a `- #N title` line to the `## Later` section of the
mission it fits. An issue that fits no mission goes in the Later list of the repo's Uncategorised
mission. That's an open issue labelled `mission` and `mission_uncategorised`, titled
`Mission: uncategorised later work`, with no exercise and no tickets. It never closes and is never
active.

- **Unlink before closing.** Remove the parked issue's blocked-by link to its mission first, or the
  mission counts it as a closed ticket.
- **Unpark** when the trigger exists. Reopen the issue, give it `P0`-`P3`, link it to a mission and
  delete its Later line.
- `is:issue is:closed label:waiting reason:"not planned"` lists every parked issue, whatever
  happened to its mission. `queue.sh` shows each mission's Later count, so a mission about to
  close with parked lines shows it.
- **When a mission closes**, its Later lines move first (see "Mission log").

## Fold before filing

Work finds work, and a ticket per finding outruns any burn-down. In one mcpkit week, 18 issues
opened against 7 closed: half were the mission's own planned batch, but most of the rest were small
findings from in-flight PRs, each filed on sight because the old rule said "file immediately". A
finding takes the first of these that fits:

1. **Fold it into the current PR** when it sits in files the PR already touches, or the same
   subsystem, and adds under about an hour. Say so in the PR body. This is the default for
   anything small and adjacent, even when it was not in the ticket's scope.
2. **Add it to an existing open issue** when one already covers the area: a comment with the
   finding, the file and line, and the fix shape. A related finding is not a new ticket.
3. **File a new issue** only when it is out of area, too big to fold, or would change a verdict or
   a public contract that deserves its own review. Several findings from one PR go in one issue,
   not one each.

Folding still obeys review hygiene: a fold that would mix intents gets its own commit, and one that
would change a test verdict nobody asked for goes to step 3.

**Close tickets when their stated scope is done.** A ticket whose last item turned out to be its
own piece of work closes, and the item moves to the issue it belongs with, or becomes one new
issue. Holding a ticket open over one leftover makes finished work read as unfinished.

**Measure the mission, not the repo.** Report a mission's open tickets with `waiting` excluded.
Repo-wide opened-versus-closed mixes in planning batches, parked issues and discovery bursts from a
new test suite, none of which is backlog.

## Mission log

The mission issue's comments are its log. After each merged PR on the mission, one comment:

```markdown
**#<PR> merged** (<one line of what it did>). Progress: <closed>/<total>. Next ready: #<n>.

Exercise @ <short sha>: works | broken at <step>: <what happened> | could not run: <why>
Friction: <anything that made running it slower than it should be, or "none">
```

"Could not run" is a result, not a skip, and its reason becomes a ticket. A mission closes when
its exercise passes, the output is right by the user's eye, and its blocked-by list is closed or
explicitly moved to another mission. Its `## Later` list moves too, line by line, to the Later list
of the open mission each item fits, or to the Uncategorised mission (see "Parking"). The closing
log says where the lines went. A mission never closes with lines still in its Later list.
