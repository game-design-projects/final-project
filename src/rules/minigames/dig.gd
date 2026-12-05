## Dig: the roof is coming down, a row at a time from the top, and you start under it at the top middle, shut in rock. Press
## into rock to chip it (soft rock gives at one blow; from level 2 some is hard and takes two), then step into the hole, and
## get down to the open bottom row before the roof reaches you. Two or three stars are buried in the rock for anyone with a
## blow to spare. A roof that lands on you holds off a while before it can again, and the third time it is over.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const START := Vector2i(3, 0)
const HARD_SHARE := [0.0, 0.0, 0.2, 0.3, 0.4, 0.5] # by level: how much of the rock takes two blows
const HARD_BLOWS := 2
const STARS := [0, 2, 2, 2, 3, 3] # by level: buried in the rock, off the straight way down
const ROW_MS := 820.0 # how long the roof takes over a row, / speed()
const ROW_LEAST_MS := 520.0
const FIRST_HIT_MS := 900.0 # when the roof reaches the top row, from the card going, / pace
const ROW_WARN_MS := 700.0 # how long a row warns before the roof is on it, / pace
const HOLD_MS := 1200.0 # a roof that has landed on you holds off this long before it can again
const CRUSHES := 3 # the roof landing on you this often ends it
const TAIL_MS := 700.0 # the box stays open this long after the last row comes down
const LEAST_MS := 2800.0 # it lasts at least this long, even for someone out at once
const MOST_MS := 9300.0
const DONE_AFTER_MS := 700.0 # how long the box stays once you are out (or crushed)


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.soul = START
	var hard := {}
	for r in Dodge.ROWS - 1:
		for c in Dodge.COLS:
			if Vector2i(c, r) == START:
				continue
			var k := Dodge.index(c, r)
			var tough: bool = rng.chance(HARD_SHARE[run.level])
			run.rock[k] = HARD_BLOWS if tough else 1
			run.blocked[k] = true
			if tough:
				hard[k] = true
	var spots := []
	for r in range(1, Dodge.ROWS - 1):
		for c in Dodge.COLS:
			if c != START.x:
				spots.append(Dodge.index(c, r))
	rng.shuffle(spots)
	var stars := []
	var rows := {}
	for k in spots:
		if stars.size() >= STARS[run.level]:
			break
		if not rows.has(k / Dodge.COLS):
			rows[k / Dodge.COLS] = true
			stars.append(k)
	var row_ms: float = maxf(ROW_LEAST_MS, ROW_MS / run.speed())
	var first: float = run.t0 + FIRST_HIT_MS / run.pace
	run.mem = {"row_ms": row_ms, "first": first, "next_row": 0, "rows": [], "hard": hard, "star_at": stars, "stars": [],
		"chipped": {}, "broke": {}, "seen_hit": -1e9, "crushes": 0, "done": false, "out_at": -1e9}
	var last_row: float = first + (Dodge.ROWS - 2) * row_ms
	run.lasts(clampf(last_row + TAIL_MS - run.t0, LEAST_MS, MOST_MS))
	print_verbose("dig: level %d, a row every %.0f ms, %d hard of %d, stars at %s" % [run.level, row_ms, hard.size(), run.rock.size(), str(stars)])


## When the roof lands on row `r`.
static func row_hit(run, r: int) -> float:
	return float(run.mem.first) + r * float(run.mem.row_ms)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.stars.is_empty() and not mem.star_at.is_empty():
		for k in mem.star_at:
			run.add_hazard(t, [k], 0.0, MOST_MS * 2.0, "star", {"at": k, "own": true})
			var h: Dictionary = run.hazards.back()
			h.cells[k] = true # under rock: add_hazard leaves blocked squares out, and it is caught once dug to
			mem.stars.append(h)
	while mem.next_row < Dodge.ROWS - 1:
		var r: int = mem.next_row
		var hit := row_hit(run, r)
		if t < hit - ROW_WARN_MS / run.pace:
			break
		mem.next_row = r + 1
		var before: int = run.hazards.size()
		run.add_hazard(t, Dodge.row_cells(r), maxf(0.0, hit - t) * run.pace, MOST_MS * 2.0, "rock", {"own": true, "row": r})
		if run.hazards.size() == before:
			print_verbose("dig: the frightened roof holds over row %d" % r)
			continue
		var h: Dictionary = run.hazards.back()
		for k in Dodge.row_cells(r):
			h.cells[k] = true # rock in it too, so a square dug out under the roof is no shelter
		mem.rows.append(h)
	var taken: int = mem.stars.filter(func(h): return h.get("taken", false)).size()
	run.needs = 1 + taken # a star is a thing done right, but what the game asks is the way out
	if run.hit_flash > mem.seen_hit:
		mem.seen_hit = run.hit_flash
		mem.crushes += 1
		run.iframes = maxf(run.iframes, run.hit_flash + HOLD_MS)
		print_verbose("dig: the roof landed on you at row %d (%d of %d)" % [run.soul.y, mem.crushes, CRUSHES])
		if mem.crushes >= CRUSHES and not mem.done:
			mem.done = true
			_close(run, t)
	if not mem.done and run.soul.y == Dodge.ROWS - 1:
		mem.done = true
		mem.out_at = t
		run.win(events, 1)
		print_verbose("dig: out at the bottom %.0f ms in, %d rows of roof down" % [t - run.t0, mem.rows.filter(func(h): return t >= h.hit).size()])
		_close(run, t)


static func _close(run, t: float) -> void:
	run.finish(t, maxf(DONE_AFTER_MS, run.t0 + LEAST_MS - t))


## A press into rock chips it and the soul stays; at nothing left the rock is gone and the next press steps in.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.is_empty() or mem.done:
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		return false
	var k := Dodge.index(to.x, to.y)
	if not run.rock.has(k):
		return false
	run.rock[k] -= 1
	mem.chipped[k] = t
	run.tell({"type": "sound", "name": "bump"})
	if run.rock[k] <= 0:
		run.rock.erase(k)
		run.blocked.erase(k)
		mem.broke[k] = t
	return true
