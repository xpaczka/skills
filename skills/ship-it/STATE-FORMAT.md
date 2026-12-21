---
feature: ABC-123                # issue ID, or a kebab-case slug for free-text tasks
title: Invoice CSV export
branch: ABC-123-invoice-csv-export
repo_key: owner-repo
base_commit: 0000000            # short SHA of `git merge-base HEAD <default_branch>`
phase: grilling                 # grilling | planning | implementing | reviewing | finishing | done
quick: false                    # true | false
source: github                  # linear | jira | github | file | text
source_ref: ABC-123             # issue ID, URL, or file path
tracker_writes: none            # none | comment | comment+status, chosen for this feature
autonomy: review                # chunk | review | auto; /ship-it mode <level> switches it
review_rounds: 0                # rounds started, 0 until the first review
---

# ABC-123: Invoice CSV export

Keys and sections keep this order and these exact headings (title: `# <feature>: <title>`); one field per line. A section or subsection with nothing to list holds `- none`. The `# …` comments give value sets: leave them out of a real state file.

## Ticket
The issue body or task text, verbatim: the only free-form section. Last line: `Source: <source_ref>`.

## Related work
- `ABC-118`: shares the invoice exporter · inherits: amounts are written in minor units

## Decisions
- **Dates use the user's locale**: accountants open the file in Excel, which misreads ISO dates. Rejected: ISO 8601 (unreadable for them)
- **Out of scope**: PDF export                           # always the last bullet; constraints are decisions too

## Plan
### Approach
- Serialize with a pure `toCsv` beside the existing JSON exporter   # 3 to 6 bullets: solution shape, what is reused
### Key files
- `src/invoices/csv.ts`: the serializer
### Risks
- Excel locale handling: covered by a fixture per locale
### Checks
- `npm test`                                            # the commands every chunk runs
### Lessons
- Run tests with `--runInBand`: parallel runs share one DB (`npm test`)   # an applying lesson's fix or fact, plus the file or command it names; a lesson logged on a mid-feature correction is appended

## Chunks
### 1. CSV serializer for invoices
- status: pending                # pending | in-progress | handed-off | committed
- kind: plan                     # plan | amendment | review-fix
- goal: Serialize invoices to CSV   # one sentence; review-fix names its findings and verify ids: Fix R1.1, R1.3 (spec-001)
- files: `src/invoices/csv.ts`, `src/invoices/csv.test.ts`
- acceptance: `npm test -- src/invoices`   # backticked commands, comma-separated
- tdd: yes (seams: `toCsv(invoices)`)   # yes (seams: …) | no (<reason>)
- depends_on: []                 # [] | [1, 2]: chunks committed first; ready chunks run in parallel
- commit_message: `feat(ABC-123): serialize invoices to CSV`
- commit:                        # empty until committed, then the short SHA

## Amendments
- chunk 2: split the exporter from the download route · why: the route needs auth work · effect: adds chunk 4   # effect: chunks added or changed | none

## Review
### Round 1
- R1.1 [quality · blocker] `src/invoices/csv.ts:42`: rows are built twice → build once in `toRows` · accepted → chunk 5
- 2 pre-existing issues in touched files, see `.verify/issues.json`   # only when verify ran

Finding line: `` - R<round>.<n> [<axis> · <severity>] `<path:line>`: <finding> → <remedy>[ (<verify id>)] · <status> ``. Axis: `quality | spec | verify | verify:<reviewer>`. Severity: `blocker | high | medium | low`. Status: `untriaged` until triage, then `accepted → chunk K | rejected (<reason>) | open (round 2, passed to the PR)`.
