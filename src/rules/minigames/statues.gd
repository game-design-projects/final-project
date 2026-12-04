## Statues: you start at the left edge and a star waits at the right. An eye over the box opens and shuts. While it is shut,
## walk; while it is open, touch nothing: any key then hurts. The eye takes a moment to open (its warning, with a sound), so
## there is always time to stop. Reaching the star heals, and the next one waits at the far side, so you cross back. Level 3
## brings feints (the eye starts to open and shuts again), level 4 a few pillars in the way, level 5 shorter times shut.
## Someone who never reaches a star is hit once at the end. The whole of the eye's comings and goings is laid out at the start
## (`mem.eye`), so the picture (view/minis/statues.gd) and the hazards agree to the millisecond.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const START := Vector2i(0, 3)
const FIRST_SHUT_MS := 1000.0 # from the card going to the eye first stirring
const SHUT_MS := [700.0, 1200.0] # how long it stays shut, divided by speed()
const SHUT_L5 := 0.7 # level 5 keeps it shut for this much of that
const OPEN_MS := [600.0, 1000.0] # how long it stays open
const OPENING_MS := 520.0 # the lids parting: the warning, divided by tempo() (and slowed by the pace)
const OPENING_LEAST_MS := 400.0 # never less, before the pace
const CLOSING_MS := 160.0 # the lids coming down after it has looked
const FEINTS_FROM := 3
const FEINT_ODDS := [0.0, 0.0, 0.0, 0.3, 0.35, 0.4]
const FEINT_PART := 0.55 # how far into its opening a feint gets before it shuts again
const PILLARS := [0, 0, 0, 0, 3, 4] # by level
const PILLAR_COLS := [2, 4] # the columns pillars stand in
const LASTS_MS := 6400.0
const LATE_HIT_MS := 250.0 # before the end, someone with no star yet is hit


static func begin(run, rng: Rng) -> void:
	run.needs = 1
	run.lasts(LASTS_MS)
	run.soul = START
	for i in PILLARS[run.level]:
		for attempt in 8:
			var k := Dodge.index(rng.int_range(PILLAR_COLS[0], PILLAR_COLS[1]), rng.int_range(0, Dodge.ROWS - 1))
			if not run.blocked.has(k):
				run.blocked[k] = true
				break
	run.mem = {"eye": _lay_out(run, rng), "star": _star_at(run, rng, Dodge.COLS - 1), "punished": false, "added": 0, "got": -1e9, "last": START}
	print_verbose("statues: level %d, %d openings, %d pillars" % [run.level, run.mem.eye.filter(func(e): return not e.feint).size(), run.blocked.size()])


## The eye's openings from the card to the end: each {from (the lids start to part), hit (wide open: keys hurt), shut (the
## lids start down), done (shut again), feint}. A feint has no hit: it shuts from part way.
static func _lay_out(run, rng: Rng) -> Array:
	var out := []
	var opening: float = maxf(OPENING_LEAST_MS, OPENING_MS / run.tempo()) / run.pace
	var shut_scale: float = (SHUT_L5 if run.level >= 5 else 1.0) / run.speed()
	var t: float = run.t0 + FIRST_SHUT_MS / run.speed()
	while t < run.end_t:
		if run.level >= FEINTS_FROM and not out.is_empty() and rng.chance(FEINT_ODDS[run.level]):
			var part := opening * FEINT_PART
			out.append({"from": t, "hit": -1.0, "shut": t + part, "done": t + part + CLOSING_MS, "feint": true})
			t += part + CLOSING_MS
		else:
			var open: float = rng.int_range(int(OPEN_MS[0]), int(OPEN_MS[1])) / run.pace
			out.append({"from": t, "hit": t + opening, "shut": t + opening + open, "done": t + opening + open + CLOSING_MS, "feint": false})
			t += opening + open + CLOSING_MS
		t += rng.int_range(int(SHUT_MS[0]), int(SHUT_MS[1])) * shut_scale
	return out


## Where the next star waits: column `col`, a row with nothing standing on it.
static func _star_at(run, rng: Rng, col: int) -> Vector2i:
	var rows := []
	for r in Dodge.ROWS:
		if not run.blocked.has(Dodge.index(col, r)) and Vector2i(col, r) != run.soul:
			rows.append(r)
	return Vector2i(col, rng.pick(rows))


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var eye: Array = mem.eye
	while mem.added < eye.size() and t >= eye[mem.added].from:
		var e: Dictionary = eye[mem.added]
		mem.added += 1
		events.append({"type": "sound", "name": "alert"})
		if e.feint:
			print_verbose("statues: the eye stirs and shuts again")
			continue
		var cells := range(Dodge.COLS * Dodge.ROWS)
		var warn: float = (e.hit - t) * run.pace / (run.WARN_BANDIT_SCALE if run.bandit_charm else 1.0) # add_hazard divides these out
		run.add_hazard(t, cells, warn, e.shut - e.hit, "eye", {"rule": "still", "own": true})
	if run.soul == mem.star:
		run.win(events, 1)
		mem.got = t
		mem.last = mem.star
		mem.star = _star_at(run, rng, 0 if mem.star.x > 0 else Dodge.COLS - 1)
		print_verbose("statues: a star reached, the next at %s" % mem.star)
	if run.wins == 0 and not mem.punished and t >= run.end_t - LATE_HIT_MS:
		mem.punished = true
		run.hurt(t, events)
		print_verbose("statues: no star reached")


## The eye as it is at `t`: how open (0 shut to 1 wide), and whether it is wide open (keys hurt). The picture and the bot read it.
static func eye_at(run, t: float) -> Dictionary:
	for e in run.mem.get("eye", []):
		if t < e.from or t >= e.done:
			continue
		if t >= e.shut:
			var top: float = 1.0 if not e.feint else FEINT_PART
			return {"open": top * (1.0 - (t - e.shut) / CLOSING_MS), "wide": false, "stirring": false}
		if e.feint:
			return {"open": (t - e.from) / (e.shut - e.from) * FEINT_PART, "wide": false, "stirring": true}
		if t < e.hit:
			return {"open": (t - e.from) / (e.hit - e.from), "wide": false, "stirring": true}
		return {"open": 1.0, "wide": true, "stirring": false}
	return {"open": 0.0, "wide": false, "stirring": false}
