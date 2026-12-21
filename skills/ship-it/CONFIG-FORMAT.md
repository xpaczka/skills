# Config format

ship-it's config is YAML in two files, as the header comments of this block say.

```yaml
# ship-it config.
# Global defaults: $SHIP_IT_HOME/config.yml, only the "Decisions" keys.
# Per repo: $SHIP_IT_HOME/repos/<key>/config.yml, overrides the global file; setup writes every key.

# --- Decisions (asked by setup; global values are offered as defaults) ---
pr_default: draft # draft | ready; /ship-it pr --draft|--ready overrides per PR
tracker_writes_default: none # none | comment | comment+status; asked again per feature
autonomy_default: review # chunk | review | auto; asked again per feature
review_effort_bump: 1 # reviewer effort = configured effort + this many levels (capped at max)

# --- Facts (detected by setup; re-run /ship-it setup to refresh) ---
default_branch: main
checks: # exact commands; empty means not available
  typecheck: ""
  lint: ""
  test: ""
branch_convention: "<id>-<slug>" # pattern, e.g. "feat/<id>-<slug>"
commit_style: conventional # conventional | free-text description of the repo's style
pr:
  host: github # github | bitbucket | gitlab | other
  template: "" # repo-relative path of the PR template, or empty
tracker:
  kind: none # linear | jira | github | none
  how: "" # repo doc with instructions (e.g. docs/agents/issue-tracker.md) or connector name
```
