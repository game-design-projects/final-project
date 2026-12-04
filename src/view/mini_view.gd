## What a mini-game (#320, rules/stakes.gd) adds to the dodge box's picture (view/overlay.gd): the card that names it before
## anything comes, with its level and why the level is what it is, and the look of the games that are not lit squares, each
## in view/minis/<id>.gd as `static func draw(o, run, accent: Color) -> void`. `o` is the overlay, drawing; the helpers here
## give a game the box's own geometry, so none of them knows the overlay's insides.
##
## A game's picture is drawn after the grid and the hazards and before your soul. A hazard that carries "own": true is left
## to its game to draw; a run with `free` set has no soul on a square, and its game draws you.
extends RefCounted

const Content = preload("res://src/rules/content.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const Palette = preload("res://src/view/palette.gd")

const COLD := Color("#6fb8ff") # a thing to stand still for
const HOT := Color("#ff8a3a") # a thing to keep moving through
const ROCK := Color("#4a443c")
const ROCK_LINE := Color("#b0a690")
const CARD_PIP := 9.0 # from one pip of the level to the next
const WHY_PX := 6 # the size the card says why its level is what it is in
const VIEWS := {
	"beats": preload("res://src/view/minis/beats.gd"),
	"bite": preload("res://src/view/minis/bite.gd"),
	"dash": preload("res://src/view/minis/dash.gd"),
	"dig": preload("res://src/view/minis/dig.gd"),
	"echo": preload("res://src/view/minis/echo.gd"),
	"freeze": preload("res://src/view/minis/freeze.gd"),
	"fuses": preload("res://src/view/minis/fuses.gd"),
	"guard": preload("res://src/view/minis/guard.gd"),
	"leap": preload("res://src/view/minis/leap.gd"),
	"sigils": preload("res://src/view/minis/sigils.gd"),
	"statues": preload("res://src/view/minis/statues.gd"),
	"sway": preload("res://src/view/minis/sway.gd"),
	"volley": preload("res://src/view/minis/volley.gd"),
}


## The game's own picture, if it has one.
static func draw(o, run, accent: Color) -> void:
	if VIEWS.has(run.genre):
		VIEWS[run.genre].draw(o, run, accent)


## Whether the card is up: the mini-game is named and nothing has come yet.
static func card_up(o, run) -> bool:
	return run.lead > 0.0 and o.clock_ms < run.t0


## The card over the box: the game's name, its level as five pips, its rule and keys, and why the level is what it is.
static func card(o, run, accent: Color) -> void:
	var b: Rect2 = box(o)
	var rule: Dictionary = Content.table("encounter").genres[run.genre]
	var left: float = clampf((run.t0 - o.clock_ms) / maxf(1.0, run.lead), 0.0, 1.0)
	var fade: float = clampf(left * 5.0, 0.0, 1.0) # it goes in its last fifth
	o.draw_rect(b, Color(0, 0, 0, 0.95 * fade)) # near solid: what waits under it must not be read through the rule
	var mid: float = b.position.x + b.size.x / 2.0
	var y: float = b.position.y + 46.0
	o._text(o._title, str(rule.name), Vector2(b.position.x, y), 14, Color(Palette.MERCY, fade), HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
	y += 14.0
	for i in 5:
		var at := Vector2(mid + (i - 2) * CARD_PIP, y)
		if i < run.level:
			diamond(o, at, 3.2, Color(accent, fade))
		else:
			o.draw_arc(at, 2.6, 0.0, TAU, 12, Color(Palette.DIM, fade * 0.8), 1.0)
	y += 18.0
	o.draw_multiline_string(o._body, Vector2(b.position.x + 10.0, y), str(rule.plain), HORIZONTAL_ALIGNMENT_CENTER, b.size.x - 20.0, 12, 3, Color(Palette.INK, fade))
	y += 40.0
	o._text(o._title, str(rule.get("keys", "ARROWS MOVE")), Vector2(b.position.x, y), 7, Color(Palette.YOU, fade), HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
	y += 14.0
	for line in run.why: # a long one (a clan's name and what its liking pays) breaks at its colon
		var parts: Array = [str(line)]
		if ": " in parts[0] and o._title.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, WHY_PX).x > b.size.x - 12.0:
			var cut: int = parts[0].find(": ")
			parts = [parts[0].substr(0, cut + 1), parts[0].substr(cut + 2)]
		for part in parts:
			o._text(o._title, part, Vector2(b.position.x, y), WHY_PX, Color(Palette.DIM.lightened(0.25), fade), HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
			y += 9.0
		y += 2.0
	# the card's own time: a line under it running out
	o.draw_rect(Rect2(b.position.x + 30.0, b.end.y - 22.0, (b.size.x - 60.0) * left, 2.0), Color(accent, fade))


# ---------------------------------------------------------------- what a game draws with

## The box the games play in, in picture pixels.
static func box(o) -> Rect2:
	return o.dodge_box_rect()


## One square's size in picture pixels.
static func cell_size(o) -> float:
	return box(o).size.x / Dodge.COLS


## The square `k` (row * COLS + col).
static func cell(o, k: int) -> Rect2:
	return o._cell_rect(k)


## The middle of the square at column `c`, row `r`, which may be between squares (2.5 is half way from column 2 to 3).
static func at(o, c: float, r: float) -> Vector2:
	var b: Rect2 = box(o)
	var size := cell_size(o)
	return b.position + Vector2((c + 0.5) * size, (r + 0.5) * size)


## Your soul's shape, wherever a game puts you.
static func diamond(o, at_px: Vector2, r: float, col: Color) -> void:
	o.draw_colored_polygon(PackedVector2Array([at_px + Vector2(0, -r), at_px + Vector2(r, 0), at_px + Vector2(0, r), at_px + Vector2(-r, 0)]), col)


## Your soul as the box draws it, at `at_px`: blinking while a hit has just landed.
static func soul(o, run, at_px: Vector2, r := 8.0) -> void:
	var alpha := 1.0 if o.clock_ms > run.iframes or int(o.clock_ms / 70.0) % 2 == 0 else 0.25
	diamond(o, at_px, r, Color(Palette.YOU, alpha))
	if run.shield:
		o.draw_arc(at_px, r + 4.0, 0.0, TAU, 20, Color(Palette.MERCY, 0.9), 1.5)


## An arrow pointing along `dir`, `size` from tail to tip: black inside a line of `col`, or `col` all through when `solid`.
static func arrow(o, at_px: Vector2, dir: Vector2, size: float, col: Color, solid := false) -> void:
	var d := dir.normalized()
	var side := Vector2(-d.y, d.x)
	var h := size / 2.0
	var pts := PackedVector2Array([at_px + d * h, at_px + side * h * 0.7 - d * h * 0.1, at_px + side * h * 0.28 - d * h * 0.1, at_px + side * h * 0.28 - d * h,
		at_px - side * h * 0.28 - d * h, at_px - side * h * 0.28 - d * h * 0.1, at_px - side * h * 0.7 - d * h * 0.1])
	o.draw_colored_polygon(pts, col if solid else Color.BLACK)
	pts.append(pts[0])
	o.draw_polyline(pts, col, 1.5)


## A few words in the title font, centred on `mid` (its baseline's middle).
static func words(o, text: String, mid: Vector2, px: int, col: Color) -> void:
	o._text(o._title, text, Vector2(mid.x - 100.0, mid.y), px, col, HORIZONTAL_ALIGNMENT_CENTER, 200.0)


## How far a thing that takes `ms` has come at the overlay's clock since `from`: 0 to 1.
static func since(o, from: float, ms: float) -> float:
	return clampf((o.clock_ms - from) / maxf(1.0, ms), 0.0, 1.0)
