#!/usr/bin/env bash
set -euo pipefail

tmpdir=$(mktemp -d /tmp/dgxspark-citations.XXXXXX)
trap 'rm -rf "$tmpdir"' EXIT

content_files=(
  research/editorial.md
  research/hardware.md
  research/hardware-validation-fieldbook.md
  research/nvidia-gpu-architecture-evolution.md
  research/nvidia-gpu-specifications-reference.md
  research/nvidia-memory-systems.md
  research/nvidia-server-rack-systems.md
  research/nvidia-pcie-nvlink-cxl-data-path.md
  research/nvidia-rdma-infiniband-roce.md
  research/nvidia-nccl-end-to-end.md
  research/software.md
  research/software-reference-workflows.md
  research/ecosystem.md
  research/ecosystem-casebook.md
  research/benchmarks.md
  research/operations.md
  research/scenarios.md
  research/appendices.md
)

source_files=(
  research/sources-editorial.md
  research/sources-hardware.md
  research/sources-hardware-extended.md
  research/sources-nvidia-platform.md
  research/sources-software.md
  research/sources-software-extended.md
  research/sources-ecosystem.md
  research/sources-ecosystem-extended.md
  research/sources-benchmarks.md
)

for file in "${content_files[@]}" "${source_files[@]}"; do
  if [[ ! -f "$file" ]]; then
    echo "missing citation input: $file" >&2
    exit 1
  fi
done

rg -o '\[[A-Z]{1,3}[0-9]{2,3}\]' "${content_files[@]}" \
  | sed -E 's/^.*:\[([A-Z]{1,3}[0-9]{2,3})\]$/\1/' \
  | sort -u > "$tmpdir/used"

rg -o '[A-Z]{1,3}[0-9]{2,3}' "${source_files[@]}" \
  | sed -E 's/^.*:([A-Z]{1,3}[0-9]{2,3})$/\1/' \
  | sort -u > "$tmpdir/defined"

comm -23 "$tmpdir/used" "$tmpdir/defined" > "$tmpdir/undefined"
comm -13 "$tmpdir/used" "$tmpdir/defined" > "$tmpdir/unused"

printf 'used=%s\ndefined=%s\nunused=%s\n' \
  "$(wc -l < "$tmpdir/used" | tr -d ' ')" \
  "$(wc -l < "$tmpdir/defined" | tr -d ' ')" \
  "$(wc -l < "$tmpdir/unused" | tr -d ' ')"

if [[ -s "$tmpdir/undefined" ]]; then
  echo "undefined citations:" >&2
  sed -n '1,200p' "$tmpdir/undefined" >&2
  exit 2
fi

echo "citation_gate=pass"
