# Grill phase

Turns a ticket into settled **Decisions** in the state file. Entry: `/ship-it <input> [--quick]` (new feature, steps 1–6) or a resume with `phase: grilling` (read the state's Decisions, then continue at step 5 from the questions still open).

## 1. Resolve the ticket

| Input | Ticket body | `feature` | `source` |
|---|---|---|---|
| Path to an existing `.md` file | The file's content | Issue-ID prefix of the filename (`[A-Z][A-Z0-9]+-[0-9]+`), else the filename as a slug | `file` |
| An issue ID (`ABC-123`, `#123`) | Fetch it as `config.tracker.how` says: follow that doc, use that connector, or `gh issue view`. If fetching fails, ask the user to paste the body. | The ID | `config.tracker.kind` |
| Anything else | The text | Kebab-case slug, ≤ 5 words | `text` |

Collect issue IDs the ticket links or mentions; step 4 uses them.

## 2. Branch

Ask where the feature runs: **New worktree** / **This checkout**. Recommend a worktree when this checkout has uncommitted changes or its branch has a state file whose phase is not `done`, so features run side by side, one session each; otherwise recommend this checkout.

- **New worktree**: build the name from `branch_convention`, run `git worktree add -b <name> <repo root>/../<repo folder name>-<name> <default_branch>`, and install dependencies there with the lockfile's package manager. Enter it with the harness's worktree tool, then run SKILL.md's **Locate state** block again, since the branch and state file changed. Without a worktree tool, run that block from inside `<path>` (`cd <path> && …`) for that branch's state file and run steps 3–4 with it (`SHIP_IT_HOME` is shared across worktrees), then end with ``Next: open a session in `<path>` · `/ship-it` ``.
- **This checkout**, on `default_branch`: build the name from `branch_convention` and run `git switch -c <name>`. If the tree has uncommitted changes, ask first; they would move to the new branch.
- **This checkout**, on another branch: ask "Use `<branch>` as the feature branch?" If no, ask which branch to create.
- `base_commit` = `git merge-base HEAD <default_branch>`.

## 3. Create the state file

Create it from [STATE-FORMAT.md](STATE-FORMAT.md): frontmatter filled, `phase: grilling`, `quick` set, the ticket body verbatim under **Ticket** with its `Source: <source_ref>` last line. Replace every example value from the template; keep the section headings.

## 4. Pull in related work

Search `SHIP_IT_HOME/repos/<key>/records/` for the ticket's ID, its linked IDs, and 3–5 key domain terms from the ticket. For each relevant record, read its **Decisions** and **Notes for future work**, then add a **Related work** bullet in STATE-FORMAT's `· inherits:` shape, naming the decision this feature inherits.

Inherited decisions count as already settled. If the ticket contradicts one, that conflict is the first frontier question in step 5.

## 5. Grill

Facts (what the code does, which APIs exist, versions) are yours to look up, with subagents when the harness has them; never ask the user for a fact. Decisions are the user's. Ask **one question per dialog** and wait for its answer before the next.

1. **Autonomy**, the first question: "Autonomy for this feature: chunk / review / auto?", one line on each from the SKILL.md Autonomy table, recommending `autonomy_default`, else `review`. Save the answer as `autonomy`.
2. **Tracker writes**, right after, when `source` is a tracker and `tracker.kind` is not `none`: "Tracker writes for this feature: none / comment / comment+status?", recommending `tracker_writes_default`. Otherwise set `tracker_writes: none` without asking.
3. **Design tree**: map the open decisions and what each depends on. The **frontier** is every open decision whose prerequisites are settled.
4. **Loop**: ask the frontier question that unblocks the most others: one line of context so it stands alone, then 2 to 4 options, the recommended one first and labelled. On the answer, write the settled decision into **Decisions** right away (a cleared or compacted context then loses nothing) in STATE-FORMAT's bullet shape, worded for a planner who never saw this conversation, recompute the frontier, and ask the next.
   - An answer that asks for clarification or adds scope is not acceptance: answer it, or fold the new scope in as frontier questions.
   - **Full** (`quick: false`): loop until the frontier is empty, then ask one closing question that summarises the decisions and asks the user to confirm you share that understanding.
   - **Quick** (`quick: true`): ask only the 2 to 3 decisions where a wrong guess would waste a whole chunk.

## 6. Close

In **Decisions**, constraints the user mentioned in passing (deadlines, files not to touch, compatibility) are decisions too, and **Out of scope** (what the user excluded) is the last bullet. Done when the user has confirmed the shared understanding (full) or answered its questions (quick), and every decision is in the state file. Then set `phase: planning`, say exactly `Grilling done: N decisions saved.`, and continue with [PLAN.md](PLAN.md) in the same turn.
