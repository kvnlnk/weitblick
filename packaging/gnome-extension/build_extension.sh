#!/usr/bin/env bash
# Packages the optional GNOME Shell extension as a zip for `gnome-extensions install`.
#
# Usage (from anywhere):
#
#     packaging/gnome-extension/build_extension.sh <output-dir>
#
# Writes <output-dir>/fullscreen@de.weitblick.shell-extension.zip, the same name that
# `gnome-extensions pack` uses. This script needs no GNOME Shell, only zip and python3.
# The zip is the same for every architecture. The same sources and zip version give the
# same bytes, whatever the file times, permissions or time zone of the checkout.
set -euo pipefail

readonly UUID="fullscreen@de.weitblick"
# Everything the zip contains, at its root. Add new extension files here.
readonly FILES=(extension.js metadata.json)

die() {
  echo "error: $*" >&2
  exit 1
}

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <output-dir>" >&2
  exit 2
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source_dir="$script_dir/$UUID"
mkdir -p "$1"
output="$(cd "$1" && pwd)/$UUID.shell-extension.zip"

# An unlisted file would silently be missing from the release, so stop instead.
expected="$(printf '%s\n' "${FILES[@]}" | LC_ALL=C sort)"
actual="$(cd "$source_dir" && find . -mindepth 1 -printf '%P\n' | LC_ALL=C sort)"
[[ "$actual" == "$expected" ]] \
  || die "unexpected contents of $source_dir: got [${actual//$'\n'/, }], expected [${expected//$'\n'/, }]"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export TZ=UTC
for file in "${FILES[@]}"; do
  install -m 644 "$source_dir/$file" "$work/$file"
  touch -d '1980-01-01 00:00:00' "$work/$file"
done
(cd "$work" && zip -q -X extension.zip "${FILES[@]}")

# Checks the finished zip, not the sources: exact entries, intact data and matching UUID.
python3 -I - "$work/extension.zip" "$UUID" "${FILES[@]}" <<'PY' || die "the extension zip is invalid"
import json
import sys
import zipfile

path, uuid, *files = sys.argv[1:]
with zipfile.ZipFile(path) as archive:
    names = archive.namelist()
    if sorted(names) != sorted(files):
        sys.exit(f"entries are {names}, expected {files}")
    if (broken := archive.testzip()) is not None:
        sys.exit(f"{broken} is corrupt")
    for name in files:
        if not archive.read(name).strip():
            sys.exit(f"{name} is empty")
    try:
        metadata = json.loads(archive.read("metadata.json"))
    except ValueError as error:
        sys.exit(f"metadata.json is not valid JSON: {error}")
if not isinstance(metadata, dict):
    sys.exit("metadata.json is not a JSON object")
if metadata.get("uuid") != uuid:
    sys.exit(f"metadata.json has uuid {metadata.get('uuid')!r}, expected {uuid!r}")
for key in ("name", "description", "shell-version"):
    if not metadata.get(key):
        sys.exit(f"metadata.json has no {key}")
PY

# Only a valid zip reaches the output directory, and it replaces an older one.
mv -f "$work/extension.zip" "$output"
echo "Built $output"
