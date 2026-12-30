#!/bin/sh
# Runs every headless check, side by side. Needs lune on the PATH.
cd "$(dirname "$0")/.." || exit 1
bad=0
lune run tools/test-data </dev/null & a=$!
lune run tools/test-world </dev/null & b=$!
lune run tools/test-play </dev/null & c=$!
wait $a || bad=1; wait $b || bad=1; wait $c || bad=1
TOUCH=1 lune run tools/test-play </dev/null & a=$!
lune run tools/test-fun </dev/null & b=$!
TOUCH=1 lune run tools/test-fun </dev/null & c=$!
wait $a || bad=1; wait $b || bad=1; wait $c || bad=1
lune run tools/test-find </dev/null & a=$!
TOUCH=1 lune run tools/test-find </dev/null & b=$!
wait $a || bad=1; wait $b || bad=1
exit $bad
