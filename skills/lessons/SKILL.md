---
name: lessons
description: Read and log lessons so later runs avoid repeated mistakes, as friction entries (what slowed a run, its cost and fix) and memory notes (project facts learned the hard way), kept outside the repo unless the user asks for them in it. Use when a skill calls it at its start or before it finishes, when the user corrects a mistake worth not repeating, or says "log this", "remember this", "what do you know about X here", "show friction" or "lessons review". Feature history belongs in ship-it's records and a trade-off decision in the repo's decision docs (an ADR or AGENTS.md), not here.
argument-hint: "read <skill> | log <skill> | review"
---

# lessons

A **lesson** is what one run learned that the next run should not have to learn again. It comes in two kinds:

- **Friction**: what slowed a run (a wrong or missing doc, a failing or slow command, a skill step that misled, a user correction, a retry loop), with its Cost and the Fix that would remove it. Format: [FRICTION-FORMAT.md](FRICTION-FORMAT.md).
- **Memory**: a project fact learned the hard way, filed by area and read before touching that area again. Format: [MEMORY-FORMAT.md](MEMORY-FORMAT.md).

Skills call this one twice: `read <skill>` at their start, `log <skill>` before they finish. `<skill>` names the calling skill; invoked directly, it is `lessons`.

## Hard rules

- **Fixing beats logging.** When you can remove the cause on the spot, fix it instead of writing an entry, and say so (Log, step 2).
- **Lessons live in `LESSONS_HOME`** unless the repo's `location` is `repo` or the user asked for this one entry in the repo (In-repo lessons, below).
- **Writes need no consent.** End a `log` with one line naming what you logged and where; when nothing was logged, print nothing.
- **Redact.** Quote commands and errors with every secret, token and piece of personal data replaced by `<redacted>`.
- **True now.** Fix a wrong entry, delete an obsolete one, and delete a friction entry once its cause is gone.
- **Files only.** You write lesson files; staging and committing in-repo ones stays with the user.

## Locate

Run this block once per `read`, `log` or `review`, in one shell call from inside the repo, with `skill=` set to the calling skill. It prints `key=value` lines, each folder marked `exists` or `missing`, and under each existing folder its entries: friction files as `file: title (seen N)`, memory as its `README.md` index lines. Use those values; do not re-derive them.

```sh
(
skill=lessons
home=${LESSONS_HOME:-$HOME/.agents/lessons}; [ -d "$home" ] && home=$(cd "$home" && pwd -P)
show() { # reads lbl, d, idx
  if [ ! -d "$d" ]; then echo "$lbl=$d (missing)"; return; fi; echo "$lbl=$d (exists)"
  if [ -n "$idx" ]; then [ -f "$d/README.md" ] && grep '^- ' "$d/README.md" | sed 's/^/  /'; return; fi
  find "$d" -maxdepth 1 -name '*.md' ! -name README.md | sort | while IFS= read -r f; do
    printf '  %s: %s (seen %s)\n' "${f##*/}" "$(sed -n '1s/^# //p' "$f")" "$(grep -cE '^- [0-9]{4}-[0-9]{2}-[0-9]{2},' "$f")"
  done
}
echo "lessons_home=$home"; lbl=skill_bucket d="$home/skills/$skill" idx= show
src=none; for p in "$HOME/.agents/skills/$skill" "$HOME/.claude/skills/$skill"; do
  [ -L "$p" ] || continue; t=$(cd "$p" && pwd -P); top=$(git -C "$t" rev-parse --show-toplevel 2>/dev/null) || continue
  [ "$t" = "$top/skills/$skill" ] && { src=$t; break; }
done; echo "skill_dev_checkout=$src"
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "repo_root=(none: not in a git repo)"; exit 0; }
key=$(git remote get-url origin 2>/dev/null | sed -E 's#\.git$##; s#^.*[:/]([^/]+)/([^/]+)$#\1-\2#')
[ -n "$key" ] || key=$(basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")")
key=$(printf '%s' "$key" | tr '[:upper:]' '[:lower:]')
dir="$home/repos/$key"; cfg="$dir/config.yml"
val() { [ -f "$cfg" ] && sed -n "s/^$k:[[:space:]]*[\"']\{0,1\}\([^\"'#[:space:]]*\).*/\1/p" "$cfg" | head -1; }
loc=$(k=location val); fd=$(k=friction_dir val); md=$(k=memory_dir val)
echo "repo_root=$root"; echo "repo_key=$key"; echo "config=$cfg"; echo "location=${loc:-home}"
lbl=home_friction d="$dir/friction" idx= show; lbl=home_memory d="$dir/memory" idx=1 show
fd=${fd:-docs/friction-log}; md=${md:-docs/memory}
lbl=repo_friction d="$root/${fd%/}" idx= show; lbl=repo_memory d="$root/${md%/}" idx=1 show
)
```

- The repo key matches ship-it's: origin's `<owner>-<repo>`, else the main checkout's folder name, lowercased, so every worktree shares one set of lessons.
- `skill_dev_checkout` is the calling skill's folder in the git checkout it is dev-linked from (`none` for a normal install); there you may fix the skill itself.
- Outside a git repo only the skill bucket applies.

## In-repo lessons

By default, write to `home_friction` and `home_memory`. When the user asks for lessons in the repo, and has not said which, ask one question: **Always, for this repo** (recommended when they want the team to see them) or **Just this entry**.

- **Always**: write `config` (create its folder) and use `repo_friction` and `repo_memory` from then on. `location: home` turns it back.

  ```yaml
  location: repo # home (default) | repo
  friction_dir: docs/friction-log/ # repo-relative; optional
  memory_dir: docs/memory/ # repo-relative; optional
  ```

- **Just this entry**: write it to `repo_friction` or `repo_memory`; save no setting.

Entries already written stay where they are unless the user asks to move them.

## Read

1. Run Locate.
2. From the listings (every folder that exists, both locations, plus `skill_bucket`), open only the entries whose title or "read when" line bears on the task at hand: the files you will change, the commands you will run, an error you see.
3. Apply them: a friction entry's Fix is a known workaround, a memory note is a fact to trust. A note that proves wrong gets fixed in the `log` step.
4. Stay silent, unless an entry changes your plan; then say so in one line naming the entry.

Asked "what do you know about X here", do steps 1 and 2 for X and answer from the entries, naming each file.

## Log

Run at the end of the calling skill, when the user corrects you, or on "log this" / "remember this".

1. **Collect.** List the run's friction and the memory worth keeping. Skip what is already written down elsewhere: a rule lint enforces, a fact one file or command shows, a trade-off decision (the repo's ADRs or AGENTS.md), feature history (ship-it's records).
2. **Fix first.** Remove the cause yourself when it is a doc line in this repo the calling skill lets you edit, or the calling skill's own file under `skill_dev_checkout` (then run that checkout's checks). Mention the fix in the closing line and log nothing for it.
3. **Route.** A defect in the skill `<skill>` names goes to `skill_bucket`, never the repo log; a defect in another skill (lessons itself included) goes to `$lessons_home/skills/<that skill>/`. Everything else goes to the repo's folders: `repo_*` when `location=repo` or for a one-time entry, else `home_*`.
4. **Dedupe.** If a listed entry describes the same friction, add a `Seen` line to it (and sharpen its Fix if you learned more) instead of a new file. A memory fact whose area file exists goes into that file.
5. **Write.** New friction: `YYYY-MM-DD-<slug>.md` per [FRICTION-FORMAT.md](FRICTION-FORMAT.md). Memory: `<area>.md` plus its `README.md` index line, per [MEMORY-FORMAT.md](MEMORY-FORMAT.md). Create folders as needed.
6. **Report** in one line, e.g. `Lessons: friction 2026-12-21-stale-lockfile.md (new), memory build.md (updated) in ~/.agents/lessons/repos/acme-shop/`.

## Review

On `lessons review` or "show friction", read-only: run Locate, then list every open friction entry for this repo (both locations) and in every skill bucket, with its Seen count:

```sh
( find <home_friction> <repo_friction> <lessons_home>/skills -name '*.md' ! -name README.md 2>/dev/null | while IFS= read -r f; do
  printf '%s\t%s\t%s\n' "$(grep -cE '^- [0-9]{4}-[0-9]{2}-[0-9]{2},' "$f")" "$f" "$(sed -n '1s/^# //p' "$f")"
done | sort -rn )
```

Show them grouped (this repo, then each skill), most-seen first, each as title, Seen count and Fix.

## Harness capabilities

| If the harness has… | do | else |
|---|---|---|
| a structured question UI | ask one question per dialog, options with your recommendation first, the next question only after the answer; use it for every stop | one question per message as numbered options with your recommendation, plus the reply or command to type |
