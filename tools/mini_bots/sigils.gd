## Sigils' bot: presses the row's next arrow while a row is up.
extends RefCounted

const KEY_OF := ["left", "down", "up", "right"]


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.is_empty() or not mem.active:
		return ""
	return KEY_OF[mem.row[mem.idx]]
