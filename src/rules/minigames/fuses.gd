## Snuff: lit bombs are set down about the box, each with its fuse burning down. Step on one to put it out. One left to burn
## down blows along its whole row and column, after a moment's warning to get off both. A fuse is always long enough to walk
## to from where you stood when it was lit. The higher the level, the more are lit at once and the quicker they come, and
## from level 2 their fuses burn unevenly, so you have to read which one to run for first. Three blasts on you and it is over.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const FIRST_MS := 300.0 # the first bomb, after the card
const EVERY_MS := [0.0, 1000.0, 890.0, 780.0, 670.0, 560.0] # by level: a new bomb this often, / speed()
const AT_ONCE := [0, 2, 2, 3, 3, 4] # by level: the most bombs lit at once
const REFILL_MS := 250.0 # with as many lit as may be, the next comes this long after one goes
const FUSE_MS := 1100.0 # a fuse, / speed(), and FUSE_STEP_MS more a square from where you stand
const FUSE_STEP_MS := 300.0
const FUSE_LEAST_MS := 500.0 # never shorter than this and FUSE_LEAST_STEP_MS a square: long enough to walk to
const FUSE_LEAST_STEP_MS := 260.0
const UNEVEN := [0.0, 0.0, 0.15, 0.25, 0.35, 0.4] # by level: how much shorter than usual a fuse may burn
const NEAREST := 2 # Manhattan distance from you: never under your feet, never across the box
const FARTHEST := 5
const LINED_UP := [0.0, 0.3, 0.4, 0.5, 0.6, 0.7] # by level: how often a bomb is set on your row or column, so leaving it costs
const BLAST_WARN_MS := [0.0, 600.0, 560.0, 510.0, 460.0, 420.0] # by level, / pace: from the fuse going out to the blast
const BLAST_MS := 300.0
const BLAST_GAP_MS := [0.0, 340.0, 340.0, 320.0, 260.0, 220.0] # by level: bombs go out at least this far apart (from 4 two blasts may cross)
const PRIZE_EVERY := 3 # every third snuffed heals
const ENOUGH_HITS := 3 # three blasts on you and the bombs fizzle out
const LAST_LIT_MS := 700.0 # no new bomb this close to the end
const PUFF_KEEP_MS := 1000.0 # a put-out bomb's smoke is kept this long for the picture


static func begin(run, _rng: Rng) -> void:
	run.needs = 2
	run.mem = {"next": run.t0 + FIRST_MS, "bombs": [], "puffs": [], "lit": 0, "snuffed": 0, "blown": 0, "over": false}
	print_verbose("fuses: level %d, a bomb every %.0f ms, %d at once" % [run.level, EVERY_MS[run.level] / run.speed(), AT_ONCE[run.level]])


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var lit: Array = []
	for h in mem.bombs:
		if h.get("taken", false):
			mem.snuffed += 1
			mem.puffs.append({"at": h.at, "t": t, "won": true})
			run.win(events, PRIZE_EVERY)
			print_verbose("fuses: snuffed at %d with %.0f ms to spare" % [h.at, float(h.end) - t])
		elif t >= float(h.end):
			_blow(run, t, h, events)
		else:
			lit.append(h)
	mem.bombs = lit
	mem.puffs = mem.puffs.filter(func(p): return t - float(p.t) < PUFF_KEEP_MS)
	if mem.over:
		return
	if run.hits >= ENOUGH_HITS:
		mem.over = true
		for h in lit:
			h.end = t # they fizzle
			mem.puffs.append({"at": h.at, "t": t, "won": false})
		mem.bombs = []
		run.finish(t)
		print_verbose("fuses: %d blasts on you, the rest fizzle" % run.hits)
		return
	if t < float(mem.next) or t >= run.end_t - LAST_LIT_MS:
		return
	if lit.size() >= AT_ONCE[run.level]:
		mem.next = t + REFILL_MS
		return
	if _light(run, t, rng):
		mem.next = t + EVERY_MS[run.level] / run.speed()
	else:
		mem.next = t + REFILL_MS


## A bomb on a square two to five steps off that nothing else is on (often on your own row or column), with a fuse to walk to it by; false when there is none.
static func _light(run, t: float, rng: Rng) -> bool:
	var mem: Dictionary = run.mem
	var used := {}
	for h in run.hazards:
		if h.end > t:
			used.merge(h.cells)
	var options := []
	for r in Dodge.ROWS:
		for c in Dodge.COLS:
			var d := absi(c - run.soul.x) + absi(r - run.soul.y)
			var k := Dodge.index(c, r)
			if d >= NEAREST and d <= FARTHEST and not used.has(k) and not run.blocked.has(k):
				options.append(Vector2i(c, r))
	if options.is_empty():
		return false
	var lined := options.filter(func(o): return o.x == run.soul.x or o.y == run.soul.y)
	var at: Vector2i = rng.pick(lined if not lined.is_empty() and rng.chance(LINED_UP[run.level]) else options)
	var steps := absi(at.x - run.soul.x) + absi(at.y - run.soul.y)
	var fuse: float = (FUSE_MS + FUSE_STEP_MS * steps) / run.speed() * (1.0 - UNEVEN[run.level] * rng.real())
	fuse = maxf(fuse, FUSE_LEAST_MS + FUSE_LEAST_STEP_MS * steps)
	var out := _apart(run, t, t + fuse)
	var k := Dodge.index(at.x, at.y)
	run.add_hazard(t, [k], 0.0, out - t, "fuse", {"at": k, "own": true})
	mem.bombs.append(run.hazards.back())
	mem.lit += 1
	print_verbose("fuses: bomb at %s, %d steps off, fuse %.0f ms" % [at, steps, out - t])
	return true


## The first time from `out` on that no other bomb goes out within BLAST_GAP_MS of.
static func _apart(run, t: float, out: float) -> float:
	var others := []
	for h in run.mem.bombs:
		others.append(float(h.end))
	for h in run.hazards:
		if h.kind == "blast" and h.end > t:
			others.append(float(h.warn)) # when its bomb went out
	var gap: float = BLAST_GAP_MS[run.level]
	var moved := true
	while moved:
		moved = false
		for e in others:
			if absf(out - e) < gap:
				out = e + gap
				moved = true
	return out


## A fuse burnt down: the bomb blows along its row and column, after a warning.
static func _blow(run, t: float, h: Dictionary, events: Array) -> void:
	var at := Vector2i(int(h.at) % Dodge.COLS, int(h.at) / Dodge.COLS)
	var cells := Dodge.row_cells(at.y)
	for k in Dodge.col_cells(at.x):
		if not cells.has(k):
			cells.append(k)
	run.add_hazard(t, cells, BLAST_WARN_MS[run.level], BLAST_MS, "blast", {"at": h.at, "mark": "bomb", "mark_warn": true})
	run.mem.blown += 1
	events.append({"type": "sound", "name": "alert"})
	print_verbose("fuses: bomb at %s burnt down, you at %s" % [at, run.soul])
