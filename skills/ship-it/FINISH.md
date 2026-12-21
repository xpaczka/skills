# Finish phase

Condenses the feature into a **record** for future grilling sessions. Entry: `/ship-it` with `phase: finishing`.

## 1. Check

Every chunk is `committed` and `git status --porcelain` (plus the lesson excludes when they apply) is empty. If not, say what is open and stop: `/ship-it next` settles the last chunk.

## 2. Write the record

Path: `SHIP_IT_HOME/repos/<key>/records/<feature>-<title as kebab-case>.md`, from [RECORD-FORMAT.md](RECORD-FORMAT.md), at most 60 lines. Its reader is a future agent planning related work, so keep what constrains that work and drop the play-by-play:

- frontmatter: `final_commit` = HEAD's short SHA, `related` = the IDs under **Related work** and the ticket's links, `completed` = today;
- **Goal**: 1–3 lines;
- **Decisions**: the durable ones, each **what**: **why**;
- **Deviations and amendments**: what changed against the approved plan, and why;
- **Review**: findings per axis and severity, accepted versus rejected, the one that mattered most;
- **Commits**: ``git log --reverse --format='- `%h` %s' <base_commit>..HEAD``;
- **Notes for future work**: gotchas, follow-ups, constraints.

## 3. Tracker update

Only when the state's `tracker_writes` allows it:

- `comment` or `comment+status`: draft a short comment (what shipped, the commits, the PR link if there is one), show it, and post it once the user approves.
- `comment+status`: also propose the target status, and change it once the user approves.

## 4. Log lessons

Call the Skill tool with "lessons" (listed as "xpaczka:lessons" in a plugin install), passing `log ship-it`, for the whole feature: friction from every phase that is not logged yet, and the project facts worth keeping. Feature history stays in the record. When the Skill tool lists neither name, skip this step.

## 5. Close

Set `phase: done`. Keep the state file; `/ship-it clean --current` deletes it. Then, by autonomy:

- `auto`: continue with [PR.md](PR.md) in the same turn.
- `chunk` or `review`: say "Done, record saved." and ask 'Open PR' / 'Not now'. Open PR → [PR.md](PR.md); Not now → end with "`/ship-it pr` when ready, `/ship-it clean --current` to drop the live state."
