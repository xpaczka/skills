# Model-invoked vs user-invoked

Every `SKILL.md` is split by one axis, **invocation**: who can reach it.

- **User-invoked**: reachable **only by the human typing its name**. Set `disable-model-invocation: true` in the frontmatter. Claude Code honours it; harnesses that ignore it (Codex) may still trigger the skill on their own, an accepted cost of shipping no Codex metadata file. The `description` is **human-facing**: a one-line summary for a person browsing slash commands, with no trigger list.
- **Model-invoked**: reachable by **model or user**. The default: omit `disable-model-invocation`. The test for staying model-invoked: _could the model usefully reach for this on its own?_ The `description` is **model-facing**, in three parts (Emil Kowalski's pattern):
  1. what the skill does, leading word first;
  2. "Use when …", one trigger per branch (the user wants…, mentions…, another skill calls it…), with the phrases a user types;
  3. pointers away to the sibling skill or doc for each neighbouring job, so the model picks the right one ("feature history belongs in ship-it's records").

  `scripts/check.sh` fails a model-invoked description without "Use when". A user-invoked description stays one short sentence for a human.

Harnesses that honour `disable-model-invocation` (Claude Code) hide a user-invoked skill from the model, so there only the human can fire it, never another skill. A user-invoked skill may call model-invoked skills, never another user-invoked one.

## Dependencies between skills

A skill's own step that runs another skill says so with the tool: `Call the Skill tool with "tdd"`. Naming the tool fires it far more reliably than a `/tdd` dropped into prose, and the bare name assumes no harness's trigger syntax. Never link into another skill's folder (`../other/FILE.md`); material a skill owns is reached by calling that skill.

A plugin install lists every skill of this repo under the plugin namespace (`xpaczka:lessons`), and the Skill tool may not resolve the bare name. A call to a sibling names both forms once, `"lessons" (listed as "xpaczka:lessons" in a plugin install)`, and its fallback fires only when neither is listed, so a plugin install never skips the call silently.

The Skill tool takes one skill per call. A step that needs two is two calls: `Call the Skill tool twice, for "tdd" and "pr"`.

This only works for a **model-invoked** target. When a step depends on a user-invoked skill, address the human: "tell the user to run `/<name>`".

Prose that names skills for a human to pick from (the README skill list, a list of next commands) invokes nothing, so it keeps `/name` labels.

### Exception: reading a user-invoked skill by path

A skill may follow a user-invoked external skill's instructions by reading its `SKILL.md` from disk when telling the human to run it would break the calling workflow. The step searches the known install folders for that `SKILL.md`, reads it (or passes its path to a subagent), and gives a fallback for when nothing is found. The uses today, all in `ship-it`, each owning its search order:

- the review phase's ship-it reviewers ([REVIEW.md](../skills/ship-it/REVIEW.md), step 2b) pass `thermo-nuclear-code-quality-review` to the quality reviewer subagent;
- the review phase ([REVIEW.md](../skills/ship-it/REVIEW.md), step 2a) follows the repo's own `verify` skill in the main thread, since it starts its own subagents; without it, step 2b runs;
- the PR phase ([PR.md](../skills/ship-it/PR.md), step 2) follows an installed `create-pr` skill in the main thread; without it, step 3 writes the PR.

External skills also need an install line and a fallback: see [authoring.md](authoring.md#dependencies-on-external-skills).
