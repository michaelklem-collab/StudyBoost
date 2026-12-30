#!/bin/sh
# All three starts at once. Usage: tools/balance-all.sh [games]
cd "$(dirname "$0")" && for s in y22 n22 j24; do node balance.mjs $s "${1:-6}" & done; wait
