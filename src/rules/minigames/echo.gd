## Echo: four pads round the middle of the box light up one at a time, then it is your turn to play them back with the
## arrows. Three lights at level 1, four at 2 and 3 (3 shows them faster), five at 4, six at 5; from level 3 a pad may light
## twice running. Played back whole: a prize (two from five lights) and it is over. A wrong pad: a hit, and it is over. Too
## slow: a hit at the end. Keys while the lights are showing do nothing.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const DIRS := [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0)] # left, down, up, right
const LENGTH := [0, 3, 4, 4, 5, 6] # lights, by level
const SHOW_MS := [0.0, 380.0, 380.0, 320.0, 340.0, 320.0] # how long each light stays, by level, at a tempo of 1
const GAP_MS := 140.0 # dark between two lights, at a tempo of 1
const WATCH_AT_MS := 450.0 # after the card goes, before the first light
const TURN_AFTER_MS := 300.0 # after the last light, before your turn
const PER_PRESS_MS := 650.0 # your time for each light, at pace 1
const MOST_MS := 8800.0 # the card gone to the last chance: with END_MS after it, the whole game stays under 9500
const END_MS := 600.0 # the box stays this long after it is over
const TWICE_FROM := 3 # from this level a pad may light twice running
const DOUBLE_PRIZE_FROM := 5 # a sequence this long is worth two


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.free = true
	run.hearts = false
	run.needs = 1
	var tempo: float = run.tempo()
	var show: float = SHOW_MS[run.level] / tempo
	var gap := GAP_MS / tempo
	var seq: Array = []
	for i in LENGTH[run.level]:
		var d := rng.int_range(0, DIRS.size() - 1)
		while run.level < TWICE_FROM and not seq.is_empty() and d == seq.back():
			d = rng.int_range(0, DIRS.size() - 1)
		seq.append(d)
	var lights: Array = []
	var at: float = run.t0 + WATCH_AT_MS
	for i in seq.size():
		lights.append(at)
		at += show + gap
	var turn_at := at - gap + TURN_AFTER_MS
	var per := minf(PER_PRESS_MS / run.pace, (run.t0 + MOST_MS - turn_at) / seq.size())
	var deadline := turn_at + per * seq.size()
	run.mem = {"seq": seq, "lights": lights, "show": show, "turn_at": turn_at, "deadline": deadline, "idx": 0, "lit": 0,
		"over": false, "how": "", "press_at": -1e9, "press_lane": -1, "press_ok": true}
	run.lasts(deadline - run.t0 + END_MS)
	print_verbose("echo: %d lights of %.0f ms, then %.0f ms a press" % [seq.size(), show, per])


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.lit < mem.lights.size() and t >= mem.lights[mem.lit]:
		mem.lit += 1
		events.append({"type": "sound", "name": "chime"})
	if not mem.over and t >= mem.deadline:
		mem.over = true
		mem.how = "slow"
		run.hurt(t, events)
		run.finish(t, END_MS)
		print_verbose("echo: too slow, %d of %d played back" % [mem.idx, mem.seq.size()])


## Which pad is lit at `t` while the lights are showing, or -1.
static func lit_at(mem: Dictionary, t: float) -> int:
	for i in mem.lights.size():
		if t >= mem.lights[i] and t < mem.lights[i] + mem.show:
			return mem.seq[i]
	return -1


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.is_empty() or mem.over:
		return true
	if t < mem.turn_at:
		run.tell({"type": "sound", "name": "bump"})
		return true
	var lane := DIRS.find(d)
	mem.press_at = t
	mem.press_lane = lane
	mem.press_ok = lane == mem.seq[mem.idx]
	if not mem.press_ok:
		mem.over = true
		mem.how = "wrong"
		run.hurt(t)
		run.finish(t, END_MS)
		print_verbose("echo: wrong pad at %d of %d" % [mem.idx + 1, mem.seq.size()])
		return true
	mem.idx += 1
	if mem.idx < mem.seq.size():
		run.tell({"type": "sound", "name": "tick"})
		return true
	mem.over = true
	mem.how = "done"
	run.win(null, 1)
	if mem.seq.size() >= DOUBLE_PRIZE_FROM:
		run.win(null, 1)
	run.finish(t, END_MS)
	print_verbose("echo: all %d played back, %.0f ms to spare" % [mem.seq.size(), mem.deadline - t])
	return true
