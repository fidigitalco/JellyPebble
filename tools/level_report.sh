#!/usr/bin/env bash
# Bot pass rate per level: each level in a fresh process, 3 jitter seeds, 4 in parallel.
#   tools/level_report.sh [from] [to]
cd "$(dirname "$0")/.."
FROM=${1:-1}; TO=${2:-100}
for l in $(seq "$FROM" "$TO"); do for j in 1 2 3; do echo "$l $j"; done; done |
  xargs -P 4 -n 2 sh -c 'godot --headless --fixed-fps 60 res://tests/level_bot.tscn -- from=$0 to=$0 jitter=$1 2>/dev/null | grep "^L"' |
  awk '{id=$1; t[id]++; if ($0 ~ /WIN/) w[id]++} END {for (k in t) printf "%s %d/%d\n", k, w[k], t[k]}' | sort
