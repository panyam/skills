# skills

Agent Skills for day-to-day repo work: planning PRs, grooming issues, cutting releases and keeping repo docs current.
Each skill is a folder with a `SKILL.md`, in the [Agent Skills](https://agentskills.io/specification) format.
Claude Code, Codex, Cursor, Copilot and other clients can read that format.

## Install

The easy way is to ask your agent to do it. Paste this into Claude Code, Codex, Cursor or any other coding agent:

```
Install the agent skills from https://github.com/panyam/skills.
Follow the steps in its INSTALL.md, and ask me before you choose anything.
```

[INSTALL.md](INSTALL.md) is written for the agent.
It asks you which skills you want, and whether you want them for yourself or committed into the current repo.
It also asks whether your organization blocks installs from GitHub.
Then it installs the skills and checks that they work.

The sections below cover doing it by hand.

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

### When your organization blocks installs from repos

Some organizations block plugin marketplaces and `npx skills add`, but allow skills on disk.
In that case, get a copy you can review, then install it from local files.
Nothing fetches from GitHub after the first step.

1. Download a pinned snapshot, or clone through your internal mirror.
   Pin a commit so that everyone reviews the same code:

   ```
   SHA=<commit to pin>
   curl -L https://github.com/panyam/skills/archive/$SHA.tar.gz | tar xz
   cd skills-$SHA
   ```

2. Review it. Each skill is plain markdown plus a few shell and Python scripts.
   `grep -rl '^#!' skills/` lists the scripts.

3. Install by copying, so the skills don't depend on where the snapshot sits:

   ```
   ./install.sh --copy                    # ~/.claude/skills and ~/.agents/skills
   ./install.sh --copy cursor codex       # or pick agents
   ./install.sh --copy --only start-pr,retriage,whatsnext
   ```

   To update, review a newer snapshot and rerun the same command.
   `./install.sh --uninstall` with the same options removes the skills again.
   Each copied skill has a `.panyam-skills` marker.
   The script replaces or removes only marked dirs, so it never touches your own skill of the same name.

To share them through one repo instead of each person's home dir, commit them into that repo.
Agents load project skills from `.claude/skills/` and `.agents/skills/`:

```
./install.sh --copy --dest /path/to/your-repo/.claude/skills
```

Claude Code can also use the snapshot as a local plugin marketplace, so you keep the plugin groups:

```
/plugin marketplace add /path/to/skills-<sha>
/plugin install pr-workflow@panyam-skills
```

An admin can still turn off local skills or local marketplaces in managed settings.
Check your agent's policy before you rely on either path.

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
| docsite-diet | Hold docsite pages to prose budgets, with rule-shaped items and diagrams |
| release | Notes, version bump, tag and GitHub Release |
| dagbump | Cascade releases across dependent repos in order |
| local-ci | Run a repo's GitHub CI through `make ci-<group>` locally |
| security-audit | Tool scans plus a threat-model review |

Several skills follow one owner's conventions, such as the issue labels in `skills/retriage/CONVENTIONS.md`.
Fork the repo and edit them to fit yours.

## Contributing

Run `scripts/validate.py` before a PR. It checks each `SKILL.md` against the spec, and it needs [uv](https://docs.astral.sh/uv/).

## License

MIT. See [LICENSE](LICENSE).
