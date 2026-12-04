## Leap's bot: it stays where it is and reads its own square. On the floor it jumps at the earliest moment that clears the
## next stones there and keeps out of the beams (the rule's own reckoning, Leap.jumps_for, over what is on the screen). In
## the air it drops, once the floor under it is clear, when a beam is coming over before it would come down, or when the
## next stone needs a jump sooner than it would land.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Leap = preload("res://src/rules/minigames/leap.gd")

const CLEAR_MS := 60.0 # the floor must be clear this long for a drop
const REJUMP_MS := 110.0 # and the next stone this far off, so there is time to jump again


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return ""
	var c: int = run.soul.x
	var floor := _spans(run, t, Dodge.index(c, Leap.FLOOR), "rock")
	var air := _spans(run, t, Dodge.index(c, Leap.BEAM_ROW), "beam")
	var runs := Leap.merge(floor)
	var j: float = mem.jump
	if j >= 0.0 and t - j < Leap.JUMP_LAND_MS:
		return "down" if _should_drop(runs, air, j, t) else ""
	if runs.is_empty() or runs[0][0] <= t:
		return ""
	var when: float = Leap.jumps_for(floor, air)[0]
	if when < 0.0:
		when = runs[0][1] + Leap.MARGIN_MS - Leap.JUMP_LAND_MS
	return "up" if t >= when else ""


static func _should_drop(runs: Array, air: Array, j: float, t: float) -> bool:
	var land := j + Leap.JUMP_LAND_MS
	for r in runs:
		if r[0] < t + CLEAR_MS and r[1] > t:
			return false # a stone is under us, or about to be
	var top_end := j + Leap.JUMP_FALL_MS
	var top_start := maxf(t, j + Leap.JUMP_HIGH_MS)
	var beam_coming := t < top_end and air.any(func(a): return a[0] < top_end + Leap.MARGIN_MS and a[1] > top_start - Leap.MARGIN_MS)
	var next: Array = []
	for r in runs:
		if r[0] >= t + CLEAR_MS:
			next = r
			break
	if not next.is_empty() and next[0] < t + REJUMP_MS:
		return false # no time to come down and go up again: ride it out
	var too_soon: bool = not next.is_empty() and next[0] - Leap.MARGIN_MS < land and next[1] + Leap.MARGIN_MS > land
	return beam_coming or too_soon


## The spans [from, to) in which a thing of `kind` on the screen is over square `k`, those still to end.
static func _spans(run, t: float, k: int, kind: String) -> Array:
	var out := []
	for h in run.hazards:
		if h.kind != kind or h.end <= t or not h.cells.has(k) or not _shown(h, t):
			continue
		var from: float = h.hit - int(h.seg) * float(h.step)
		out.append([from, from + int(h.len) * float(h.step)])
	return out


static func _shown(h: Dictionary, t: float) -> bool:
	if t >= h.hit:
		return true
	if h.has("shows") and h.hit - t > float(h.shows):
		return false
	return t >= h.warn
