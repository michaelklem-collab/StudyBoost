#!/bin/sh
# Runs every headless check. Needs lune on the PATH.
cd "$(dirname "$0")/.." || exit 1
bad=0
lune run tools/test-data </dev/null || bad=1
lune run tools/test-world </dev/null || bad=1
lune run tools/test-play </dev/null || bad=1
TOUCH=1 lune run tools/test-play </dev/null || bad=1
exit $bad
