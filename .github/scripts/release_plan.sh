#!/usr/bin/env bash
# Works out whether main holds a release's worth of changes since the last
# version tag, and which version it would be. Prints key=value lines (the
# format of $GITHUB_OUTPUT):
#
#   last=v0.1.0      the newest version tag on HEAD's history, or empty
#   bump=minor       none, patch or minor
#   version=0.2.0    the next version, empty when bump=none
#   reason=...       one line saying why
#
# The bump follows CHANGELOG.md, counting only commits that change a file
# shipped in the game: a feat, track or racer commit makes a minor version,
# fix and perf commits alone make a patch version, and anything else (docs,
# ci, test, chore, refactor) makes no release. A release also needs a line
# under "## [Unreleased]".
# The major version is only ever raised by hand.
set -euo pipefail

emit() {
	printf 'last=%s\nbump=%s\nversion=%s\nreason=%s\n' "$last" "$1" "$2" "$3"
	exit 0
}

last="$(git tag --merged HEAD --list 'v[0-9]*.[0-9]*.[0-9]*' --sort=-v:refname | head -n 1)"
[[ -n "$last" ]] || emit none "" "no version tag yet: the first release is made by pushing its tag by hand"

if [[ "$(git log -1 --format=%s HEAD)" =~ ^release:\  ]]; then
	emit none "" "HEAD is itself a release commit"
fi

# Keep in step with not_shipped in check_changelog.sh.
not_shipped='^(\.github/|tests/|tools/|build\.sh$|run\.sh$|LICENSE$|\.git(ignore|attributes)$)|\.md$'

[[ -n "$(git rev-list "$last..HEAD")" ]] || emit none "" "nothing has changed since $last"
types=""
while read -r sha subject; do
	[[ "$subject" =~ ^([a-z]+):\  ]] || continue
	if git diff-tree --no-commit-id --name-only -r "$sha" | grep -qvE "$not_shipped"; then
		types+="${BASH_REMATCH[1]}"$'\n'
	fi
done < <(git log --format='%H %s' "$last..HEAD")
types="$(sort -u <<< "$types" | sed '/^$/d')"

if grep -qE '^(feat|track|racer)$' <<< "$types"; then
	bump="minor"
elif grep -qE '^(fix|perf)$' <<< "$types"; then
	bump="patch"
elif [[ -z "$types" ]]; then
	emit none "" "no commit since $last changed the game"
else
	emit none "" "game changes since $last are only: $(tr '\n' ' ' <<< "$types")"
fi
types="$(tr '\n' ' ' <<< "$types")"

notes="$(awk '
	index($0, "## [Unreleased]") == 1 { found = 1; next }
	found && /^## \[/ { exit }
	found && /^- / { print }
' CHANGELOG.md)"
[[ -n "$notes" ]] || emit none "" "changes since $last need a release, but '## [Unreleased]' in CHANGELOG.md is empty"

IFS=. read -r major minor patch <<< "${last#v}"
if [[ "$bump" == minor ]]; then
	next="$major.$((minor + 1)).0"
else
	next="$major.$minor.$((patch + 1))"
fi
emit "$bump" "$next" "changes since $last: $types"
