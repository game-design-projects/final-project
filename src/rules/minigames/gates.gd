## Walls: a wall flies in from the right, one column at a time, with a gap in it. Be at the gap when it reaches you. Only the
## wall's next column shows, so it reads as moving (view/overlay.gd). A higher level narrows the gap, sends the walls closer
## together and, at the top, from either side, so you have to look where the next one comes from. From level 2 a wall's first
## column stands at its edge from the moment it comes, so the gap can be read before it flies.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 300.0 # how long a wall takes over one column
const GAP := 3 # the gap at level 1
const LEAD_MS := 500.0 # before a wall's first column arrives
## By level (1 to 5): how many rows the gap leaves, and how many columns' time lies between one wall and the next.
const GAPS := [GAP, GAP, 2, 2, 2, 2]
const BETWEEN := [3, 3, 3, 2, 2, 1]
const SHOWS := [1.5, 1.5, 2.0, 2.0, 2.2, 2.2] # by level: how many columns' time ahead a column shows (a narrow gap needs reading)
const LEADS := [LEAD_MS, LEAD_MS, 650.0, 650.0, 700.0, 700.0] # by level: before a wall's first column arrives
const FLIP_COLUMNS := 2.0 # a wall from the other side than the last waits this many columns' time more
const EITHER_SIDE_FROM := 4 # from this level a wall may come from the left
const FROM_LEFT_ODDS := 0.5


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.next_t:
		return
	var level: int = run.level
	var step: float = STEP_MS / run.speed()
	run.next_t = t + step * (Dodge.COLS + BETWEEN[level])
	var gap_size: int = GAPS[level]
	var gap := rng.int_range(0, Dodge.ROWS - gap_size)
	var from_left := level >= EITHER_SIDE_FROM and rng.chance(FROM_LEFT_ODDS)
	var lead: float = LEADS[level]
	if level > 1:
		if from_left != run.mem.get("from_left", false):
			lead += step * FLIP_COLUMNS
		run.mem["from_left"] = from_left
	for c in Dodge.COLS:
		var cells := []
		var col := c if from_left else Dodge.COLS - 1 - c
		for r in Dodge.ROWS:
			if r < gap or r >= gap + gap_size:
				cells.append(Dodge.index(col, r))
		var shows: float = lead if c == 0 and level > 1 else step * SHOWS[level]
		run.add_hazard(t, cells, (lead + step * c) * run.pace, step, "wall", {"shows": shows})
	if level > 1:
		print_verbose("gates: a wall from the %s, gap rows %d-%d, %.0f ms a column" % ["left" if from_left else "right", gap, gap + gap_size - 1, step])
