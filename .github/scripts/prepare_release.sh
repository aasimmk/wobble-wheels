#!/usr/bin/env bash
# Turns the working tree into release X.Y.Z:
#   - moves everything under "## [Unreleased]" in CHANGELOG.md into a new
#     "## [X.Y.Z]" section below it, leaving [Unreleased] empty
#   - sets config/version in project.godot
#   - sets application/short_version in the macOS export preset
#
#   .github/scripts/prepare_release.sh 0.2.0
set -euo pipefail

version="${1:?usage: prepare_release.sh X.Y.Z}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "version must look like 1.2.3, got '$version'" >&2; exit 1; }
grep -qF "## [$version]" CHANGELOG.md && { echo "CHANGELOG.md already has a [$version] section" >&2; exit 1; }

awk -v version="$version" '
	index($0, "## [Unreleased]") == 1 { print; print ""; print "## [" version "]"; inside = 1; next }
	inside && /^## \[/ { inside = 0 }
	{ print }
' CHANGELOG.md > CHANGELOG.md.tmp
mv CHANGELOG.md.tmp CHANGELOG.md
grep -qF "## [$version]" CHANGELOG.md || { echo "CHANGELOG.md has no '## [Unreleased]' heading" >&2; exit 1; }

sed -E "s/^config\/version=\"[^\"]*\"/config\/version=\"$version\"/" project.godot > project.godot.tmp
mv project.godot.tmp project.godot
grep -q "^config/version=\"$version\"$" project.godot

sed -E "s/^application\/short_version=\"[^\"]*\"/application\/short_version=\"$version\"/" export_presets.cfg > export_presets.cfg.tmp
mv export_presets.cfg.tmp export_presets.cfg
grep -q "^application/short_version=\"$version\"$" export_presets.cfg

.github/scripts/release_notes.sh "$version" > /dev/null
echo "Prepared release $version."
