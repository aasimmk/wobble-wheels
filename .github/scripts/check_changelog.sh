#!/usr/bin/env bash
# Checks that a change players will notice adds a line to CHANGELOG.md.
#
#   .github/scripts/check_changelog.sh <type> <base> <head>
#
# <type> is the pull request's type (the part of its title before the colon);
# <base> and <head> are commits. A feat, fix, track or racer change that
# touches files shipped in the game must add at least one "- " line under
# "## [Unreleased]". Other types, and changes that only touch tests, tools,
# workflows or Markdown, pass without one. Exits 1 if the line is missing.
set -euo pipefail

type="${1:?usage: check_changelog.sh <type> <base> <head>}"
base="${2:?usage: check_changelog.sh <type> <base> <head>}"
head="${3:?usage: check_changelog.sh <type> <base> <head>}"

case "$type" in
	feat|fix|track|racer) ;;
	*) echo "A '$type' change needs no changelog line."; exit 0 ;;
esac

# Everything is shipped except these; a new folder counts as shipped until it
# is added here.
not_shipped='^(\.github/|tests/|tools/|build\.sh$|run\.sh$|LICENSE$|\.git(ignore|attributes)$)|\.md$'
shipped="$(git diff --name-only "$base" "$head" | grep -vE "$not_shipped" || true)"
if [[ -z "$shipped" ]]; then
	echo "Nothing shipped in the game changed, so no changelog line is needed."
	exit 0
fi

# Prints the "- " lines under "## [Unreleased]" in CHANGELOG.md at one commit.
unreleased() {
	git show "$1:CHANGELOG.md" 2> /dev/null | awk '
		index($0, "## [Unreleased]") == 1 { found = 1; next }
		found && /^## \[/ { exit }
		found && /^- / { print }
	' | sort
}

added="$(comm -13 <(unreleased "$base") <(unreleased "$head"))"
if [[ -n "$added" ]]; then
	echo "Changelog lines added under [Unreleased]:"
	echo "$added"
	exit 0
fi

echo "This '$type' change touches the game but adds no line under '## [Unreleased]' in CHANGELOG.md."
echo "Files shipped in the game that changed:"
while IFS= read -r f; do echo "  $f"; done <<< "$shipped"
echo "Add a '- ' line saying what players will notice, in words for players and parents."
exit 1
