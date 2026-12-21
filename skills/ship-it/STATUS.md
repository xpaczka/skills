# Status and clean

`/ship-it status` and `/ship-it clean` only read or delete ship-it's own files; neither needs the repo config.

## status

Print exactly this, without doing any other work: one line per chunk, and the IDs of findings still `untriaged` or `open`. No state file for this branch → ``No feature in progress on `<branch>`.`` and a Next line with the start command.
```
<feature>: <title> · `<branch>` · <phase> · <autonomy>
- <N>. <title> · <status>
Open findings: none | <R1.2, R1.4>
Next: <action> · `<command>`
```

`/ship-it status --all`: one line per state file in `SHIP_IT_HOME/repos/<key>/work/`, exactly ``<feature> · <branch> · <phase> · <autonomy> · <committed>/<total> chunks · <worktree path | no worktree> · `<next command>` `` (the worktree that has the branch checked out, from `git worktree list`). Read only the frontmatter and chunk statuses.

## clean

- `/ship-it clean` (interactive): list this repo's cleanable items:
  - each state file in `SHIP_IT_HOME/repos/<key>/work/`, with its branch, phase, and whether that phase is `done`; the current branch's state file comes first;
  - each record in `records/`, with its feature ID and title;
  - each leftover wave worktree in `worktrees/`.

  Offer them in multi-select dialogs of up to 4 items each, batch after batch, until every item has been offered. Then show what will go, flagging every state file whose phase is not `done` (deleting it abandons that feature's live state), and delete after one confirmation. Without a question UI, print the items as a numbered list and ask for the numbers to delete.
- `/ship-it clean --current`: delete the current branch's state file without the picker. If its phase is not `done`, confirm first.
- `/ship-it clean <ID>`: delete that feature's record from `records/`, after confirming.
- Remove a wave worktree with `git worktree remove --force <path>`; delete everything else with `rm`. Delete only inside `SHIP_IT_HOME`.
