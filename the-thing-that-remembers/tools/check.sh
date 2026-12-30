#!/bin/bash
# All tests, several at a time. Usage: tools/check.sh
cd "$(dirname "$0")/.."
out=$(mktemp -d)
# the tests run what is in the built place, the file that people open
rojo build -o TheThingThatRemembers.rbxl >/dev/null || exit 1
export PLACE=TheThingThatRemembers.rbxl
run() { local n=$1; shift; lune run "$@" >"$out/$n" 2>&1; echo $? >"$out/$n.code"; }
export -f run; export out
jobs=("world tools/test-world" "play1 tools/test-play 1 12 1" "play2 tools/test-play 1 12 2" "play3 tools/test-play 1 12 3" "play4 tools/test-play 1 12 4" "play5 tools/test-play 1 12 5" "endings tools/test-endings"
"save1 tools/test-save 1 4" "save2 tools/test-save 5 8" "save3 tools/test-save 9 12" "party tools/test-party" "monster1 tools/test-monster 1" "monster2 tools/test-monster 2" "monster3 tools/test-monster 3")
for f in tools/test-client.luau; do [ -f $f ] && jobs+=("client tools/test-client" "touch tools/test-client touch" "full tools/test-client full"); done
printf '%s\n' "${jobs[@]}" | xargs -P 4 -I{} bash -c 'run {}'
bad=0
for j in "${jobs[@]}"; do n=${j%% *}; tail -1 "$out/$n"; if [ "$(cat "$out/$n.code")" != 0 ]; then bad=1; echo "--- $n"; grep -v "^WARN" "$out/$n" | head -${LINES_MAX:-15}; fi; done
echo "logs: $out"
exit $bad
