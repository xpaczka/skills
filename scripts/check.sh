#!/usr/bin/env bash
# Validate every skill (frontmatter, a "Use when" trigger clause in model-invoked descriptions, line budgets, a Markdown-only layout of root .md files plus agents/openai.yaml, openai.yaml fields, one README catalog row with the right link text and invocation, the structured-question row from .agents/authoring.md byte-identical in SKILL.md), catalog rows linking only existing skills, relative links inside skills resolving to files, whitespace rules, em-dash and cross-skill link bans, no "version" key in .claude-plugin/*.json, plugin manifest. Exits 1 on any failure.
set -euo pipefail
cd "$(dirname "$0")/.."

SKILL_MAX=120
FILE_MAX=150
errors=0

fail() { echo "✘ $*" >&2; errors=$((errors + 1)); }

# Reads one YAML scalar on stdin and prints it unquoted and without a trailing comment.
yaml_scalar() {
  awk '{
    q = substr($0, 1, 1)
    if (q == "\"" || q == "\047") { v = substr($0, 2); sub(q ".*", "", v) }
    else { v = $0; sub(/[[:space:]]*(#.*)?$/, "", v) }
    print v
  }'
}

# Prints the value of <key> from the YAML frontmatter of <file>, or nothing.
frontmatter_value() {
  awk -v key="$2" '
    NR == 1 { if ($0 != "---") exit; next }
    $0 == "---" { exit }
    index($0, key ":") == 1 { sub("^" key ":[[:space:]]*", ""); print; exit }
  ' "$1" | yaml_scalar
}

# Prints the value of <parent>.<key> from a YAML <file> with 2-space indentation, or nothing.
yaml_value() {
  awk -v parent="$2" -v key="$3" '
    /^[^[:space:]#]/ { inside = (index($0, parent ":") == 1); next }
    inside && index($0, "  " key ":") == 1 { sub("^  " key ":[[:space:]]*", ""); print; exit }
  ' "$1" | yaml_scalar
}

# Prints one line per README catalog row, "line<TAB>path<TAB>link text<TAB>invocation", for rows under "## Catalog".
catalog_rows() {
  awk -F'|' '
    /^## / { inside = ($0 == "## Catalog"); next }
    !inside || $0 !~ /^\| *\[/ { next }
    {
      link = $2; inv = $3
      gsub(/^ +| +$/, "", link); gsub(/^ +| +$/, "", inv)
      text = link; sub(/^\[/, "", text); sub(/\]\(.*$/, "", text)
      path = link; sub(/^[^(]*\(/, "", path); sub(/\).*$/, "", path)
      printf "%d\t%s\t%s\t%s\n", NR, path, text, inv
    }
  ' README.md
}

# Prints "file:line<TAB>target" for each relative inline link ](target) in the given Markdown files,
# skipping fenced code blocks and inline code spans. The target keeps any #anchor.
relative_links() {
  awk '
    FNR == 1 { fence = "" }
    {
      s = $0; sub(/^ +/, "", s)
      c = substr(s, 1, 1)
      if ((c == "`" || c == "~") && match(s, "^" (c == "`" ? "`" : "~") "+") && RLENGTH >= 3) {
        if (fence == "") { fence = c; flen = RLENGTH; next }
        if (c == fence && RLENGTH >= flen && substr(s, RLENGTH + 1) ~ /^[[:space:]]*$/) { fence = ""; next }
      }
      if (fence != "") next
      line = $0
      gsub(/`[^`]*`/, "", line)
      while (match(line, /\]\([^)[:space:]]+/)) {
        target = substr(line, RSTART + 2, RLENGTH - 2)
        line = substr(line, RSTART + RLENGTH)
        if (target !~ /^(https?:|mailto:|#)/) printf "%s:%d\t%s\n", FILENAME, FNR, target
      }
    }
  ' "$@"
}

shopt -s nullglob
catalog=$(catalog_rows)
# Every SKILL.md carries the structured-question capability row exactly as .agents/authoring.md states it.
question_row=$(grep -m1 '^| a structured question UI |' .agents/authoring.md || true)
[ -n "$question_row" ] || fail ".agents/authoring.md: missing the '| a structured question UI |' row in its capability table"
dirs=(skills/*/)
[ ${#dirs[@]} -eq 0 ] && echo "· no skills yet"

for dir in "${dirs[@]}"; do
  dir=${dir%/}
  name=$(basename "$dir")
  before=$errors
  skill="$dir/SKILL.md"

  if [ ! -f "$skill" ]; then
    fail "$dir: missing SKILL.md"
    continue
  fi

  [ "$(frontmatter_value "$skill" name)" = "$name" ] || fail "$skill: frontmatter name must be '$name'"
  [ -n "$(frontmatter_value "$skill" description)" ] || fail "$skill: frontmatter description is empty"
  # A model-invoked description carries its triggers (.agents/invocation.md); a user-invoked one is a human sentence.
  [ "$(frontmatter_value "$skill" disable-model-invocation)" = "true" ] \
    || frontmatter_value "$skill" description | grep -qF 'Use when' \
    || fail "$skill: a model-invoked description needs a 'Use when ...' trigger clause (.agents/invocation.md)"

  lines=$(($(wc -l < "$skill")))
  [ "$lines" -le "$SKILL_MAX" ] || fail "$skill: $lines lines (budget $SKILL_MAX)"
  [ -z "$question_row" ] || grep -qxF -- "$question_row" "$skill" \
    || fail "$skill: capability table needs the '| a structured question UI |' row exactly as in .agents/authoring.md"

  # Skills are Markdown-only: .md files at the root plus agents/openai.yaml. Files come from git (so ignored ones
  # such as .DS_Store pass); folders from disk, so an empty or ignored-only subfolder still fails.
  only="a skill folder holds only .md files at its root and agents/openai.yaml (skills are Markdown-only)"
  while IFS= read -r sub; do
    fail "$sub/: subfolder not allowed; $only"
  done < <(find "$dir" -mindepth 1 -type d ! -path "$dir/agents")
  while IFS= read -r file; do
    rel=${file#"$dir"/}
    case "$rel" in
      agents/openai.yaml) ;;
      agents/*) fail "$file: file not allowed; $only" ;;
      */*) ;; # its subfolder already failed above
      *.md) ;;
      *) fail "$file: file not allowed; $only" ;;
    esac
  done < <(git ls-files --cached --others --exclude-standard -- "$dir")
  while IFS= read -r file; do
    lines=$(($(wc -l < "$file")))
    [ "$lines" -le "$FILE_MAX" ] || fail "$file: $lines lines (budget $FILE_MAX)"
    rel=${file#"$dir"/}
    if [[ "$rel" == */* ]]; then
      fail "$file: .md files belong at the skill root, not in a subfolder"
    elif ! [[ "$rel" =~ ^[A-Z0-9-]+\.md$ ]]; then
      fail "$file: reference file names are UPPERCASE (e.g. PLAN.md, STATE-FORMAT.md)"
    fi
  done < <(find "$dir" -name '*.md' ! -path "$skill")

  openai="$dir/agents/openai.yaml"
  if [ ! -f "$openai" ]; then
    fail "$dir: missing agents/openai.yaml"
  else
    [ -n "$(yaml_value "$openai" interface display_name)" ] || fail "$openai: interface.display_name is empty"
    [ -n "$(yaml_value "$openai" interface short_description)" ] || fail "$openai: interface.short_description is empty"
    [ "$(frontmatter_value "$skill" disable-model-invocation)" = "true" ] && claude_user=yes || claude_user=no
    [ "$(yaml_value "$openai" policy allow_implicit_invocation)" = "false" ] && codex_user=yes || codex_user=no
    [ "$claude_user" = "$codex_user" ] \
      || fail "$openai: user-invoked in Claude Code: $claude_user, in Codex: $codex_user (set disable-model-invocation: true and policy.allow_implicit_invocation: false together)"
  fi

  # Exactly one README catalog row, its link text the name with non-breaking hyphens, its invocation matching the frontmatter.
  rows=$(printf '%s\n' "$catalog" | awk -F'\t' -v p="$skill" '$2 == p')
  count=$(printf '%s' "$rows" | grep -c . || true)
  if [ "$count" -ne 1 ]; then
    fail "README.md: $count catalog rows link $skill (need exactly 1)"
  else
    IFS=$'\t' read -r row_line _ row_text row_inv <<< "$rows"
    want_text=$(printf '%s' "$name" | sed 's/-/\&#8209;/g')
    [ "$(frontmatter_value "$skill" disable-model-invocation)" = "true" ] && want_inv=User || want_inv=Model
    [ "$row_text" = "$want_text" ] || fail "README.md:$row_line: link text must be '$want_text' (each '-' as '&#8209;')"
    [ "$row_inv" = "$want_inv" ] || fail "README.md:$row_line: invocation must be '$want_inv' for $name"
  fi

  [ "$errors" -eq "$before" ] && echo "✔ $name"
done

# Every catalog row links an existing skill.
while IFS=$'\t' read -r row_line row_path _ _; do
  [ -n "$row_line" ] || continue
  [[ "$row_path" =~ ^skills/[^/]+/SKILL\.md$ ]] && [ -f "$row_path" ] \
    || fail "README.md:$row_line: catalog row links '$row_path', which is not an existing skills/<name>/SKILL.md"
done <<< "$catalog"

# Relative links inside skills resolve to a file, relative to the linking file and without any #anchor.
md_files=()
while IFS= read -r file; do md_files+=("$file"); done < <(find skills -name '*.md' | sort)
if [ ${#md_files[@]} -gt 0 ]; then
  while IFS=$'\t' read -r where target; do
    file=${where%:*}
    path=${target%%#*}
    [ -e "$(dirname "$file")/$path" ] || fail "$where: broken link '$target'"
  done < <(relative_links "${md_files[@]}")
fi

# Whitespace rules from .editorconfig, checked without extra tools.
while IFS= read -r file; do
  [ -f "$file" ] || continue
  grep -q $'\r' "$file" && fail "$file: CRLF line endings (use LF)"
  [ -s "$file" ] && [ -n "$(tail -c 1 "$file")" ] && fail "$file: missing final newline"
  line=$(grep -n $'^\t' "$file" | head -1 | cut -d: -f1 || true)
  [ -z "$line" ] || fail "$file:$line: tab indentation (use 2 spaces)"
  case "$file" in *.md) continue ;; esac
  line=$(grep -nE '[[:blank:]]+$' "$file" | head -1 | cut -d: -f1 || true)
  [ -z "$line" ] || fail "$file:$line: trailing whitespace"
done < <(git ls-files --cached --others --exclude-standard)

# Content bans over tracked and untracked files. The em-dash is matched by bytes so this script holds none.
while IFS= read -r hit; do
  fail "$hit: em-dash (rewrite with a comma, colon, period or parentheses)"
done < <(git grep -nI --untracked $'\xe2\x80\x94' | cut -d: -f1,2 || true)
while IFS= read -r hit; do
  fail "$hit: links must stay inside the skill's folder (found '](../')"
done < <(git grep -nI --untracked -F '](../' -- skills/ | cut -d: -f1,2 || true)

# A pinned version freezes plugin installs: without one, Claude Code versions the plugin by commit SHA.
while IFS= read -r hit; do
  fail "$hit: no \"version\" in plugin manifests (installs track the commit SHA)"
done < <(grep -Hn '"version"' .claude-plugin/*.json | cut -d: -f1,2 || true)

if command -v claude > /dev/null; then
  claude plugin validate . || fail "claude plugin validate"
else
  echo "· claude CLI not found; skipped plugin validation"
fi

[ "$errors" -eq 0 ] || { echo "$errors problem(s)" >&2; exit 1; }
