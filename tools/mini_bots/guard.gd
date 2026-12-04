## Shield's bot: face the side the next bolt on screen will land on (a hollow one lands on the side opposite where it started).
extends RefCounted

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func key(run, t: float) -> String:
	if not run.mem.has("bolts"):
		return ""
	var next: Dictionary = {}
	for b in run.mem.bolts:
		if b.done != "" or t < b.born:
			continue
		if next.is_empty() or b.arrive < next.arrive:
			next = b
	if next.is_empty() or run.mem.face == next.side:
		return ""
	return NAMES[next.side]
