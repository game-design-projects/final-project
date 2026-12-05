## Volley's bot: shoot whatever is in its column; step off a lit square it can't shoot out in time; otherwise walk toward the
## thing that will land first.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Volley = preload("res://src/rules/minigames/volley.gd")

const SAFE_MS := 380.0 # a landing lit on your square sooner than this is left, or shot out


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("drops"):
		return ""
	var x: int = run.soul.x
	var ready: bool = t - float(mem.shot_at) >= Volley.SHOT_GAP_MS
	var mine: Dictionary = Volley.lowest(run, x, t)
	var here := _danger(run, x, t, -1)
	if here < SAFE_MS:
		if ready and not mine.is_empty() and mine.armour == 1 and _danger(run, x, t, mine.id) >= SAFE_MS:
			return "up"
		var best := ""
		var best_ms := here
		for option in [["left", -1], ["right", 1]]:
			var c: int = x + option[1]
			if c >= 0 and c < Dodge.COLS and _danger(run, c, t, -1) > best_ms + 1.0:
				best = option[0]
				best_ms = _danger(run, c, t, -1)
		return best
	if not mine.is_empty():
		return "up" if ready else ""
	var target: Dictionary = {}
	for d in mem.drops:
		if d.state == "falling" and t >= d.born and (target.is_empty() or d.land < target.land):
			target = d
	if target.is_empty() or target.col == x:
		return ""
	var to: int = x + signi(target.col - x)
	if _danger(run, to, t, -1) < SAFE_MS:
		return ""
	return "left" if to < x else "right"


## How long until a landing lit on the bottom row's column `c` hurts (0 or less: it does now; INF: nothing is lit there),
## leaving out the one thing `but` (an id, or -1 for none).
static func _danger(run, c: int, t: float, but: int) -> float:
	var k := Dodge.index(c, Volley.ROW)
	var soonest := INF
	for h in run.hazards:
		if not h.has("drop") or h.drop == but or h.end <= t or not h.cells.has(k):
			continue
		soonest = minf(soonest, h.hit - t)
	return soonest
