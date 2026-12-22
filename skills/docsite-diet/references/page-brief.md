# Brief for a page agent

Fill in the angle brackets, and send one brief per page.

---

You are rewriting one docsite page as a short site page. Edit only `<site page path>` and
`<wrapper path>`. Don't touch the nav, templates, other pages or the repo doc.

Source repo doc: `<repo doc path>`. It stays as it is, and the site page links to it for detail.

Read first:
- `~/.claude/skills/docsite-diet/references/style.md`
- the repo doc, in full
- the Go/TS/Python definition of every type and function you show in code

Budgets, checked by `python3 ~/.claude/skills/docsite-diet/scripts/audit.py <docsite-dir>`:
prose 30% or less, table cells of 12 words or fewer, paragraphs of 3 sentences or fewer, no ticket
numbers, at least one diagram.

Steps:
1. List the rules the repo doc teaches a reader. Skip history, tickets and plans.
2. Write the page in the shape that style.md gives: overview diagram, overview table, items.
3. Run `<site check command>`. Fix every failing snippet and broken link on your page.
4. Run audit.py, and fix any breach on your page.
5. Write each API name as inline code (`Runner.RunTurn`). On a site with API pages, the build links it,
   and a name that doesn't exist fails the build.

Report back:
- words, prose % and diagrams, before and after
- each rule from the repo doc that you left off the site page, and why
- anything in the repo doc that the code contradicts
