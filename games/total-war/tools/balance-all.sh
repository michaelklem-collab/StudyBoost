#!/bin/sh
# Every start, one process per game, as many at once as there are cores. Usage: tools/balance-all.sh [games] [weeks]
cd "$(dirname "$0")" && for i in $(seq 0 $((${1:-2} - 1))); do for s in y22 n22 j24 j26; do echo "$s 1 0 $i ${2:-260}"; done; done | xargs -P "$(nproc)" -L 1 node balance.mjs | grep --line-buffered -v ms/week
