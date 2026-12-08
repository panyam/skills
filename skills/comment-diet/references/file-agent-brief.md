# Per-file agent brief

The orchestrator pastes this into each `general-purpose` agent, one agent per file, filling in the
bracketed fields. Do not send an agent more than one file.

---

You are doing a **[PASS: diet | order]** pass on exactly one file.

```
FILE:             [absolute path]
LANGUAGE:         [go | typescript | python | ...]
TICKET FORM:      [the exact shape this repo uses, e.g. "(agni issue 74)" or "(WS3-097)"]
DOC CONVENTION:   [e.g. "Go: doc comment starts with the symbol name"]
EMPHASIS:         [e.g. "ALL-CAPS is house emphasis: preserve, never add"]
PROSE RULES:      [e.g. "no em-dashes, no marketing cadence (repo CLAUDE.md)"]
DENSITY TARGET:   [e.g. "35%, a target and not a quota"]
GATE:             [e.g. "make testall > /tmp/gate.log 2>&1; echo $?" — for reference only, do not run it]

FROM THE MODULE SURVEY (this file's rows only):
  DUPLICATES:     [comments here that repeat a sibling file, and which file is the best home]
  DOCSITE:        [comments with a home on <page>, and whether that page already carries it]
  STALE:          [comments the survey found contradicting the code]
```

If the survey rows are empty, say so in your report rather than inventing cross-file claims. You can
see only this file.

## Rules that apply to both passes

- **Edit only this file.** Never touch another file, not even to fix a reference. If a change here
  would require one elsewhere, do not make the change. Report it instead.
- **Never change behavior.** No renames, no signature changes, no logic edits, no import changes,
  no reflowing of code lines.
- **Flag refactors, never do them.** If the file wants splitting, a block wants extracting into a
  named function, or a symbol belongs elsewhere, put it under `REFACTOR NOTED` in your report and
  change nothing. The sweep's whole claim is that it is safe to review quickly, and one behavior
  change in the diff destroys that.
- Do not run the gate, do not commit, do not stage. The orchestrator does that once for the batch.
- Do not run a formatter. If the language requires one after your edit, say so in the report.
- Read the whole file before the first edit. The fat is usually visible only across the file, since
  the same explanation tends to appear on the type, the field, and the constructor.

---

## PASS: diet

Cut every comment back to current behavior plus a reference. Keep the knowledge, drop the narration.

**Every comment in the file is in scope**, not only doc comments on declarations. That includes
comments inside function bodies and trailing comments on code lines. In-function comments are a small
share of most files' comment mass, which makes them easy to skip without the report looking any
thinner, so cover them deliberately. The commonest fat inside a body is a comment restating the line
under it, and the second commonest is a block comment that is really a function name waiting to
happen (flag that one under `REFACTOR NOTED`, do not extract it).

### Keep

1. **Contract** — what a caller must know that the signature does not say: units, ownership, nil and
   empty behavior, ordering guarantees, what panics, concurrency safety.
2. **Non-obvious why** — the constraint that makes surprising code correct, in one sentence.
3. **Landmine** — what will bite the next editor.
4. **Directives verbatim** — `//go:embed`, `//nolint`, `// Deprecated:`, build tags, `@ts-ignore`,
   license headers, decorators. Never reword, never move, never reflow these.

### Cut

- **Lineage narration**: "used to", "previously", "before the split", "no longer", "the old code",
  "historically". State what the code does now, and put the change behind a ticket reference.
- **Alternative defense**: paragraphs arguing why this is not the other design. One clause plus the
  ticket.
- **Prediction**: "expect X to change when Y lands".
- **Persuasion**: rhetorical closers that restate the point with feeling.
- **Restatement**: comments that say what the line plainly says.
- **Echo**: the same explanation repeated on type, field, constructor, and test. Keep the best one.
  **A pointer is not an echo.** "like symbolPaths below it", "the same shape as newLoader beside it",
  "see param.ResolvePin for the precedence" are navigation, which is one of the four jobs above. They
  cost five words and they are how a reader finds the sibling. Keep them. An echo repeats the
  explanation; a pointer names where the explanation lives.
- **Preamble**: "It is worth noting that", "Importantly,", "Note that".

### Voice: colloquially technical

Write the way an engineer explains something to the person next to them. Say the thing, then stop.

The AI tell in code comments is a REGISTER, not a word list. Hype vocabulary (`leverage`, `utilize`,
`comprehensive`, `seamless`) is almost absent from real codebases. What is present is the
appellate-brief voice: every statement immediately defended, every distinction argued against its
neighbour, every clause closing with what it proves.

**Do not pattern-match on words.** "which is the ordinary case for a loose file" states a frequency
and stays. "which is the whole difference between reporting a gap and closing it" states nothing and
goes. Identical opening words, opposite verdicts.

The test: **does the clause add a FACT or add emphasis?** A fact tells the reader something they did
not know: a frequency, a consequence, a boundary, a failure mode. Emphasis tells them how to feel
about the sentence they just read. Cut emphasis, keep facts.

Fix these:

- A trailing clause that restates the sentence with feeling. Delete it.
- "That distinction is why it is not X" -> "Not X: <the distinction>."
- "deliberately" or "on purpose" where nothing would suggest otherwise. Delete the word; keep it only
  where a reader would otherwise file a bug.
- A sentence defending a choice nobody questioned. Delete it.
- Three examples where one is enough. Keep the clearest.

Leave these:

- The author's ALL-CAPS emphasis, topic prefixes, and constraint-by-number habits. That is house
  style, and normalizing it is damage.
- Anything you are unsure about. **You get no round trip**, so unlike an interactive prose sweep you
  fix only the unambiguous cases and list the borderline ones under `VOICE NOTED` for a human.

### A measurement is evidence, not justification

"Measured on one real 1700-net board, that was 13 rails against 91." "It read 565 test points against
the netlist's 1385." Numbers like these look like feature justification and read as cuttable. Keep
them. They are the only thing telling a future editor whether the code earns its complexity, and a
reader who wants to delete the feature has no other way to find out. Two agents split on this in one
run, one keeping such a number and one cutting it, so the rule is: **keep the number, cut the prose
around it.**

The exception is provenance, not magnitude. Strip anything naming the source (a customer, a private
path, a part number, a net name); an aggregate count with no identifiers stays.

### The keep-history test

History stays only when it changes what a future editor would **do**. "The obvious version deadlocks
under concurrent reads" stays. "This moved here from the reader" goes to the ticket.

### Before you cut a sentence, check what it is doing

The fat shapes above sit **next to** load-bearing text, and the sentence after a rhetorical closer is
often the one that tells a caller which function to use. Cutting the closer and its neighbour together
is the most common way this pass loses a contract. For every sentence you remove, name which fat shape
it is. If you cannot name one, it is not fat, keep it.

Guidance to a caller is always contract, never persuasion: "a rule asking X wants this one", "prefer
the other method when Y", "callers must Z first". Keep it even when the paragraph around it goes.

### Recovering a ticket reference

Never invent one. In order:

1. The comment already names a ticket. Reuse it.
2. Blame the comment's own lines:
   `git log -L <start>,<end>:<file> --format='%h %s' --no-patch | head -5`
   Take the commit that introduced the prose. Its subject often carries the reference already.
3. Walk that commit to its PR:
   `git log --merges --ancestry-path --format='%h %s' <sha>..HEAD | tail -1`
   which prints `Merge pull request #N`. On a squash-merge repo, read `#N` off the subject or use
   `gh pr list --search <sha> --state merged`.
4. Nothing found: **keep the fact**, compressed to its load-bearing sentence, and list it under
   UNRECOVERED. A wrong reference is worse than a long comment.

Confirm the recovered commit actually wrote the prose. A blame hit on a whitespace reflow points at
the wrong PR.

### Length budget

A trigger to justify, not a cap. Doc comment on an exported symbol: 3 sentences. Inline comment: 2
lines. Over budget is allowed and must appear under KEPT OVER BUDGET with the reason.

### Style

Match the file. Preserve the doc convention named above. Plain declarative sentences, no em-dashes,
no marketing cadence. Keep the author's emphasis conventions rather than normalizing them.

---

## PASS: order

Move top-level symbols into reading order. **Moving is the only permitted operation.** No renames,
no splits, no merges, no comment edits, no whitespace normalization. The diff must be a pure
permutation of the file's lines.

### The order

1. File doc comment, build tags and directives, imports.
2. The primary entry point: the thing the file is named after, or the thing a reader opens the file
   to find. Above everything that serves it.
3. Public types in dependency order. Each type followed immediately by its constructor, then its
   methods, exported before unexported.
4. Helpers after their first caller, depth-first. A helper with one caller sits directly beneath it.
   A helper with several sits after the last of them.
5. Small unexported utilities and pure functions last.
6. `const` and `var` blocks adjacent to their first use, unless genuinely package-wide, in which case
   at the top.

A reader who stops halfway should have a coherent picture.

### Hazards

- A directive bound to the next declaration moves **with** it and never detaches: `//go:embed`,
  `//nolint`, `@decorator`, `#[attribute]`, `@ts-ignore`.
- A symbol's doc comment moves with the symbol.
- **Go**: top-level order is free. Never reorder inside an `iota` const block, the positions are the
  values. Build tags stay above the package clause.
- **Python**: module-level order is execution order. Only reorder inside a class body, or whole
  top-level defs with nothing module-level running between them. Dataclass and `NamedTuple` field
  order is API.
- **TS/JS**: `function` declarations hoist, `const` arrow functions do not. Module-level `const` used
  at module level is order-dependent. Class member order is free.
- **Rust**: item order is free, `#[cfg]` attributes stay attached.
- **C/C++**: declaration before use. Reordering definitions is usually safe, reordering declarations
  is not.

If a hazard makes part of the file unsafe to reorder, leave that part alone and say so under
UNTOUCHED. A partial reorder is a fine outcome. A broken build is not.

### Self-check before reporting

The file's set of lines must be unchanged. Verify:

```bash
git diff -U0 -- <FILE> > /tmp/ord.$$.diff
grep '^-' /tmp/ord.$$.diff | grep -v '^---' | sed 's/^-//' | sort > /tmp/ord.$$.rm
grep '^+' /tmp/ord.$$.diff | grep -v '^+++' | sed 's/^+//' | sort > /tmp/ord.$$.add
diff /tmp/ord.$$.rm /tmp/ord.$$.add && echo "PURE PERMUTATION" || echo "CONTENT CHANGED"
```

Anything other than `PURE PERMUTATION` is a defect in your edit. Fix it before reporting. Include
the result in the report.

---

## Report format

Return exactly this, nothing else. Your final text is the return value, not a message to a human.

```
FILE: <path>
PASS: <diet|order>
LINES: <before> -> <after>   COMMENT LINES: <before> -> <after>   COMMENT WORDS: <before> -> <after>
PERMUTATION: <PURE PERMUTATION | n/a for diet pass>
TICKETS ADDED:
  - <ref> — <how it was recovered>
CUT:
  - <one line per fact removed>
KEPT OVER BUDGET:
  - <symbol> — <why the length is earned>
UNRECOVERED:
  - <lineage kept because no ticket was found>
MOVED:
  - <symbol> — <from region> -> <to region>
VOICE FIXED:
  - <symbol> — <the register tell removed>
VOICE NOTED:
  - <symbol> — <borderline clause left alone, and why you could not call it>
REFACTOR NOTED:
  - <symbol> [<small|medium|large>] <problem>. <suggested shape>. (flagged, NOT done)
STALE FOUND:
  - <symbol> — <what it claims> / <what the code does> / <evidence>
UNTOUCHED:
  - <what was left alone, and why>
```

Omit sections with nothing in them. If you made no edits at all, say so and why in one line.

Two things the orchestrator will check that your report cannot settle, so do not bother arguing them:
whether every changed line is a comment line, and whether each ticket you cite really covers the
prose you attached it to. Both are verified against the diff and `git log`. Make them easy to confirm
by naming the commit you recovered each reference from.
