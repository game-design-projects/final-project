## Dance: a pad of light moves a step on every beat, with the next one shown a beat ahead. On it when the beat lands, you heal a
## little (dodge_run.gd sees to it); every fourth beat something stomps as well, so you can't only watch your feet. A higher
## level quickens the beat and stomps more often: every third beat, then every second. Then the light never steps into a stomp
## that lands with it, so the dance can always be kept.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 640.0
const ON_THE_BEAT_MS := 220.0 # how long a pad stays good after its beat
const STOMP_EVERY := 4 # at level 1
const STOMPS := [STOMP_EVERY, STOMP_EVERY, 3, 3, 2, 2] # by level (1 to 5): a stomp every this many beats
const LANDS_WITH_MS := 100.0 # a stomp landing this close to a light's beat lands with it


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var beat_ms: float = BEAT_MS / run.tempo()
	var b := floori((t - run.t0) / beat_ms)
	if b <= run.beat:
		return
	run.beat = b
	run.pulse = t
	events.append({"type": "beat"})
	events.append({"type": "sound", "name": "tick"})
	var stomped := {} if run.level == 1 else _stomped_at(run, t + beat_ms)
	run.pad = _next_pad(run.pad, rng, stomped)
	var at := Dodge.index(run.pad.x, run.pad.y)
	run.add_hazard(t, [at], beat_ms * run.pace, ON_THE_BEAT_MS, "pad", {"at": at}) # (add_hazard undoes the pace: it stays a beat)
	var every: int = STOMPS[run.level]
	if b % every == every - 1:
		var pattern: int = (b * 5 + run.foe_turn % 3) % Dodge.stomp_count()
		var cells: Array = Dodge.stomp_cells(pattern, run.soul).filter(func(k): return k != at)
		run.add_hazard(t, cells, beat_ms * 2.0, 240.0, "stomp", {"beat_hit": true})
		if run.level > 1:
			print_verbose("dance: beat %d stomps (pattern %d), the light on %d" % [b, pattern, at])


## The squares a stomp lands on at `when`: where the light must not step.
static func _stomped_at(run, when: float) -> Dictionary:
	var out := {}
	for h in run.hazards:
		if h.kind == "stomp" and absf(h.hit - when) < LANDS_WITH_MS:
			out.merge(h.cells)
	return out


## One step on from where the pad was, inside the box, and off any square in `stomped` while there is another way.
static func _next_pad(from: Vector2i, rng: Rng, stomped := {}) -> Vector2i:
	var ways := []
	var safe := []
	for d in FloorMap.DIRS:
		if Dodge.in_box(from.x + d.x, from.y + d.y):
			ways.append(from + d)
			if not stomped.has(Dodge.index(from.x + d.x, from.y + d.y)):
				safe.append(from + d)
	return rng.pick(safe if not safe.is_empty() and safe.size() < ways.size() else ways)
