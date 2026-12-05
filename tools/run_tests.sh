#!/usr/bin/env bash
# Every test script and whole games with no window: as the game ships, with no feature switched off (features_test switches
# them itself), then with no strike and with no word from the fight menu, from the practice floor and with skill-combat.
# Prints a line per suite and the failing checks; exits 1 if any failed.
#   tools/run_tests.sh
set -euo pipefail

cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT="${TMPDIR:-/tmp}/donjon-tests"
mkdir -p "$OUT"
SUITES=(social_test moods_test rules_test kinds_test gameplay_test menu_test saves_test network_test view_test audio_test map_test meta_test art_test features_test experience_test foe_info_test investigation_test minigames_test)
failed=0

# timeout(1) is GNU coreutils: macOS has it only as gtimeout, and with neither a run is left to its own watchdog (the
# suites' 90 s in tools/test_base.gd, autoplay's MAX_FRAMES). A system with no timeout says so once, rather than every
# command failing as "timeout: command not found" and the run looking like so many broken tests.
if command -v timeout >/dev/null 2>&1; then LIMIT="timeout"
elif command -v gtimeout >/dev/null 2>&1; then LIMIT="gtimeout"
else
	LIMIT=""
	echo "note: no timeout(1) or gtimeout(1) here; each run is left to the game's own watchdog" >&2
fi

# Run the command that follows with a limit of $1 seconds, when the system has a timeout to give it.
limit() {
	local secs="$1"; shift
	if [ -n "$LIMIT" ]; then "$LIMIT" "$secs" "$@"; else "$@"; fi
}

run_mode() {
	local mode="$1"; shift
	local extra=("$@")
	for t in "${SUITES[@]}"; do
		local log="$OUT/$mode-$t.log"
		local code=0
		local sound=nosound
		if [ "$t" = audio_test ]; then
			sound="" # it builds the audio buses
		fi
		limit 170 "$GODOT" --headless --path . -s "res://tools/$t.gd" -- nosave $sound ${extra[@]+"${extra[@]}"} >"$log" 2>&1 || code=$?
		local fails
		fails=$(grep -c ' FAIL ' "$log" || true)
		if ! grep -q 'all checks passed' "$log"; then
			code=1 # a script that doesn't parse never runs and still exits with 0
		fi
		# A suite that causes faults on purpose says where: `errors expected below` opens a block the script errors are
		# allowed in, and `errors expected above` closes it (`network_test` hands minds bad answers, and a debug build
		# logs the fault being checked). Anywhere else, and in every other suite, an error in the middle of a check ends
		# that check and the run still says all passed (#72).
		if awk '
			/errors expected below/ { expected = 1 }
			/errors expected above/ { expected = 0 }
			/SCRIPT ERROR/ && !expected { cut = 1 }
			END { exit cut ? 0 : 1 }
		' "$log"; then
			code=1
		fi
		echo "$mode $t: exit $code, $fails failed"
		if [ "$code" != 0 ]; then
			failed=1
			grep -E ' FAIL |SCRIPT ERROR|Parse Error' "$log" | cut -c1-220 | head -20 || true
		fi
	done
	local log="$OUT/$mode-autoplay.log"
	local code=0
	limit 170 "$GODOT" --headless --path . -s res://tools/autoplay.gd -- nosave nosound ${extra[@]+"${extra[@]}"} >"$log" 2>&1 || code=$?
	if ! grep -qE '^autoplay: [0-9]+ of' "$log"; then
		code=1 # as above: a script that doesn't parse exits with 0
	fi
	echo "$mode autoplay: exit $code, $(grep -E '^autoplay: [0-9]+ of' "$log" || echo 'no verdict')"
	if [ "$code" != 0 ]; then
		failed=1
		grep -E 'DID NOT FINISH|SCRIPT ERROR|Parse Error' "$log" | cut -c1-220 | head -10 || true
	fi
}

run_mode on
# A run with no strike in it, start to end, and the attack-only road beside it: both have to reach the stairs, and the
# second has to cost more health than the first (#163). The script is shared with CI so the two roads are checked wherever
# a change is.
if ! GODOT="$GODOT" OUT="$OUT" tools/roads_test.sh; then
	failed=1
fi
# A first run, which starts on the practice floor and has to get from it to the end like any other.
log="$OUT/on-practice.log"
code=0
limit 170 "$GODOT" --headless --path . -s res://tools/autoplay.gd -- nosave nosound practice >"$log" 2>&1 || code=$?
if ! grep -qE '^autoplay: 5 of 5' "$log"; then
	code=1
fi
# reaching the end proves little: each of the 5 games must also have started on the practice floor and left it by its stairs
if [ "$(grep -c 'flow: new run, seed [0-9]*, on the practice floor' "$log" || true)" != 5 ] || [ "$(grep -c 'end: the practice floor done' "$log" || true)" != 5 ]; then
	echo "on practice: not every game played the practice floor"
	code=1
fi
echo "on practice: exit $code, $(grep -E '^autoplay: [0-9]+ of' "$log" || echo 'no verdict')"
if [ "$code" != 0 ]; then
	failed=1
fi
# skill-combat is off unless named: play it through too.
log="$OUT/on-skill-combat.log"
code=0
limit 170 "$GODOT" --headless --path . -s res://tools/autoplay.gd -- nosave nosound skill-combat >"$log" 2>&1 || code=$?
if ! grep -qE '^autoplay: 5 of 5' "$log"; then
	code=1
fi
echo "on skill-combat: exit $code, $(grep -E '^autoplay: [0-9]+ of' "$log" || echo 'no verdict')"
if [ "$code" != 0 ]; then
	failed=1
fi
# Seeds where the two nearest monsters sat in opposite directions: the pilot stepped between two cells for the whole game,
# each step making the other monster the nearer one. It keeps the monster it chose until it is gone now.
log="$OUT/on-stall-seeds.log"
: >"$log"
code=0
for seed in 313 357 362 415 451 454; do
	limit 170 "$GODOT" --headless --path . -s res://tools/autoplay.gd -- nosave nosound mock "seed=$seed" >>"$log" 2>&1 || code=$?
done
reached=$(grep -cE '^autoplay: 1 of 1' "$log" || true)
if [ "$reached" != 6 ]; then
	code=1
fi
echo "on stall seeds: exit $code, $reached of 6 games reached the stairs"
if [ "$code" != 0 ]; then
	failed=1
	grep -E 'SCRIPT ERROR|DID NOT FINISH' "$log" | cut -c1-220 | head -10 || true
fi
# A favour is asked, taken, done and paid: a fetch on the spot, a rid or a spare on the walk back to the asker. Before this
# the pilot cancelled every request, so the paid path (a lord's gold, its clan's standing, the keepsake-less payoff) was only
# ever asked and dropped, and nothing played it in a whole game. The check lives in a script of its own because CI runs it too.
if ! GODOT="$GODOT" OUT="$OUT" tools/favours_test.sh; then
	failed=1
fi
# A lord is in a normal game, and so is the second favour whose payment swears a clan (#166): the default seeds, played the
# way a player's first games are, have to meet a lord each and swear at least one clan. It lives in a script of its own
# because CI runs it too.
if ! GODOT="$GODOT" OUT="$OUT" tools/lords_test.sh; then
	failed=1
fi
exit "$failed"
