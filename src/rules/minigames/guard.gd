## Shield: you stand still in the middle of the box with a shield on one side, and the arrows turn it to that side. Bolts fly
## in along the middle row and column from the four edges; one that meets the shield is blocked, one that finds a bare side
## hits. From level 3 some bolts are hollow: half way in, a hollow bolt jumps to the opposite arm, so you face away from where
## it started. From level 4 some bolts are slow, so they land out of the order they came in. After a hit a ward holds for a
## moment and breaks whatever lands, so standing there doing nothing costs a few hits, not every bolt.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const MIDDLE := Vector2i(3, 3)
const SIDES := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)] # up, down, left, right: where a bolt lands
const TRAVEL_MS := 900.0 # edge to shield, divided by speed()
const SLOW_SCALE := 1.75 # a slow bolt takes this much longer
const GAP_MS := [700.0, 600.0, 520.0, 450.0, 380.0] # between landings by level, divided by tempo()
const GAP_JITTER := [0.8, 1.3] # each gap is the level's times somewhere in this range
const SIDE_GAP_MS := 240.0 # two landings from different sides are never closer than this
const HOLLOW := [0.0, 0.0, 0.2, 0.35, 0.5] # by level: how many bolts are hollow
const SLOW := [0.0, 0.0, 0.0, 0.25, 0.35] # by level: how many bolts are slow
const SAME_SIDE := 0.25 # how often a bolt comes from the side the last one did
const FIRST_MS := 1000.0 # the first landing, at the soonest, after the card goes
const BORN_AFTER_MS := 120.0 # nothing flies in before this, after the card goes
const TAIL_MS := 150.0 # no landing this close to the end
const WARD_MS := 1300.0 # after a hit, bolts landing within this long break on the ward
const PRIZE_EVERY := 4 # every fourth block heals


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.soul = MIDDLE
	var lvl: int = run.level - 1
	var travel: float = TRAVEL_MS / run.speed()
	var bolts: Array = []
	var arrive: float = run.t0 + maxf(FIRST_MS, travel + BORN_AFTER_MS + 200.0)
	var last_side := Vector2i.ZERO
	while true:
		var side: Vector2i = last_side if last_side != Vector2i.ZERO and rng.chance(SAME_SIDE) else rng.pick(SIDES.filter(func(s): return s != last_side))
		var slow: bool = rng.chance(SLOW[lvl])
		var hollow: bool = rng.chance(HOLLOW[lvl])
		var takes: float = travel * (SLOW_SCALE if slow else 1.0)
		if last_side != Vector2i.ZERO and side != last_side and not bolts.is_empty():
			arrive = maxf(arrive, float(bolts.back().arrive) + SIDE_GAP_MS)
		arrive = maxf(arrive, run.t0 + BORN_AFTER_MS + takes)
		if arrive > run.end_t - TAIL_MS:
			break
		bolts.append({"side": side, "from": -side if hollow else side, "hollow": hollow, "slow": slow, "born": arrive - takes, "arrive": arrive, "done": ""})
		last_side = side
		arrive += GAP_MS[lvl] / run.tempo() * lerpf(GAP_JITTER[0], GAP_JITTER[1], rng.real())
	_keep_apart(bolts, run.end_t - TAIL_MS)
	run.needs = maxi(1, bolts.size() / 2)
	run.mem = {"bolts": bolts, "face": Vector2i(0, -1), "turned_at": -1e9, "ward_until": -1e9, "flash": -1e9, "flash_side": Vector2i.ZERO, "flash_kind": ""}
	print_verbose("guard: level %d, %d bolts (%d hollow, %d slow), %.0f ms in, needs %d" % [run.level, bolts.size(),
		bolts.filter(func(b): return b.hollow).size(), bolts.filter(func(b): return b.slow).size(), travel, run.needs])


## Slow bolts can bring two landings from different sides close together once sorted by landing: push the later one back,
## and drop what that pushes past the end.
static func _keep_apart(bolts: Array, last: float) -> void:
	for pass_n in 4:
		bolts.sort_custom(func(a, b): return a.arrive < b.arrive)
		var pushed := false
		for i in range(1, bolts.size()):
			var prev: Dictionary = bolts[i - 1]
			var b: Dictionary = bolts[i]
			if b.side != prev.side and b.arrive - prev.arrive < SIDE_GAP_MS:
				var push: float = prev.arrive + SIDE_GAP_MS - b.arrive
				b.arrive += push
				b.born += push
				pushed = true
		if not pushed:
			break
	while not bolts.is_empty() and bolts.back().arrive > last:
		bolts.pop_back()


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	for b in mem.bolts:
		if b.done != "" or t < b.arrive:
			continue
		if t < mem.ward_until:
			b.done = "warded"
			print_verbose("guard: a bolt from %s breaks on the ward" % str(b.side))
		elif mem.face == b.side:
			b.done = "blocked"
			run.win(events, PRIZE_EVERY, "slash")
		else:
			b.done = "hit"
			if run.hurt(t, events):
				mem.ward_until = t + WARD_MS
			print_verbose("guard: a %sbolt from %s found the shield facing %s" % ["hollow " if b.hollow else "", str(b.side), str(mem.face)])
		mem.flash = t
		mem.flash_side = b.side
		mem.flash_kind = b.done


## An arrow turns the shield to that side. The soul never steps.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.has("face") and mem.face != d:
		mem.face = d
		mem.turned_at = t
	return true


## Where bolt `b` is at `t`, in squares from the middle along its arm: 3.5 at the box's edge, 0.5 at the shield. The side it is
## on now (a hollow one is on its starting side for the first half). Empty before it comes and once it has landed.
static func place(b: Dictionary, t: float) -> Dictionary:
	if t < b.born or t >= b.arrive:
		return {}
	var p: float = (t - b.born) / (b.arrive - b.born)
	var side: Vector2i = b.from if p < 0.5 else b.side
	return {"dist": lerpf(3.5, 0.5, p), "side": side, "p": p}
