# skills

Agent-agnostic [Agent Skills](https://agentskills.io) (`SKILL.md` format) for a controlled, chunked development workflow. They work in Claude Code, Cursor and any other agent that reads `SKILL.md`.

## Catalog

| Skill | Invocation | Description |
| --- | --- | --- |
| [lessons](skills/lessons/SKILL.md) | Model | Friction (what slowed a run, its cost and fix) and memory (project facts learned the hard way), read when a skill starts and logged before it finishes, so the next run avoids the same mistake. Kept in `~/.agents/lessons/`, or in the repo when you ask. Called by ship-it, merge-parent-branch and web-ready-audit; ask it to "remember this" or run `lessons review`. |
| [merge&#8209;parent&#8209;branch](skills/merge-parent-branch/SKILL.md) | User | Merge the parent branch into the current one: sync both with the remote, resolve conflicts so neither side's fix or feature is lost, then commit and push after one approval. |
| [ship&#8209;it](skills/ship-it/SKILL.md) | User | Grill → plan → small chunks, each built by a subagent, that you commit with one click or ship-it commits at the autonomy you pick (`chunk`, `review`, `auto`) → independent review, through the repo's own `verify` skill when it has one. Worktrees and parallel chunks for independent work. State and history live in `~/.agents/ship-it/`, never in the repo. |
| [web&#8209;ready&#8209;audit](skills/web-ready-audit/SKILL.md) | User | Audit a website or web app before launch, on any stack: what is missing or misconfigured, as Blocker, Should fix and Nice to have findings. Report only, never edits. |

## Install

The repo installs as one bundle: every skill at once. With the [`skills` CLI](https://github.com/vercel-labs/skills):

```sh
npx skills@latest add xpaczka/skills
npx skills update -g -y   # pull the latest main; there are no version bumps
```

The CLI asks which skills (pick all), which agents and which scope (pick global). To skip the prompts, on a new machine or in a script: `npx skills@latest add xpaczka/skills -s '*' -g -y`.

### Moving from the plugin to npx

A machine that installed the Claude Code plugin keeps its old copy. Switch it to npx once:

```sh
claude plugin uninstall skills@xpaczka   # or /plugin in a session
npx skills@latest add xpaczka/skills
```

From then on, `npx skills update -g -y` keeps it current. Installing through both channels at once gives every skill twice.

### Alternative: Claude Code plugin

Every skill is then namespaced (`/skills:ship-it`; the bare `/ship-it` still works unless a project defines its own `ship-it`):

```sh
/plugin marketplace add xpaczka/skills
/plugin install skills@xpaczka
```

The plugin carries no version, so each new commit counts as an update. Pull it with `claude plugin update skills@xpaczka` (or `/plugin marketplace update xpaczka` in a session). Third-party marketplaces do not auto-update unless you turn it on in `/plugin` → Marketplaces.

### Claude Code permissions

`ship-it` keeps its state in `~/.agents/ship-it/` and `lessons` keeps friction and memory in `~/.agents/lessons/`, both outside the repo so nothing lands in your commits. To stop Claude Code from asking on every call, allow exactly those folders in `~/.claude/settings.json` (use your absolute home path where shown):

```json
"permissions": {
  "additionalDirectories": [
    "/Users/<you>/.agents/ship-it",
    "/Users/<you>/.agents/lessons"
  ],
  "allow": [
    "Read(~/.agents/ship-it/**)",
    "Edit(~/.agents/ship-it/**)",
    "Read(~/.agents/lessons/**)",
    "Edit(~/.agents/lessons/**)"
  ]
}
```

## Develop

The dev commands and the repo's rules for agents and authors live in [AGENTS.md](AGENTS.md), with topic docs in [.agents/](.agents/).
