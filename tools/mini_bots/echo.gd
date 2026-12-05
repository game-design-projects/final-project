## Echo's bot: watches the lights (all of them have been shown before its turn comes), then plays them back in order.
extends RefCounted

const KEY_OF := ["left", "down", "up", "right"]


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.is_empty() or mem.over or t < mem.turn_at:
		return ""
	return KEY_OF[mem.seq[mem.idx]]
