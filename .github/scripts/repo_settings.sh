#!/usr/bin/env bash
# Applies the repository settings the branch and release rules depend on, with
# the GitHub CLI (an admin of the repository has to run it):
#
#   - pull requests merge only with "Squash and merge", the squash commit takes
#     the pull request's title and body, and the branch is deleted after merging
#   - the rulesets in .github/rulesets/, matched to the repository's rulesets
#     by name and updated in place (or created if missing):
#       main-pull-requests.json  main takes changes only through squash-merged
#                                pull requests that pass "CI passed", "Pull
#                                request names" and "Changelog line"
#                                (repository admins can bypass it)
#       main-history.json        no force pushes to main and no deleting it,
#                                with no bypass
#       release-tags.json        version tags can be created but never moved
#                                or deleted
#
#   .github/scripts/repo_settings.sh              the repository of this checkout
#   .github/scripts/repo_settings.sh owner/name
#   .github/scripts/repo_settings.sh --dry-run    show what would change
#
# Run it only once the workflows behind those three checks are on main, or
# every pull request waits for checks that never report. Running it again
# updates the rulesets in place.
set -euo pipefail

cd "$(dirname "$0")/../.." || exit 1

dry=0
repo=""
for arg in "$@"; do
	case "$arg" in
		--dry-run) dry=1 ;;
		-h|--help) sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) repo="$arg" ;;
	esac
done
repo="${repo:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"

run() {
	if (( dry )); then
		printf 'would run: gh'
		printf ' %q' "$@"
		printf '\n'
	else
		gh "$@" > /dev/null
	fi
}

echo "Repository: $repo"

echo "Merge settings: squash only, title and body from the pull request, delete merged branches"
run api --method PATCH "repos/$repo" \
	-F allow_squash_merge=true \
	-F allow_merge_commit=false \
	-F allow_rebase_merge=false \
	-F delete_branch_on_merge=true \
	-f squash_merge_commit_title=PR_TITLE \
	-f squash_merge_commit_message=PR_BODY

for file in .github/rulesets/*.json; do
	name="$(jq -r .name "$file")"
	id="$(gh api "repos/$repo/rulesets" --jq ".[] | select(.name == \"$name\") | .id")"
	if [[ -n "$id" ]]; then
		echo "Ruleset '$name': updating ($id) from $file"
		run api --method PUT "repos/$repo/rulesets/$id" --input "$file"
	else
		echo "Ruleset '$name': creating from $file"
		run api --method POST "repos/$repo/rulesets" --input "$file"
	fi
done

echo "Done."
