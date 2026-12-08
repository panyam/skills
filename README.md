# skills

Agent Skills for day-to-day repo work: planning PRs, grooming issues, cutting releases and keeping repo docs current.
Each skill is a folder with a `SKILL.md`, in the [Agent Skills](https://agentskills.io/specification) format.
Claude Code, Codex, Cursor, Copilot and other clients can read that format.

## Install

Claude Code, as a plugin marketplace:

```
/plugin marketplace add panyam/skills
/plugin install pr-workflow@panyam-skills
```

The other plugins are `release` and `repo-health`.

Any agent, with the [skills CLI](https://github.com/vercel-labs/skills):

```
npx skills add panyam/skills
```

Any agent, from a clone. This symlinks each skill, so a `git pull` updates them:

```
git clone https://github.com/panyam/skills && cd skills
./install.sh                 # ~/.claude/skills and ~/.agents/skills
./install.sh cursor codex    # or pick: claude agents cursor copilot codex
./install.sh --all
```

Some skills call scripts in a sibling skill through `../<skill>/`.
For example, start-pr and whatsnext read the retriage queue.
Install the whole set, or at least a whole plugin group.

## Skills

| Skill | What it does |
|---|---|
| start-pr | Plan a unit of work before coding; optionally branch and open the PR |
| address-pr-feedback | Work through every unresolved review comment on a PR |
| automerge | Watch CI, fix conflicts and failures, merge when green |
| reviewer-guide | Write a PR's Reviewer's guide so a cold reviewer can follow the diff |
| anchor-pr-files | Turn file paths in the Reviewer's guide into PR diff links |
| ghissue | File an issue with a plan and work breakdown, and open a PR with it |
| retriage | Groom open issues into a priority queue aimed at missions |
| whatsnext | Rank what to pick up next from roadmaps, issues and code |
| checkpoint | Sync session learnings into docs and NEXTSTEPS.md |
| comment-diet | Trim code comments to current behavior plus a ticket link |
| release | Notes, version bump, tag and GitHub Release |
| dagbump | Cascade releases across dependent repos in order |
| local-ci | Run a repo's GitHub CI through `make ci-<group>` locally |
| init-devloop | Set up or review a [devloop](https://github.com/panyam/devloop) config |
| design | Per-folder DESIGN.md docs and a repo MAP.md |
| security-audit | Tool scans plus a threat-model review |

Several skills follow one owner's conventions, such as the issue labels in `skills/retriage/CONVENTIONS.md`.
Fork the repo and edit them to fit yours.

## Contributing

Run `scripts/validate.py` before a PR. It checks each `SKILL.md` against the spec, and it needs [uv](https://docs.astral.sh/uv/).

## License

MIT. See [LICENSE](LICENSE).
