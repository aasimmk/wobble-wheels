#!/usr/bin/env bash
# Render the app icons from the master artwork, assets/icon/icon.svg:
#
#   packaging/windows/icon.ico         16-256 px, for WobbleWheels.exe and the installer
#   packaging/linux/wobble-wheels.png  256 px, for the AppImage and the Linux .desktop entry
#
# The project icon (window, macOS and Linux exports) uses the SVG directly.
# Needs rsvg-convert and ImageMagick: brew install librsvg imagemagick
set -euo pipefail

cd "$(dirname "$0")/.."

SVG="assets/icon/icon.svg"
ICO="packaging/windows/icon.ico"
PNG="packaging/linux/wobble-wheels.png"

for tool in rsvg-convert magick; do
	command -v "$tool" >/dev/null 2>&1 || { echo "make_icons.sh: $tool not found (brew install librsvg imagemagick)" >&2; exit 1; }
done

work="$(mktemp -d "${TMPDIR:-/tmp}/wobblewheels-icons.XXXXXX")"
trap 'rm -rf "$work"' EXIT

sizes=(16 24 32 48 64 128 256)
pngs=()
for s in "${sizes[@]}"; do
	rsvg-convert -w "$s" -h "$s" "$SVG" -o "$work/$s.png"
	pngs+=("$work/$s.png")
done

mkdir -p "$(dirname "$ICO")"
magick "${pngs[@]}" "$ICO"
echo "Wrote $ICO"

mkdir -p "$(dirname "$PNG")"
rsvg-convert -w 256 -h 256 "$SVG" -o "$PNG"
echo "Wrote $PNG"
