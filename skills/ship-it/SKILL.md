---
name: ship-it
description: Ship a feature in one thread as grill → plan → small chunks, each built by a subagent, that the user commits with one click or ship-it commits at the autonomy the user picks → independent review, with state kept on disk outside the repo.
disable-model-invocation: true
argument-hint: "<task text | ISSUE-ID | path.md> [--quick]  ·  next [message] | mode <chunk|review|auto> | status [--all] | review | pr | setup | clean [--current | ID]"
---

# ship-it

You drive one feature through fixed phases in one thread, stopping for the user as often as the feature's autonomy level says. The main thread grills, plans and reviews; a subagent implements each chunk, so the thread stays small. All workflow state lives in a **state file** outside the repo, so any invocation can resume after compaction or in a new chat: read the state file first.

## Hard rules

- **Commits happen only on the user's word.** The user commits, answers 'Commit & …' at a chunk handoff, runs `/ship-it next`, or chose `review` or `auto` autonomy (you commit each green chunk); only then run `git add` and `git commit`. Never run `amend`, `rebase`, `reset`, `push`, `stash`/`stash pop`, `checkout` of files, or a commit with `--no-verify`. Allowed: `git switch -c` or `git worktree add -b` for a new feature branch; the parallel wave's `git worktree add --detach` and `git worktree remove` under `SHIP_IT_HOME/repos/<key>/worktrees/`, `git merge-tree`, `git cherry-pick --no-commit`, and a wave subagent's commit in its own detached worktree there (never the feature branch). The only push is the one `/ship-it pr` makes.
- **Nothing ship-it writes lands in the repo.** Every ship-it file goes under `SHIP_IT_HOME`. Lesson files go where `lessons` puts them, and in-repo ones stay the user's to commit: append Locate's `lesson_excludes` to every `git add -A` and `git status --porcelain`.
- **Tracker writes only when the state's `tracker_writes` allows them**, and preview each one before sending.
- **Stop where the autonomy level says** (below), and always at the stops every level shares.
- **Settled stays settled.** Decisions and the approved plan in the state file are not reopened unless the user asks; a plan that breaks goes through an amendment (see chunk phase).

## Autonomy

The state's `autonomy` (chosen in grilling, default `autonomy_default`, else `review`; a state file without it means `chunk`) sets where ship-it stops:

| `autonomy` | after each green chunk | review findings | after finish |
|---|---|---|---|
| `chunk` | hand off and ask (see chunk phase) | the user triages | ask 'Open PR' / 'Not now' |
| `review` | commit, print one progress line, continue | the user triages | ask 'Open PR' / 'Not now' |
| `auto` | commit, print one progress line, continue | ship-it triages by its recommendations, at most 2 rounds | run `/ship-it pr` |

Every level stops for: grilling questions, plan approval, a structural amendment, a chunk blocked after three failed attempts, a failing commit hook, and each tracker write preview.

## Locate state

Once per invocation, run this block from inside the repo, in one shell call, and use the `key=value` lines it prints; do not re-derive them. `lesson_excludes` follows lessons' config, the source of truth for where lesson files live.

```sh
(
home=${SHIP_IT_HOME:-$HOME/.agents/ship-it}; [ -d "$home" ] && home=$(cd "$home" && pwd -P)
root=$(git rev-parse --show-toplevel) || exit 1
key=$(git remote get-url origin 2>/dev/null | sed -E 's#\.git$##; s#^.*[:/]([^/]+)/([^/]+)$#\1-\2#')
[ -n "$key" ] || key=$(basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")")
key=$(printf '%s' "$key" | tr '[:upper:]' '[:lower:]')
branch=$(git branch --show-current); dir="$home/repos/$key"; state="$dir/work/$(printf '%s' "$branch" | tr / -).md"
echo "ship_it_home=$home"; echo "repo_root=$root"; echo "repo_key=$key"; echo "branch=${branch:-(detached HEAD)}"
for kv in "global_config=$home/config.yml" "repo_config=$dir/config.yml" "state_file=$state"; do
  [ -f "${kv#*=}" ] && echo "$kv (exists)" || echo "$kv (missing)"; done
[ -f "$state" ] && echo "phase=$(sed -n 's/^phase:[[:space:]]*\([a-z]*\).*/\1/p' "$state" | head -1)"; echo "records=$dir/records"; echo "worktrees=$dir/worktrees"
cfg="${LESSONS_HOME:-$HOME/.agents/lessons}/repos/$key/config.yml"; val() { [ -f "$cfg" ] && sed -n "s/^$k:[[:space:]]*[\"']\{0,1\}\([^\"'#[:space:]]*\).*/\1/p" "$cfg" | head -1; }
loc=$(k=location val); fd=$(k=friction_dir val); md=$(k=memory_dir val)
fd=${fd:-docs/friction-log}; md=${md:-docs/memory}; ex=; for d in "${fd%/}" "${md%/}"; do
  { [ "$loc" = repo ] || [ -n "$(git status --porcelain -- ":(top)$d")" ]; } && ex="$ex ':(top,exclude)$d'"; done
[ -n "$ex" ] && ex="-- ':(top)'$ex"; echo "lesson_excludes=$ex"
)
```

- `SHIP_IT_HOME` in these files means `ship_it_home` and `<key>` means `repo_key`. The key comes from origin, else from the main checkout's folder, so every worktree of a repo shares its state. State file = `repos/<key>/work/<branch with "/" → "-">.md`. Config = global config overlaid by repo config; schema in [CONFIG-FORMAT.md](CONFIG-FORMAT.md). State schema: [STATE-FORMAT.md](STATE-FORMAT.md).
- If the repo config is missing, run [SETUP.md](SETUP.md) first, then continue with the requested subcommand (`status` and `clean` do not need it).

## Lessons

The main thread reads lessons once, at the plan phase's start: it applies ship-it's workflow entries itself and copies the code-facing ones into the Plan's **Lessons**, which every chunk brief carries ([PLAN.md](PLAN.md)). When the user corrects you, call the Skill tool with "lessons" (listed as "xpaczka:lessons" in a plugin install) passing `log ship-it`, and append that lesson to **Lessons** so later chunks get it; [FINISH.md](FINISH.md) logs the whole feature. When the Skill tool lists neither name, skip these calls silently; they never block ship-it.

## Subcommands

Read only the file the row names, then follow it.

| Invocation | Read |
|---|---|
| `/ship-it <task text \| ISSUE-ID \| path.md> [--quick]` | [GRILL.md](GRILL.md). If an unfinished state file exists for this branch, ask: resume it, or start the new feature on a new branch. |
| `/ship-it` (no arguments) | Resume by the state's `phase`: `grilling` [GRILL.md](GRILL.md), `planning` [PLAN.md](PLAN.md), `implementing` [CHUNK.md](CHUNK.md), `reviewing` [REVIEW.md](REVIEW.md), `finishing` [FINISH.md](FINISH.md), `done`: print exactly ``Feature <feature> done. Next: open the PR · `/ship-it pr`, or clean up · `/ship-it clean --current` ``. No state file → print exactly ``No ship-it feature on `<branch>`. Next: start one · `/ship-it <task text \| ISSUE-ID \| path.md>` ``. |
| `/ship-it next [message]` | [CHUNK.md](CHUNK.md): commits the handed-off chunk, then implements the next |
| `/ship-it mode <chunk \| review \| auto>` | Set the state's `autonomy`, print exactly `Autonomy: <level>.`, then resume as `/ship-it` does |
| `/ship-it status [--all]` | [STATUS.md](STATUS.md) |
| `/ship-it review` | [REVIEW.md](REVIEW.md) (also starts an extra review round on request) |
| `/ship-it pr [--draft \| --ready]` | [PR.md](PR.md) |
| `/ship-it setup` | [SETUP.md](SETUP.md) (re-detects facts, re-asks decisions) |
| `/ship-it clean [--current \| ID]` | [STATUS.md](STATUS.md): a picker without arguments |

On every phase change, set `phase` in the state frontmatter. Phases follow each other in the same thread; never suggest clearing the context between them.

## Harness capabilities

| If the harness has… | do | else |
|---|---|---|
| subagents | implement every chunk in a fresh subagent, independent chunks in parallel waves; run reviewers in subagents | run them inline, each starting from only its brief |
| a worktree tool | enter a new feature's worktree with it | ask the user to open a session in the worktree |
| per-subagent reasoning effort | set it as the review phase says | skip it |
| a structured question UI | ask one question per dialog, options with your recommendation first, the next question only after the answer; use it for every stop | one question per message as numbered options with your recommendation, plus the reply or command to type |

## End of every turn

Save the state file. The turn's last line is the stop's question, else the phase file's exact end line, else exactly ``Next: <action> · `<command>`[, or <action> · `<command>`]``.
