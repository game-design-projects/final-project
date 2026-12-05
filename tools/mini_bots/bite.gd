## The Line's bot: pull when the float has gone under (a bite, with its sound), never on a nibble's half dip.
extends RefCounted


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") == "bite" and t >= float(mem.bite_at) and t < float(mem.bite_at) + float(mem.window):
		return "up"
	return ""
