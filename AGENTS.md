# skills

Agent Skills (`SKILL.md` format) that work in Claude Code, Cursor, Codex and any agent that reads `SKILL.md`. The conventions follow [mattpocock/skills](https://github.com/mattpocock/skills) and [Emil Kowalski's skills](https://github.com/emilkowalski/skills), plus this repo's own stricter rules. This file is the source of truth (`CLAUDE.md` imports it) because Cursor and Codex read `AGENTS.md` too.

## Layout

- One flat folder per skill: `skills/<name>/SKILL.md`, the folder name equal to the frontmatter `name`.
- The repo installs as a bundle (the Claude Code plugin, or `npx skills add xpaczka/skills -s '*'`), so skills may call sibling skills with the Skill tool. Links still stay inside a skill's folder, since npx copies each skill folder separately, and `scripts/check.sh` fails on a relative link whose file is missing.
- Skill folders are Markdown-only ([authoring.md](.agents/authoring.md#markdown-only)): no scripts, no `agents/openai.yaml`, so they pass the Claude plugin directory's file-type rules and install in any harness. Repo tooling lives in `scripts/`, outside every skill.
- No `version` in `.claude-plugin/*.json`: Claude Code gives plugin users a new copy only when the version changes, so without one installs follow commits, as `npx skills update` does by folder hash. `scripts/check.sh` fails on a `version`.

## Skill list

Every skill has one line under `## Skills` in `README.md`: the name linked to its `SKILL.md`, then its command for a user-invoked skill (who reaches it is set in [invocation.md](.agents/invocation.md)), then a short sentence on what it does. Keep it short; the details live in the skill.

```md
- [ship-it](skills/ship-it/SKILL.md) · `/ship-it` · Takes a feature from questions to a PR in small, reviewed chunks.
- [lessons](skills/lessons/SKILL.md) · used by the other skills · Remembers mistakes and project facts between runs.
```

`scripts/check.sh` enforces it: exactly one item per skill, the name as link text, the `` `/name` `` command exactly when the frontmatter sets `disable-model-invocation: true`, and no item for a skill that does not exist.

## Develop

```sh
scripts/link-dev.sh         # symlink skills/* into ~/.agents/skills and ~/.claude/skills; edits apply live
scripts/link-dev.sh --undo  # remove those symlinks
scripts/check.sh            # lint skills and tracked files (rules listed in its header); run after each change
```

`scripts/check.sh` passing is the bar for every change. It replaces agent-run evals on purpose: those cost money, leaned on LLM judges and were rarely run. A rule worth keeping gets a check here, since unchecked rules drift; behaviour is checked by running the skill on real work, and recurring mistakes surface as lessons (below).

## Lessons from runs

Skill runs keep friction and memory in `~/.agents/lessons/` (or `$LESSONS_HOME`), through the [lessons](skills/lessons/SKILL.md) skill; defects in these skills land in `~/.agents/lessons/skills/<skill>/`. Before changing a skill, read its bucket for open defects, fix the ones your change touches, and delete each fixed entry in the same change (git history keeps the record).

## Prose

Write without em-dashes in every tracked file. Where a sentence reaches for one, rewrite it with a comma, colon, period, parentheses or a conjunction, whichever the sentence wants, never a blind character substitution. Text a skill writes at runtime (state files, PR bodies) is outside this rule.

## Topic docs

- Writing or editing a skill: read [.agents/authoring.md](.agents/authoring.md) (disclosure, file naming, line budgets, harness capabilities, external dependencies, Markdown only, formatting).
- Choosing a skill's invocation, or having one skill reach another: read [.agents/invocation.md](.agents/invocation.md).
- Decisions live next to the rule they shape, with a one-clause reason; this repo keeps no ADRs. A change that reverses one updates the rule and its reason together.
