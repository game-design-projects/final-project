## Snuff's bot: run for the bomb that will go out soonest among those it can still reach, else the nearest, and step off
## any row or column about to blow on the way, as the grid's bot would (tools/mini_bot.gd).
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")

const KEYS := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
const STEP_MS := 200.0 # what a step is reckoned to take, to tell a bomb that can still be reached
const SOON_MS := 700.0 # a square lighting this soon is worth leaving
const TOWARD := 0.5 # what a step nearer the bomb run for is worth, against a square about to light (10)


static func key(run, t: float) -> String:
	var target := _target(run, t)
	var best_key := ""
	var best := INF
	for option in [["", Vector2i.ZERO], ["up", KEYS.up], ["down", KEYS.down], ["left", KEYS.left], ["right", KEYS.right]]:
		var c: Vector2i = run.soul + option[1]
		if not Dodge.in_box(c.x, c.y) or run.blocked.has(Dodge.index(c.x, c.y)):
			continue
		var k := Dodge.index(c.x, c.y)
		var score := 0.0 if option[0] == "" else 0.2
		for h in run.hazards:
			if DodgeRun.CATCHES.has(h.kind) or h.end <= t or t < h.warn:
				continue
			if h.cells.has(k):
				score += 100.0 if t >= h.hit else (10.0 if h.hit < t + SOON_MS else 1.0)
		if target.x >= 0:
			score += TOWARD * (absi(target.x - c.x) + absi(target.y - c.y))
		if score < best:
			best = score
			best_key = option[0]
	return best_key


## The bomb to run for: of those that can be reached before they go out, the one going out first; else the nearest.
static func _target(run, t: float) -> Vector2i:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return Vector2i(-1, -1)
	var soonest := Vector2i(-1, -1)
	var soonest_left := INF
	var nearest := Vector2i(-1, -1)
	var nearest_d := 1 << 30
	for h in mem.bombs:
		if h.get("taken", false) or t >= float(h.end):
			continue
		var at := Vector2i(int(h.at) % Dodge.COLS, int(h.at) / Dodge.COLS)
		var d := absi(at.x - run.soul.x) + absi(at.y - run.soul.y)
		var left: float = float(h.end) - t
		if left > d * STEP_MS and left < soonest_left:
			soonest_left = left
			soonest = at
		if d < nearest_d:
			nearest_d = d
			nearest = at
	return soonest if soonest.x >= 0 else nearest
