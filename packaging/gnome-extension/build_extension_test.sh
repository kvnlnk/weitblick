#!/usr/bin/env bash
# Tests build_extension.sh on copies of this directory. Usage (from anywhere):
#
#     packaging/gnome-extension/build_extension_test.sh
set -euo pipefail

readonly UUID="fullscreen@de.weitblick"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

# Copies the script and the extension to $work/<name>, so a test can break the copy.
fixture() {
  mkdir "$work/$1"
  cp "$script_dir/build_extension.sh" "$work/$1/"
  cp -R "$script_dir/$UUID" "$work/$1/"
}

# expect_failure <fixture> <text in the error>: must fail and leave no zip behind.
expect_failure() {
  local log="$work/$1.log"
  if "$work/$1/build_extension.sh" "$work/$1/dist" > "$log" 2>&1; then
    fail "$1: the build succeeded"
  fi
  grep -qF -- "$2" "$log" || fail "$1: '$2' is not in: $(cat "$log")"
  [[ ! -e "$work/$1/dist/$UUID.shell-extension.zip" ]] || fail "$1: left a zip behind"
  echo "ok: $1"
}

fixture valid
zip="$work/valid/dist/$UUID.shell-extension.zip"
"$work/valid/build_extension.sh" "$work/valid/dist" > /dev/null
[[ "$(unzip -Z1 "$zip" | LC_ALL=C sort)" == $'extension.js\nmetadata.json' ]] \
  || fail "valid: wrong entries: $(unzip -Z1 "$zip")"
for file in extension.js metadata.json; do
  unzip -p "$zip" "$file" | cmp - "$script_dir/$UUID/$file" || fail "valid: $file differs"
done
echo "ok: valid"

# Other file times, permissions and time zone, on top of a stale zip: same bytes.
before="$(sha256sum < "$zip")"
touch "$work/valid/$UUID"/*
chmod 600 "$work/valid/$UUID"/*
echo stale > "$zip"
(cd "$work/valid" && TZ=Asia/Tokyo ./build_extension.sh dist > /dev/null)
[[ "$(sha256sum < "$zip")" == "$before" ]] || fail "reproducible: the zip changed"
echo "ok: reproducible"

fixture wrong-uuid
sed -i 's/"uuid": "[^"]*"/"uuid": "other@de.weitblick"/' "$work/wrong-uuid/$UUID/metadata.json"
expect_failure wrong-uuid "has uuid 'other@de.weitblick'"

fixture invalid-json
echo '{' > "$work/invalid-json/$UUID/metadata.json"
expect_failure invalid-json "not valid JSON"

fixture missing-file
rm "$work/missing-file/$UUID/extension.js"
expect_failure missing-file "unexpected contents"

fixture unlisted-file
touch "$work/unlisted-file/$UUID/prefs.js"
expect_failure unlisted-file "prefs.js"

fixture empty-file
: > "$work/empty-file/$UUID/extension.js"
expect_failure empty-file "extension.js is empty"

echo "All tests passed."
