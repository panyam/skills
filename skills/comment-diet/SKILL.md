---
name: comment-diet
description: Trim bloated code comments down to current behavior with a ticket link instead of narrated lineage, strip AI-essay register so they read colloquially technical, move duplicated prose into the docsite, and reorder top-level symbols into reading order. Surveys a module first so cross-file duplication is visible, then fans out one agent per file. Flags refactors without doing them. Use when comments have accreted change-history essays across iterations, when they read like an argument rather than an explanation, when the same explanation appears in many files, or when a file's functions are in the order they were written. Triggers "comment diet", "clean up the comments", "comments are too long", "trim the comments", "comments sound like AI wrote them", "reorder these functions", "reading order pass", "comment lineage cleanup".
---

# comment-diet

Three passes over a **module**, plus two ledgers that flag and never act.

1. **Survey** (module scope, read-only) — inventory, cross-file duplication, docsite candidates,
   refactor ledger, stale comments.
2. **Diet** (one agent per file) — cut each comment back to current behavior plus a ticket, and fix
   the voice while you are in there. Trimming and register are the same edit; splitting them into two
   passes over the same sentence just means rewriting it twice.
3. **Order** (one agent per file, optional) — move top-level symbols into reading order.

The unit is a module and not a file because the most valuable finding is invisible from inside a
single file. In one real sweep, `readers/` had 45 distinct clusters of duplicated comment prose and
`stdlib/rules/` had 40, including "is the rule's declarative twin (WS3-003)" appearing verbatim in 13
files. Every one of those files looks fine on its own.

Passes produce separate commits. A diff that both rewrites text and moves it is unreviewable.

## When to fire

The user says any of: "comment diet", "clean up the comments", "the comments have gotten too long",
"trim these comments", "comment lineage cleanup", "reorder the functions", "reading order pass",
"tidy this module". Also fire when they describe the symptom: comments narrating what the code used
to do, the same explanation in many files, or helpers sitting above the function they serve.

If they name one pass, run only that one. If they name one file, survey its module anyway but diet
only the file they named.

## Non-negotiables

- **The sweep never changes behavior.** Comments, and at most declaration order. Structural problems
  go in the refactor ledger for a human to decide on. See "The refactor ledger" below for the line.
- **One agent, one file, in the editing passes.** Agents never edit a file another agent owns and
  never edit a second file to fix a reference. That is what makes the fan-out safe without worktrees.
- **Survey agents have no write tools.** They report; they do not act.
- **Separate commits per pass**, never combined.
- **Never invent a ticket number.** If history cannot be recovered, compress the prose and keep it. A
  wrong reference is worse than a long comment.
- **Never drop a claim silently.** Every cut fact is reported so the user can veto it.
- **Never reorder a file with in-flight work against it.**
- **Never run a formatter across a directory.** Format only files edited, and re-read the import
  block afterwards.

## What a module is

**Not the Go package, and not the directory.** Use the unit your docsite already documents, because
the docsite is where moved prose lands. If the repo has architecture pages, each page defines a
module and usually spans several packages: one page may cover `core/check`, `stdlib/rules`, and
`stdlib/profiles` together.

If there is no docsite, fall back to the top-level source directory, and say in the report that the
module boundary was guessed.

Survey one module at a time. Several modules at once is fine when they have separate docsite pages,
one survey agent each.

## Phase 0: preflight

### 0.1 Scope and conventions

Pick the module. Then read this repo's:

- **Ticket reference form.** Sample what comments already use and match it exactly. A repo writing
  `(agni issue 74)` must not start receiving `(#74)`. Repos often have two forms in play, an internal
  workstream id and a GitHub issue; keep each where it belongs and never convert one into the other.
  ```bash
  grep -rhoE '\((see )?[A-Za-z]+[- ]?(issue|PR|#)? ?[0-9]+\)|\b[A-Z]{2}[0-9]+-[0-9]+\b' --include='<ext>' . | sort | uniq -c | sort -rn | head
  ```
- **Doc comment convention.** Go starts with the symbol name; JSDoc, docstrings, and rustdoc have
  their own shapes. Some repos use lowercase topic prefixes (`// select:`) as a grouping device inside
  long declarations. Preserve whatever is there; do not normalize.
- **Emphasis convention.** If the author uses ALL-CAPS for emphasis, that is house style. Preserve it
  where the sentence survives, and never add new ones.
- **Prose rules.** Many repos ban em-dashes or marketing cadence in committed text. Comments count.
- **The gate command.** From `CLAUDE.md`, `Makefile`, or CI. Note whether it must be run redirected
  rather than piped.

### 0.2 Green baseline

Run the gate once **before** touching anything, redirected, and read the exit code. If it is already
red, say so and stop; a later red would be unattributable. Record the base commit.

## Phase 1: survey (one read-only agent per module)

Launch with `references/module-survey-brief.md`. Survey agents edit nothing.

The survey returns the per-file inventory (which files need diet, which need order, which to skip),
cross-file duplication clusters, docsite candidates, the refactor ledger, and stale comments.

**Show the user the survey before spending anything on edits.** It is cheap, it is the whole plan,
and the refactor ledger and stale list are often more valuable than the diet itself. In the trial that
built this skill, the survey-equivalent found a comment describing a follow-up that had already
shipped, which is worse than no comment at all.

## Phase 2: docsite (optional, one agent, before the diet)

Only when the survey nominates candidates and the user wants them moved.

**One agent writes the page**, so no two agents touch the docsite. It moves the prose, keeping every
measurement and landmine the survey flagged as must-survive, and does the navigation wiring the repo
requires. Many docsites need several edits for one new page (the file, the section index, a nav
template, a header links file) and more for a new section. Find and follow that rule; if the repo has
a test enforcing it, let the test say what was missed.

This must land **before** the diet, because the diet agents replace prose with links to it. Linking
to a page that does not exist yet is the one ordering mistake this design can make.

## Phase 3: diet (one agent per file)

Fan out on the survey's DIET and BOTH files. Issue every call in a batch in a **single message** so
they run concurrently. Batch size 8. Use `references/file-agent-brief.md` with `PASS: diet`, filled
in with the conventions from 0.1, the density target, and **this file's rows from the survey**: which
of its comments duplicate a sibling, which have a docsite home, what its stale comments are.

That last part is the point of surveying first. Without it each agent re-derives the module from one
file and they reach different answers.

**In-function comments are in scope, not only doc comments.** Say so explicitly. In one repo the
split was 13,750 doc-comment lines against 1,693 inside function bodies, so an agent that quietly
skips bodies still looks productive.

Collect the reports, then **read the diff yourself. Do not review the reports.** An agent's report is
its own account of what it did, and the two come apart in a specific way: a cut justified as
"persuasion" or "echo" can be carrying caller guidance or a navigation pointer the report never
mentions. Both happened in the trial that built this skill, in separate files, and both reports read
clean.

Also spot-check ticket claims against `git log` rather than believing them. In the same trial an agent
was handed a plausible but wrong ticket, checked blame, rejected it, and found the right one. That is
the behavior to confirm, not assume.

## Phase 4: commit and verify the diet

Verify the pass changed only comments:

```bash
git diff -U0 -- <files> | grep -E '^[+-]' | grep -vE '^(\+\+\+|---)' \
  | sed -E 's/^[+-][[:space:]]*//' | grep -vE '^(//|/\*|\*|\*/|#|$)'
```

Every line printed is either a trailing-comment edit on a code line (fine, it prints before and
after) or code an agent should not have touched (a bug, go look). Expect few. A long list means an
agent went off-brief.

Run the gate, redirected, check the exit code, and commit by explicit path. If the change spans more
than two directories, stage exactly your slice and commit WITHOUT a pathspec, since a pathspec commit
silently drops late edits and unlisted directories.

## Phase 5: order (one agent per file, optional)

First drop any file with in-flight work against it:

```bash
for f in <files>; do
  hits=$(git log --all --not main --format='%h' -- "$f" | wc -l)
  [ "$hits" -gt 0 ] && echo "SKIP $f ($hits commits on branches not in main)"
done
```

Sanity-check the detector before trusting a silent run: it should print nothing for a file you know
is quiet and a hit for one you know a branch touches. Also skip files another checkout has dirty.

Then fan out with `PASS: order` on the survivors, same batching. The order rules and the per-language
hazards are in the brief.

## Phase 6: commit and verify the reorder

The reorder must be a pure permutation of lines:

```bash
git diff -U0 -- <files> > /tmp/reorder.diff
grep '^-' /tmp/reorder.diff | grep -v '^---' | sed 's/^-//' | sort > /tmp/removed
grep '^+' /tmp/reorder.diff | grep -v '^+++' | sed 's/^+//' | sort > /tmp/added
diff /tmp/removed /tmp/added && echo "PURE PERMUTATION" || echo "CONTENT CHANGED (see above)"
```

`PURE PERMUTATION` means every removed line came back somewhere else. Anything else names the exact
lines dropped or invented, and it is a defect to fix before committing, not a warning. The check has a
positive control built in: run it against any ordinary content commit and it reports a difference,
which is how you know it can see one.

Run the gate again and commit separately. Then preserve blame, since reordering detaches every moved
line from its history:

```bash
git rev-parse HEAD >> .git-blame-ignore-revs
git config blame.ignoreRevsFile .git-blame-ignore-revs
```

Create the file with a header comment if absent, commit it, and tell the user GitHub reads it
automatically. Reviewers should read the reorder diff with `git diff --color-moved=zebra`.

## Phase 7: report

Per file: line delta, comment-line delta, density before and after, symbols moved. Then:

- **Facts cut**, for sign-off. This is the review surface.
- **Tickets referenced**, and how each was recovered.
- **Lineage that could not be traced**, compressed instead. A comment nobody can trace is often a
  comment nobody can trust.
- **The refactor ledger**, unchanged from the survey. Offer to file the ticket-worthy ones.
- **Stale comments** found, and what was done about each.
- **Files skipped**, with reasons.

## The density target

A per-file target the user sets, typically around the repo's 90th percentile. Measure the
distribution before proposing one:

```bash
for f in $(git ls-files '<glob>'); do
  tot=$(wc -l < "$f"); [ "$tot" -lt 60 ] && continue
  com=$(grep -cE '^[[:space:]]*(//|/\*|\*|#)' "$f"); echo "$(( com * 100 / tot ))"
done | sort -n | awk '{a[NR]=$1} END{print "median:",a[int(NR/2)]"%","p75:",a[int(NR*.75)]"%","p90:",a[int(NR*.9)]"%","max:",a[NR]"%"}'
```

Three things about it.

**It is per file.** Package-level aggregation hides the problem: in one repo no package exceeded 39%
while 40 individual files sat above 35% and one reached 75%.

**It is a target, not a quota.** An agent that lands slightly over with everything remaining earning
its place has done the job. An agent that hits the number by deleting a landmine has not. Say this in
every brief, and accept the over-budget answer when the defense is good.

**Some files cannot reach it and should not try.** A contract interface, a declaration schema, or a
teaching example is a file where the comments ARE the deliverable. Cutting those to a ratio deletes
the product. For that class the answer is Phase 2: move the prose to the docsite and link. Identify
these in the survey so nobody spends a diet pass discovering it.

# The refactor ledger

The sweep flags structural problems and never fixes them. **The line is the permutation check.** A
reorder can be proven a pure permutation of lines, so the skill does it. Splitting a function, moving
a symbol between files, extracting a helper, or renaming cannot be proven that way, so the skill only
writes it down.

That line is worth keeping even when a refactor looks trivial, because a comment sweep's whole claim
is that it is safe to review quickly. One behavior change in the diff destroys that.

What to flag, from the survey:

- A file doing two unrelated jobs, and the natural split.
- A function whose comment is compensating for its shape. A comment explaining a block is often a
  function name waiting to happen.
- A symbol in the wrong file or package.
- Near-duplicate logic across files.
- A comment documenting a workaround better fixed than described.
- A name so unclear it needs a comment to say what it means.

Present the ledger ranked by payoff with a rough size on each. Ticket-worthy items become issues;
smaller ones go wherever the repo keeps deferred work.

# What a comment is for

Four jobs. A comment doing none of them is fat.

1. **Contract** — what a caller must know that the signature does not say. Units, ownership, nil and
   empty behavior, ordering guarantees, what panics, what is concurrency-safe.
2. **Non-obvious why** — the constraint making surprising code correct. One sentence; longer needs a
   ticket.
3. **Landmine** — what will bite the next editor.
4. **Directive and navigation** — `//go:embed`, `//nolint`, `// Deprecated:`, section headers, and
   pointers to siblings and design docs.

# What the fat looks like

| Shape | Example | Fix |
| --- | --- | --- |
| **Lineage narration** | "the catalog half used to ADD, so a request got its own rules" | State current behavior. The change belongs in the ticket. |
| **Alternative defense** | "That distinction is why it is not folded into NeedsData. Half the cases..." | One clause naming the distinction, plus the ticket. |
| **Prediction** | "Expect the pass count to DROP when rules start emitting it" | Cut. It is either already true or a ticket. |
| **Persuasion** | "which is the whole difference between reporting a gap and closing it" | Cut the closer, keep the claim. |
| **Restating the code** | "// increment the counter" | Cut. |
| **Echo** | the same explanation on the type, each field, the constructor, and the test | Keep it once. If it spans files, it is a docsite candidate. |
| **Preamble** | "It is worth noting that", "Importantly," | Cut, state the fact. |

## What looks like fat and is not

- **A pointer.** "like symbolPaths below it", "see param.ResolvePin for the precedence". Navigation
  is one of the four jobs. An echo repeats the explanation; a pointer names where it lives.
- **A measurement.** "13 rails against 91 on a 1700-net board." It is the only thing telling a future
  editor whether the code earns its complexity. Strip provenance, never magnitude.
- **Caller guidance.** "A rule asking 'is this a rail' wants this one." Always contract, even when
  the paragraph around it goes.

# Voice: colloquially technical

The target is how an engineer explains something to the person sitting next to them. Say the thing,
then stop. Concrete nouns over abstractions. Contractions are fine. A comparison earns its place when
it names a consequence, not when it scores a point.

**Composes with `prose-pass`'s cadence and waiting tells.** Those patterns are structural rather than lexical,
so they are medium-independent and turn up in comments as readily as in prose. Load that skill
alongside this one when a file's comments read wrong but nothing on any word list is present. Four
worth naming here:

- **Negation-reversal.** `// This is not a cache. It is a write buffer.` → `// A write buffer, not a cache.`
- **Appositive stacking to a payoff.** `// One lock, one owner, one place to audit.` Keep the part that carries information.
- **Copular importance-assertion.** `// The mutex is the thing correctness depends on here.` → name what breaks without it: `// Callers must hold the mutex, or two writers can interleave a partial frame.`
- **Imperative-conditional.** `// Drop this and the retry loop spins forever.` The most defensible of the four in comments, since warning about a real consequence is what a comment is for. It still grinds when every comment in a file has that shape.

**The AI tell in code comments is a register, not a word list.** Measured across 335 files in one
repo: zero hits for `leverage`, `utilize`, `comprehensive`, `seamless`, `powerful`, `elegant`, and 22
lexical hits total, several of them in generated files. Meanwhile 199 comments carried
`which is the/what/why`, 121 `deliberately`, 30 `on purpose`, 29 `That distinction is why`. Hunting
hype vocabulary in comments finds almost nothing. The actual tell is the appellate-brief voice: every
statement immediately defended, every distinction argued against its neighbour, every clause closing
with what it proves.

**This cannot be a find-and-replace, and the counts above are why.** "which is the ordinary case for a
loose file" states a frequency and earns its place. "which is the whole difference between reporting a
gap and closing it" states nothing and is a closer. Same three words, opposite verdicts.

The test: **does the clause add a FACT, or add emphasis?** A fact tells the reader something they did
not know (a frequency, a consequence, a boundary). Emphasis tells them how to feel about what they
just read. Cut emphasis, keep facts.

| Register tell | Rewrite |
| --- | --- |
| A trailing clause restating the sentence with feeling | Delete the clause. |
| "That distinction is why it is not X" | "Not X: <the distinction>." |
| "deliberately" / "on purpose" where nothing contradicts it | Delete the word. Keep it only where a reader would otherwise assume a bug. |
| A sentence defending a choice nobody questioned | Delete. If someone did question it, that is a ticket. |
| Rule-of-three padding, three examples where one is enough | Keep the clearest one. |

For the lexical layer (hype adjectives, corporate verbs, SEO openers, rhetorical reveals), the
`prose-pass` skill, if it is installed, carries a maintained pattern library in `references/tells.md`. Point agents at it rather than
restating it here, and keep any new pattern they find in that library so both skills inherit it.

Two cautions specific to comments. **A fan-out agent gets no round trip**, so unlike an interactive
prose sweep it fixes only the unambiguous register tells and reports the borderline ones rather than
guessing. And **house emphasis is not an AI tell**: an author's ALL-CAPS, their topic prefixes, and
their habit of naming a constraint by number are style, and normalizing them is damage.

## The test for keeping history

History survives when it changes what a future editor would **do**. "The obvious version deadlocks
under concurrent reads" stays. "This moved here from the reader" goes to the ticket. That is the
judgement behind *judiciously*: keep the fact, cut the narration around it.

# Recovering the ticket

1. **The comment already names one.** Reuse it verbatim, in the repo's form.
2. **Blame the comment's own lines:**
   ```bash
   git log -L <start>,<end>:<file> --format='%h %s' --no-patch | head -5
   ```
   The commit that introduced the prose often carries the reference in its subject or body.
3. **Walk that commit to its PR:**
   ```bash
   git log --merges --ancestry-path --format='%h %s' <sha>..HEAD | tail -1
   ```
   which prints `Merge pull request #N`. On a squash-merge repo read `#N` off the subject, or use
   `gh pr list --search <sha> --state merged`.
4. **Nothing recovered.** Do not invent. Compress to the load-bearing sentence, keep it, and report it
   as unrecovered.

Confirm the recovered commit actually wrote the prose. A blame hit on a whitespace reflow points at
the wrong PR. A ticket suggested by surrounding work is a hypothesis, not an answer: check it and be
willing to reject it.
