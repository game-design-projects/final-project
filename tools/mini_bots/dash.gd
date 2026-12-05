## Runaway's bot: before each square it looks three squares ahead along every way it could turn, and takes the way that
## runs into nothing, stays out of goo that will be lit as it passes, and gets to the star soonest (or keeps to the middle
## when there is no star). It keeps its heading when no way is better.
extends RefCounted

const Dash = preload("res://src/rules/minigames/dash.gd")
const Dodge = preload("res://src/rules/dodge.gd")

const DEPTH := 3
const BUMP := -100.0
const GOO := -60.0
const CATCH := 40.0
const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return ""
	var goo := {}
	for h in run.hazards:
		if h.kind == "goo" and h.end > t and t >= h.warn:
			for k in h.cells:
				goo[k] = goo.get(k, []) + [[h.hit, h.end]]
	var target := Vector2i(3, 3)
	var star: Dictionary = mem.star
	var live := [-INF, INF]
	var has_star: bool = not star.is_empty() and not star.get("taken", false) and t >= star.warn
	if has_star:
		target = Vector2i(int(star.at) % Dodge.COLS, int(star.at) / Dodge.COLS)
		live = [star.hit, star.end]
	var heading: Vector2i = mem.heading
	var best := -INF
	var best_dir := heading
	for d in [heading] + Dash.DIRS:
		var v := _value(run, run.soul, d, float(mem.next), float(mem.step), DEPTH, goo, target, live, has_star)
		if v > best + 0.01:
			best = v
			best_dir = d
	return "" if best_dir == heading else NAMES[best_dir]


## What running from `at` toward `d`, arriving at `when`, is worth, looking `depth` squares on.
static func _value(run, at: Vector2i, d: Vector2i, when: float, step: float, depth: int, goo: Dictionary, target: Vector2i, live: Array, has_star: bool) -> float:
	var to := at + d
	if not Dash.open(run, to):
		return BUMP
	var v := 0.0
	var k := Dodge.index(to.x, to.y)
	for span in goo.get(k, []):
		if span[0] < when + step and span[1] > when:
			v += GOO
	if has_star and to == target and when >= live[0] and when < live[1]:
		return v + CATCH + depth
	if depth <= 1:
		return v - (absi(to.x - target.x) + absi(to.y - target.y))
	var next := -INF
	for d2 in Dash.DIRS:
		if d2 == -d and depth < DEPTH:
			continue
		next = maxf(next, _value(run, to, d2, when + step, step, depth - 1, goo, target, live, has_star))
	return v + 0.95 * next
