# Plan phase

Turns settled **Decisions** into approved, commitable **Chunks** in the state file. Entry: `phase: planning`. The state's Ticket, Related work and Decisions are the whole brief; do not re-ask anything they settle. Change nothing in the repo before approval.

## 1. Explore

Call the Skill tool with "lessons" (listed as "xpaczka:lessons" in a plugin install) passing `read ship-it`, skipped silently when neither is listed. This is the feature's one lessons read: apply its workflow entries yourself, and keep its code-facing entries for the Plan's **Lessons**.

Then brief one read-only explore subagent with the state's Ticket, Related work and Decisions. It finds what the decisions touch and reports exactly this, one item per line, `- none` under an empty heading:

```
files:
- `path`: why it changes
reuse:
- `path:line`: helper or pattern to reuse
tests:
- how similar code is tested: `command`
risks:
- risk: how a chunk covers it
open decisions:
- <question> · recommended: <answer>
```

The subagent keeps file dumps out of the main thread. Without subagents, do the same yourself, read-only, into the same report. Ask each open decision as its own question, recommended answer first, and add each answer to **Decisions** before drafting; never guess one silently.

## 2. Draft

Write the draft straight into the state file, as [STATE-FORMAT.md](STATE-FORMAT.md) defines: `## Plan` (**Approach** in 3–6 bullets, **Key files**, **Risks**, **Checks** from the configured `checks`, **Lessons** from step 1's code-facing entries, in its line format) and `## Chunks`, each `status: pending`, `kind: plan`. Order chunks so dependencies come first and the first proves the riskiest assumption (a tracer bullet). Every chunk:

- is a **vertical slice**, observable behaviour end to end where possible; never "all types, then all logic, then all UI";
- leaves every configured check **green** on its own and ships its **tests in the same chunk**;
- stays reviewable in 10–15 minutes: roughly ≤ 400 changed lines, split it otherwise;
- fills every field:
  - `acceptance`: the exact commands that prove the chunk works;
  - `tdd`: `yes` for logic with rules, branches, parsing or state, listing the **seams** (the public functions or endpoints the tests drive); `no` with a reason for wiring, UI and config;
  - `depends_on`: the chunks that must be committed first, `[]` when none. Two chunks that edit the same file depend on each other, so a parallel wave never conflicts on purpose;
  - `commit_message`: in `config.commit_style`; with `conventional`, use the feature ID as the scope.

## 3. Approve

Show the plan in exactly this shape, every field filled (no summary table: the user approves the flags, not only the titles):

```
**Approach**
- …
**Risks**
- …
### N. <title>
- goal: …
- files: …
- acceptance: `…`
- tdd: yes (seams: …) | no (<reason>)
- depends_on: [] | [N, …]
- commit_message: `…`
```

Ask with the structured question UI: **Approve** / **Changes needed** (the user's text says what). Revise the state file and show the plan again until approved. Approval confirms each `tdd: yes` chunk's seams. On approval, set `phase: implementing`, print exactly `Plan saved: N chunks.` and continue with [CHUNK.md](CHUNK.md) in the same turn.
