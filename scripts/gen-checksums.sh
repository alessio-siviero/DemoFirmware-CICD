#!/usr/bin/env bash
# Generate a SHA256SUMS file for a directory of release artifacts.
# Used locally; the release workflow performs the same operation in CI.
set -euo pipefail

dir="${1:-dist}"

if [ ! -d "$dir" ]; then
    echo "usage: $0 <artifacts-dir>" >&2
    exit 1
fi

(
    cd "$dir"
    find . -maxdepth 1 -type f ! -name SHA256SUMS -exec sha256sum {} + \
        | sed 's|\./||' | sort -k2 > SHA256SUMS
)

echo "Wrote $dir/SHA256SUMS:"
cat "$dir/SHA256SUMS"
