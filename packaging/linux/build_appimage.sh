#!/usr/bin/env bash
# Packages the Flutter Linux release bundle of Weitblick as an AppImage for the
# architecture of this host (x86_64 or aarch64; Flutter cannot cross-compile here).
#
# Usage (from anywhere):
#
#     packaging/linux/build_appimage.sh <flutter-bundle-dir> <output.AppImage>
#
# Example, from the repository root:
#
#     (cd apps/desktop && flutter build linux --release)
#     packaging/linux/build_appimage.sh \
#       apps/desktop/build/linux/x64/release/bundle build/Weitblick-x86_64.AppImage
#
# The script runs the same way locally and in .github/workflows/release.yml. It downloads
# pinned releases of appimagetool and the AppImage type 2 runtime, verifies their SHA-256
# and caches them in $WEITBLICK_APPIMAGE_CACHE (default: ~/.cache/weitblick-appimage).
# appimagetool is run extracted, so the build host needs no FUSE.
#
# What goes into the AppImage: only the Flutter bundle (the `weitblick` binary, its lib/ with
# libflutter_linux_gtk.so, libapp.so and the plugin libraries, and data/ with the assets and
# ICU data), the .desktop entry and the icons. System libraries are NOT bundled; the host
# must provide them, as every desktop distribution with GTK does:
#
#   - GTK 3 and its stack (libgtk-3.so.0, libgdk-3.so.0, GLib/GIO, Pango, Cairo, HarfBuzz,
#     GdkPixbuf, libepoxy, X11 libraries), libstdc++ and glibc
#   - for the tray icon: a StatusNotifierItem host on the session bus. tray_manager (via
#     nativeapi's libcnativeapi.so) speaks the StatusNotifierItem D-Bus protocol itself
#     through GIO, so libayatana-appindicator3 is NOT needed. KDE Plasma, Xfce, Cinnamon
#     and others ship a host; on GNOME the "AppIndicator and KStatusNotifierItem Support"
#     extension must be enabled (preinstalled and on by default on Ubuntu)
#   - FUSE to mount the AppImage: the static type 2 runtime needs `fusermount3` or
#     `fusermount` (package fuse3, preinstalled on Ubuntu 24.04), no libfuse2. Without FUSE,
#     run it with --appimage-extract-and-run.
#
# The script warns if the bundle needs a library that this build host cannot resolve.
set -euo pipefail

# Pinned tools. Update version, URL and SHA-256 together.
readonly APPIMAGETOOL_VERSION="1.9.1"
readonly RUNTIME_VERSION="20251108"
arch="$(uname -m)"
readonly arch
case "$arch" in
  x86_64)
    readonly APPIMAGETOOL_SHA256="ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0"
    readonly RUNTIME_SHA256="2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d"
    ;;
  aarch64)
    readonly APPIMAGETOOL_SHA256="f0837e7448a0c1e4e650a93bb3e85802546e60654ef287576f46c71c126a9158"
    readonly RUNTIME_SHA256="00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444"
    ;;
  *)
    echo "error: only x86_64 and aarch64 hosts are supported (got $arch)" >&2
    exit 1
    ;;
esac
readonly APPIMAGETOOL_URL="https://github.com/AppImage/appimagetool/releases/download/${APPIMAGETOOL_VERSION}/appimagetool-${arch}.AppImage"
readonly RUNTIME_URL="https://github.com/AppImage/type2-runtime/releases/download/${RUNTIME_VERSION}/runtime-${arch}"

readonly APP_ID="de.weitblick.weitblick"
readonly BINARY="weitblick"
readonly ICON_SIZES=(16 24 32 48 64 128 256 512)

die() {
  echo "error: $*" >&2
  exit 1
}

if [[ $# -ne 2 ]]; then
  echo "usage: $0 <flutter-bundle-dir> <output.AppImage>" >&2
  exit 2
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/../.." && pwd)"
icon_dir="$repo_root/assets/icons/app/linux"

bundle="$(cd "$1" && pwd)" || die "bundle dir not found: $1"
output="$2"
mkdir -p "$(dirname "$output")"
output="$(cd "$(dirname "$output")" && pwd)/$(basename "$output")"

[[ -x "$bundle/$BINARY" ]] || die "$bundle/$BINARY is missing; run 'flutter build linux --release'"
[[ -d "$bundle/lib" && -d "$bundle/data" ]] || die "$bundle has no lib/ or data/"
for size in "${ICON_SIZES[@]}"; do
  [[ -f "$icon_dir/weitblick-$size.png" ]] || die "icon missing: $icon_dir/weitblick-$size.png"
done

# Downloads $2 to $1 unless a copy with the expected SHA-256 ($3) is already cached.
fetch_verified() {
  local dest="$1" url="$2" sha="$3"
  if [[ -f "$dest" ]] && echo "$sha  $dest" | sha256sum --check --status; then
    return
  fi
  echo "Downloading $url"
  curl --fail --silent --show-error --location --retry 3 --output "$dest.part" "$url"
  echo "$sha  $dest.part" | sha256sum --check --quiet \
    || die "SHA-256 mismatch for $url"
  mv "$dest.part" "$dest"
}

cache="${WEITBLICK_APPIMAGE_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/weitblick-appimage}"
cache="$(mkdir -p "$cache" && cd "$cache" && pwd)"  # absolute: the build below runs in $work
appimagetool="$cache/appimagetool-$APPIMAGETOOL_VERSION-$arch.AppImage"
runtime="$cache/runtime-$RUNTIME_VERSION-$arch"
fetch_verified "$appimagetool" "$APPIMAGETOOL_URL" "$APPIMAGETOOL_SHA256"
fetch_verified "$runtime" "$RUNTIME_URL" "$RUNTIME_SHA256"
chmod +x "$appimagetool"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# appimagetool is an AppImage itself; run it extracted so the build host needs no FUSE.
(cd "$work" && "$appimagetool" --appimage-extract >/dev/null)
tool="$work/squashfs-root/AppRun"

# AppDir layout:
#   AppRun, <app id>.desktop, <app id>.png, .DirIcon      what the AppImage spec requires
#   usr/lib/weitblick/                                    the Flutter bundle, unchanged
#   usr/share/applications/, usr/share/icons/hicolor/     for desktop integration tools
appdir="$work/Weitblick.AppDir"
mkdir -p "$appdir/usr/lib" "$appdir/usr/share/applications"
cp -a "$bundle" "$appdir/usr/lib/weitblick"
install -m 0755 "$script_dir/AppRun" "$appdir/AppRun"
install -m 0644 "$script_dir/$APP_ID.desktop" "$appdir/$APP_ID.desktop"
install -m 0644 "$script_dir/$APP_ID.desktop" "$appdir/usr/share/applications/$APP_ID.desktop"
for size in "${ICON_SIZES[@]}"; do
  install -D -m 0644 "$icon_dir/weitblick-$size.png" \
    "$appdir/usr/share/icons/hicolor/${size}x${size}/apps/$APP_ID.png"
done
install -m 0644 "$icon_dir/weitblick-256.png" "$appdir/$APP_ID.png"
ln -s "$APP_ID.png" "$appdir/.DirIcon"

# Libraries the bundle links against that this host cannot resolve: the target host would
# have to provide them, so they are worth a look.
# Libraries shipped in the bundle's lib/ are skipped: the binary finds them via its RUNPATH.
missing="$(find "$appdir/usr/lib/weitblick" -type f \( -name "$BINARY" -o -name '*.so*' \) \
  -exec ldd {} + 2>/dev/null | awk '/not found/ {print $1}' | sort -u \
  | while read -r lib; do [[ -e "$bundle/lib/$lib" ]] || echo "$lib"; done)"
if [[ -n "$missing" ]]; then
  echo "warning: libraries not found on this host (expected on the target system):" >&2
  echo "$missing" | sed 's/^/  /' >&2
fi

rm -f "$output"
ARCH="$arch" "$tool" --no-appstream --runtime-file "$runtime" "$appdir" "$output"
chmod +x "$output"
echo "Built $output"
