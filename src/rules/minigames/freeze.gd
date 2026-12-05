## Hot and cold: bars of colour sweep across the box a line of squares at a time, and each says how to stand. A cold bar (blue)
## hurts only someone who touches a key while it is on them: freeze and let it pass. A hot bar (orange) hurts only someone who
## has not stepped to another square lately: keep moving, or step through it. Stars fall between the bars, so there is a reason
## to move. Level 1 is cold bars only, well apart; 2 brings hot bars in turn with them; 3 either, from either side and closer;
## 4 bars that move up and down too, and pairs (cold, then hot two lines behind); 5 closer still.
## Two bars of different rules never cover a square at once, or within a line's time of each other, so each square always has
## one rule you can keep, and a game has at most four hot bars, so standing still all through costs at most four hits.
## The bars are drawn by view/minis/freeze.gd.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LINE_MS := 300.0 # a bar's time over one line of squares, at speed 1
const LEAD_MS := 650.0 # from a bar's mark at the edge to its first line, divided by tempo()
const FIRST_MS := 250.0 # from the card going to the first bar's mark
const SHOWS_LINES := 1.6 # a line shows this many lines' time before it lands, so the bar reads as moving
const SHOWS_MIN_MS := 380.0
## By level (1 to 5): lines' time from one bar's start to the next.
const APART := [5.5, 5.5, 4.8, 4.2, 3.8, 3.3]
const EITHER_SIDE_FROM := 3 # from here a bar may come from the right (or the bottom)
const ROWS_FROM := 4 # from here a bar may sweep up or down
const ROWS_ODDS := 0.4
const PAIRS_FROM := 4 # from here a cold bar may bring a hot one two lines behind it
const PAIR_ODDS := 0.35
const PAIR_BEHIND := 2
const HOT_MOST := 4 # hot bars in one game, at most: each costs someone who never moves one hit
const TRIES := 6 # tries at a bar that crosses no other bar's squares under the other rule
const STAR_FIRST_MS := 450.0
const STAR_EVERY_MS := 1150.0 # divided by speed()
const STAR_FALL_MS := 900.0 # slowed by the pace, as stars.gd
const STAR_STAYS_MS := 600.0
const STAR_NEAR := 4 # a star lands at most this many steps from you


static func begin(run, _rng: Rng) -> void:
	run.needs = 1
	run.mem = {"next": run.t0 + FIRST_MS, "star": run.t0 + STAR_FIRST_MS, "n": 0, "hot": 0}
	print_verbose("freeze: level %d, a line every %.0f ms, a bar every %.0f ms" % [run.level, _step(run), _step(run) * APART[run.level]])


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if t >= mem.next:
		_bar(run, t, rng, events)
	if t >= mem.star:
		mem.star = t + STAR_EVERY_MS / run.speed()
		_star(run, t, rng)


## A press while a cold bar is on your square hurts, even a press that steps you off it.
static func key(run, _d: Vector2i, t: float) -> bool:
	var here := Dodge.index(run.soul.x, run.soul.y)
	for h in run.hazards:
		if h.kind == "cold" and t >= h.hit and t < h.end and h.cells.has(here):
			if run.hurt(t):
				print_verbose("freeze: moved under a cold bar")
			break
	return false


static func _step(run) -> float:
	return LINE_MS / run.speed()


## The next bar, or a pair: its rule, the way it sweeps and its side, tried a few times until it crosses nothing of the other
## rule. If nothing fits, it waits half a line and tries again.
static func _bar(run, t: float, rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var level: int = run.level
	var step := _step(run)
	var lead: float = LEAD_MS / run.tempo()
	for attempt in TRIES:
		var cold: bool
		match level:
			1:
				cold = true
			2:
				cold = mem.n % 2 == 0
			_:
				cold = rng.chance(0.5)
		cold = cold or mem.hot >= HOT_MOST
		var across := level >= ROWS_FROM and rng.chance(ROWS_ODDS) # rows sweeping up or down
		var forward := level < EITHER_SIDE_FROM or rng.chance(0.5)
		var pair: bool = level >= PAIRS_FROM and cold and mem.hot < HOT_MOST and rng.chance(PAIR_ODDS)
		var lines := _lines(t + lead, step, "cold" if cold else "hot", across, forward)
		if pair:
			lines.append_array(_lines(t + lead + step * PAIR_BEHIND, step, "hot", across, forward))
		if _crosses(run, lines, step * 0.9):
			continue
		for l in lines:
			_add_line(run, t, l, step, across, forward, mem.n)
		mem.n += 1
		mem.hot += 0 if cold and not pair else 1
		mem.next = t + step * (APART[level] + (PAIR_BEHIND if pair else 0))
		events.append({"type": "sound", "name": "chime" if cold else "odd"})
		print_verbose("freeze: bar %d %s%s, %s from the %s" % [mem.n, "cold" if cold else "hot", " with hot behind" if pair else "", "rows" if across else "columns", ("top" if forward else "bottom") if across else ("left" if forward else "right")])
		return
	mem.next = t + step * 0.5
	print_verbose("freeze: no bar fits at %.0f, waiting" % t)


## A bar's lines from the edge it starts at: {cells, hit, end, kind, i}.
static func _lines(first_hit: float, step: float, kind: String, across: bool, forward: bool) -> Array:
	var out := []
	for i in Dodge.COLS:
		var along := i if forward else Dodge.COLS - 1 - i
		var cells := []
		for j in Dodge.ROWS:
			cells.append(Dodge.index(j, along) if across else Dodge.index(along, j))
		out.append({"cells": cells, "hit": first_hit + step * i, "end": first_hit + step * (i + 1), "kind": kind, "i": i})
	return out


## Whether any of `lines` covers a square that a bar of the other rule covers within `margin` ms of it.
static func _crosses(run, lines: Array, margin: float) -> bool:
	for h in run.hazards:
		if not h.kind in ["cold", "hot"]:
			continue
		for l in lines:
			if l.kind == h.kind or l.hit >= h.end + margin or h.hit >= l.end + margin:
				continue
			for k in l.cells:
				if h.cells.has(k):
					return true
	return false


static func _add_line(run, t: float, l: Dictionary, step: float, across: bool, forward: bool, bar: int) -> void:
	var delay: float = l.hit - t
	var warn: float = delay * run.pace / (run.WARN_BANDIT_SCALE if run.bandit_charm else 1.0) # add_hazard divides these out again
	var extra := {"own": true, "rule": "still" if l.kind == "cold" else "moving", "line": l.i, "across": across, "forward": forward,
		"bar": bar, "shows": maxf(step * SHOWS_LINES, SHOWS_MIN_MS)}
	run.add_hazard(t, l.cells, warn, step, l.kind, extra)


## A star falls near you on a square no bar is over while it can be caught, and never where you stand.
static func _star(run, t: float, rng: Rng) -> void:
	var lands: float = t + STAR_FALL_MS / run.pace
	var ends: float = lands + STAR_STAYS_MS
	var open := []
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Vector2i(k % Dodge.COLS, floori(float(k) / Dodge.COLS))
		if c == run.soul or run.blocked.has(k) or absi(c.x - run.soul.x) + absi(c.y - run.soul.y) > STAR_NEAR:
			continue
		if run.hazards.any(func(h): return h.kind in ["cold", "hot", "star"] and h.cells.has(k) and h.hit < ends and h.end > lands - 200.0):
			continue
		open.append(k)
	if open.is_empty():
		return
	var at: int = rng.pick(open)
	run.add_hazard(t, [at], STAR_FALL_MS, STAR_STAYS_MS, "star", {"at": at})
