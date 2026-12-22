---
name: docsite-diet
description: Audit a repo's docsite against prose and table budgets, split reader-facing pages from rendered repo docs, rewrite bloated pages into short rule-shaped items with diagrams (Effective C++ style), and re-check a docsite for drift on later calls. Modes are audit (measure every page, no edits), page (rewrite one page), sweep (rewrite pages in waves, one PR per wave) and maintain (re-audit, catch new bloat and identifiers that no longer exist). Use when the user says "docsite diet", "the docs are too verbose", "audit the docsite", "cut down the docs", "too much prose", "docs need diagrams", "docsite maintenance", "check the docsite", or names a docsite page as bloated.
---

# docsite-diet

Four modes over one docsite. Every mode starts by running `audit.py`.

| Mode | Edits | Unit | Ends with |
|---|---|---|---|
| `audit` | none | whole site | a ranked table and the top causes |
| `page <name>` | one site page | one page | a rendered screenshot and the numbers before and after |
| `sweep` | site pages, in waves | 3 to 5 pages per wave | one PR per wave |
| `maintain` | only budget breaches | whole site | a short report, and a PR when something broke |

With no mode named, run `audit` and ask which page goes first.

## Budgets

A **site page** has markdown written for the site. A **repo doc** is a README or design doc that the
site renders as it is. Budgets apply to site pages. Repo docs get measured, then reported, never failed.

| Measure | Budget |
|---|---|
| prose share of words | 30% or less |
| words in a table cell | 12 or fewer |
| sentences in a paragraph | 3 or fewer |
| ticket numbers (`#123`) | none |
| diagrams or figures | at least one |

`audit.py` computes all five. A table cell over 12 words counts as prose, since a cell that long is a
paragraph. Mermaid, dot and d2 blocks count as diagrams, and their words don't count. Code doesn't
count as prose.

## Running the audit

```
python3 ~/.claude/skills/docsite-diet/audit.py <docsite-dir> [--drift] [--check] [--json]
```

The docsite dir holds `content/`. The script reads each wrapper's `source:` front matter, and any
markdown under `content/`. `--drift` lists backticked identifiers on site pages that no longer appear
anywhere in the repo's code. `--check` exits 1 on any breach, so `maintain` and CI can use it.

Report the table, then name the causes in plain terms. Common causes:

- **One file serves two audiences.** A repo doc carries maintainer lore, such as history, tickets,
  and what is built versus planned. A reader of the docsite needs none of it.
- **Inline ticket numbers** break up sentences.
- **Tables that hold paragraphs.** One column lists every feature, with tickets.
- **No pictures** for the loop, the pipeline or the ownership model.

## Site layout

Separate the two kinds of page before rewriting anything. Get the user's yes on the layout once per
repo.

| Nav section | Source | Audience |
|---|---|---|
| Get started, Concepts, Guides | `<docsite>/pages/` or `<docsite>/content/*.md` | a reader learning the project |
| Design docs, Packages, API | repo markdown, rendered as is, or generated | a maintainer or API user |

A site page links to its repo doc for detail. The repo doc keeps its history and tickets. Never delete
maintainer content to slim a site page. Write a new site page instead.

Moving a wrapper also means updating the nav file, the docsite README, and any template that
hard-codes the old path.

## Rewriting a page

Read `references/style.md` before the first rewrite in a session. In short:

1. Read the repo doc in full, and the code for every API the page will show.
2. Open with the one diagram that covers the whole page. Then add a table with one row per part, and
   cells of 12 words or fewer.
3. Write the rest as **items**. Each item has an imperative title, at most three sentences of reason,
   then a diagram, a table or a code block.
4. Put an ordered checklist in a table, not a decision flowchart (see style.md, Diagrams).
5. Code blocks must compile under the site's snippet check. Check each type and field against the
   code, since a guess fails the build. Example: an `Annotations` field may be a `map[string]any`,
   not a struct.
6. Leave out history, ticket numbers and "used to". End with a "See also" link to the repo doc.

For `sweep`, hand each page to an agent with `references/page-brief.md`. Give each agent one page,
and let no agent edit nav or shared templates. Merge the nav edits yourself after the wave.

## Verifying

A page is done only after all of these pass:

- the site's own build and link or snippet check (`make docsite-exercise`, `make check`, or what the
  docsite README names)
- `audit.py` shows no breach for the page
- a full-page screenshot of the built page, looked at. Serve `dist/` with a static server if the dev
  server misbehaves. Look for diagrams that render too tall or too small, a title shown twice (the
  template prints `title` and `description`, so the markdown needs no H1 or opening line that repeats
  them), and tables wider than the column.
- `prose-pass` detect mode on the page's prose, if that skill is installed

Report the before and after numbers: words, prose %, diagrams.

## maintain

1. Run `audit.py --drift --check`.
2. For each breach, fix the page if the fix is small. Otherwise list it with its cause.
3. For each drifted identifier, find the rename in `git log -S<name>` and update the page.
4. Check for a new repo doc with no site page, and for a site page whose repo doc changed a lot since
   the page last changed (`git log --since`). List both, and don't rewrite them unasked.
5. Open one PR for the fixes. Otherwise report "no breaches".

## Non-negotiables

- Never edit a repo doc to meet a site budget. Write a site page.
- Never invent an API in an example. Read the type first.
- Never drop a rule from a page silently. List each fact cut from the site page that the repo doc
  doesn't hold.
- One PR per wave. Don't mix a layout move with page rewrites in one commit.
