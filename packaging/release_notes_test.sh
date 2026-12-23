#!/usr/bin/env bash
# Tests the optional introduction of release_notes.sh in a throwaway repository.
# Usage (from anywhere):
#
#     packaging/release_notes_test.sh
set -euo pipefail

script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/release_notes.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cd "$work"

# Independent of the user's git configuration (signing, hooks, default branch).
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

# expect <name> <tag> <expected notes>
expect() {
  local actual
  actual="$("$script" "$2")"
  if [[ "$actual" != "$3" ]]; then
    echo "FAIL: $1" >&2
    diff <(echo "$3") <(echo "$actual") >&2 || true
    exit 1
  fi
  echo "ok: $1"
}

git init -q
git commit -q --allow-empty -m 'feat: first'
git tag v0.1.0-rc.1
first="$(git rev-parse --short HEAD)"

mkdir -p docs/releases
printf '# Hello\n\nIntro text.\n' > docs/releases/v0.1.0.md
git add docs
git commit -q -m 'fix(app): second'
git tag v0.1.0
second="$(git rev-parse --short HEAD)"

git commit -q --allow-empty -m 'feat: third'
git tag v0.2.0
third="$(git rev-parse --short HEAD)"

expect "tag without a file" v0.1.0-rc.1 "First release.

### Features

- first ($first)"

expect "file comes before the changelog" v0.1.0 "# Hello

Intro text.


First release.

### Features

- first ($first)

### Fixes

- **app:** second ($second)"

expect "file of another tag is ignored" v0.2.0 "Changes since v0.1.0.

### Features

- third ($third)"

echo "uncommitted" > docs/releases/v0.2.0.md
expect "uncommitted file is ignored" v0.2.0 "Changes since v0.1.0.

### Features

- third ($third)"

echo "All tests passed."
