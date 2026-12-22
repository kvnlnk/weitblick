#!/usr/bin/env bash
# Prints Markdown release notes for a tag from the Conventional Commits since the previous
# `v*` tag (or since the first commit if there is none). Merge commits are skipped.
#
# Usage (inside the repository; the tag of a stable release has no "-" suffix):
#
#     packaging/release_notes.sh <tag-or-ref>
#
# Groups: "Features" (feat), "Fixes" (fix), "Other changes" (everything else).
# A breaking change (`feat!:` or `fix(scope)!:`) is marked as such.
#
# If the tagged commit contains docs/releases/<tag>.md, its text comes first, followed by
# the generated changelog. The file is optional.
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <tag-or-ref>" >&2
  exit 2
fi

ref="$1"
git rev-parse --verify --quiet "$ref^{commit}" >/dev/null || {
  echo "error: unknown ref: $ref" >&2
  exit 1
}

# The newest v* tag reachable from the parent of $ref, so that $ref itself never counts.
# A stable release (no "-" suffix) skips pre-release tags, so the notes of v0.1.0 cover
# everything since the previous stable release, not just the changes since v0.1.0-rc.2.
exclude=()
if [[ "$ref" == v* && "$ref" != *-* ]]; then
  exclude=(--exclude 'v*-*')
fi
previous="$(git describe --tags --abbrev=0 --match 'v*' ${exclude[@]+"${exclude[@]}"} "$ref^" \
  2>/dev/null || true)"
if [[ -n "$previous" ]]; then
  range="$previous..$ref"
else
  range="$ref"
fi

features=()
fixes=()
others=()
pattern='^([a-z]+)(\(([^)]+)\))?(!)?: (.+)$'
while IFS=$'\t' read -r hash subject; do
  [[ -n "$hash" ]] || continue
  if [[ "$subject" =~ $pattern ]]; then
    type="${BASH_REMATCH[1]}"
    scope="${BASH_REMATCH[3]}"
    breaking="${BASH_REMATCH[4]}"
    text="${BASH_REMATCH[5]}"
  else
    type="other"
    scope=""
    breaking=""
    text="$subject"
  fi
  line="- "
  [[ -n "$breaking" ]] && line+="**Breaking:** "
  [[ -n "$scope" ]] && line+="**$scope:** "
  line+="$text ($hash)"
  case "$type" in
    feat) features+=("$line") ;;
    fix) fixes+=("$line") ;;
    *) others+=("$line") ;;
  esac
done < <(git log --no-merges --format='%h%x09%s' "$range")

# Prints a section if it has entries: print_section <title> <lines...>
print_section() {
  local title="$1"
  shift
  [[ $# -gt 0 ]] || return 0
  printf '### %s\n\n' "$title"
  printf '%s\n' "$@"
  printf '\n'
}

# Read from the commit, not the working tree, so the notes always match the tag.
intro="$ref:docs/releases/$ref.md"
if git cat-file -e "$intro" 2>/dev/null; then
  git cat-file blob "$intro"
  printf '\n\n'
fi

if [[ -n "$previous" ]]; then
  printf 'Changes since %s.\n\n' "$previous"
else
  printf 'First release.\n\n'
fi
if [[ ${#features[@]} -eq 0 && ${#fixes[@]} -eq 0 && ${#others[@]} -eq 0 ]]; then
  printf 'No changes.\n'
  exit 0
fi
print_section "Features" ${features[@]+"${features[@]}"}
print_section "Fixes" ${fixes[@]+"${fixes[@]}"}
print_section "Other changes" ${others[@]+"${others[@]}"}
