#!/usr/bin/env bash
# Prints the CHANGELOG.md section for one version, for the release notes.
#   .github/scripts/release_notes.sh 0.1.0
# Exits 1 if CHANGELOG.md has no "## [0.1.0]" heading or the section is empty.
set -euo pipefail
version="${1:?usage: release_notes.sh X.Y.Z}"
notes="$(awk -v head="## [$version]" '
	index($0, head) == 1 { found = 1; next }
	found && /^## \[/ { exit }
	found { print }
' CHANGELOG.md | sed -e '/./,$!d')"
if [[ -z "${notes//[[:space:]]/}" ]]; then
	echo "CHANGELOG.md has no notes under \"## [$version]\"" >&2
	exit 1
fi
printf '%s\n' "$notes"
