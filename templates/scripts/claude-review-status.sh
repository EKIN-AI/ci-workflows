#!/usr/bin/env bash
# Purpose: record the local Claude review (/code-review + /security-review) on
# the pushed head commit, so the PR's `claude-review` gate can pass. Posts the
# summary as a PR comment and sets the `claude-review` commit status on that
# exact SHA; any later push is a new SHA with no status, so it needs a new review.
# Usage: scripts/ci/claude-review-status.sh <success|failure> <summary.md>
set -euo pipefail
state="${1:?success or failure}"; summary="${2:?path to the review summary (markdown)}"
case "$state" in success|failure) ;; *) echo "state must be success or failure" >&2; exit 2;; esac
[ -s "$summary" ] || { echo "summary file is empty" >&2; exit 2; }

sha="$(git rev-parse HEAD)"
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "uncommitted changes: commit, review and push first" >&2; exit 1; }
git fetch -q origin "$(git branch --show-current)"
[ "$(git rev-parse FETCH_HEAD)" = "$sha" ] || { echo "HEAD $sha is not what the remote branch holds: push first" >&2; exit 1; }

repo="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
pr="$(gh pr view --json number -q .number 2>/dev/null || true)"
target=""
if [ -n "$pr" ]; then
  body="$(printf '## Claude review (local): %s\n\nReviewed commit: `%s`\n\n%s\n' "$state" "$sha" "$(cat "$summary")")"
  target="$(gh pr comment "$pr" --body "$body" 2>&1 | grep -Eo 'https://github.com/[^ ]+' | tail -1 || true)"
fi
desc="$( [ "$state" = success ] && echo "Local /code-review + /security-review passed for ${sha:0:7}" || echo "Local review found open issues on ${sha:0:7}")"
args=(-X POST "repos/$repo/statuses/$sha" -f state="$state" -f context=claude-review -f description="$desc")
[ -n "$target" ] && args+=(-f target_url="$target")
gh api "${args[@]}" >/dev/null
# Re-run the CI gate for this commit so its earlier red result clears.
run="$(gh run list --repo "$repo" --workflow review-gate.yml --commit "$sha" --limit 1 --json databaseId -q '.[0].databaseId' 2>/dev/null || true)"
[ -n "$run" ] && gh run rerun "$run" --repo "$repo" >/dev/null 2>&1 || true
echo "claude-review=$state on $sha${pr:+ (PR #$pr)}"
