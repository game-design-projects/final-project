## Volley: you walk the bottom row and shoot straight up. Things come down the columns from the top, a row at a time; one shot
## hits the lowest thing in your column at once. One that gets to the row above yours lights the square it will land on (and
## the squares either side of it from level 3), so it can be dodged; shooting it first puts that out. From level 4 some are
## armoured and take two shots. Dodging alone is not playing it: it asks for things shot down. After a landing hits you the
## sky holds for a moment, and what lands then breaks harmlessly, so doing nothing costs a few hits, not every one.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROW := 6 # where you walk
const STEP_MS := 520.0 # a thing falls one row in this long, divided by speed()
const EVERY_MS := [900.0, 800.0, 700.0, 610.0, 520.0] # a new thing this often by level, divided by speed()
const SHOT_GAP_MS := 180.0 # the least time between two shots
const LAND_WARN_MIN_MS := 320.0 # a landing is lit at least this long before it hurts
const LAND_MS := 260.0 # how long a landing hurts
const WIDE_FROM := 3 # from this level a landing lights the squares either side too
const ARMOUR := [0.0, 0.0, 0.0, 0.25, 0.4] # by level: how many need two shots
const FIRST_MS := 150.0 # the first thing comes this long after the card goes
const CALM_MS := 1300.0 # after a hit, what would land within this long breaks harmlessly
const PRIZE_EVERY := 3
const NEEDS := 2


static func begin(run, _rng: Rng) -> void:
	run.hearts = false
	run.needs = NEEDS
	run.soul = Vector2i(3, ROW)
	run.lasts(6000.0 if run.pace >= 1.0 else 5400.0)
	run.mem = {"drops": [], "next": run.t0 + FIRST_MS, "n": 0, "shot_at": -1e9, "shot_col": 3, "shot_to": 0.0, "calm_until": -1e9, "hits_seen": 0}
	print_verbose("volley: level %d, a row every %.0f ms, a new one every %.0f ms" % [run.level, STEP_MS / run.speed(), EVERY_MS[run.level - 1] / run.speed()])


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if run.hits > mem.hits_seen:
		mem.hits_seen = run.hits
		mem.calm_until = run.hit_flash + CALM_MS
	var step: float = STEP_MS / run.speed()
	var warn: float = maxf(step, LAND_WARN_MIN_MS)
	if t >= mem.next and t < run.end_t - 2.0 * step:
		mem.next = t + EVERY_MS[run.level - 1] / run.speed()
		_drop(run, t, rng, step)
	for d in mem.drops:
		if d.state != "falling":
			continue
		if t >= d.land:
			d.state = "landed" if d.hazard != null else "broke"
			d.at = t
		elif d.hazard == null and t >= d.land - warn and not d.warned:
			d.warned = true
			if t < mem.calm_until:
				d.state = "broke"
				d.at = t
				print_verbose("volley: one in column %d breaks in the calm" % d.col)
				continue
			_announce(run, t, d)
	mem.drops = mem.drops.filter(func(d): return d.state == "falling" or t - d.at < 400.0)


## A new thing at the top of a column that has nothing just come into it.
static func _drop(run, t: float, rng: Rng, step: float) -> void:
	var mem: Dictionary = run.mem
	var cols := []
	for c in Dodge.COLS:
		if not mem.drops.any(func(d): return d.state == "falling" and d.col == c and t - d.born < 1.6 * step):
			cols.append(c)
	if cols.is_empty():
		return
	var col: int = rng.pick(cols)
	var armour := 2 if rng.chance(ARMOUR[run.level - 1]) else 1
	mem.n += 1
	mem.drops.append({"id": mem.n, "col": col, "born": t, "land": t + float(ROW) * step, "step": step, "armour": armour, "most": armour,
		"state": "falling", "warned": false, "hazard": null, "at": 0.0})


## The landing lit on the bottom row, so it can be stepped away from.
static func _announce(run, t: float, d: Dictionary) -> void:
	var cells := [Dodge.index(d.col, ROW)]
	if run.level >= WIDE_FROM:
		for c in [d.col - 1, d.col + 1]:
			if Dodge.in_box(c, ROW):
				cells.append(Dodge.index(c, ROW))
	var before: int = run.hazards.size()
	var ms: float = d.land - t
	var asked: float = ms * run.pace / (run.WARN_BANDIT_SCALE if run.bandit_charm else 1.0) # add_hazard slows a warning by the pace (and the charm): undo it, so it lands with the thing
	run.add_hazard(t, cells, asked, LAND_MS, "rock", {"at": Dodge.index(d.col, ROW), "drop": d.id})
	if run.hazards.size() > before:
		d.hazard = run.hazards.back()


## The lowest thing still falling in column `c` that is on screen at `t`, or {} when there is none.
static func lowest(run, c: int, t: float) -> Dictionary:
	var best: Dictionary = {}
	for d in run.mem.get("drops", []):
		if d.state == "falling" and d.col == c and t >= d.born and (best.is_empty() or d.born < best.born):
			best = d
	return best


## How far down its column thing `d` is at `t`, in rows (0 at the top, ROW where it lands).
static func row_at(d: Dictionary, t: float) -> float:
	return clampf((t - d.born) / d.step, 0.0, float(ROW))


## Up shoots, left and right walk, down does nothing: you stay on the bottom row.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if d.y > 0 or not mem.has("drops"):
		return true
	if d.y == 0:
		return false
	if t - mem.shot_at < SHOT_GAP_MS:
		return true
	var c: int = run.soul.x
	mem.shot_at = t
	mem.shot_col = c
	var target := lowest(run, c, t)
	if target.is_empty():
		mem.shot_to = -0.5
		run.tell({"type": "sound", "name": "tick"})
		return true
	mem.shot_to = row_at(target, t)
	target.armour -= 1
	if target.armour > 0:
		run.tell({"type": "sound", "name": "bump"})
		print_verbose("volley: an armoured one in column %d cracks" % c)
		return true
	target.state = "shot"
	target.at = t
	if target.hazard != null:
		run.hazards.erase(target.hazard)
	run.win(null, PRIZE_EVERY, "slash")
	print_verbose("volley: shot one down in column %d at row %.1f" % [c, mem.shot_to])
	return true
