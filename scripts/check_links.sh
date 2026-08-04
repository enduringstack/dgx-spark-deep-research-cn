#!/usr/bin/env bash
set -euo pipefail

tmpdir=$(mktemp -d /tmp/dgxspark-links.XXXXXX)
trap 'rm -rf "$tmpdir"' EXIT

rg -o --no-filename 'https?://[^\s()<>\[\]|]+' research/sources-*.md \
  | sed -E 's/[.,;:]$//' \
  | sort -u > "$tmpdir/urls"

check_one() {
  url="$1"
  code=$(curl -L -A 'Mozilla/5.0 DGXSparkResearchLinkCheck/1.0' \
    --connect-timeout 3 --max-time 8 \
    -sS -o /dev/null -w '%{http_code}' "$url" 2>/dev/null || true)
  printf '%s\t%s\n' "${code:-000}" "$url"
}
export -f check_one

tr '\n' '\0' < "$tmpdir/urls" \
  | xargs -0 -P 48 -n 1 bash -c 'check_one "$1"' _ \
  | sort > "$tmpdir/results"

total=$(wc -l < "$tmpdir/results" | tr -d ' ')
hard_failures=$(awk -F '\t' '$1 == "404" || $1 == "410" { n++ } END { print n+0 }' "$tmpdir/results")
blocked_or_unreachable=$(awk -F '\t' '$1 == "000" || $1 == "401" || $1 == "403" || $1 == "429" { n++ } END { print n+0 }' "$tmpdir/results")

printf 'urls=%s\nhard_failures=%s\nblocked_or_unreachable=%s\n' \
  "$total" "$hard_failures" "$blocked_or_unreachable"

if (( hard_failures > 0 )); then
  echo "404/410 links:" >&2
  awk -F '\t' '$1 == "404" || $1 == "410"' "$tmpdir/results" >&2
  exit 2
fi

echo "link_gate=pass"
