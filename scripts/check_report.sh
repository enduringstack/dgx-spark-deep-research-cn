#!/usr/bin/env bash
set -euo pipefail

report="${1:-DGX_SPARK_DEEP_RESEARCH.md}"

if [[ ! -f "$report" ]]; then
  echo "missing report: $report" >&2
  exit 1
fi

bytes=$(wc -c < "$report" | tr -d ' ')
chars=$(LC_ALL=en_US.UTF-8 wc -m < "$report" | tr -d ' ')
han=$(perl -CSDA -Mutf8 -ne '$n += () = /\p{Han}/g; END { print $n }' "$report")
lines=$(wc -l < "$report" | tr -d ' ')
headings=$(rg -c '^#{1,6} ' "$report" || true)
urls=$(rg -o 'https?://[^ )>|]+' "$report" | sort -u | wc -l | tr -d ' ')
todos=$(rg -n '(^|[[:space:]])(TODO|TBD)([[:space:]:：]|$)|^#{1,6}[[:space:]].*(待扩写|待补充)' "$report" || true)
fences=$(rg -c '^```' "$report" || true)

printf 'file=%s\nbytes=%s\ncharacters=%s\nhan_characters=%s\nlines=%s\nheadings=%s\nunique_urls=%s\n' \
  "$report" "$bytes" "$chars" "$han" "$lines" "$headings" "$urls"

if (( fences % 2 != 0 )); then
  echo "unbalanced fenced code blocks: $fences" >&2
  exit 4
fi

if [[ -n "$todos" ]]; then
  echo "unfinished_markers:" >&2
  printf '%s\n' "$todos" >&2
  exit 2
fi

if (( chars < 300000 )); then
  echo "report is below 300,000 characters" >&2
  exit 3
fi

if (( han < 300000 )); then
  echo "report is below 300,000 Han characters" >&2
  exit 5
fi

echo "quality_gate=pass"
