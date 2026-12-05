## Drums' bot: strikes the lane of the next note a moment before it reaches the line; of a chord, one lane now and the other
## with the next press. A note is on the screen once it has started to fall, so nothing it reads is unseen.
extends RefCounted

const KEY_OF := ["left", "down", "up", "right"] # the lanes, left to right
const EARLY_MS := 40.0 # how far ahead of the line it strikes


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return ""
	for n in mem.notes:
		if n.state == 0 and n.t - t <= EARLY_MS and t - n.t <= mem.window:
			return KEY_OF[n.lane]
	return ""
