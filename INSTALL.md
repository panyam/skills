# Installing these skills: steps for an agent

A user pasted a prompt asking you to install the skills from https://github.com/panyam/skills.
Follow these steps in order. Ask the user whenever a step says to ask, and don't guess.

## 1. Work out where you are

- Find out which agent you are: Claude Code, Codex, Cursor, Copilot or another client.
- Find out whether the user wants the skills for themselves (user level) or committed into the current repo (project level).
  If the prompt doesn't say, ask.
- Ask whether their organization restricts installing plugins or skills from GitHub.
  If they don't know, take the local-copy path in step 3. It works under the most policies.

## 2. Pick the skills

There are 15 skills, in three groups. The README's Skills table lists them.

- `pr-workflow`: start-pr, address-pr-feedback, automerge, reviewer-guide, anchor-pr-files, ghissue, retriage, whatsnext, checkpoint
- `release`: release, dagbump, local-ci
- `repo-health`: security-audit, comment-diet, docsite-diet

Show the user the groups and ask which ones they want. Default to all of them.
start-pr, whatsnext, ghissue and checkpoint call scripts in `../retriage/`, so install retriage with any of those.
reviewer-guide uses start-pr and anchor-pr-files.

## 3. Install

Pick the first path the user's situation allows.

**Claude Code, remote installs allowed.** Tell the user to run these, because you can't run slash commands yourself:

```
/plugin marketplace add panyam/skills
/plugin install pr-workflow@panyam-skills
```

Repeat the second line for each group they picked.

**Any agent, from a local copy.** Run these yourself. Clone through the user's mirror if they named one:

```
git clone https://github.com/panyam/skills "$TMPDIR/panyam-skills"
cd "$TMPDIR/panyam-skills"
git log -1 --format=%H        # tell the user which commit they are getting
```

Before installing, tell the user what will run. The skills are markdown, plus three scripts:
`skills/anchor-pr-files/scripts/anchor_pr_files`, `skills/retriage/link.sh` and `skills/retriage/queue.sh`.
If the user wants to review them, stop here until they say to go on.

Then install by copying. Pass the agent names for the clients the user uses:

| Agent | Name for install.sh |
|---|---|
| Claude Code | `claude` |
| Codex | `codex` |
| Cursor | `cursor` |
| Copilot | `copilot` |
| Any client that reads `~/.agents/skills` | `agents` |

```
./install.sh --copy claude agents                     # user level
./install.sh --copy --dest <repo>/.claude/skills      # project level
./install.sh --copy --only start-pr,retriage claude   # a subset
```

`--copy` copies files, so the clone can be deleted afterwards.
The script skips any existing skill of the same name that it didn't install, and prints a line for each skip.
Report those lines to the user, and don't delete their skills.

## 4. Check

- List the target dir and confirm each chosen skill has a `SKILL.md`.
- Run `command -v gh jq python3` and `gh auth status`. retriage and whatsnext need `gh` and `jq`,
  anchor-pr-files needs `python3`, and the PR skills need `gh` signed in.
  Tell the user about anything missing. Don't install tools without asking.
- Tell the user to start a new session, because most agents load skills at startup.
- Tell them how to update: rerun the same `install.sh` command from a newer clone.
  `install.sh --uninstall` with the same options removes the skills.
