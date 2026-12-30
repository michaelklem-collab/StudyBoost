#!/bin/bash
# Runs every check that works without Roblox Studio. Needs lune and rojo on PATH
# (https://github.com/lune-org/lune, https://github.com/rojo-rbx/rojo).
# Up to four jobs at a time; about ten minutes on four cores.
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
job() { # name, command...
	local n=$1; shift
	if "$@" >"$out/$n.log" 2>&1; then echo "ok    $n"; else echo "FAIL  $n"; tail -15 "$out/$n.log"; touch "$out/failed"; fi
}
export -f job; export out
t="lune run tools"
{
	echo "job build rojo build default.project.json -o $out/game.rbxl"
	echo "job rigs $t/bake-rigs check"
	echo "job physics-60hz $t/test-physics"
	echo "job physics-30hz env HZ=30 $t/test-physics"
	echo "job round $t/test-round"
	echo "job lobby $t/test-lobby"
	echo "job limits $t/test-limits"
	echo "job career $t/test-career"
	for r in lobby battle broken; do echo "job hub-$r $t/test-hub $r"; done
	echo "job squad $t/test-squad"
	echo "job squad-city $t/test-squad City"
	for r in score siege streaks turrets; do echo "job modes-$r $t/test-modes $r"; done
	for r in menus battle end; do echo "job ui-$r $t/test-ui $r"; echo "job ui-$r-touch env TOUCH=1 $t/test-ui $r"; done
	for m in Countryside Siberia City Mountains Airbase Desert Coast Forest Industrial; do echo "job world-$m $t/test-world $m"; done
	for r in "1 9" "10 18" "19 27" "28 36" "37 45" "46 54" "55 62" "63 70"; do echo "job fleet-${r/ /-} $t/test-fleet $r"; done
	echo "job fleet-boats env BOATS=1 $t/test-fleet 1 99 Coast"
	echo "job layout $t/test-layout"
	echo "job foot-damage $t/test-foot"
	for r in "1 6" "7 12" "13 18" "19 24" "25 99"; do echo "job foot-${r/ /-} $t/test-foot $r"; done
	for b in "Countryside ground" "Coast ground" "Desert air" "Coast menu"; do echo "job base-${b/ /-} $t/test-base $b"; done
	echo "job crash $t/test-crash"
	echo "job arena $t/test-arena"
	echo "job arena-foot $t/test-foot-arena"
	echo "job arena-foot-solo $t/test-foot-arena FreeForAll SnowBase"
	for b in "TeamDeathmatch CityWarfare" "CTF DesertFortress" "KingOfTheHill SnowBase" "FreeForAll IslandBattle" "Domination IndustrialWarzone" "Elimination CityWarfare" "Rotation DesertFortress"; do echo "job blocks-${b/ /-} $t/test-blocks $b 40"; done
	echo "job damage $t/test-damage"
	echo "job damage-nomesh env NOMESH=1 $t/test-damage"
	echo "job match-conquest $t/test-match Conquest Countryside Su-35S 25"
	echo "job match-teambattle $t/test-match TeamBattle Siberia Mi-28 20"
	echo "job match-combinedarms $t/test-match CombinedArms Coast ZBD-04A 20"
	echo "job match-airsuperiority $t/test-match AirSuperiority Mountains F-15C 40"
	echo "job match-tankbattle $t/test-match TankBattle Desert M1A2 20"
	echo "job match-ctf $t/test-match CTF City infantry 20"
	echo "job match-deathmatch $t/test-match TeamDeathmatch Forest infantry 15"
	echo "job match-domination $t/test-match Domination Industrial infantry 15"
	echo "job match-hill $t/test-match KingOfTheHill City infantry 15"
	echo "job match-siege $t/test-match SpawnSiege Desert M1A2 15"
	echo "job match-nomesh env NOMESH=1 $t/test-match Conquest Countryside M1A2 20"
	echo "job match-boats $t/test-match Conquest Countryside MkVI 20"
	echo "job match-freeroam env TOUCH=1 $t/test-match FreeRoam Airbase Ka-52 20"
} | xargs -d '\n' -P "${JOBS:-4}" -I{} bash -c '{}'
if [ -e "$out/failed" ]; then echo "CHECKS FAILED, logs in $out"; exit 1; fi
rm -r "$out"; echo "ALL CHECKS OK"
