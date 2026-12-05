## Someone who knows every mini-game's rule (#320): the key they would press now, asked every frame. What the tests play the
## games with (tools/minigames_test.gd), and what the pilot dodges with (tools/autoplay.gd). A game with keys of its own has a
## bot of its own in tools/mini_bots/<id>.gd (`static func key(run, t) -> String`: "up", "down", "left", "right" or ""); a
## game of lit squares is played by `grid`. A bot reads the run and answers; it keeps nothing, so asking twice changes nothing,
## and it only reads what is on the screen at `t`.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")

const KEYS := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
const SOON_MS := 700.0 # how far ahead a square about to light is worth leaving
const BOTS := {
	"beats": preload("res://tools/mini_bots/beats.gd"),
	"bite": preload("res://tools/mini_bots/bite.gd"),
	"dash": preload("res://tools/mini_bots/dash.gd"),
	"dig": preload("res://tools/mini_bots/dig.gd"),
	"echo": preload("res://tools/mini_bots/echo.gd"),
	"freeze": preload("res://tools/mini_bots/freeze.gd"),
	"fuses": preload("res://tools/mini_bots/fuses.gd"),
	"guard": preload("res://tools/mini_bots/guard.gd"),
	"leap": preload("res://tools/mini_bots/leap.gd"),
	"sigils": preload("res://tools/mini_bots/sigils.gd"),
	"statues": preload("res://tools/mini_bots/statues.gd"),
	"sway": preload("res://tools/mini_bots/sway.gd"),
	"volley": preload("res://tools/mini_bots/volley.gd"),
}


## Whether this dodge is one a bot of its own plays.
static func has(genre: String) -> bool:
	return BOTS.has(genre)


static func key(run, t: float) -> String:
	if t < run.t0:
		return ""
	if BOTS.has(run.genre):
		return BOTS[run.genre].key(run, t)
	return grid(run, t)


## A game of lit squares: step to the neighbouring square the fewest hazards light now or soon, and among squares as safe,
## toward the nearest thing to catch. "" to stay.
static func grid(run, t: float) -> String:
	var best_key := ""
	var best := INF
	for option in [["", Vector2i.ZERO], ["up", KEYS.up], ["down", KEYS.down], ["left", KEYS.left], ["right", KEYS.right]]:
		var c: Vector2i = run.soul + option[1]
		if not Dodge.in_box(c.x, c.y) or run.blocked.has(Dodge.index(c.x, c.y)):
			continue
		var k := Dodge.index(c.x, c.y)
		var score := 0.0 if option[0] == "" else 0.2
		for h in run.hazards:
			if DodgeRun.CATCHES.has(h.kind) or h.has("rule") or h.end <= t or not shown(h, t):
				continue
			if h.cells.has(k):
				score += 100.0 if t >= h.hit else (10.0 if h.hit < t + SOON_MS else 1.0)
		score += 0.5 * _to_catch(run, c, t)
		if score < best:
			best = score
			best_key = option[0]
	if run.mirror:
		return {"up": "down", "down": "up", "left": "right", "right": "left"}.get(best_key, best_key)
	return best_key


## Whether a hazard is on the screen at `t` (a thing flying in shows only late; a trap shows only for a moment).
static func shown(h: Dictionary, t: float) -> bool:
	if t >= h.hit:
		return true
	if h.has("shows") and h.hit - t > float(h.shows):
		return false
	return t >= h.warn


## How many steps from `c` to the nearest thing still to be caught, 0 when there is none.
static func _to_catch(run, c: Vector2i, t: float) -> float:
	var best := 0.0
	var found := false
	for h in run.hazards:
		if not DodgeRun.CATCHES.has(h.kind) or h.get("taken", false) or h.end <= t:
			continue
		for k in h.cells:
			var d: float = absi(int(k) % Dodge.COLS - c.x) + absi(int(k) / Dodge.COLS - c.y)
			if not found or d < best:
				best = d
				found = true
	return best
