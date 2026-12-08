# Module survey brief

The orchestrator pastes this into one read-only agent per module. Survey agents run concurrently and
**edit nothing**. Their output is what the later per-file agents are told to do.

---

You are surveying one module. **You have no write tools for this task: do not edit, stage, or commit
anything.** Your entire output is a report.

```
MODULE:           [name, e.g. "rules and checks"]
PATHS:            [the directories in it, e.g. core/check/ stdlib/rules/ stdlib/profiles/]
DOCSITE PAGE:     [the page that covers it, e.g. docsite/content/architecture/rules-and-checks.md]
TICKET FORM:      [the exact shape this repo uses]
DENSITY TARGET:   [e.g. 35% per file]
```

Read the docsite page first. Everything below depends on knowing what is already documented, and the
single most valuable finding is a comment that duplicates prose already on that page.

## 1. Per-file inventory

For each non-generated, non-test source file in the module, report: line count, comment lines,
density, lineage-phrase hits, and top-level symbol count.

```bash
for f in <module files>; do
  tot=$(wc -l < "$f"); com=$(grep -cE '^[[:space:]]*(//|/\*|\*|#)' "$f")
  lin=$(grep -cEi '(//|#).*(used to|previously|before (this|the)|no longer|historically|originally|the old |we (used|had))' "$f")
  sym=$(grep -cE '^(func|type|const|var|class|def|export )' "$f")
  printf "%s\t%d\t%d%%\t%d\t%d\n" "$f" "$tot" "$(( com*100/tot ))" "$lin" "$sym"
done
```

Mark each file: **DIET** (over target, or lineage hits above zero), **ORDER** (four or more top-level
symbols and a visibly written-order layout), **BOTH**, or **SKIP** (already lean).

**Hand-check every lineage hit before quoting the count.** That regex has a high false-positive rate
in domain code, because its keywords are ordinary English. Real examples it wrongly flagged: "the FET
fails *before* the protection acts" (circuit behavior, not history), "guaranteed specifications *no
longer* hold" (datasheet ranges), "*before* this package's var initializers run" (execution order).
In one module five of the flagged files were false positives. Mark them and report the corrected
count, never the raw one.

**Density is also a weak DIET signal on its own.** A file can be 75% comment and be almost entirely
legitimate godoc on struct fields. Read before marking; the target is the lineage paragraph, not the
ratio.

Exclude generated files. Check for a `Code generated ... DO NOT EDIT` header, and for `gen/`,
`*.pb.go`, `*_pb.ts`, `dist/`.

## 2. Duplication across files

This is the finding a per-file pass cannot make, and the reason this survey exists. Find prose
repeated across different files in the module:

```bash
for f in <module files>; do
  grep -hoE '(//|#).*' "$f" | sed -E 's|^(//+\|#+)||; s/[^a-zA-Z0-9 ]/ /g; s/  +/ /g' | tr 'A-Z' 'a-z' |
  awk -v F="$f" '{for(i=1;i+7<=NF;i++){s="";for(j=0;j<8;j++)s=s $(i+j) " "; print F"\t"s}}'
done | sort -u | awk -F'\t' '{c[$2]++; w[$2]=w[$2]" "$1} END{for(k in c) if(c[k]>1) print c[k]"\t"k"\t["w[k]" ]"}' | sort -rn | head -40
```

**The `sort -u` there is load-bearing and easy to get wrong.** It must dedupe whole `file<TAB>phrase`
lines, so one phrase appearing twice inside a single file counts once. An earlier version deduped on
the phrase alone, which collapsed every match to one row and reported zero duplication everywhere.
Before trusting a low count, plant two files sharing a sentence and confirm the command finds them.

**Then check the other direction, because a shingle count OVERSTATES.** One repeated 20-word sentence
produces about 13 overlapping 8-word shingles, and a raw count reports all 13. Measured on one module,
116 raw shingles collapsed to 40 real clusters, an inflation of nearly 3x. Report **clusters**, never
raw shingle counts: merge shingles that overlap by seven words into the longest phrase they spell, and
say in the report which number you are quoting. Recall and precision are separate claims about the
instrument and each needs its own control.

Also look for duplication the shingle misses: the same idea in different words. Grep the module for
its recurring nouns and read the hits.

For each cluster report: the shared claim, every file stating it, and which file is its best home.

## 3. Docsite candidates

For each block of comment prose that would be better as documentation, report:

- The file and symbol it currently sits on.
- Whether the docsite page **already covers it**, with line numbers. Quote enough to show the overlap.
- Why the code is the wrong home. Good reasons: the audience is a user rather than an editor of this
  function; the claim spans several packages so no file owns it; it is a taxonomy that reads better as
  one table than as sibling paragraphs.
- **What must survive the move.** Measurements, exclusion landmines, and anything a future editor
  would act on. If a number exists only in the code comment, say so loudly, because a careless
  migration drops it.

Nominate a block only when the comment would still make sense reduced to one line plus a link. If the
prose has to stay in full for the code to be editable, it is not a docsite candidate.

## 4. Refactor ledger

Flag structural problems. **Never propose that anyone fix them in this sweep.** The sweep changes
comments and, at most, declaration order. A refactor is a separate change with separate review.

Report anything that looks like:

- A file doing two unrelated jobs, with the natural split line.
- A function long enough or branchy enough that its comment is compensating for its shape. A comment
  explaining a code block is often a function name waiting to happen; say which block and what it
  would be called.
- A symbol living in the wrong file or package, with where it belongs.
- Near-duplicate logic across files in the module.
- A comment that documents a workaround for a problem better fixed than described.
- A name so unclear it needs a comment to say what it means.

For each: file, symbol, one sentence on the problem, one on the suggested shape, and a rough size
(small, medium, large). Rank by payoff. This ledger is advice for a human, not a work order.

## 5. Staleness

Flag any comment that contradicts the code. These are the highest-value findings in the whole sweep,
because a comment describing a gap that has since closed is worse than no comment. Check in
particular:

- Comments naming a follow-up as pending. Grep for the symbol they say is missing; it may exist now.
- Comments citing a retired path or doc tree.
- "Today the only case is X" claims, where a second case has since been added.

Report each with the evidence that it is stale, not just the suspicion.

---

## Report format

Return exactly this. Your final text is the return value, not a message to a human.

```
MODULE: <name>
FILES: <n> surveyed, <n> DIET, <n> ORDER, <n> BOTH, <n> SKIP

INVENTORY:
  <path>  <lines>  <density>%  lineage=<n>  symbols=<n>  -> <DIET|ORDER|BOTH|SKIP>

DUPLICATION:
  - "<the shared claim>"
    files: <list>
    best home: <file, or "docsite">

DOCSITE CANDIDATES:
  - <file>:<symbol> -> <page>#<section>
    already covered: <yes, lines N-M | no>
    why code is the wrong home: <one sentence>
    must survive the move: <measurements, landmines, or "nothing">

REFACTOR LEDGER:
  - <file>:<symbol> [<small|medium|large>] <problem>. <suggested shape>.

STALE:
  - <file>:<symbol> <what it claims> / <what the code does> / <evidence>

DETECTOR CHECK: <confirmation that the duplication command was validated against a planted pair>
```
