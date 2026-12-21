---
feature: ABC-123
title: Invoice CSV export
repo_key: owner-repo
branch: ABC-123-invoice-csv-export
base_commit: 0000000
final_commit: 1111111           # HEAD's short SHA at finish
pr: ""                          # "" until /ship-it pr stores the URL
related: [ABC-118]              # IDs from Related work and the ticket's links; [] when none
completed: 2026-10-21           # YYYY-MM-DD
---

# ABC-123: Invoice CSV export

Keep this under 60 lines: it is read by future grilling sessions, not by humans browsing. Keys and sections keep this order and these exact headings. A section with nothing to list holds `- none`. The `# …` comments give value sets: leave them out of a real record.

## Goal
- Accountants download a month's invoices as a CSV that opens cleanly in Excel   # 1 to 3 bullets: what it does, for whom

## Decisions
- **Dates use the user's locale**: accountants open the file in Excel, which misreads ISO dates. Rejected: ISO 8601   # the durable ones, as in the state

## Deviations and amendments
- chunk 2: split the exporter from the download route · why: the route needs auth work   # each amendment and each small deviation worth knowing

## Review
- round 1: quality 2 (blocker 1, medium 1), spec 1 (high 1) · accepted 2, rejected 1, open 0   # one line per round, axes and severities with counts
- mattered most: R1.1 [quality · blocker] rows were built twice

## Commits
- `1111111` feat(ABC-123): serialize invoices to CSV

## Notes for future work
- Amounts stay in minor units until the CSV writer formats them   # gotchas, follow-ups, constraints the next related feature must respect
