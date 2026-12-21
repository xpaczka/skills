# Friction format

One friction per file, named `YYYY-MM-DD-<slug>.md`: the date it was first seen and a kebab-case slug of the friction (`2026-12-21-stale-pnpm-lockfile.md`). The same shape serves a repo's friction folder and a skill bucket.

~~~md
# pnpm install fails on a stale lockfile after switching branches

**Task**: ship-it chunk 3 of the invoice CSV export (repo `acme-shop`).

**Friction**: `pnpm install --frozen-lockfile` failed with "ERR_PNPM_OUTDATED_LOCKFILE"; `docs/setup.md` names only that command.

**Cost**: three failed check runs and about 10 minutes before running `pnpm install` without the flag.

**Fix**: add "after switching branches run `pnpm install`" to `docs/setup.md`, step 2.

**Seen**
- 2026-12-21, ship-it chunk 3 of the invoice CSV export
- 2026-12-28, merge-parent-branch onto main
~~~

## Rules

- **Title**: line 1, `# ` then the friction itself, not its fix, in under 80 characters. Locate lists it, so it alone must say whether the entry bears on a task.
- **Task**: what the run was doing, with the skill and step. In a skill bucket, add the repo key: the bucket is shared across projects.
- **Friction**: quote the error, command or doc line verbatim, redacted, plus where it came from (file and line, command, skill step).
- **Cost**: the workaround taken, the retries and roughly how long, in concrete terms.
- **Fix**: the file and change that would remove the friction, or `unknown`. In a skill bucket, name the skill file and step to change.
- **Seen**: one `- YYYY-MM-DD, <task>` line per sighting, oldest first; the first line repeats the file's date. A repeat sighting adds a line here instead of a new file; the line count is the entry's weight in `lessons review`.
- **Lifetime**: the change that removes the friction deletes its file. A friction that turns out wrong is deleted too.
- Keep an entry under 20 lines; a longer story belongs in a memory note or the fix itself.
