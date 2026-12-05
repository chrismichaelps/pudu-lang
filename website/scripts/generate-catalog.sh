#!/usr/bin/env bash
set -euo pipefail

compiler="${1:-pudu}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
output="$root/website/data/api.json"
batch_size="${PUDU_CATALOG_BATCH_SIZE:-40}"

case "$batch_size" in
  '' | *[!0-9]*)
    echo "generate-catalog: PUDU_CATALOG_BATCH_SIZE must be a positive integer" >&2
    exit 2
    ;;
esac
if [ "$batch_size" -lt 1 ]; then
  echo "generate-catalog: PUDU_CATALOG_BATCH_SIZE must be a positive integer" >&2
  exit 2
fi

mkdir -p "$root/website/data"
work="$(mktemp -d "$root/website/data/api.XXXXXX")"
clean="$(mktemp "$root/website/data/api.clean.XXXXXX")"
trap 'rm -rf "$work"; rm -f "$clean"' EXIT

# `find` rather than a tool that has to be installed. Building the catalogue is
# a step somebody runs on a machine that has the compiler, and requiring a
# search tool as well is a dependency the build does not need. The website
# documents the standard library alone.
sources="$work/sources"
find "$root/packages/pudu/v0.1/lib/Std" -name '*.pudu' -type f -print0 | sort -z > "$sources"

# One compiler process reading every source at once is what made this step
# exceed a small machine's memory: `pudu doc` holds every module it reads while
# it runs. Batching keeps the peak bounded, and the normalizer merges the
# batches by the stable identity of each declaration.
batch=()
batch_number=0
flush_batch() {
  if [ "${#batch[@]}" -eq 0 ]; then
    return
  fi
  batch_number=$((batch_number + 1))
  "$compiler" doc --json "${batch[@]}" > "$work/doc-$batch_number.json"
  "$compiler" api --json "${batch[@]}" > "$work/api-$batch_number.json"
  batch=()
}

while IFS= read -r -d '' source; do
  batch+=("$source")
  if [ "${#batch[@]}" -ge "$batch_size" ]; then
    flush_batch
  fi
done < "$sources"
flush_batch

node "$root/website/scripts/normalize-catalog.mjs" "$work" "$clean"
mv "$clean" "$output"
