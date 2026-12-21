# Merge context

Git recipes for the facts this skill decides on. Run each block as written, in one Bash call from the repo root: the `sh <<'EOF'` wrapper gives POSIX semantics whatever your shell is, and the snippet prints `key=value` lines. Change nothing in a block but the mode word.

## Default and parent

The mode is the word after `sh -s --`: `default` (SKILL.md step 3) or `parent` (DETECT.md, once, after the fetch).

1. **Branch.** `git branch --show-current`; empty means a detached HEAD: it prints `detached HEAD` and stops.
2. **Where branches live.** `origin`'s remote-tracking refs when `git remote get-url origin` works, else the local heads.
3. **Default branch**, with its source: `origin/HEAD`, else `git ls-remote --symref origin HEAD`; without a remote, `init.defaultBranch` when that branch exists. Then `main`, then `master` (`guess`), else `none`. Mode `default` stops here.
4. **Upstream** (`@{u}`, or `none`) and **PR base**: the open PR's base via `gh pr view --json baseRefName,number,state`, or `none` with why (no remote, `gh` not installed, origin not on GitHub, no open PR or `gh` not authenticated).
5. **Reflog.** The oldest entry of the branch's reflog, `branch: Created from <x>`. When `<x>` is `HEAD`, the first `checkout: moving from <x> to <branch>` in HEAD's reflog names it. A missing reflog, a bare SHA, `HEAD` or the branch itself gives `none`.
6. **Candidates.** Up to 200 refs that lack HEAD, newest first, plus the PR base or reflog branch when it already contains HEAD; minus `HEAD`, this branch and its upstream. Per ref, `own` and `brings` come from one `git rev-list --left-right --count HEAD...<ref>` (not `%(ahead-behind)`: that needs git 2.41, and Apple's git is older). Sorted by fewer `own`, then default, `develop`, `release/*`, others, then more `brings`; the first 10 print.
7. **Pick.** PR base and reflog both set and different: `none`. Else a named branch (PR base first) is the pick only if it ties for the fewest `own`. Else the single candidate with the fewest `own`, or `none` when there is no candidate or several tie.

```sh
sh -s -- default <<'EOF'
short() { printf '%s\n' "$1" | sed -e 's#^refs/heads/##' -e 's#^refs/remotes/##' -e 's#^origin/##'; }
branch=$(git branch --show-current)
[ -n "$branch" ] || { echo "detached HEAD" >&2; exit 1; }
if git remote get-url origin >/dev/null 2>&1; then space=refs/remotes/origin; else space=refs/heads; fi
default=
if [ $space = refs/remotes/origin ]; then
  ref=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)
  [ -n "$ref" ] && default="$(short "$ref") (origin/HEAD)"
  [ -n "$default" ] || ref=$(git ls-remote --symref origin HEAD 2>/dev/null </dev/null | awk '$1 == "ref:" { print $2; exit }')
  [ -n "$default" ] || [ -z "$ref" ] || default="$(short "$ref") (ls-remote)"
else
  name=$(git config init.defaultBranch)
  [ -n "$name" ] && git rev-parse -q --verify "refs/heads/$name" >/dev/null && default="$name (init.defaultBranch)"
fi
for name in main master; do
  [ -z "$default" ] && git rev-parse -q --verify "$space/$name" >/dev/null && default="$name (guess)"
done
echo "branch=$branch"
echo "default=${default:-none}"
[ "$1" = parent ] || exit 0
upstream=$(git rev-parse -q --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || upstream=
own_upstream=$(short "$upstream")
default_name=${default%% *}
pr="none (no remote)"
if [ $space = refs/remotes/origin ]; then
  if ! command -v gh >/dev/null; then pr="none (gh not installed)"
  elif ! git remote get-url origin | grep -q github.com; then pr="none (origin is not on GitHub)"
  else
    pr=$(gh pr view --json baseRefName,number,state \
      -q 'select(.state == "OPEN") | "\(.baseRefName) (open PR #\(.number))"' 2>/dev/null </dev/null)
    [ -n "$pr" ] || pr="none (no open PR, or gh not authenticated)"
  fi
fi
pr_name=${pr%% *}; [ "$pr_name" != none ] || pr_name=
created=$(git reflog show --format=%gs "refs/heads/$branch" 2>/dev/null | tail -n 1)
from=$(printf '%s\n' "$created" | sed -n 's/^branch: Created from //p')
evidence="branch reflog: $created"
if [ "$from" = HEAD ]; then
  switched=$(git reflog show --format=%gs HEAD | awk -v b="$branch" \
    '$0 ~ /^checkout: moving from / && $NF == b && $(NF-1) == "to" { line = $0 } END { print line }')
  from=$(printf '%s\n' "$switched" | awk '{ print $4 }')
  evidence="$evidence; HEAD reflog: $switched"
fi
from=$(short "$from")
if [ -z "$from" ] || [ "$from" = HEAD ] || [ "$from" = "$branch" ] ||
  printf '%s\n' "$from" | grep -Eq '^[0-9a-f]{7,40}$'; then
  reflog="none (${created:-no reflog})"; from=
else reflog="$from ($evidence)"; fi
named=${pr_name:-$from}
candidates() {
  { git for-each-ref --no-contains=HEAD --sort=-committerdate --count=200 --format='%(refname)' $space
    [ -n "$named" ] && git merge-base --is-ancestor HEAD "$space/$named" 2>/dev/null && echo "$space/$named"
  } | while IFS= read -r ref; do
    name=$(short "$ref")
    case $name in HEAD|"$branch"|"$own_upstream") continue ;; esac
    case $name in "$default_name") rank=0 ;; develop) rank=1 ;; release/*) rank=2 ;; *) rank=3 ;; esac
    echo "$(git rev-list --left-right --count "HEAD...$ref" | tr '\t' ' ') $rank $name"
  done | sort -k1,1n -k3,3n -k2,2nr | cut -d ' ' -f 1,2,4
}
cands=$(candidates)
nearest=$(printf '%s\n' "$cands" | awk 'NR == 1 { min = $1 } $1 == min && NF { print $3 }')
if [ -n "$pr_name" ] && [ -n "$from" ] && [ "$pr_name" != "$from" ]; then pick="none (PR base and reflog disagree)"
elif [ -n "$named" ]; then
  if printf '%s\n' "$nearest" | grep -qxF "$named"; then pick=$named
  else pick="none ($named is not among the nearest candidates)"; fi
elif [ -z "$nearest" ]; then pick="none (no candidate branches)"
elif [ "$(printf '%s\n' "$nearest" | wc -l | tr -d ' ')" = 1 ]; then pick=$nearest
else pick="none (nearest candidates tie: $(printf '%s\n' "$nearest" | tr '\n' ' ' | sed 's/ $//'))"; fi
echo "upstream=${upstream:-none}"
echo "pr_base=$pr"
echo "reflog=$reflog"
echo "candidates: (own = commits on $branch the candidate lacks; brings = commits it would merge in)"
printf '%s\n' "${cands:-none}" | head -n 10 |
  awk '$1 ~ /^[0-9]+$/ { printf "  %s own=%s brings=%s\n", $3, $1, $2; next } { print "  " $0 }'
echo "pick=$pick"
EOF
```

## Conflicts

Mid-merge only (SKILL.md step 8; it prints `no merge in progress` and stops without `MERGE_HEAD`):

1. `merge_base`, `ours` (HEAD and the branch), `theirs` (MERGE_HEAD and the first line of `MERGE_MSG`), and `conflicts=<count>` of `git diff --name-only --diff-filter=U`.
2. Per conflicted file, a block: `file=`, `status=` (the two `git status --porcelain` letters), `blobs:` from `git ls-files -u` stages 1 (base), 2 (ours), 3 (theirs), each `none` when missing; then `ours_commits:` and `theirs_commits:`, each side's commits since the merge-base that touched the file, every one with its patch limited to the file, or `none`.
3. `resolved=<count>` and the list: files under `Conflicts:` in `MERGE_MSG` (git 2.x comments it out as `# Conflicts:`, older git wrote it bare) that are no longer unmerged.

```sh
sh <<'EOF'
git rev-parse -q --verify MERGE_HEAD >/dev/null || { echo "no merge in progress" >&2; exit 1; }
base=$(git merge-base HEAD MERGE_HEAD)
msg=$(git rev-parse --git-path MERGE_MSG)
files=$(git -c core.quotePath=false diff --name-only --diff-filter=U)
blob() { git ls-files -u -- "$f" | awk -v s="$1" '$3 == s { id = $2 } END { print (id != "" ? id : "none") }'; }
commits() { out=$(git log -p --format='  %h %s' "$base..$1" -- "$f"); printf '%s\n' "${out:-  none}"; }
echo "merge_base=$(git rev-parse --short "$base")"
echo "ours=$(git rev-parse --short HEAD) (HEAD, $(git branch --show-current))"
echo "theirs=$(git rev-parse --short MERGE_HEAD) ($(head -n 1 "$msg"))"
echo "conflicts=$(printf '%s\n' "$files" | grep -c .)"
printf '%s\n' "$files" | grep . | while IFS= read -r f; do
  printf '\nfile=%s\nstatus=%s\n' "$f" "$(git -c core.quotePath=false status --porcelain -- "$f" | cut -c1-2)"
  echo "blobs: base=$(blob 1) ours=$(blob 2) theirs=$(blob 3)"
  echo "ours_commits:"; commits HEAD
  echo "theirs_commits:"; commits MERGE_HEAD
done
resolved=$(awk '/^#? ?Conflicts:$/ { on = 1; next } on && /^#?\t/ { sub(/^#?\t/, ""); print; next } on { exit }' "$msg" |
  while IFS= read -r f; do printf '%s\n' "$files" | grep -qxF -- "$f" || echo "$f"; done)
echo
echo "resolved=$(printf '%s\n' "$resolved" | grep -c .)"
printf '%s\n' "$resolved" | grep . | sed 's/^/  /'
EOF
```
