## Runaway: you can't stop. The soul runs a square at a time in its heading all by itself, and the arrows only turn it.
## Running into the box's edge or a pillar hurts, and you stagger back the way you came. One star lies somewhere at a time;
## run over it to catch it and the next one falls (if you don't, it goes after a while and another falls). From level 2 goo
## splashes as it does among the stars, often on the way you are going; from level 3 two to four pillars stand in the box
## (never in the row or column you start on, so the first run is clear); level 5 runs quicker.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 300.0 # a square, at speed 1
const QUICK := [1.0, 1.0, 1.0, 1.0, 1.0, 1.15] # by level: level 5 runs quicker still
const STEP_FASTEST := 170.0 # never so quick that a turn can't be made between two squares
const START_MS := 500.0 # the first step: time to see which way you face
const BUMP_HOLD_MS := 600.0 # after running into something you stand dazed this long before running back
const STAR_FIRST_MS := 150.0
const STAR_FALL_MS := 450.0
const STAR_STAYS_MS := 1600.0 # at tempo 1
const STAR_AGAIN_MS := 200.0 # the next star falls this long after one is caught or gone
const STAR_NEAREST := 2 # squares from you, at least
const GOO_FIRST_MS := 1400.0
const GOO_EVERY_MS := 1500.0 # at speed 1
const GOO_WARN_MS := 950.0
const GOO_HIT_MS := 260.0
const GOO_AIMED := 0.5 # how often goo falls on the way you are going
const GOO_AHEAD := 3 # that many squares ahead
const HOLD_MS := 1600.0 # after a hit no goo comes for this long (so running into the walls and nothing else costs a few hits)
const PILLARS_FEWEST := [0, 0, 0, 2, 3, 3] # by level
const PILLARS_MOST := [0, 0, 0, 3, 3, 4]
const DIRS := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = 1
	run.soul = Vector2i(3, 3)
	var heading: Vector2i = rng.pick(DIRS)
	if run.level >= 3:
		_pillars(run, rng, rng.int_range(PILLARS_FEWEST[run.level], PILLARS_MOST[run.level]))
	run.mem = {"heading": heading, "step": step_ms(run), "next": run.t0 + START_MS, "last": run.t0, "star": {}, "star_next": run.t0 + STAR_FIRST_MS,
		"goo_next": run.t0 + GOO_FIRST_MS, "hits": 0, "trail": [], "bump_at": -1e9, "bump_dir": Vector2i.ZERO}
	print_verbose("runaway: level %d, %.0f ms a square, %d pillars, heading %s" % [run.level, step_ms(run), run.blocked.size(), heading])


static func step_ms(run) -> float:
	return maxf(STEP_MS / (run.speed() * QUICK[run.level]), STEP_FASTEST)


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if run.hits > mem.hits:
		mem.hits = run.hits
		mem.goo_next = maxf(mem.goo_next, t + HOLD_MS)
	var guard := 0
	while t >= mem.next and guard < 4:
		guard += 1
		_run_on(run, t, events)
	_star(run, t, rng)
	if run.level >= 2 and t >= mem.goo_next:
		mem.goo_next = t + GOO_EVERY_MS / run.speed()
		_goo(run, t, rng)


## The arrows only turn you; you go that way at your next square.
static func key(run, d: Vector2i, _t: float) -> bool:
	if not run.mem.is_empty():
		run.mem.heading = d
	return true


## Where the run takes you next: the square ahead, or nothing (an edge or a pillar).
static func ahead(run) -> Vector2i:
	return run.soul + Vector2i(run.mem.heading)


static func open(run, c: Vector2i) -> bool:
	return Dodge.in_box(c.x, c.y) and not run.blocked.has(Dodge.index(c.x, c.y))


static func _run_on(run, t: float, events: Array) -> void:
	var mem: Dictionary = run.mem
	var at: float = mem.next
	var to := ahead(run)
	mem.last = at
	if open(run, to):
		mem.trail.append(run.soul)
		if mem.trail.size() > 4:
			mem.trail.pop_front()
		run.soul = to
		mem.next = at + mem.step
		return
	mem.bump_at = at
	mem.bump_dir = mem.heading
	mem.heading = -Vector2i(mem.heading)
	mem.next = at + mem.step + BUMP_HOLD_MS
	mem.trail.clear()
	events.append({"type": "sound", "name": "bump"})
	run.hurt(t, events)
	print_verbose("runaway: ran into %s at %s" % ["a pillar" if Dodge.in_box(to.x, to.y) else "the edge", run.soul])


## One star at a time: when it is caught or gone, the next falls a little later on a square a few steps away.
static func _star(run, t: float, rng: Rng) -> void:
	var mem: Dictionary = run.mem
	var star: Dictionary = mem.star
	if not star.is_empty():
		if star.get("taken", false):
			print_verbose("runaway: a star caught (%d)" % run.wins)
		elif t < star.end:
			return
		mem.star = {}
		mem.star_next = t + STAR_AGAIN_MS
	if t < mem.star_next:
		return
	var stays: float = STAR_STAYS_MS / run.tempo()
	var reach := maxi(STAR_NEAREST, floori((STAR_FALL_MS + stays) / mem.step) - 1)
	var spots := []
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
		var d := absi(c.x - run.soul.x) + absi(c.y - run.soul.y)
		if run.blocked.has(k) or d < STAR_NEAREST or d > reach or _gooed(run, k, t):
			continue
		spots.append(k)
	if spots.is_empty():
		mem.star_next = t + STAR_AGAIN_MS
		return
	var at: int = rng.pick(spots)
	run.add_hazard(t, [at], STAR_FALL_MS * run.pace, stays, "star", {"at": at}) # (add_hazard undoes the pace: a star falls as fast for anyone)
	mem.star = run.hazards.back()


static func _gooed(run, k: int, t: float) -> bool:
	return run.hazards.any(func(h): return h.kind == "goo" and h.end > t and h.cells.has(k))


## A splash of goo, five squares in a cross, often on the way you are going (when there is that much way before the wall:
## goo is not thrown at someone about to run into it); never on the star.
static func _goo(run, t: float, rng: Rng) -> void:
	var mid := Vector2i(rng.int_range(1, Dodge.COLS - 2), rng.int_range(1, Dodge.ROWS - 2))
	var on: Vector2i = run.soul + Vector2i(run.mem.heading) * GOO_AHEAD
	if rng.chance(GOO_AIMED) and Dodge.in_box(on.x, on.y):
		mid = Vector2i(clampi(on.x, 1, Dodge.COLS - 2), clampi(on.y, 1, Dodge.ROWS - 2))
	var star: Dictionary = run.mem.star
	var cells := []
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var k := Dodge.index(mid.x + d.x, mid.y + d.y)
		if not star.is_empty() and star.cells.has(k):
			continue
		cells.append(k)
	run.add_hazard(t, cells, GOO_WARN_MS, GOO_HIT_MS, "goo", {"at": Dodge.index(mid.x, mid.y)})
	print_verbose("runaway: goo on %s" % mid)


## `n` pillars on the inner squares, none in the middle row or column (where you start, facing any way) and none touching
## another, so there is no pocket to be caught in.
static func _pillars(run, rng: Rng, n: int) -> void:
	var spots := []
	for r in range(1, Dodge.ROWS - 1):
		for c in range(1, Dodge.COLS - 1):
			if c != 3 and r != 3:
				spots.append(Vector2i(c, r))
	rng.shuffle(spots)
	for s in spots:
		if run.blocked.size() >= n:
			break
		var lonely := true
		for k in run.blocked:
			var p := Vector2i(int(k) % Dodge.COLS, int(k) / Dodge.COLS)
			lonely = lonely and (absi(p.x - s.x) > 1 or absi(p.y - s.y) > 1)
		if lonely:
			run.blocked[Dodge.index(s.x, s.y)] = true
