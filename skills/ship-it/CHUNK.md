# Chunk phase

Settles the handed-off chunk, has a subagent implement the next one, and hands it to the user. Entry: `/ship-it next [message]`, `/ship-it` with `phase: implementing`, a 'Commit & …' answer at a handoff, or the next chunk under `review`/`auto` autonomy.

## 1. Settle

Only when a chunk has `status: handed-off`. Run this with Locate's `state_file` and `lesson_excludes`; `head_moved=no` means HEAD is still `base_commit` or a recorded chunk `commit`:
```sh
( state="<state_file>"; excl="<lesson_excludes>"; [ -n "$(eval "git status --porcelain $excl")" ] && echo tree=dirty || echo tree=clean
  h=$(git rev-parse HEAD); echo "head=$(git rev-parse --short HEAD)"; m=yes
  for c in $(sed -n 's/^base_commit:[[:space:]]*\([0-9a-f]*\).*/\1/p; s/^- commit:[[:space:]]*\([0-9a-f]*\).*/\1/p' "$state"); do case $h in "$c"*) m=no ;; esac; done; echo "head_moved=$m" )
```
1. **`tree=dirty`**: the user's `/ship-it next`, 'Commit & …' answer, or `review`/`auto` autonomy is their word to commit. Commit the whole working tree but in-repo lesson files, their own edits since the handoff included: `git add -A` followed by `lesson_excludes`, then `git commit` with the message from the arguments, else the chunk's `commit_message`. If a hook fails, show its output and stop; never retry with `--no-verify`.
2. **`tree=clean`, `head_moved=yes`**: the user committed.
3. **`tree=clean`, `head_moved=no`**: the chunk's changes are gone. Ask: redo it, skip it, or amend the plan.

After 1 or 2, set the chunk's `commit` to HEAD's short SHA (`head`, or the new commit's after 1) and `status: committed`, and save the state file. For a review-fix chunk with verify ids, set each of those issues' `status: fixed` in `.verify/issues.json` (the verify skill's own output, not ship-it's). Continue at step 2.

## 2. Pick next

Always, after step 1 or straight from the entry. Run this with Locate's `state_file` and `worktrees`; `ready` lists the `pending` chunks whose `depends_on` are all committed:
```sh
( state="<state_file>"; wt="<worktrees>"; awk -v p="$wt/$(basename "$state" .md)-chunk-" '/^## /{c=($0=="## Chunks"); next}; !c{next}
  /^### [0-9]/{n++; id[n]=$2+0}; n && /^- status:/{st[n]=$3}; n && /^- depends_on:/{d=$0; sub(/#.*/,"",d); sub(/^- depends_on:/,"",d); gsub(/[^0-9,]/,"",d); dep[n]=d}
  END{for(i=1;i<=n;i++) s[id[i]]=st[i]; for(i=1;i<=n;i++){f=p id[i] "/.git"; w=((getline x < f)>0)?"exists":"missing"; close(f); ok=(st[i]=="pending")
    print "chunk=" id[i] " status=" st[i] " depends_on=" dep[i] " worktree=" p id[i] " (" w ")"; k=split(dep[i],a,","); for(j=1;j<=k;j++) if(s[a[j]+0]!="committed") ok=0
    if(ok) r=r (r==""?"":",") id[i]}; print "ready=" r}' "$state" )
```
- `status=committed` with `(exists)`: a wave chunk's leftover worktree → run 3b's `mode=remove` on it;
- `status=in-progress`: `(exists)` means a parallel wave's chunk is waiting → integrate it (3b, step 3); `(missing)` means a session ended mid-chunk → resume it at step 5;
- otherwise, when `ready` is not empty: two or more, and the harness has subagents → run a wave (3b); else take its first chunk to step 3;
- no chunk is `pending` or `in-progress`:
  - `review_rounds` is 0 → set `phase: reviewing` and continue with [REVIEW.md](REVIEW.md) in the same turn.
  - otherwise (these were review fixes), under `auto` → after round 1, set `phase: reviewing` and continue with [REVIEW.md](REVIEW.md) for round 2; after round 2, set `phase: finishing` and continue with [FINISH.md](FINISH.md).
  - otherwise, under `chunk` or `review` → ask "Finish" / "Another review round". Finish: set `phase: finishing` and continue with [FINISH.md](FINISH.md). Another round: set `phase: reviewing` and continue with [REVIEW.md](REVIEW.md).

## 3. Implement in a subagent

Set the chunk `status: in-progress`. Brief one fresh subagent for it, review-fix chunks included. The brief is the subagent's whole context, so it carries:

- the chunk entry, the **Decisions** it touches, the **Plan**'s approach and checks, its **Lessons** as "apply these", and any **Amendments**;
- the scope rule: stay inside the chunk's goal; work a later chunk or another decision covers stays out even when it seems to belong here, reported as "left for chunk K";
- `kind: review-fix`: the findings the goal names, copied from the state's **Review**, and for each verify id the issue's `problem`, `evidence`, `fix` and `touches`, copied from `.verify/issues.json`; the subagent never reads or writes `.verify/`;
- `tdd: yes`: test first through the seams approved with the plan: one failing test per behaviour, the minimum code to pass it, repeat; refactor only while green;
- run the acceptance commands and checks until green; never commit, push, stash or reset, not even from a scratch clone made for testing;
- on a **structural** deviation (below), stop and report it instead of working around it;
- report back exactly this, one item per line, `- none` under an empty heading:
```
changed:
- `<path>`: <what and why>
deviations:
- <small or structural deviation>
risky:
- `<path:line>`: <why>
checks:
- `<command>`: <pass | fail>
left for later chunks:
- chunk <K>: <work>
```

## 3b. Parallel wave

Not yet tested end to end; needs git 2.40 or later (`merge-tree --merge-base`; older git prints `conflict=error`: stop and say so). Each step runs this block with its `mode` and the chunk's `worktree` path as step 2's block printed it:
```sh
( mode=add; wt="<worktree path>"   # mode: add | check | remove
  case $mode in add) git worktree add -q --detach "$wt" HEAD && echo "worktree=$wt" ;; remove) git worktree remove --force "$wt" && echo "removed=$wt" ;;
  check) sha=$(git -C "$wt" rev-parse HEAD) || exit 1; echo "sha=$sha"; [ -n "$(git -C "$wt" status --porcelain)" ] && echo dirty=yes || echo dirty=no
    git merge-base --is-ancestor "$sha" HEAD && echo committed=no || echo committed=yes
    git merge-tree --write-tree --merge-base "$sha^" HEAD "$sha" >/dev/null; case $? in 0) echo conflict=no ;; 1) echo conflict=yes ;; *) echo conflict=error ;; esac ;; esac )
```
1. Take up to 3 ready chunks, lowest-numbered first, and set each `in-progress`. For each, run `mode=add` and install dependencies in its `worktree` with the lockfile's package manager.
2. Brief one subagent per chunk at once, as in step 3, with two differences: it works only inside its worktree, and once green it commits the chunk there with its `commit_message`, which overrides step 3's "never commit". That commit never touches the feature branch.
3. Integrate in chunk order, one chunk at a time, after its subagent returns: run `mode=check`.
   - `conflict=yes`, `dirty=yes` or `committed=no` (the subagent did not finish): run `mode=remove`, set the chunk back to `pending`, and it runs again later in a fresh subagent on top of the branch.
   - Otherwise `git cherry-pick --no-commit <sha>` puts the chunk in the working tree. Continue with step 5, then step 6, as for any chunk.
4. Once the chunk is committed, step 2 runs `mode=remove` (`--force`: the folder holds only ship-it's integrated copy and installed dependencies).

## 4. Deviations

- **Small** (a renamed helper, an extra file, a different internal approach with the same outcome): fine; list it under Deviations in the handoff.
- **Structural** (a plan assumption is false, a decision is missing, the chunk must split or merge, later chunks change): show the amendment as its **Amendments** line, `- chunk N: <change> · why: <reason> · effect: <chunks added or changed | none>`, and ask **Approve** / **Changes needed**. Once approved, append that line, update **Chunks** (new chunks get `kind: amendment`), then brief a subagent again.

## 5. Verify

Re-run the chunk's `acceptance` commands and every configured `check` yourself; a subagent's report is not proof. On a failure, hand the output back to the subagent (or a fresh one briefed with it) and rerun. After three failed attempts at the same failure, stop whatever the autonomy and reply in this shape:
```
### Chunk N/M: <title> (blocked)
**Fails**: `<command>`: <the failing output, one line>
**Tried**: <attempt 1>; <attempt 2>; <attempt 3>
**Question**: <the decision you need, options with the recommended one first>
```

## 6. Hand off

Under `review` or `auto` autonomy, a green chunk is not handed off: set `status: handed-off`, run step 1, print exactly ``Chunk N/M committed <sha> <subject>[ · deviations: <d1>; <d2>]``, and continue at step 2 in the same turn. Under `chunk`:

1. Set `status: handed-off`, save the state file.
2. Reply in this shape, and nothing longer:

```
### Chunk N/M: <title> (checks green)
**What and why**
- …
**Deviations**: none | - …
**Look closely at**
- `path:line`: why it is risky
**Commit message**
<commit_message, updated if the chunk changed>
**Remaining**
N+1. <title> · N+2. <title> · …
```

3. Ask with the structured question UI, so the user clicks instead of typing. Edits they make in their editor while it is open get committed too:
   - **Commit & continue**: run step 1, then step 2, in the same turn.
   - **Commit & pause**: run step 1, then end with ``Next: continue · `/ship-it next` ``.
   - **Changes needed**: the user's text says what. Brief a subagent with it, then verify and hand off again.
   - **Commit & go auto**: set `autonomy: auto` (or `review` if the user's text names it), then as Commit & continue.
