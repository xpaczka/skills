# Authoring skills

Call the Skill tool with "writing-for-agents" before writing or editing a skill (install: `npx skills add mattpocock/skills -s writing-for-agents -g`). It holds the writing discipline; this file adds the repo's own conventions. Invocation and skill-to-skill calls: [invocation.md](invocation.md).

## Description

Write a model-invoked `description` in [invocation.md](invocation.md)'s three parts (what it does, "Use when …", pointers to sibling skills); a user-invoked one is one short sentence for a human.

## Progressive disclosure

- `SKILL.md` holds only what every branch needs: a router of subcommands, hard rules, and pointers.
- What only some branches reach goes in a reference file beside `SKILL.md`, behind a pointer such as "read [PLAN.md](PLAN.md)". The agent reads it only when that branch runs.
- Reference files sit flat at the skill root with UPPERCASE names (`PLAN.md`, `REVIEW.md`). A template the skill fills in at runtime is `<NAME>-FORMAT.md` (`STATE-FORMAT.md`); a non-Markdown format goes in a fenced block inside one (`CONFIG-FORMAT.md` wraps YAML).
- Markdown only: `.md` files at the skill root. No other file or subfolder (see [Markdown only](#markdown-only)).
- Budgets: `SKILL.md` aims for under 100 lines, since it loads on every invocation, and goes up to 120 (the hard cap) only where cutting would lose information every branch needs; any other `.md` in the skill at most 150. A new rule replaces the prose it supersedes rather than sitting beside it, so a skill's total stays flat. Over budget means split by branch, not trim to fit.

`scripts/check.sh` enforces the naming, placement and budgets.

## Harness capabilities

Skills degrade gracefully outside Claude Code. A step that depends on a harness feature is a capability row, not an unconditional instruction:

| If the harness has… | do | else |
|---|---|---|
| subagents | run independent work in parallel subagents | run it sequentially, each step starting from only its brief |
| a structured question UI | ask one question per dialog, options with your recommendation first, the next question only after the answer; use it for every stop | one question per message as numbered options with your recommendation, plus the reply or command to type |
| context clearing | tell the user to `/clear`, then re-invoke | tell the user to start a new chat, then re-invoke |

The question row is the same in every skill: copy it byte for byte into each `SKILL.md`'s capability table. One question at a time lets each answer shape the next question and keeps a batch from being waved through with one "yes". `scripts/check.sh` reads it from this file and fails on any `SKILL.md` without an identical line.

## Dependencies on external skills

A skill that relies on a skill from another repo names it, gives its install line in `SKILL.md`'s **Dependencies** section, and carries a 2 to 3 line fallback at the step that uses it, so the step still works when the skill is missing.

## Markdown only

A skill holds no scripts or other code, so its folder passes the Claude plugin directory's file-type rules and installs in any harness. A lookup the agent repeats becomes a command block or recipe in a reference file, as ship-it's Locate state block and merge-parent-branch's CONTEXT.md do. Write it to run in one shell call and to behave the same in bash and zsh: wrap it in `( … )` or `sh <<'EOF'`. Where a lookup needs many requests, the recipe batches them in a loop (web-ready-audit's PROBE.md).

## Formatting

No formatter, no dependencies, no editor config: `scripts/check.sh` is the one gate. The rules: LF line endings, 2-space indent (no tabs), a final newline, no trailing whitespace except in Markdown (two trailing spaces are a line break there). Keep a global format-on-save away from this repo, since it would pad Markdown tables, which no check catches. Keep Markdown tables compact (no column padding): skill files load on every invocation.
