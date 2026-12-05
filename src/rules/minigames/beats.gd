## Drums: four lanes, one for each arrow (left, down, up, right), and notes falling down them to a line near the bottom. Press
## a lane's arrow as its note crosses the line. The song is laid out on a beat grid before it starts: every other beat at
## first, then most beats, every beat, and at the top half-beats and two-lane chords. A note let past is a hit on you; so,
## from level 3, is drumming where no note is, so mashing stops working. A run of mistakes costs one hit, not one each.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LANES := [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0)] # left to right: left, down, up, right
const BEAT_MS := 520.0 # one beat at a tempo of 1
const FALL_BEATS := 2.0 # how long a note takes to fall to the line
const COUNT_IN_MS := 300.0 # after the card goes, before the first note starts to fall
const SONG_MS := 7000.0 # what the song is cut to fit, start to last note's window
const TAIL_MS := 450.0 # after the last note's window, before the box closes
const WINDOW_MS := 150.0 # either side of a note, at pace 1 and level 1
const WINDOW_LEAST_MS := 90.0
const WINDOW_TIGHTER := 0.06 # the window narrows by this share each level
const MISS_REST_MS := 1600.0 # after a miss or a stray hurts, more of them this soon only clunk
## By level (index 0 unused): the chance a whole beat has a note (level 1 skips every other beat), a half-beat has one, and
## a whole beat's note is a chord of two lanes.
const ON_BEAT := [0.0, 1.0, 0.75, 1.0, 1.0, 1.0]
const HALF_BEAT := [0.0, 0.0, 0.0, 0.0, 0.25, 0.45]
const CHORD := [0.0, 0.0, 0.0, 0.0, 0.15, 0.25]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.free = true
	run.hearts = false
	var beat: float = BEAT_MS / run.tempo()
	var fall := beat * FALL_BEATS
	var window := window_ms(run)
	var start: float = run.t0 + COUNT_IN_MS + fall # the first beat a note can land on
	var count := maxi(4, floori((SONG_MS - COUNT_IN_MS - fall - window) / beat) + 1)
	var notes: Array = []
	var last_lane := -1
	for b in count:
		var at := start + b * beat
		var whole: bool = rng.chance(ON_BEAT[run.level]) and (run.level != 1 or b % 2 == 0)
		var half: bool = b < count - 1 and rng.chance(HALF_BEAT[run.level])
		if whole:
			var lane := _lane(rng, last_lane)
			notes.append({"t": at, "lane": lane, "state": 0, "done_at": 0.0})
			# a chord only where no half-beat follows, so the second press of it has room
			if not half and rng.chance(CHORD[run.level]):
				var other := _lane(rng, lane)
				notes.append({"t": at, "lane": other, "state": 0, "done_at": 0.0})
			last_lane = lane
		if half:
			var lane := _lane(rng, last_lane)
			notes.append({"t": at + beat / 2.0, "lane": lane, "state": 0, "done_at": 0.0})
			last_lane = lane
	var last: float = notes.back().t if not notes.is_empty() else start
	run.mem = {"beat": beat, "fall": fall, "window": window, "start": start, "notes": notes, "next_beat": -2,
		"flash": [-1e9, -1e9, -1e9, -1e9], "stray": [-1e9, -1e9, -1e9, -1e9], "rest_until": -1e9}
	run.needs = maxi(1, roundi(notes.size() / 2.0))
	run.lasts(last - run.t0 + window + TAIL_MS)
	print_verbose("beats: %d notes on %d beats of %.0f ms, window %.0f ms, needs %d" % [notes.size(), count, beat, window, run.needs])


## Either side of a note, how early or late a press still strikes it: wider at an easy pace, a little tighter each level.
static func window_ms(run) -> float:
	var w: float = WINDOW_MS / sqrt(run.pace) * (1.0 - WINDOW_TIGHTER * (run.level - 1))
	return maxf(WINDOW_LEAST_MS, w)


static func _lane(rng: Rng, not_this: int) -> int:
	var lane := rng.int_range(0, LANES.size() - 2)
	return lane + 1 if not_this >= 0 and lane >= not_this else lane


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var b := floori((t - mem.start) / mem.beat)
	if b >= mem.next_beat:
		mem.next_beat = b + 1
		run.pulse = t
		events.append({"type": "beat"})
	for n in mem.notes:
		if n.state == 0 and t > n.t + mem.window:
			n.state = 2
			n.done_at = t
			if t >= mem.rest_until and run.hurt(t, events):
				mem.rest_until = t + MISS_REST_MS
				print_verbose("beats: a note in lane %d went past, %.0f ms after the line" % [n.lane, t - n.t])


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return true
	var lane := LANES.find(d)
	var best = null
	for n in mem.notes:
		if n.state == 0 and n.lane == lane and absf(t - n.t) <= mem.window and (best == null or absf(t - n.t) < absf(t - best.t)):
			best = n
	if best != null:
		best.state = 1
		best.done_at = t
		mem.flash[lane] = t
		run.win(null, 4)
		return true
	mem.stray[lane] = t
	if run.level >= 3 and t >= mem.rest_until and run.hurt(t):
		mem.rest_until = t + MISS_REST_MS
		print_verbose("beats: a stray beat in lane %d hurts" % lane)
	else:
		run.tell({"type": "sound", "name": "bump"})
	return true
