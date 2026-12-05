## Leap: you walk the floor (the bottom row) and up jumps. A jump lifts you one row at once and two rows a moment later, and
## brings you back to the floor about half a second after you left it; down in the air drops you at once. Stones roll along
## the floor from one side of the box to the other: be in the air as one passes under you. From level 2 beams sweep along the
## row two above the floor: be low as one passes over you, so a jump has to fit between them. Level 3 rolls stones from
## either side, level 4 brings stones two squares long and a beam close behind a stone, level 5 all of it quicker.
## Being hit is the test (`needs` is 0); each stone cleared in the air counts, and every third is a prize.
##
## Nothing is sent that can't be played: before a stone or beam comes, every square of the floor is checked for a jump that
## clears what rolls there and keeps out of what sweeps above (`_playable`).
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const FLOOR := 6
const BEAM_ROW := 4 # two rows above the floor: where a jump is at its height
const JUMP_HIGH_MS := 90.0 # a jump is one row up at once, two rows up from here
const JUMP_FALL_MS := 430.0 # one row up again from here
const JUMP_LAND_MS := 520.0 # on the floor from here (the body's own times: the pace does not change them)
const STEP_MS := 240.0 # a stone or beam over one square, at speed 1
const STEP_FASTEST := 150.0 # never quicker than an eye can follow
const STEP_SLOWEST := 270.0 # never so slow that one jump can't clear a stone
const LONG_STEP_MS := 180.0 # a stone two squares long rolls at least this quick, so one jump still clears it
const QUICK := [1.0, 1.0, 1.0, 1.0, 1.0, 1.15] # by level: level 5 rolls quicker still
const SHOW_STEPS := 2.5 # how many squares ahead of a stone its path is lit
const SHOW_MIN_MS := 380.0
const EVERY_MS := 1150.0 # a new stone or beam, at speed 1
const FIRST_MS := 350.0 # the first comes this long after the card goes
const HOLD_MS := 1200.0 # after a hit nothing new comes for this long, so doing nothing costs only a few hits
const RETRY_MS := 150.0 # what can't be played now is asked again this much later
const BEAM_LEN := 2
const PAIR_GAP_STEPS := 2.0 # a beam that follows a stone comes this many squares behind it
const BEAMS := [0.0, 0.0, 0.35, 0.3, 0.25, 0.25] # by level: how many of the things that come are beams
const LONGS := [0.0, 0.0, 0.0, 0.0, 0.3, 0.4] # by level: how many stones are two squares long
const PAIRS := [0.0, 0.0, 0.0, 0.0, 0.3, 0.4] # by level: how many stones bring a beam close behind
const MARGIN_MS := 30.0 # what a jump that clears a thing leaves to spare, as the checks see it (a frame and a little)
const GAP_MIN_MS := 200.0 # two stones over one square: this far apart, or close enough for one jump
const SPAN_MAX_MS := 400.0 # what one jump can clear


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = 0
	run.soul = Vector2i(3, FLOOR)
	run.mem = {"jump": -1.0, "next": run.t0 + FIRST_MS, "side": rng.chance(0.5), "n": 0, "hits": 0, "floor": {}, "air": {}, "over": {}, "scored": {}}
	print_verbose("leap: level %d, a stone's step %.0f ms, a new thing every %.0f ms" % [run.level, _step(run), EVERY_MS / run.speed()])


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	run.soul = Vector2i(run.soul.x, height(run, t))
	_score(run, t, events)
	if run.hits > mem.hits:
		mem.hits = run.hits
		mem.next = maxf(mem.next, t + HOLD_MS)
	if t < mem.next:
		return
	var step := _step(run)
	var things := _choose(run, rng, step)
	var flip: bool = run.level >= 3 and not bool(things[0].beam)
	for attempt in 2:
		var at := _timed(run, t, things)
		if _playable(run, t, at):
			_send(run, t, at)
			mem.next = t + EVERY_MS / run.speed()
			return
		if not flip:
			break
		for th in things:
			th.left = not th.left
	mem.next = t + RETRY_MS


## The row you are on at `t`: the floor, or where your jump has you.
static func height(run, t: float) -> int:
	var j: float = run.mem.get("jump", -1.0)
	if j < 0.0:
		return FLOOR
	var a := t - j
	if a >= JUMP_LAND_MS:
		run.mem.jump = -1.0
		return FLOOR
	if a >= JUMP_HIGH_MS and a < JUMP_FALL_MS:
		return FLOOR - 2
	return FLOOR - 1


## Up jumps (from the floor), down drops (in the air); left and right are ordinary steps, on the floor or in the air.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return true
	if d.y < 0:
		if mem.jump < 0.0 or t - mem.jump >= JUMP_LAND_MS:
			mem.jump = t
			run.soul = Vector2i(run.soul.x, FLOOR - 1)
		return true
	if d.y > 0:
		if mem.jump >= 0.0:
			mem.jump = -1.0
			run.soul = Vector2i(run.soul.x, FLOOR)
		return true
	return false


# ---------------------------------------------------------------- what comes

static func _step(run) -> float:
	return clampf(STEP_MS / (run.speed() * QUICK[run.level]), STEP_FASTEST, STEP_SLOWEST)


## One thing, or a stone with a beam behind it: each {beam, left, len, step, after} (`after`: ms behind the first).
static func _choose(run, rng: Rng, step: float) -> Array:
	var mem: Dictionary = run.mem
	var left: bool = mem.side if run.level <= 2 else rng.chance(0.5)
	if rng.chance(PAIRS[run.level]):
		var long := rng.chance(LONGS[run.level])
		var s := minf(step, LONG_STEP_MS) if long else step
		var stone := {"beam": false, "left": left, "len": 2 if long else 1, "step": s, "after": 0.0}
		var beam := {"beam": true, "left": left, "len": BEAM_LEN, "step": s, "after": PAIR_GAP_STEPS * s + (s if long else 0.0)}
		return [stone, beam]
	if rng.chance(BEAMS[run.level]):
		return [{"beam": true, "left": rng.chance(0.5), "len": BEAM_LEN, "step": step, "after": 0.0}]
	if rng.chance(LONGS[run.level]):
		return [{"beam": false, "left": left, "len": 2, "step": minf(step, LONG_STEP_MS), "after": 0.0}]
	return [{"beam": false, "left": left, "len": 1, "step": step, "after": 0.0}]


## Each thing with when its front reaches the first square (`first`, ms from `t`) and how long it is lit ahead (`shows`).
static func _timed(_run, _t: float, things: Array) -> Array:
	var out := []
	var shows := maxf(SHOW_STEPS * float(things[0].step), SHOW_MIN_MS)
	for th in things:
		var x: Dictionary = th.duplicate()
		x.shows = shows
		x.first = shows + float(th.after)
		out.append(x)
	return out


## When `th` is over column `c`: [from, to) in ms on the game's clock.
static func _over(th: Dictionary, t: float, c: int) -> Array:
	var i := c if th.left else Dodge.COLS - 1 - c
	var from: float = t + float(th.first) + i * float(th.step)
	return [from, from + int(th.len) * float(th.step)]


## Whether, with `things` sent, someone standing on any square of the floor can still clear everything there.
static func _playable(run, t: float, things: Array) -> bool:
	for c in Dodge.COLS:
		var floor: Array = _live(run.mem.floor.get(c, []), t)
		var air: Array = _live(run.mem.air.get(c, []), t)
		for th in things:
			(air if th.beam else floor).append(_over(th, t, c))
		if not jumps_for(floor, air).all(func(j): return j >= 0.0):
			return false
	return true


static func _live(spans: Array, t: float) -> Array:
	return spans.filter(func(s): return s[1] > t)


## For each run of stones over one square (`floor`, as [from, to) spans), the earliest time a jump that clears it keeps out
## of the beams (`air`), allowing a drop as soon as the stones have passed; -1 where none can. Stones closer than a jump
## can come again are one run. What the rule checks before it sends anything, and what its bot plays by.
static func jumps_for(floor: Array, air: Array) -> Array:
	var runs := merge(floor)
	var out := []
	var landed := -INF
	for r in runs:
		if r[1] - r[0] > SPAN_MAX_MS:
			out.append(-1.0)
			continue
		var j := _jump_in(r, air, landed)
		out.append(j)
		landed = r[1] + MARGIN_MS
	return out


## Spans over one square sorted, and those closer than GAP_MIN_MS joined.
static func merge(spans: Array) -> Array:
	var sorted := spans.duplicate()
	sorted.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	for s in sorted:
		if not out.is_empty() and s[0] - out.back()[1] < GAP_MIN_MS:
			out.back()[1] = maxf(out.back()[1], s[1])
		else:
			out.append([s[0], s[1]])
	return out


## The earliest jump at or after `not_before` that is in the air from before `r` comes until after it goes, and whose time
## at the top (two rows up, cut short by a drop once `r` has gone) meets no beam. -1 when there is none.
static func _jump_in(r: Array, air: Array, not_before: float) -> float:
	var j := maxf(r[1] + MARGIN_MS - JUMP_LAND_MS, not_before)
	while j <= r[0] - MARGIN_MS:
		var top := [j + JUMP_HIGH_MS, minf(j + JUMP_FALL_MS, r[1] + MARGIN_MS)]
		if not air.any(func(a): return a[0] < top[1] + MARGIN_MS and a[1] > top[0] - MARGIN_MS):
			return j
		j += 8.0
	return -1.0


## The thing's squares, step by step, as standard hazards: each square lit `shows` ahead and hurting for one step. A stone's
## squares carry the rock; a beam's front carries an arrow.
static func _send(run, t: float, things: Array) -> void:
	var mem: Dictionary = run.mem
	for th in things:
		mem.n += 1
		var row := BEAM_ROW if th.beam else FLOOR
		var dir := Vector2i.RIGHT if th.left else Vector2i.LEFT
		var length: int = th.len
		var step: float = th.step
		for i in Dodge.COLS + length - 1:
			for s in length:
				var along := i - s
				if along < 0 or along >= Dodge.COLS:
					continue
				var c: int = along if th.left else Dodge.COLS - 1 - along
				var k := Dodge.index(c, row)
				var extra := {"at": k, "shows": th.shows, "thing": mem.n, "seg": s, "len": length, "step": step}
				if not th.beam:
					extra.mark = "rock"
				elif s == 0:
					extra.mark = "arrow"
					extra.dir = dir
				_add(run, t, [k], float(th.first) + i * step, step, "beam" if th.beam else "rock", extra)
		for c in Dodge.COLS:
			var spans: Dictionary = mem.air if th.beam else mem.floor
			var list: Array = _live(spans.get(c, []), t)
			list.append(_over(th, t, c))
			spans[c] = list
		print_verbose("leap: a %s, %d long, from the %s, %.0f ms a square" % ["beam" if th.beam else "stone", length, "left" if th.left else "right", step])


## A hazard `delay` ms from `t`, as the run will pace it (add_hazard slows warnings by the pace; this one is timed already).
static func _add(run, t: float, cells: Array, delay: float, hit_ms: float, kind: String, extra: Dictionary) -> void:
	var warn: float = delay * run.pace
	if run.bandit_charm:
		warn /= run.WARN_BANDIT_SCALE
	run.add_hazard(t, cells, warn, hit_ms, kind, extra)


## A stone that rolls under you while you are in the air, and has gone without hitting you, is one cleared.
static func _score(run, t: float, events: Array) -> void:
	var mem: Dictionary = run.mem
	var under := {}
	var here := Dodge.index(run.soul.x, FLOOR)
	for h in run.hazards:
		if h.kind == "rock" and t >= h.hit and t < h.end and h.cells.has(here):
			under[h.thing] = true
	for id in under:
		if run.soul.y < FLOOR and not mem.over.has(id):
			mem.over[id] = run.hits
	for id in mem.over.keys():
		if under.has(id) or mem.scored.has(id):
			continue
		mem.scored[id] = true
		if run.hits == mem.over[id]:
			run.win(events, 3)
			print_verbose("leap: a stone cleared (%d)" % run.wins)
