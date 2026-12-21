# PR phase

Opens a pull request for the feature branch, written in the repo's own conventions. Entry: `/ship-it pr [--draft | --ready]`, 'Open PR' after finishing, or the end of an `auto` feature. Before `phase: done`, ask exactly ``The feature is unfinished (phase: <phase>). Open the PR anyway?`` with 'Open PR anyway' / 'Not now'; Not now ends with ``Next: resume the feature · `/ship-it` ``.

## 1. Gather

- **Mode**: the flag if given, else `config.pr_default`.
- **Base**: `config.default_branch`.
- **Content**: the record if it exists, else the state: Ticket link, Decisions, chunks and their commits, the checks and acceptance commands every chunk ran green, the review rounds (accepted versus rejected), deviations, and every finding still `open`, for the reviewers' notes.

## 2. Write

- **Style reference** (GitHub): `gh pr list --state all --limit 10 --json title,body`.
- **Title**: match the recent PR titles (including how they reference issue IDs); with no history, follow `config.commit_style`.
- **Body**, first that applies:
  1. `config.pr.template` exists → fill every section of the template; keep its headings and checkboxes.
  2. Recent PR bodies exist → follow their structure and length.
  3. Neither → **Summary** (what and why, linking the ticket), **Changes** (one line per chunk), **Testing** (checks and acceptance commands run), **Notes** (risks, follow-ups, open findings).

## 3. Preview

Under `auto` autonomy, skip this step. Otherwise show exactly this and ask **Create PR** / **Changes needed**; apply the user's edits and show it again until approved. Push and create the PR only after approval.
```
**<title>** · `<base>` ← `<branch>` · <draft | ready>
<body>
```

## 4. Create

- **GitHub**: `git push -u origin <branch>`, then `gh pr create --base <base> --head <branch> --title <title> --body-file <temp file>`, adding `--draft` in draft mode.
- **Other hosts**: push the same way, then print the title, the body, and the host's new-PR URL for the branch (Bitbucket: `…/pull-requests/new?source=<branch>`; GitLab: `…/-/merge_requests/new?merge_request[source_branch]=<branch>`). The user creates the PR there.

## 5. Record

Done when the PR exists (or its URL is printed). Store the PR URL as `pr` in the record's frontmatter if the record exists. If `tracker_writes` allows comments, offer to post the PR link (preview first). End with exactly `PR: <url>` (other hosts: the new-PR URL).
