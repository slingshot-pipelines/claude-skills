#!/usr/bin/env bash
# Consistency checks for the skills marketplace that `claude plugin validate`
# does not cover. Requires: bash, jq.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

MARKETPLACE=.claude-plugin/marketplace.json
errors=0

fail() {
  echo "::error::$*"
  errors=$((errors + 1))
}

[[ -f "$MARKETPLACE" ]] || { echo "::error::Missing $MARKETPLACE"; exit 1; }
jq -e . "$MARKETPLACE" >/dev/null || { echo "::error::$MARKETPLACE is not valid JSON"; exit 1; }

# Plugin names must be unique within the marketplace.
dupes=$(jq -r '[.plugins[].name] | group_by(.) | map(select(length > 1) | .[0]) | .[]' "$MARKETPLACE")
for name in $dupes; do fail "Duplicate plugin name in marketplace: $name"; done

# Every listed plugin must exist and agree with its own plugin.json.
listed_dirs=()
while IFS=$'\t' read -r name source version; do
  dir="${source#./}"
  listed_dirs+=("$dir")

  if [[ ! -d "$dir" ]]; then
    fail "Plugin '$name': source directory '$source' does not exist"
    continue
  fi

  manifest="$dir/.claude-plugin/plugin.json"
  if [[ ! -f "$manifest" ]]; then
    fail "Plugin '$name': missing $manifest"
    continue
  fi
  jq -e . "$manifest" >/dev/null || { fail "$manifest is not valid JSON"; continue; }

  manifest_name=$(jq -r '.name // ""' "$manifest")
  [[ "$manifest_name" == "$name" ]] \
    || fail "Plugin '$name': plugin.json name is '$manifest_name'"

  manifest_version=$(jq -r '.version // ""' "$manifest")
  if [[ -n "$version" && -n "$manifest_version" && "$version" != "$manifest_version" ]]; then
    fail "Plugin '$name': marketplace version '$version' != plugin.json version '$manifest_version'"
  fi
done < <(jq -r '.plugins[] | [.name, (.source | if type == "string" then . else "" end), (.version // "")] | @tsv' "$MARKETPLACE")

# Every plugin directory must be listed in the marketplace.
for dir in plugins/*/; do
  dir="${dir%/}"
  [[ -d "$dir" ]] || continue
  found=0
  for listed in "${listed_dirs[@]:-}"; do
    [[ "$listed" == "$dir" ]] && found=1
  done
  [[ $found -eq 1 ]] || fail "Plugin directory '$dir' is not listed in $MARKETPLACE"
done

# Every skill needs SKILL.md frontmatter with a name matching its directory.
frontmatter_field() {
  awk -v key="$2" '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---"  { exit }
    NR > 1 && index($0, key ":") == 1 { sub("^" key ":[ \t]*", ""); print; exit }
  ' "$1"
}

for skill_dir in plugins/*/skills/*/; do
  skill_dir="${skill_dir%/}"
  [[ -d "$skill_dir" ]] || continue
  file="$skill_dir/SKILL.md"
  if [[ ! -f "$file" ]]; then
    fail "$skill_dir: missing SKILL.md"
    continue
  fi

  name=$(frontmatter_field "$file" name)
  description=$(frontmatter_field "$file" description)
  [[ "$name" == "$(basename "$skill_dir")" ]] \
    || fail "$file: frontmatter name '$name' must match directory '$(basename "$skill_dir")'"
  [[ -n "$description" ]] || fail "$file: missing frontmatter description"
done

if [[ $errors -gt 0 ]]; then
  echo "Marketplace check failed with $errors error(s)"
  exit 1
fi
echo "Marketplace check passed"
