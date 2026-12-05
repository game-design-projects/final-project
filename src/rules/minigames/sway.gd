## Tightrope: you are a point on a rope across the box, `x` from -1 (the left post) to 1 (the right), and the wind pushes you
## along it, one way and then another. Each left or right press is a shove that way: lean against the wind and stay on. Past
## either post you fall (a hit) and are set back in the middle after a moment. The rope tips you too (off the middle you
## drift further off), so even without wind no one stands still on it for long. Every 1.5 s spent near the middle while the
## wind blows is something done right, and each is a prize. A gust lasts about 0.9 s, and the next one's way and strength
## are shown a moment before it comes. Level 1 is a gentle wind that turns every gust; from level 2 it may blow the same way
## twice and gusts differ in strength, more so by level 3; from level 4 a gust flurries as it blows. All of it, gusts and
## the rope alike, runs slower as the pace falls (the physics runs on a clock slowed by `tempo()`).
##
## The physics is stepped from `t` with a clamped step, and a press steps it to its own time first, so the same seed and the
## same key times are the same walk. All the wind is planned in `begin`, so a press needs no dice.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const MIDDLE := 0.3 # |x| under this is near the middle
const MIDDLE_MS := 1500.0 # this long near the middle, all told, is a win
const TIP := 6.0 # per s²: how hard the rope tips you away from its middle
const DRAG := 3.0 # per s: how quickly a push dies away
const SHOVE := 0.6 # what one press adds to your speed (rope-halves a second)
const CALM_MS := 700.0 # no wind at first
const GUST_MS := 900.0 # a gust, at tempo 1
const GUST_SPREAD := 0.25 # one lasts this much longer or shorter
const WARN_MS := 300.0 # the next gust is shown this long before it comes, at tempo 1, and never less
const RAMP_MS := 120.0 # a gust rises from the last over this long
const POWER := [0.0, 0.8, 1.0, 1.25, 1.5, 1.75] # by level: a gust's push, per s²
const SPREAD := [0.0, 0.1, 0.2, 0.3, 0.35, 0.4] # by level: how much one gust differs from the next in strength
const SAME_WAY := [0.0, 0.0, 0.2, 0.35, 0.4, 0.45] # by level: how often a gust blows the way the last did
const FLURRY := [0.0, 0.0, 0.0, 0.0, 0.3, 0.45] # by level: how much a gust's strength wobbles as it blows
const FLURRY_HZ := 2.5
const FALL_HOLD_MS := 800.0 # after a fall you stand in the middle this long before the rope moves again
const DT_MAX_MS := 50.0 # a longer gap between updates is clamped: a hitch does not throw you off
const SUB_MS := 8.0 # the physics' own step, at most
const PLAN_MS := 10000.0 # the wind planned in `begin` covers this long


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	var tempo: float = run.tempo()
	var gusts := []
	var from: float = run.t0 + CALM_MS / tempo
	var dir := 1 if rng.chance(0.5) else -1
	while from < run.t0 + PLAN_MS:
		var power: float = POWER[run.level] * (1.0 + SPREAD[run.level] * (rng.real() * 2.0 - 1.0))
		var length: float = GUST_MS / tempo * (1.0 + GUST_SPREAD * (rng.real() * 2.0 - 1.0))
		gusts.append({"from": from, "to": from + length, "dir": dir, "power": power, "phase": rng.real() * TAU})
		from += length
		if not rng.chance(SAME_WAY[run.level]):
			dir = -dir
	run.mem = {"x": 0.0, "v": 0.0, "last": run.t0, "near": 0.0, "gusts": gusts, "tempo": tempo, "hold": run.t0, "fell_at": -1e9, "fell_side": 0,
		"shove_at": -1e9, "shove_dir": 0, "falls": 0}
	print_verbose("tightrope: level %d, tempo %.2f, first gust %s" % [run.level, tempo, gusts[0]])


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	advance(run, t, events)


## Left and right shove you that way; up and down do nothing. While you are being set back on the rope, nothing.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.is_empty() or d.x == 0:
		return true
	advance(run, t, null)
	if t < mem.hold:
		return true
	mem.v += SHOVE * d.x
	mem.shove_at = t
	mem.shove_dir = d.x
	return true


## The wind's push at `t` (per s², signed: + blows right), as the rope feels it.
static func wind(run, t: float) -> float:
	var gusts: Array = run.mem.gusts
	for i in gusts.size():
		var g: Dictionary = gusts[i]
		if t < g.from:
			return 0.0
		if t < g.to:
			var now := _blow(run, g, t)
			var rise: float = RAMP_MS / run.mem.tempo
			if t - g.from < rise:
				var before: float = _blow(run, gusts[i - 1], g.from) if i > 0 else 0.0
				return lerpf(before, now, (t - g.from) / rise)
			return now
	return 0.0


static func _blow(run, g: Dictionary, t: float) -> float:
	var wobble: float = FLURRY[run.level] * sin(TAU * FLURRY_HZ * (t - g.from) / 1000.0 * run.mem.tempo + g.phase)
	return g.dir * g.power * (1.0 + wobble)


## The gust that blows now, or {} in the calm.
static func gust(run, t: float) -> Dictionary:
	for g in run.mem.gusts:
		if t >= g.from and t < g.to:
			return g
	return {}


## The gust that is on its way and shown already (its `from` within the warning), or {}.
static func coming(run, t: float) -> Dictionary:
	var warn: float = maxf(WARN_MS, WARN_MS / run.mem.tempo)
	for g in run.mem.gusts:
		if g.from > t:
			return g if g.from - t <= warn else {}
	return {}


## Runs the rope on to `t` in small steps: the wind, the tip, the drag; a fall past a post; the time near the middle.
static func advance(run, t: float, events) -> void:
	var mem: Dictionary = run.mem
	var dt := clampf(t - float(mem.last), 0.0, DT_MAX_MS)
	var from: float = t - dt
	mem.last = t
	if dt <= 0.0:
		return
	var n := ceili(dt / SUB_MS)
	var h := dt / n
	var tempo: float = mem.tempo
	var blowing: bool = not mem.gusts.is_empty() and t >= mem.gusts[0].from
	for i in n:
		var at := from + (i + 1) * h
		if at < mem.hold:
			continue
		var s := h / 1000.0 * tempo
		var a: float = wind(run, at) + TIP * mem.x - DRAG * mem.v
		mem.v += a * s
		mem.x += mem.v * s
		if absf(mem.x) > 1.0:
			_fall(run, at, events)
			return
		if blowing and absf(mem.x) < MIDDLE:
			mem.near += h
			if mem.near >= MIDDLE_MS:
				mem.near -= MIDDLE_MS
				run.win(events, 1)
				print_verbose("tightrope: steady in the middle (%d)" % run.wins)


static func _fall(run, t: float, events) -> void:
	var mem: Dictionary = run.mem
	mem.fell_side = signi(int(signf(mem.x)))
	mem.fell_at = t
	mem.falls += 1
	mem.x = 0.0
	mem.v = 0.0
	mem.near = 0.0
	mem.hold = t + FALL_HOLD_MS / mem.tempo
	run.hurt(t, events)
	print_verbose("tightrope: fell off the %s end (%d)" % ["right" if mem.fell_side > 0 else "left", mem.falls])
