#!/usr/bin/env bash
# Validate every skill (frontmatter, a "Use when" trigger clause in model-invoked descriptions, line budgets, a Markdown-only layout of UPPERCASE root .md files, one README skill item with the name as link text and a `/name` command exactly when user-invoked, the structured-question row from .agents/authoring.md byte-identical in SKILL.md, no $1-style positional parameters in SKILL.md), README skill items linking only existing skills, relative links inside skills resolving to a file inside the same skill's folder, the repo-key lines (key=... and [ -n "$key" ]) and lessons' config parsing (val(), loc=..., the fd=/md= default dirs) byte-identical in ship-it's and lessons' SKILL.md, whitespace rules, the em-dash ban, no "version" key in .claude-plugin/*.json, plugin manifest. Exits 1 on any failure.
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

# Prints one line per README skill item, "line<TAB>path<TAB>link text<TAB>rest of the line", for "- [name](path) ..." items under "## Skills".
skill_items() {
  awk '
    /^## / { inside = ($0 == "## Skills"); next }
    !inside || $0 !~ /^- \[[^]]*\]\([^)]*\)/ { next }
    {
      match($0, /^- \[[^]]*\]\([^)]*\)/)
      link = substr($0, 3, RLENGTH - 2); rest = substr($0, RLENGTH + 1)
      text = link; sub(/^\[/, "", text); sub(/\]\(.*$/, "", text)
      path = link; sub(/^[^(]*\(/, "", path); sub(/\)$/, "", path)
      printf "%d\t%s\t%s\t%s\n", NR, path, text, rest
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

# Prints <path> with "." and ".." segments resolved by text alone; a path that climbs above its start begins with "..".
normalize_path() {
  local rest="$1/" out="" seg
  while [ -n "$rest" ]; do
    seg=${rest%%/*}; rest=${rest#*/}
    case "$seg" in
      "" | .) ;;
      ..) case "$out" in "" | .. | */..) out=${out:+$out/}.. ;; */*) out=${out%/*} ;; *) out="" ;; esac ;;
      *) out=${out:+$out/}$seg ;;
    esac
  done
  printf '%s\n' "$out"
}

shopt -s nullglob
skill_list=$(skill_items)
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
  # The harness substitutes $1, $2 ... in SKILL.md with the skill's arguments, so shell blocks there must not use them.
  while IFS=: read -r pos_line _; do
    fail "$skill:$pos_line: positional parameter (\$1, \${2} ...); harnesses replace these with the skill's arguments, so use named variables"
  done < <(grep -nE '\$\{?[0-9]' "$skill" || true)
  [ -z "$question_row" ] || grep -qxF -- "$question_row" "$skill" \
    || fail "$skill: capability table needs the '| a structured question UI |' row exactly as in .agents/authoring.md"

  # Skills are Markdown-only: UPPERCASE .md files at the root, nothing else. Folders come from disk, so an empty or
  # ignored-only subfolder fails (and covers every file inside it); root files from git, so ignored ones such as
  # .DS_Store pass. The ":(glob)" pathspec keeps "*" from crossing "/".
  only="a skill folder holds only .md files at its root (skills are Markdown-only)"
  while IFS= read -r sub; do
    fail "$sub/: subfolder not allowed; $only"
  done < <(find "$dir" -mindepth 1 -type d)
  while IFS= read -r file; do
    [ -f "$file" ] || continue
    case "$file" in
      "$skill") ;; # budgeted above
      *.md)
        lines=$(($(wc -l < "$file")))
        [ "$lines" -le "$FILE_MAX" ] || fail "$file: $lines lines (budget $FILE_MAX)"
        [[ "${file#"$dir"/}" =~ ^[A-Z0-9-]+\.md$ ]] \
          || fail "$file: reference file names are UPPERCASE (e.g. PLAN.md, STATE-FORMAT.md)"
        ;;
      *) fail "$file: file not allowed; $only" ;;
    esac
  done < <(git ls-files --cached --others --exclude-standard -- ":(glob)$dir/*")

  # Exactly one README skill item, its link text the name, with a `/name` command exactly when user-invoked.
  rows=$(printf '%s\n' "$skill_list" | awk -F'\t' -v p="$skill" '$2 == p')
  count=$(printf '%s' "$rows" | grep -c . || true)
  if [ "$count" -ne 1 ]; then
    fail "README.md: $count items under '## Skills' link $skill (need exactly 1)"
  else
    IFS=$'\t' read -r row_line _ row_text row_rest <<< "$rows"
    [ "$row_text" = "$name" ] || fail "README.md:$row_line: link text must be '$name'"
    if [ "$(frontmatter_value "$skill" disable-model-invocation)" = "true" ]; then
      [[ "$row_rest" == *"\`/$name\`"* ]] || fail "README.md:$row_line: user-invoked $name needs its command \`/$name\` in the item"
    else
      [[ "$row_rest" != *"\`/"* ]] || fail "README.md:$row_line: model-invoked $name gets no \`/command\` in the item"
    fi
  fi

  [ "$errors" -eq "$before" ] && echo "✔ $name"
done

# Every README skill item links an existing skill.
while IFS=$'\t' read -r row_line row_path _ _; do
  [ -n "$row_line" ] || continue
  [[ "$row_path" =~ ^skills/[^/]+/SKILL\.md$ ]] && [ -f "$row_path" ] \
    || fail "README.md:$row_line: skill item links '$row_path', which is not an existing skills/<name>/SKILL.md"
done <<< "$skill_list"

# Relative links inside skills stay in the linking skill's folder (npx copies each folder on its own) and resolve to
# a file, relative to the linking file and without any #anchor.
md_files=()
while IFS= read -r file; do md_files+=("$file"); done < <(find skills -name '*.md' | sort)
if [ ${#md_files[@]} -gt 0 ]; then
  while IFS=$'\t' read -r where target; do
    file=${where%:*}
    path=${target%%#*}
    own=${file#skills/}; own=skills/${own%%/*}
    case "$path" in
      /*) resolved=/ ;;
      *) resolved=$(normalize_path "$(dirname "$file")/$path") ;;
    esac
    case "$resolved/" in
      "$own"/*) [ -e "$resolved" ] || fail "$where: broken link '$target'" ;;
      *) fail "$where: link '$target' leaves the skill's folder" ;;
    esac
  done < <(relative_links "${md_files[@]}")
fi

# ship-it and lessons derive the repo key with the same lines, so one repo's state and lessons share a key, and ship-it's
# Locate parses lessons' config (val(), location, default dirs) with lessons' own code, so lesson_excludes follows it.
# grep -o takes only the shared part where ship-it's line carries more.
shared_re='^(key=.*|\[ -n "\$key" \].*|loc=.*|fd=\$\{fd:-[^}]*\}; md=\$\{md:-[^}]*\})|val\(\) \{.*\}'
want=$(grep -oE "$shared_re" skills/ship-it/SKILL.md 2> /dev/null || true)
if [ "$(printf '%s' "$want" | grep -c .)" -ne 6 ]; then
  fail "skills/ship-it/SKILL.md: Locate state needs the 3 repo-key lines and lessons' val(), loc= and fd=/md= defaults lines"
elif [ "$(grep -oE "$shared_re" skills/lessons/SKILL.md 2> /dev/null || true)" != "$want" ]; then
  fail "skills/lessons/SKILL.md: repo-key and config lines (key=, [ -n \"\$key\" ], val(), loc=, fd=/md= defaults) must be byte-identical to skills/ship-it/SKILL.md's"
fi

# Whitespace rules (LF, 2-space indent, final newline, no trailing whitespace outside Markdown), checked without extra tools.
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
