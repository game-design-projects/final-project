## Dig's bot: the way to the bottom that takes the fewest presses (a blow for each hit the rock has left, a press for each
## step), kept out of rows the roof is on or about to be on. It goes a little out of its way for a buried star when the roof
## over it is still far off.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")

const WAYS := [["down", Vector2i(0, 1)], ["left", Vector2i(-1, 0)], ["right", Vector2i(1, 0)], ["up", Vector2i(0, -1)]]
const UNDER_ROOF := 100 # what a square the roof is on, or nearly on, is worth avoiding
const ROOF_SOON_MS := 350.0
const DETOUR := 2 # the most presses a star is worth going out of the way for
const DETOUR_CLEAR_MS := 1600.0 # and only while the roof over you is at least this far off


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.is_empty() or mem.done or run.soul.y == Dodge.ROWS - 1:
		return ""
	var from: Vector2i = run.soul
	var ways := _ways(run, from, t)
	var target := _nearest_bottom(ways.cost)
	if target.x < 0:
		return ""
	var clear := _roof_left(run, from.y, t)
	if clear >= DETOUR_CLEAR_MS:
		for h in mem.stars:
			if h.get("taken", false):
				continue
			var at := Vector2i(int(h.at) % Dodge.COLS, int(h.at) / Dodge.COLS)
			if at.y < from.y or not ways.cost.has(at):
				continue
			var on := _ways(run, at, t)
			var beyond := _nearest_bottom(on.cost)
			if beyond.x >= 0 and int(ways.cost[at]) + int(on.cost[beyond]) - int(ways.cost[target]) <= DETOUR:
				target = at
				break
	if target == from:
		return ""
	var d: Vector2i = ways.first[target]
	for w in WAYS:
		if w[1] == d:
			return w[0]
	return ""


## The cheapest presses from `from` to every square: {cost: {cell: presses}, first: {cell: the first step's direction}}.
static func _ways(run, from: Vector2i, t: float) -> Dictionary:
	var cost := {from: 0}
	var first := {from: Vector2i.ZERO}
	var open := [from]
	var done := {}
	while not open.is_empty():
		var at := 0
		for i in open.size():
			if int(cost[open[i]]) < int(cost[open[at]]):
				at = i
		var c: Vector2i = open[at]
		open.remove_at(at)
		if done.has(c):
			continue
		done[c] = true
		for w in WAYS:
			var n: Vector2i = c + w[1]
			if not Dodge.in_box(n.x, n.y):
				continue
			var k := Dodge.index(n.x, n.y)
			var step: int = 1 + int(run.rock.get(k, 0)) + (UNDER_ROOF if _roof_left(run, n.y, t) < ROOF_SOON_MS else 0)
			if not cost.has(n) or int(cost[c]) + step < int(cost[n]):
				cost[n] = int(cost[c]) + step
				first[n] = w[1] if c == from else first[c]
				open.append(n)
	return {"cost": cost, "first": first}


static func _nearest_bottom(cost: Dictionary) -> Vector2i:
	var best := Vector2i(-1, -1)
	for c in Dodge.COLS:
		var at := Vector2i(c, Dodge.ROWS - 1)
		if cost.has(at) and (best.x < 0 or int(cost[at]) < int(cost[best])):
			best = at
	return best


## How long before the roof is on row `r`, as far as its warning shows; INF when none is shown yet.
static func _roof_left(run, r: int, t: float) -> float:
	for h in run.mem.rows:
		if int(h.row) == r:
			return float(h.hit) - t
	return INF
