## One dodge phase: the monster attacks for a few seconds and you move a soul around the box (rules/dodge.gd) to stay out
## of the lit squares. Each kind of monster spawns its hazards its own way. Time is in milliseconds on the game's clock.
## `update` spawns and resolves hazards and returns what happened (hurt, shield blocked, sounds) for the game to act on.
##
## A close call: you stood on a square that was about to light and stepped off it in its last moments (Combat.NERVE_WINDOW_MS).
## The run only says so ({"type": "nerve"}); what it is worth is the game's business (stages/dodge.gd). Hazards that began in
## the same moment and are of one kind (the columns of a wall) are one thing: one close call for the lot.
##
## How the foe feels (`mood`, Feelings.mood) shows in any attack: a friendly one drops a heart to catch now and then, and a
## frightened one falters (one hazard in three never comes) and breaks off early.
## An attack is a script in rules/minigames/ with `static func spawn(run, t, rng, events)`, called every update, and optionally
## `static func begin(run, rng)`, called once before the first spawn (to set pillars, lanterns or `mirror`). It keeps its own
## state in `run.mem`. A hazard is {cells, warn, hit, end, kind} from `add_hazard`: it warns from `warn`, hurts from `hit` until
## `end`. What else a hazard may carry is only for the picture (view/overlay.gd):
##   "at": a cell index, where its mark or piece stands
##   "glyph": a chess piece on `at` ("R", "B", "N", "Q", "P"), with lines to its squares while it warns
##   "mark": a thing drawn on `at` while it hurts: "ball", "rock", "head", "bomb", "eye", "arrow" or "fist";
##           with "mark_warn": true also while it warns ("bomb" then counts down in beats of "beat" ms, or seconds)
##   "dir": a Vector2i the arrow or the head points along
##   "shows": ms; it is drawn only from that long before `hit` (a thing moving one square at a time)
##   "flash": ms; while it warns it is drawn only for that long after `warn`, then hidden until it hurts (traps to remember)
##
## A mini-game (rules/stakes.gd, #320) is one of these too, and may be a game of another kind altogether: it has a `level`
## (1 to 5: what it asks of you), a card that names it before anything comes (`lead`), and may take the keys itself with
## `static func key(run, d: Vector2i, t) -> bool` (true: the key was the game's, and the soul stays where it is). What such a
## game needs of the run: `hurt` (a hit, with the same mercy after one as a lit square's), `win` (something done right),
## `finish` (it is over early), `tell` (a sound or a beat from a key), and a hazard's "rule": "still" hurts only someone who
## pressed a key while it was on them, "moving" only someone who has not stepped lately.
extends RefCounted

const Combat = preload("res://src/rules/combat.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const Pace = preload("res://src/rules/pace.gd")
const Rng = preload("res://src/utils/rng.gd")

const DURATION_MS := 5400.0
const DURATION_BOSS_MS := 6200.0
const FIRST_SPAWN_MS := 300.0
const SAFE_MS := 700.0 # no second hit within this long of one
const SAFE_SNAKE_MS := 1100.0 # with the snake's charm
## What a hazard sounds like when it lands, by its kind; any other kind lands quietly (goo, venom, beams).
const HIT_SOUNDS := {"stomp": "hit", "chess": "slash", "light": "holy", "wall": "tick", "bolt": "slash", "rock": "hit", "blast": "hit", "fire": "hit"}
const WARN_BANDIT_SCALE := 1.3 # the bandit's charm keeps warnings lit longer (not stomps: those follow the beat)
const CATCHES := ["star", "pad", "heart", "fuse"] # what is there to be caught, not dodged
const MOVING_GRACE_MS := 300.0 # a hazard with the rule "moving" spares someone who stepped this lately
## How much faster each level of a mini-game runs, by level (1 to 5); an attack of a monster's own is level 1.
const LEVEL_SPEED := [1.0, 1.0, 1.08, 1.16, 1.24, 1.32]
## Mini-games that are not "lit squares hurt, and you can walk off one": the box's own checks of fairness (tools/kinds_test.gd)
## don't read them, and each is checked by its own rule (tools/minigames_test.gd).
const OWN_RULES := ["beats", "bite", "dash", "dig", "echo", "freeze", "guard", "leap", "sigils", "statues", "sway", "volley"]
const AFRAID_DURATION := 0.75 # a frightened monster breaks off early
const AFRAID_FALTERS := 3 # and one hazard in this many never comes
const GIFT_FIRST_MS := 900.0 # a friendly monster's first heart
const GIFT_EVERY_MS := 1300.0
const GIFT_WARN_MS := 700.0
const GIFT_STAYS_MS := 1100.0
const MINI_GAMES := {
	"bullet": preload("res://src/rules/minigames/goo.gd"),
	"chess": preload("res://src/rules/minigames/chess.gd"),
	"dance": preload("res://src/rules/minigames/dance.gd"),
	"gates": preload("res://src/rules/minigames/gates.gd"),
	"rhythm": preload("res://src/rules/minigames/rhythm.gd"),
	"shadow": preload("res://src/rules/minigames/shadow.gd"),
	"stars": preload("res://src/rules/minigames/stars.gd"),
	"bombs": preload("res://src/rules/minigames/bombs.gd"),
	"bounce": preload("res://src/rules/minigames/bounce.gd"),
	"brood": preload("res://src/rules/minigames/brood.gd"),
	"crossfire": preload("res://src/rules/minigames/crossfire.gd"),
	"crush": preload("res://src/rules/minigames/crush.gd"),
	"fire": preload("res://src/rules/minigames/fire.gd"),
	"gaze": preload("res://src/rules/minigames/gaze.gd"),
	"golem": preload("res://src/rules/minigames/golem.gd"),
	"hypno": preload("res://src/rules/minigames/hypno.gd"),
	"pawns": preload("res://src/rules/minigames/pawns.gd"),
	"puddles": preload("res://src/rules/minigames/puddles.gd"),
	"quake": preload("res://src/rules/minigames/quake.gd"),
	"queen": preload("res://src/rules/minigames/queen.gd"),
	"rockfall": preload("res://src/rules/minigames/rockfall.gd"),
	"roll": preload("res://src/rules/minigames/roll.gd"),
	"slither": preload("res://src/rules/minigames/slither.gd"),
	"spit": preload("res://src/rules/minigames/spit.gd"),
	"split": preload("res://src/rules/minigames/split.gd"),
	"tide": preload("res://src/rules/minigames/tide.gd"),
	"traps": preload("res://src/rules/minigames/traps.gd"),
	"twin": preload("res://src/rules/minigames/twin.gd"),
	"venom": preload("res://src/rules/minigames/venom.gd"),
	"beats": preload("res://src/rules/minigames/beats.gd"),
	"bite": preload("res://src/rules/minigames/bite.gd"),
	"dash": preload("res://src/rules/minigames/dash.gd"),
	"dig": preload("res://src/rules/minigames/dig.gd"),
	"echo": preload("res://src/rules/minigames/echo.gd"),
	"freeze": preload("res://src/rules/minigames/freeze.gd"),
	"fuses": preload("res://src/rules/minigames/fuses.gd"),
	"guard": preload("res://src/rules/minigames/guard.gd"),
	"leap": preload("res://src/rules/minigames/leap.gd"),
	"sigils": preload("res://src/rules/minigames/sigils.gd"),
	"statues": preload("res://src/rules/minigames/statues.gd"),
	"sway": preload("res://src/rules/minigames/sway.gd"),
	"volley": preload("res://src/rules/minigames/volley.gd"),
}

var genre := ""
var intensity := 1.0
var t0 := 0.0
var end_t := 0.0
var soul := Vector2i(3, 3)
var hazards: Array = [] # {cells: {index: true}, warn, hit, end, kind, sounded, ...}
var next_t := 0.0
var beat := -1
var pad := Vector2i(3, 3) # where the dance's light last was
var blocked := {} # pillar cells in the shadow box
var iframes := 0.0
var shield := false # the slime's charm absorbs the first hit
var burning: Array = [] # the trinkets' colours when all of them are held at the last champion (rules/trinkets.gd): your soul is on fire, and what it touches burns away instead of hurting
var burn_flash := -1e9 # when something last burned away on it
var hit_flash := -1e9
var block_flash := -1e9
var pulse := 0.0
var boss := false
var guard := 0 # what the party takes off each hit
var foe_turn := 0
var bandit_charm := false
var snake_charm := false
var pace := 1.0 # below 1 the hazards come further apart and warn for longer (rules/pace.gd)
var elite_damage := 0 # what a clan's elite adds to each hit (rules/clans.gd)
var mood := "" # how the foe feels as it attacks (Feelings.mood), "" for a plain run
var close_calls := 0 # how many this dodge
var hits := 0 # how many hits landed this dodge (a hit the slime's charm took is not one)
var nerve_flash := -1e9 # when the last close call was
var nerve_window: float = Combat.NERVE_WINDOW_MS # how long before a hazard lands a step off it is a close call
var _nerved := {} # group -> true: what has given its close call
var _pending: Array = [] # what a step taken between two updates has to say
var _added := 0 # hazards asked for, for the faltering
var _next_gift := 0.0
var mem := {} # the attack's own state (rules/minigames/)
var mirror := false # the controls are turned round: left goes right and up goes down (the hypnocoil)
var lanterns: Array = [] # each lantern's starting angle on its orbit (Dodge.lantern_at); the shadow box has one
var begun := false
var level := 1 # what a mini-game asks, 1..5 (rules/stakes.gd); an attack of a monster's own is 1
var why: Array = [] # why the level is what it is, in the card's words (Stakes.level)
var prize := 0 # what each thing caught heals over its usual 1: a clan that likes you plays for more
var lead := 0.0 # how long the card that names a mini-game stands before the first thing comes; `t0` is when it goes
var taps := false # a game of presses: a held key says nothing more
var free := false # the game draws you itself (a shield, a float, a rope): no soul on a square
var hearts := true # whether a friendly foe's hearts can be dropped here (not where you can't walk to one)
var needs := 0 # how many things done right the game asks before it counts as played well (Stakes.learn)
var wins := 0 # how many things were done right this dodge: caught, blocked, struck on the beat
var pressed_at := -1e9 # when a key was last pressed, moved or not (the rule "still")
var moved_at := -1e9 # when you last stepped to another square (the rule "moving")
var rock := {} # square -> hits left before it gives (the dig): each is in `blocked` too
var _now := -1.0 # the time of the key being read, for `move`


## `elite` is what a clan's elite adds ({intensity, damage}, Clans.elite()), or {} for anyone else. `foe_mood` is how it feels.
## `stakes` is what a mini-game is played for ({level, why, prize, lead}, Stakes.level), or {} for an attack.
static func start(genre_id: String, pressure: float, boss_fight: bool, foe_turn_count: int, t: float, charms: Dictionary, dodge_pace := 1.0, elite := {}, foe_mood := "", stakes := {}):
	var run = new()
	run.level = clampi(int(stakes.get("level", 1)), 1, LEVEL_SPEED.size() - 1)
	run.why = stakes.get("why", [])
	run.prize = int(stakes.get("prize", 0))
	run.lead = float(stakes.get("lead", 0.0))
	t += run.lead # the card stands first: the game's own clock starts when it goes
	run.pace = dodge_pace
	run.genre = genre_id
	run.mood = foe_mood
	run._next_gift = t + GIFT_FIRST_MS
	run.intensity = Combat.dodge_intensity(pressure, boss_fight) * float(elite.get("intensity", 1.0))
	run.elite_damage = int(elite.get("damage", 0))
	run.t0 = t
	run.end_t = t + (DURATION_BOSS_MS if boss_fight else DURATION_MS) * (Pace.DURATION_SCALE if dodge_pace < 1.0 else 1.0) * (AFRAID_DURATION if foe_mood == "afraid" else 1.0)
	run.next_t = t + FIRST_SPAWN_MS
	run.boss = boss_fight
	run.foe_turn = foe_turn_count
	run.shield = charms.get("slime", false)
	run.bandit_charm = charms.get("bandit", false)
	run.snake_charm = charms.get("snake", false)
	if genre_id == "shadow":
		run.blocked = Dodge.pillar_set()
		run.lanterns = [Dodge.LANTERN_START_ANGLE]
	print_verbose("dodge: %s, intensity %.2f, boss %s, level %d" % [genre_id, run.intensity, boss_fight, run.level])
	return run


## How fast a mini-game runs: the monster's press, the pace and the level, all together. 1.0 is a usual monster at the classic
## pace on level 1.
func speed() -> float:
	return intensity * pace * LEVEL_SPEED[level]


## The same for anything read against a person's hands (a beat, a window to press in): the root of it, as the rhythm's beat
## has always been, so a hard press quickens a game without asking for what hands can't do.
func tempo() -> float:
	return sqrt(intensity * pace) * LEVEL_SPEED[level]


## A key at `now`, an arrow as (dc, dr). A mini-game with keys of its own takes it (`static func key`); otherwise it is a step.
## `nerve` is whether a step is looked at as a close call; `held` is a key kept down saying itself again.
func press(dc: int, dr: int, now: float, nerve := true, held := false) -> void:
	if now < t0 or (taps and held):
		return # the card is still up, or the game counts presses
	pressed_at = now
	_now = now
	var game: Script = MINI_GAMES.get(genre)
	if game == null or not has_key(game) or not game.key(self, Vector2i(dc, dr), now):
		move(dc, dr, now if nerve else -1.0)
	_now = -1.0


## A hit from a mini-game's own rule (a missed beat, an arrow let through): as a lit square's, with the same safety after one
## and the slime's charm taking the first. True when it landed. `events` is `update`'s; a key's goes with the next update.
func hurt(t: float, events = null) -> bool:
	var out: Array = _pending if events == null else events
	if t <= iframes:
		return false
	iframes = t + (SAFE_SNAKE_MS if snake_charm else SAFE_MS)
	if shield:
		shield = false
		block_flash = t
		out.append({"type": "shield"})
		return false
	hit_flash = t
	hits += 1
	out.append({"type": "hurt", "damage": maxi(1, (Combat.DODGE_DAMAGE_BOSS if boss else Combat.DODGE_DAMAGE) + elite_damage - guard)})
	return true


## Something done right in a mini-game. Every `every` of them is a prize: a star, which heals (stages/dodge.gd).
func win(events = null, every := 1, sound := "tick") -> void:
	var out: Array = _pending if events == null else events
	wins += 1
	if wins % maxi(1, every) == 0:
		out.append({"type": "star"})
		out.append({"type": "sound", "name": "good"})
	elif sound != "":
		out.append({"type": "sound", "name": sound})


## What a key has to say (a sound, a beat): it goes out with the next update.
func tell(event: Dictionary) -> void:
	_pending.append(event)


## The mini-game is done before its time: the box closes `after` ms from `t`.
func finish(t: float, after := 450.0) -> void:
	end_t = minf(end_t, t + after)


## The time a mini-game lasts is its own to say: `ms` from when its card went, kept as short as a frightened foe makes it.
func lasts(ms: float) -> void:
	end_t = t0 + ms * (AFRAID_DURATION if mood == "afraid" else 1.0)


## A step. Given the time `t` it is also looked at as a close call (see the top of the file); without it, it only moves. When
## the box is mirrored (`mirror`) it goes the other way.
func move(dc: int, dr: int, t := -1.0) -> void:
	var c := soul + (Vector2i(-dc, -dr) if mirror else Vector2i(dc, dr))
	if Dodge.in_box(c.x, c.y) and not blocked.has(Dodge.index(c.x, c.y)):
		if t >= 0.0:
			_close_call(Dodge.index(soul.x, soul.y), Dodge.index(c.x, c.y), t)
		soul = c
		if _now >= 0.0:
			moved_at = _now


## Stepping from square `from` to `to` at `t`: a close call for each thing about to land on `from` that `to` is clear of.
func _close_call(from: int, to: int, t: float) -> void:
	for h in hazards:
		if h.kind in CATCHES or h.has("rule") or t >= h.hit or h.hit - t > nerve_window:
			continue
		if not h.cells.has(from) or h.cells.has(to) or _nerved.has(h.group):
			continue
		_nerved[h.group] = true
		close_calls += 1
		nerve_flash = t
		_pending.append({"type": "nerve"})
		print_verbose("dodge: close call, %.0f ms before a %s landed" % [h.hit - t, h.kind])


func is_over(t: float) -> bool:
	return t >= end_t


## Advances to time `t`. Returns events: {"type": "sound", "name"}, {"type": "beat"}, {"type": "hurt", "damage"},
## {"type": "shield"}, {"type": "nerve"} (a close call), {"type": "star"} and {"type": "heart"} (caught). The caller applies
## damage and decides what each is worth.
func update(t: float, rng: Rng) -> Array:
	var events: Array = _pending
	_pending = []
	if t < t0:
		return events # the card that names the mini-game is up: nothing comes yet
	_spawn(t, rng, events)
	var here := Dodge.index(soul.x, soul.y)
	for h in hazards:
		if t >= h.hit and not h.sounded:
			h.sounded = true
			events.append({"type": "sound", "name": HIT_SOUNDS.get(h.kind, "")})
		if h.kind in CATCHES:
			if t >= h.hit and t < h.end and h.cells.has(here) and not h.get("taken", false):
				h.taken = true
				if h.kind == "fuse":
					continue # snuffed: the game that lit it says what that is worth (minigames/fuses.gd)
				if h.kind != "heart":
					wins += 1
				events.append({"type": "heart" if h.kind == "heart" else "star"})
				events.append({"type": "sound", "name": "good"})
			continue
		if not burning.is_empty() and t >= h.hit and t < h.end and h.cells.has(here): # on fire: the thing burns away
			h.end = t
			burn_flash = t
			events.append({"type": "burned", "kind": h.kind})
			events.append({"type": "sound", "name": "holy"})
			continue
		if t >= h.hit and t < h.end and h.cells.has(here) and _breaks(h, t):
			hurt(t, events)
	hazards = hazards.filter(func(h): return t < h.end)
	return events


## Whether standing on `h` while it is lit hurts now. A plain hazard always does. One with the rule "still" (a cold thing, a
## stare) only hurts someone who pressed a key since it came over them; one with the rule "moving" (a hot thing) only someone
## who has not stepped to another square in the last moments.
func _breaks(h: Dictionary, t: float) -> bool:
	match str(h.get("rule", "")):
		"still":
			return pressed_at >= h.hit
		"moving":
			return t - moved_at > MOVING_GRACE_MS
	return true


func add_hazard(t: float, cells: Array, warn_ms: float, hit_ms: float, kind: String, extra := {}) -> void:
	if not kind in CATCHES:
		_added += 1
		if mood == "afraid" and _added % AFRAID_FALTERS == 0:
			return # it flinched: this one never comes
	if kind != "stomp" and bandit_charm:
		warn_ms *= WARN_BANDIT_SCALE
	warn_ms /= pace if kind != "stomp" else 1.0 # a stomp's warning is its beats, which are slowed already
	var live := {}
	for k in cells:
		if not blocked.has(k):
			live[k] = true
	var h := {"cells": live, "warn": t, "hit": t + warn_ms, "end": t + warn_ms + hit_ms, "kind": kind, "sounded": false, "group": "%s@%d" % [kind, roundi(t)]}
	h.merge(extra, true)
	hazards.append(h)


## Each kind of attack is a mini-game of its own (rules/minigames/): it adds this run's hazards as time passes.
func _spawn(t: float, rng: Rng, events: Array) -> void:
	if not MINI_GAMES.has(genre):
		push_error("dodge: no mini-game '%s'" % genre)
		return
	var game: Script = MINI_GAMES[genre]
	if not begun:
		begun = true
		if has_begin(game):
			game.begin(self, rng)
	game.spawn(self, t, rng, events)
	if hearts and mood == "friendly" and t >= _next_gift:
		_drop_heart(t, rng)


## A friendly monster's attack, whichever it is, drops a heart now and then on a square nothing is coming for.
func _drop_heart(t: float, rng: Rng) -> void:
	_next_gift = t + GIFT_EVERY_MS
	var clear := []
	for k in Dodge.COLS * Dodge.ROWS:
		if not blocked.has(k) and not hazards.any(func(h): return not h.kind in CATCHES and h.cells.has(k)):
			clear.append(k)
	if clear.is_empty():
		return
	var at: int = rng.pick(clear)
	add_hazard(t, [at], GIFT_WARN_MS * pace, GIFT_STAYS_MS, "heart", {"at": at}) # (add_hazard undoes the pace: a heart falls as fast for anyone)


static var _with_begin := {}
static var _with_key := {}


## Whether a mini-game takes the keys itself (`static func key(run, d, t) -> bool`).
static func has_key(game: Script) -> bool:
	if not _with_key.has(game):
		_with_key[game] = game.get_script_method_list().any(func(m): return m.name == "key")
	return _with_key[game]


## Whether an attack's script sets itself up first (`static func begin(run, rng)`).
static func has_begin(game: Script) -> bool:
	if not _with_begin.has(game):
		_with_begin[game] = game.get_script_method_list().any(func(m): return m.name == "begin")
	return _with_begin[game]
