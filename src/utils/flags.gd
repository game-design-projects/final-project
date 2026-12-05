## Feature flags: switches for testing and debugging, not settings the player sees.
## They come from the command line after `--` (godot --path . -- nofx seed=7 floor=3) and, on the web build,
## from the address (?nofx&seed=7). A flag is `name` (on) or `name=value`.
## Every flag is declared in KNOWN. Asking for one that isn't is a bug in the caller and is reported at once,
## and an unknown word on the command line is warned about, so a typo never silently does nothing.
##
## The game's features are declared in FEATURES and are on unless switched off: `no-<name>` or `<name>=off` turns one off.
## The few in OPT_IN are the exception: experiments that replace part of the game, off unless named (`skill-combat`).
extends RefCounted

## name -> what it does. Add a line here when a feature gets a switch.
const KNOWN := {
	"social-demo": "reproducible Bandit and Slime social-combat playtest",
	"debug": "keep the foe's mind panel open (every row of the mind's last answers) in a fight, and log every game event",
	"mock": "monsters think with the seeded mind instead of calling Jev (not in social-demo, which always uses the local rules)",
	"jev": "jev=<url>: ask Jev through the proxy at this address (without it the game asks its default proxy, and `nojev` keeps the local rules)",
	"nojev": "monsters think with the local rules and never call Jev (the tools and tests always do)",
	"seed": "seed=N: fixed random seed for the floor and the monsters (0 to 9223372036854775807, as the game prints it)",
	"floor": "floor=N: start the run on floor N",
	"meet": "meet=<species or kind>: start in a fight with that monster (a kind from another floor is tried on one of this floor's; with `test-room`, the one standing in the room)",
	"mini": "mini=<id>: every mini-game turn brings this one (an id from data/minigames.json: beats, guard, dig...), to try it; with `meet=<species>` it is two keys away",
	"mini-level": "mini-level=N: every mini-game is played at this level, 1 to 5, whatever the floor, the run and its deeds would make it",
	"nofx": "no post-processing shader",
	"pacifist": "for tools/autoplay.gd: never strike, only ACT and SPARE",
	"fight-only": "for tools/autoplay.gd: the fight menu's ACT and SPARE are never taken, only the strike bar (HEAVY when it is on offer) and one FLEE from a monster at a quarter of the health, once per game",
	"practice": "for tools/autoplay.gd: start each game on the practice floor, as a first run does",
	"pad": "show the touch pad (arrows, INFO, BACK, OK) without a touch screen",
	"nosound": "no sound effects and no music",
	"nosfx": "no sound effects and no monster voices (the music still plays)",
	"nomusic": "no music (the effects and voices still play)",
	"notips": "no first-time tips, no slow first fights and no practice floor, as with the TIPS setting off (for tests and the playtests)",
	"nosave": "never touch saved data: the slots live in memory for this run and the player's saves stay as they are",
	"frames": "frames=off: skip animation frame exports in tools/panel_reveal_demo.gd",
	"out": "out=<dir>: where the screenshot tool writes its pictures",
	"nofocus": "for the screenshot tools: the window stays on top (so it renders at full speed) but never takes the keyboard",
	"pad-only": "for tools/clan_shots.gd: stop after the pad transition frames",
	"fold-only": "for tools/reveal_shots.gd: capture the optional fold seam before and after opening",
	"motif": "motif=N: with the feature motifs, try only that section of the audition (from 1)",
	"only": "only=<species>: for tools/flicker_check.gd, measure that monster alone; only=<attack,...>: for tools/sim_dodge.gd; only=<story id,...>: for tools/story_shots.gd; only=ending: for tools/trinket_shots.gd, the true ending",
	"seeds": "seeds=N: for tools/sim_dodge.gd, how many dodges per attack and intensity; for tools/sim_chart.gd, how many floors per biome and depth",
	"at": "at=0.65: for tools/sim_chart.gd, the share of a floor seen at which instinct charts the rest, instead of the data's",
	"csv": "csv=1: for tools/sim_dodge.gd, print CSV lines",
	"boss": "boss=1: for tools/sim_dodge.gd, play each attack as a champion's (its 6200 ms fight, a fifth denser than a usual monster's); for tools/sim_strike.gd, a strike's champion's damage scale",
	"plan": "plan=timed: for tools/sim_dodge.gd, the bot plans over time (it may wait, then step) instead of two steps ahead, and `doomed` reads its next two decisions",
	"charms": "charms=none|rock|dragon: for tools/sim_strike.gd, the party's charm: the rock's slower bar, or the dragon's fire on every strike",
	"swings": "swings=N: for tools/sim_strike.gd, how many swings its per-swing table draws for each hand",
}

## name -> what it does. On by default: `no-<name>` or `<name>=off` turns it off. Add a line here for each new feature.
const FEATURES := {
	"initiated-dialogue": "monsters offer contextual, action-costing social choices at safe combat boundaries",
	"dynamic-moods": "contextual monster intentions and restrained autonomous behavior",
	"dungeon-reveal": "solid floor, wall and ceiling light panels cascade over each cell the first time you see it",
	"flee-cost": "backing away costs gold, and the monster keeps its wounds and holds a grudge",
	"branching": "the stairs offer two ways down to compare: a tougher floor with a purse on the way, a market with a trader, a quiet one with a longer rest, or a single kind's territory",
	"roaming": "monsters take a turn each step you take: slimes drift, bandits patrol, snakes follow, and an angry or wronged one hunts you",
	"heavy-strike": "HEAVY in a fight: a faster line and a smaller mark for a harder hit, which some monsters take worse than others, and a miss leaves you off balance",
	"ambush-prompt": "wait for confirmation after enemy dialogue before continuing combat",
	"motifs": "exploring takes turns with Abdulla's motifs (issue #49), if tools/music/cut_motifs.sh has put them in build/motifs/: nothing ships, so without those files nothing changes",
	"music-set": "a fight plays one of Abdulla's three themes by who it is with (the piano battle for a monster, the boss theme for a champion, the final-boss theme for the last champion) in place of the foe's own tune; `no-music-set` plays every foe its own",
	"clan-requests": "clan members with a request each stand along every floor (rules/envoys.gd), most of them of the clans at home there, in place of the stray asker and the lord on its floor; every request of a clan done opens its teleporter at the stairs, to the hall where its lord is; the quest bar lists what was taken",
	"achievements": "deeds worth keeping are earned with a toast and a badge of their own and stay earned across runs, with a panel on the main menu, the pause menu and K",
	"legacy": "a run that ends leaves embers, which buy boons between runs that every later run starts with",
	"toll": "the gate on the third stairs drops unless someone holds its chain and stays: you pay in health, or leave a friend, which the Last Door may make you regret",
	"wick": "a run opens with a very small witch hopping out of the dark to hand you a heart, and she is your first friend until you lose her",
	"last-door": "the last stairs open only for someone with a friend; alone you can turn back, or take the lonely ending",
	"keepsakes": "a champion out of your way leaves three keepsakes, of which you take one for the rest of the run (rules/keepsakes.gd): more health, a harder strike, a wider perfect mark, a thicker hide, easier nerve, readier mercy, more gold, or one fall forgiven a fight; none on the last floor, and one floor of every run walls three more up in a vault behind a cracked wall (rules/secrets.gd)",
	"follow-through": "with friends, a strike that lands doesn't stop the line: each friend has a mark further along the bar, and a press as the line crosses it is that friend's strike (a HEAVY blow is too quick for them)",
	"nerve": "a dodge with no hit in it, and every close call (stepping off a square in its last moments before it lands), earns nerve: a strike that lands or a SPARE spends it for a harder hit or better odds, and a hit shakes one out of you",
	"mood-attacks": "how a monster feels shows in its attack: a friendly one drops hearts to catch (each heals you and pleases it), a frightened one falters (one hazard in three never comes) and breaks off early",
	"test-room": "TEST ROOM on the main menu: one hall with every kind of monster, an elite of each clan, every champion and a lord asking a favour, each fight starting afresh and nothing kept (rules/test_room.gd); named outright (`test-room`), the game starts in it",
	"gemini-voices": "off unless named: monsters speak in the voices of the Gemini TTS bank (assets/voices/gemini, rendered by tools/voices/render.py gemini), which has every line of every species whose words are fixed, and not the ones that name another monster; a line it lacks is said by the usual bank, and failing that by the made-up voice",
	"skill-combat": "off unless named: SKILLS replaces FIGHT and HEAVY. Skills cost energy, which comes back every turn, some cool down, and none asks for timing (STRIKE, DEFEND, SLAM to start)",
}

## Features that are off unless named on the command line (`skill-combat`, `gemini-voices`): experiments that replace part
## of the game, to be tried beside it rather than in place of it.
const OPT_IN := ["skill-combat", "gemini-voices"]

const OFF_WORDS := ["off", "0", "false", "no"]

static var _flags = null # Dictionary name -> value ("" for a bare flag); null until first use


## Replace the flags with these words (for tools and scenario scripts that pretend a different command line).
## What the real command line says about features stays, so a test suite run with `no-<name>` keeps it however it sets its other flags.
static func set_args(words: PackedStringArray) -> void:
	_flags = _parse(words)
	var real := _parse(OS.get_cmdline_user_args())
	for name in real:
		if not _flags.has(name) and _is_feature_word(name):
			_flags[name] = real[name]


## True when the flag is present.
static func on(name: String) -> bool:
	return _all().has(_declared(name))


## The flag's value (`seed=7` -> "7"), or `default` when it is absent or has no value.
static func value(name: String, default := "") -> String:
	var v: String = _all().get(_declared(name), "")
	return v if v != "" else default


## Whether a feature is on: declared in FEATURES, and not switched off by `no-<name>` or `<name>=off`. One in OPT_IN is on
## only when named.
static func enabled(name: String) -> bool:
	if not FEATURES.has(name):
		push_error("flags: '%s' is not a declared feature (see Flags.FEATURES)" % name)
		return false
	var all := _all()
	if all.has("no-" + name):
		return false
	if all.has(name):
		return not str(all[name]) in OFF_WORDS
	return not OPT_IN.has(name)


## Whether a feature was named outright (`test-room`), not just left on: for one that does more when asked for by name.
static func asked(name: String) -> bool:
	if not FEATURES.has(name):
		push_error("flags: '%s' is not a declared feature (see Flags.FEATURES)" % name)
		return false
	var all := _all()
	return all.has(name) and not all.has("no-" + name) and not str(all[name]) in OFF_WORDS


## The features that are on now, for the logs.
static func enabled_features() -> Array:
	return FEATURES.keys().filter(func(f): return enabled(f))


static func _is_feature_word(name: String) -> bool:
	return FEATURES.has(name) or (name.begins_with("no-") and FEATURES.has(name.substr(3)))


static func _declared(name: String) -> String:
	if not KNOWN.has(name):
		push_error("flags: '%s' is not a declared flag (see Flags.KNOWN)" % name)
	return name


static func _all() -> Dictionary:
	if _flags == null:
		var words := PackedStringArray()
		if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
			words.append(str(JavaScriptBridge.eval("location.search + location.hash", true)))
		words.append_array(OS.get_cmdline_user_args())
		_flags = _parse(words)
	return _flags


## Words may be joined by spaces, `&`, `?` or `#`, and may start with dashes: "--nofx", "?seed=7&nofx".
static func _parse(words: PackedStringArray) -> Dictionary:
	var out := {}
	var splitter := RegEx.create_from_string("[\\s&?#]+")
	for word in words:
		for token in splitter.sub(word, " ", true).split(" ", false):
			var t := token.lstrip("-").to_lower()
			var eq := t.find("=")
			var name := t if eq < 0 else t.substr(0, eq)
			if name == "":
				continue
			if not KNOWN.has(name) and not _is_feature_word(name):
				push_warning("flags: unknown flag '%s' ignored" % name)
				continue
			out[name] = "" if eq < 0 else t.substr(eq + 1)
	print_verbose("flags: %s" % [out])
	return out
