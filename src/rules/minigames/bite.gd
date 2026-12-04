## The Line: a float sits on the water. After a wait it goes under with a sound: a bite, and any arrow pulls the fish in, if
## it comes before the bite's window shuts. A bite left alone pulls you in instead (a hit). A pull with nothing biting scares
## the fish at level 1 (the next bite comes later) and is a hit from level 2. From level 2 there are nibbles: the float dips
## half way and comes back, without a sound, to catch an eager hand; from level 4 more of them, and one just before a bite.
## Bites keep coming until the time is up.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const WAIT_MS := [900.0, 1900.0] # from one bite (or the start) to the next, divided by tempo()
const WINDOW_MS := [520.0, 470.0, 420.0, 370.0, 330.0] # how long a bite can be pulled in, by level, divided by tempo()
const WINDOW_LEAST_MS := 260.0
const NIBBLE_MS := 300.0 # how long a nibble's dip lasts, divided by tempo()
const NIBBLES := [[0, 0], [0, 1], [1, 1], [1, 2], [2, 2]] # by level: how many nibbles a wait has, least and most
const CLOSE_FROM := 4 # from this level the last nibble comes just before the bite
const CLOSE_GAP_MS := [260.0, 420.0] # from a close nibble's end to the bite
const NIBBLE_ROOM_MS := 380.0 # a wait is this much longer for each nibble in it, divided by tempo()
const NIBBLE_APART_MS := 320.0 # the least time between two nibbles (and between a nibble and the bite)
const CALM_MS := 700.0 # a pull this soon after the card goes only scares the fish
const SCARE_MS := 700.0 # how much later the next bite comes after a pull scared the fish
const MISSED_REST_MS := 900.0 # after a bite got away, the next wait is this much longer
const CAUGHT_SHOWS_MS := 500.0 # the line stays taut and the fish in the air this long after a catch


static func begin(run, _rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.mem = {"phase": "plan", "from": run.t0, "extra": 0.0, "bite_at": INF, "window": 0.0, "nibbles": [], "caught": 0,
		"caught_at": -1e9, "missed_at": -1e9, "scared_at": -1e9, "pulled_at": -1e9}
	print_verbose("bite: level %d, a window of %.0f ms" % [run.level, window(run)])


## How long a bite can be pulled in at this level and pace.
static func window(run) -> float:
	return maxf(WINDOW_LEAST_MS, WINDOW_MS[run.level - 1] / run.tempo())


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.phase == "plan":
		_plan(run, rng)
	if mem.phase == "wait" and t >= mem.bite_at:
		mem.phase = "bite"
		events.append({"type": "sound", "name": "alert"})
		print_verbose("bite: a bite, %.0f ms to pull" % mem.window)
	elif mem.phase == "bite" and t >= mem.bite_at + mem.window:
		run.hurt(t, events)
		mem.missed_at = t
		mem.phase = "plan"
		mem.from = t
		mem.extra = MISSED_REST_MS
		print_verbose("bite: the fish got away and pulled you in")


## The next bite and its nibbles, from `mem.from`. One that could not be pulled in before the end never comes.
static func _plan(run, rng: Rng) -> void:
	var mem: Dictionary = run.mem
	var tempo: float = run.tempo()
	var lvl: int = run.level - 1
	var count: int = rng.int_range(NIBBLES[lvl][0], NIBBLES[lvl][1])
	var nibble: float = NIBBLE_MS / tempo
	var wait: float = lerpf(WAIT_MS[0], WAIT_MS[1], rng.real()) / tempo + count * NIBBLE_ROOM_MS / tempo
	var bite_at: float = mem.from + mem.extra + wait
	var nibbles: Array = []
	var latest: float = bite_at - nibble - NIBBLE_APART_MS
	if count > 0 and run.level >= CLOSE_FROM:
		var close_start: float = bite_at - lerpf(CLOSE_GAP_MS[0], CLOSE_GAP_MS[1], rng.real()) - nibble
		nibbles.append(close_start)
		latest = close_start - nibble - NIBBLE_APART_MS
		count -= 1
	var earliest: float = mem.from + mem.extra + 250.0
	for i in count:
		if latest <= earliest:
			break
		var at: float = lerpf(earliest, latest, rng.real())
		nibbles.append(at)
		latest = at - nibble - NIBBLE_APART_MS
	nibbles.sort()
	mem.nibbles = nibbles
	mem.nibble_ms = nibble
	mem.window = window(run)
	mem.extra = 0.0
	if bite_at + mem.window > run.end_t - 60.0:
		mem.phase = "done"
		mem.bite_at = INF
		return
	mem.bite_at = bite_at
	mem.phase = "wait"
	print_verbose("bite: next bite in %.0f ms, %d nibbles before it" % [bite_at - mem.from, nibbles.size()])


## Any arrow pulls the line.
static func key(run, _d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("phase"):
		return true
	mem.pulled_at = t
	if mem.phase == "bite" and t < mem.bite_at + mem.window:
		mem.caught += 1
		mem.caught_at = t
		mem.phase = "plan"
		mem.from = t
		run.win(null, 1, "good")
		print_verbose("bite: pulled in %.0f ms after the bite" % (t - mem.bite_at))
		return true
	mem.scared_at = t
	if mem.phase == "wait":
		mem.bite_at += SCARE_MS
		var later: Array = []
		for n in mem.nibbles:
			later.append(n + SCARE_MS)
		mem.nibbles = later
	if run.level >= 2 and t >= run.t0 + CALM_MS:
		run.hurt(t)
		print_verbose("bite: pulled with nothing biting")
	else:
		run.tell({"type": "sound", "name": "bump"})
	return true


## How far under the float is at `t`: 0 sitting, 0.5 at the bottom of a nibble, 1 gone under in a bite.
static func dip(run, t: float) -> float:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") == "bite" and t >= mem.bite_at:
		return 1.0
	var d := 0.0
	for n in mem.get("nibbles", []):
		var p: float = (t - n) / float(mem.nibble_ms)
		if p > 0.0 and p < 1.0:
			d = maxf(d, 0.5 * sin(p * PI))
	return d
