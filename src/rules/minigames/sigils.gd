## Sigils: a row of arrows, to be pressed left to right before the fuse under it burns down. Four arrows at level 1 up to
## eight at level 5, each given less time. A right key lights its arrow; a wrong one sends you back to the row's start, and
## from level 3 hurts too. A row done is a prize and a new row; a fuse that burns out is a hit and a new row.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const DIRS := [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0)] # left, down, up, right
const LENGTH := [0, 4, 5, 6, 7, 8] # arrows in a row, by level
const PER_ARROW_MS := [0.0, 430.0, 400.0, 365.0, 330.0, 300.0] # the fuse's time for each arrow, by level, at a tempo of 1
const READ_MS := 450.0 # the fuse's time to read a new row, at a tempo of 1
const FIRST_MS := 300.0 # after the card goes, before the first row
const GAP_MS := 320.0 # between one row and the next
const LAST_ROW_MS := 1100.0 # no new row starts this close to the end
const PLAY_MS := 6000.0
const SAME_RUN := 2 # the most times one arrow comes running in a row


static func begin(run, _rng: Rng) -> void:
	run.taps = true
	run.free = true
	run.hearts = false
	run.needs = 1
	run.lasts(PLAY_MS)
	run.mem = {"row": [], "idx": 0, "active": false, "shown_at": -1e9, "deadline": 0.0, "fuse": 1.0, "next_at": run.t0 + FIRST_MS,
		"rows": 0, "wrong_at": -1e9, "done_at": -1e9, "out_at": -1e9}
	print_verbose("sigils: rows of %d, %.0f ms an arrow" % [LENGTH[run.level], PER_ARROW_MS[run.level] / run.tempo()])


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.active and t >= mem.deadline:
		mem.active = false
		mem.out_at = t
		mem.next_at = t + GAP_MS
		run.hurt(t, events)
		print_verbose("sigils: the fuse burnt out at arrow %d of %d" % [mem.idx + 1, mem.row.size()])
	if not mem.active and t >= mem.next_at and run.end_t - t >= LAST_ROW_MS:
		_new_row(run, t, rng)


static func _new_row(run, t: float, rng: Rng) -> void:
	var mem: Dictionary = run.mem
	var row: Array = []
	for i in LENGTH[run.level]:
		var d := rng.int_range(0, DIRS.size() - 1)
		while row.size() >= SAME_RUN and row.slice(row.size() - SAME_RUN).all(func(x): return x == d):
			d = rng.int_range(0, DIRS.size() - 1)
		row.append(d)
	var tempo: float = run.tempo()
	mem.row = row
	mem.idx = 0
	mem.active = true
	mem.shown_at = t
	mem.fuse = (READ_MS + row.size() * PER_ARROW_MS[run.level]) / tempo
	mem.deadline = t + mem.fuse


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.is_empty() or not mem.active:
		run.tell({"type": "sound", "name": "bump"})
		return true
	if DIRS.find(d) == mem.row[mem.idx]:
		mem.idx += 1
		if mem.idx < mem.row.size():
			run.tell({"type": "sound", "name": "tick"})
			return true
		mem.active = false
		mem.rows += 1
		mem.done_at = t
		mem.next_at = t + GAP_MS
		run.win(null, 1)
		print_verbose("sigils: row %d done with %.0f ms of fuse left" % [mem.rows, mem.deadline - t])
		return true
	print_verbose("sigils: wrong arrow at %d of %d, back to the start" % [mem.idx + 1, mem.row.size()])
	mem.idx = 0
	mem.wrong_at = t
	if run.level < 3 or not run.hurt(t):
		run.tell({"type": "sound", "name": "bump"})
	return true
