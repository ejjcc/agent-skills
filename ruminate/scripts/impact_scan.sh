#!/usr/bin/env bash
# Impact scanner: find all files referencing a keyword across skills, rules, and CLAUDE.md
# Follows symlinks inside skills/ and rules/ so linked skill repositories are scanned.
# Usage: impact_scan.sh <skill-name> [keyword ...]
# If no keywords given, uses the skill name as keyword.

set -euo pipefail

CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
CLAUDE_DIR="${CLAUDE_DIR%/}"
SKILLS_DIR="$CLAUDE_DIR/skills"
RULES_DIR="$CLAUDE_DIR/rules"
CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"

if [[ $# -lt 1 ]]; then
  echo '{"error": "Usage: impact_scan.sh <skill-name> [keyword ...]"}' >&2
  exit 1
fi

SKILL_NAME="$1"
shift

# Build keyword list: explicit args, or fall back to skill name
if [[ $# -gt 0 ]]; then
  KEYWORDS=("$@")
else
  KEYWORDS=("$SKILL_NAME")
fi

echo "{"
echo "  \"skill\": $(printf '%s' "$SKILL_NAME" | jq -Rs .),"
echo "  \"keywords\": $(printf '%s\n' "${KEYWORDS[@]}" | jq -R . | jq -s .),"
echo "  \"matches\": ["

first_match=true

emit_file_matches() {
  local file="$1"
  local keyword="$2"
  local lines line lineno content

  lines=$(grep -nI -- "$keyword" "$file" 2>/dev/null || true)
  [[ -z "$lines" ]] && return 0

  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    lineno="${line%%:*}"
    content="${line#*:}"
    $first_match || echo ","
    first_match=false
    printf '    {"file": %s, "line": %s, "keyword": %s, "content": %s}' \
      "$(printf '%s' "$file" | jq -Rs .)" \
      "$lineno" \
      "$(printf '%s' "$keyword" | jq -Rs .)" \
      "$(printf '%s' "$content" | jq -Rs .)"
  done <<< "$lines"
}

for keyword in "${KEYWORDS[@]}"; do
  # Search skills/ following symlinks (exclude VCS, trash, dependencies, and target skill itself)
  if [[ -d "$SKILLS_DIR" ]]; then
    while IFS= read -r file; do
      [[ -z "$file" ]] && continue
      if [[ "$file" == *"/skills/$SKILL_NAME/"* ]]; then
        continue
      fi
      emit_file_matches "$file" "$keyword"
    done < <(
      find -L "$SKILLS_DIR" \
        \( -name '.git' -o -name '.trash' -o -name 'node_modules' -o -path "$SKILLS_DIR/$SKILL_NAME" \) -prune \
        -o -type f -exec grep -lI -- "$keyword" {} + 2>/dev/null || true
    )
  fi

  # Search rules/ following symlinks
  if [[ -d "$RULES_DIR" ]]; then
    while IFS= read -r file; do
      [[ -z "$file" ]] && continue
      emit_file_matches "$file" "$keyword"
    done < <(
      find -L "$RULES_DIR" \
        \( -name '.git' -o -name '.trash' -o -name 'node_modules' \) -prune \
        -o -type f -exec grep -lI -- "$keyword" {} + 2>/dev/null || true
    )
  fi

  # Search CLAUDE.md
  if [[ -f "$CLAUDE_MD" ]]; then
    emit_file_matches "$CLAUDE_MD" "$keyword"
  fi
done

echo ""
echo "  ]"
echo "}"
