---
name: ghissue
description: "Create a GitHub issue carrying a detailed plan, design, and work breakdown, then open a PR alongside it. Use when the user says \"file an issue for this\", \"make a ghissue\", or wants the thing just discussed turned into a tracked issue plus a branch."
argument-hint: "[what the issue is about]"
---

Create a github issue for this with detailed plan, design, work needed and create a PR along with it.

If the repo uses missions (a `mission:active` issue; conventions in
`../retriage/CONVENTIONS.md`), ask before filing whether the active mission's
exercise needs this. If it does, link it (`../retriage/link.sh block <mission>
<issue>`) and give it a priority relative to the current P1s, saying what it displaces if it's P1.
If it doesn't, park it: `waiting` with the trigger that would bring it back, or P2/P3 outside the
mission. Either way, say which in the issue body.
