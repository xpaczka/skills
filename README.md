# skills

Agent-agnostic [Agent Skills](https://agentskills.io) (`SKILL.md` format) for a controlled, chunked development workflow. They work in Claude Code, Cursor and any other agent that reads `SKILL.md`.

## Skills

- [ship-it](skills/ship-it/SKILL.md) · `/ship-it` · Takes a feature from questions to a PR in small, reviewed chunks.
- [merge-parent-branch](skills/merge-parent-branch/SKILL.md) · `/merge-parent-branch` · Merges the parent branch in and resolves conflicts without losing either side.
- [web-ready-audit](skills/web-ready-audit/SKILL.md) · `/web-ready-audit` · Audits a site or app before launch. Reports only.
- [lessons](skills/lessons/SKILL.md) · used by the other skills · Remembers mistakes and project facts between runs.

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
