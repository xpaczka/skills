# Finish phase

Condenses the feature into a **record** for future grilling sessions. Entry: `/ship-it` with `phase: finishing`.

## 1. Check

Every chunk is `committed` and `git status --porcelain` plus `lesson_excludes` is empty. If not, list what is open, one line each, and end with ``Next: settle the last chunk · `/ship-it next` ``.

## 2. Write the record

Path: `SHIP_IT_HOME/repos/<key>/records/<feature>-<title as kebab-case>.md`. Fill every key and section of [RECORD-FORMAT.md](RECORD-FORMAT.md) in its line formats, **Commits** from ``git log --reverse --format='- `%h` %s' <base_commit>..HEAD``. Its reader is a future agent planning related work, so keep what constrains that work and drop the play-by-play.

## 3. Tracker update

Only when the state's `tracker_writes` allows it:

- `comment` or `comment+status`: draft a short comment (what shipped, the commits, the PR link if there is one), show it, and post it once the user approves.
- `comment+status`: also propose the target status, and change it once the user approves.

## 4. Log lessons

Call the Skill tool with "lessons" (listed as "xpaczka:lessons" in a plugin install), passing `log ship-it`, for the whole feature: friction from every phase that is not logged yet, and the project facts worth keeping. Feature history stays in the record. When the Skill tool lists neither name, skip this step.

## 5. Close

Set `phase: done`. Keep the state file; `/ship-it clean --current` deletes it. Then, by autonomy:

- `auto`: continue with [PR.md](PR.md) in the same turn.
- `chunk` or `review`: say exactly `Done, record saved.` and ask 'Open PR' / 'Not now'. Open PR → [PR.md](PR.md); Not now → end with ``Next: open the PR when ready · `/ship-it pr`, or drop the live state · `/ship-it clean --current` ``.
