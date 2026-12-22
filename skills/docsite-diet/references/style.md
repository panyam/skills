# Site page style

The model is Scott Meyers' *Effective C++*. Each item gives one rule, says why in a few sentences,
then shows the rule. The reader can skim the titles and still learn the rules.

## Page shape

```
<lead: from front matter, never repeated in the body>
<overview diagram: the whole subject in one picture>
<overview table: one row per part, cells ≤ 12 words>
## Choosing ...        (when the page helps pick between parts: an ordered table)
## Item 1: <imperative rule>
   ≤ 3 sentences of reason
   diagram | table | code
## Item 2: ...
## See also            (links to the repo doc that holds the detail and history)
```

Aim for 5 to 8 items. A page with more than 10 should split.

## Item titles

Write an imperative with a concrete subject. Name the alternative when there is one.

| Weak | Strong |
|---|---|
| Tool middleware | Put the gate last in the tool chain |
| Lifetimes | Pick the lifetime before you write the hook |
| About turn end | Judge "done" in a TurnEndHook, not in the prompt |
| Multi-run strategies | Wrap the turn when one run is not enough |

## Prose

- At most three sentences before the next diagram, table or code block.
- One fact per sentence. Name the subject first.
- No history ("used to", "before #7"), and no ticket numbers. Both belong in the repo doc.
- No hedges ("generally", "in most cases") unless the exception follows in the same item.
- Turn a list of "X: why" bullets into a two-column table.

## Diagrams

Pick the diagram that matches what the page explains.

| Idea | Diagram |
|---|---|
| a loop, a lifecycle | `flowchart LR` with the loop edge drawn back |
| a pipeline or middleware chain | `flowchart LR`, one node per stage |
| a request and its reply, a protocol | `sequenceDiagram` |
| who holds what state | `flowchart` with `subgraph` per owner |
| states and transitions | `stateDiagram-v2` |
| an ordered checklist ("first yes wins") | a table, not a diagram |

Mermaid draws a chain of decision diamonds as a staircase or a very tall column. Use a table for any
decision with more than three questions.

Keep node labels to five words or fewer. Use `<br/>` for a second line, not a longer label. Check
each diagram in the rendered page.

## Tables

- At most four columns.
- A cell holds a name, a type or a phrase of 12 words or fewer.
- A column that keeps growing ("everything that hooks in today") belongs in the repo doc. The site
  table names the kinds and shows two or three examples.

## API names

Write an API name as inline code: `Provider`, `think.Consensus`, `Runner.RunTurn`. Don't paraphrase
it as "the provider seam". On a site with API pages, the build links every such span to its anchor.
Qualify a name that more than one package exports.

## Code

- Prefer a complete file that the site's snippet check compiles.
- Show one rule per block, in 10 to 25 lines.
- Use names from the real API. Read the type definition before writing the block.
