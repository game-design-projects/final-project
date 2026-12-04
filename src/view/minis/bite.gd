## The Line's picture: night over water across the box, a rod at the left and its line hanging slack to a red-and-white
## float bobbing gently. A nibble dips the float half way, with one faint ring and nothing else; a bite pulls it right under,
## with bright rings spreading and a big "!" over it. A catch draws the line taut and the fish leaps out; a bite missed jerks
## the line; a pull too soon says so.
extends RefCounted

const Bite = preload("res://src/rules/minigames/bite.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const SKY := Color("#0b0d14")
const WATER := Color("#0d2235")
const WATER_LINE := Color("#5c8db3")
const ROD := Color("#a77b4f")
const LINE := Color("#c9c9c9")
const WATER_AT := 0.5 # the water line, down the box
const FLOAT_AT := 0.62 # the float, across the box
const FLOAT_R := 6.0
const PLUNGE_MS := 90.0 # a bite pulls the float under in this long
const NIBBLE_PX := 5.0 # how far a nibble pulls the float down: its red cap half under
const UNDER_PX := 26.0 # how far a bite pulls it: gone, stick and all
const SAG_PX := 22.0 # how far the slack line hangs
const SAYS_MS := 600.0 # how long a word about a pull stays


static func draw(o, run, accent: Color) -> void:
	var b: Rect2 = MiniView.box(o)
	var now: float = o.clock_ms
	var mem: Dictionary = run.mem
	var water_y: float = b.position.y + b.size.y * WATER_AT
	o.draw_rect(Rect2(b.position, Vector2(b.size.x, water_y - b.position.y)), SKY)
	var tip := b.position + Vector2(64.0, 18.0)
	o.draw_line(b.position + Vector2(6.0, 74.0), tip, ROD, 3.0)
	o.draw_line(b.position + Vector2(6.0, 74.0), b.position + Vector2(14.0, 64.0), ROD.darkened(0.3), 5.0)

	var spot := Vector2(b.position.x + b.size.x * FLOAT_AT, water_y)
	var dip: float = Bite.dip(run, now)
	var biting: bool = mem.get("phase", "") == "bite" and now >= float(mem.get("bite_at", INF))
	if biting:
		dip = lerpf(0.5, 1.0, MiniView.since(o, mem.bite_at, PLUNGE_MS))
	var caught_for: float = now - float(mem.get("caught_at", -1e9))
	var missed_for: float = now - float(mem.get("missed_at", -1e9))
	var bob: float = sin(now / 420.0) * 1.3 * (1.0 - dip)
	var sink: float = dip * 2.0 * NIBBLE_PX if dip <= 0.5 else NIBBLE_PX + (dip - 0.5) * 2.0 * (UNDER_PX - NIBBLE_PX)
	var float_at := spot + Vector2(0.0, -2.0 + bob + sink)
	var fish_up: bool = caught_for >= 0.0 and caught_for < Bite.CAUGHT_SHOWS_MS
	if not fish_up:
		_float(o, float_at)

	o.draw_rect(Rect2(b.position.x, water_y, b.size.x, b.end.y - water_y), Color(WATER, 0.88))
	for i in 7:
		var y: float = water_y + 14.0 + (i % 4) * 20.0 + floorf(i / 4.0) * 10.0
		var x: float = b.position.x + fposmod(i * 61.0 + now * (0.010 + 0.003 * (i % 3)), b.size.x - 24.0)
		o.draw_line(Vector2(x, y), Vector2(x + 16.0, y), Color(WATER_LINE, 0.22), 1.0)
	o.draw_line(Vector2(b.position.x, water_y), Vector2(b.end.x, water_y), Color(WATER_LINE, 0.9), 1.5)

	if fish_up:
		var p: float = caught_for / Bite.CAUGHT_SHOWS_MS
		var fish := spot.lerp(tip + Vector2(10.0, 30.0), p) + Vector2(0.0, -sin(p * PI) * 26.0)
		o.draw_line(tip, fish, Color(LINE, 0.95), 1.5)
		_fish(o, fish, accent, p * 2.0 - 1.0)
		_ring(o, spot, 10.0 + 30.0 * p, 3.0 + 7.0 * p, Color(WATER_LINE, 1.0 - p))
	else:
		var taut: float = 0.0
		if biting:
			taut = 0.6
		if missed_for >= 0.0 and missed_for < 250.0:
			taut = 1.0 - missed_for / 250.0
		_line(o, tip, float_at + Vector2(0.0, -FLOAT_R - 5.0), taut)

	if dip > 0.05 and not biting and not fish_up:
		_ring(o, spot, 9.0 + 6.0 * dip, 2.5 + 1.5 * dip, Color(WATER_LINE, 0.35 + 0.4 * dip))
	if biting:
		var since: float = now - float(mem.bite_at)
		for i in 2:
			var grow: float = fposmod(since / 420.0 + i * 0.5, 1.0)
			_ring(o, spot, 10.0 + 32.0 * grow, 3.0 + 8.0 * grow, Color(Palette.MERCY, 0.9 * (1.0 - grow)))
		var left: float = 1.0 - clampf(since / float(mem.window), 0.0, 1.0)
		var mark := spot + Vector2(0.0, -30.0)
		MiniView.words(o, "!", mark + Vector2(0.0, 6.0), 18, Palette.MERCY)
		o.draw_arc(mark, 13.0, -PI / 2.0, -PI / 2.0 + TAU * left, 24, Color(Palette.MERCY, 0.8), 2.0)

	var says := ""
	var col := Palette.DIM
	var scared_for: float = now - float(mem.get("scared_at", -1e9))
	if scared_for >= 0.0 and scared_for < SAYS_MS:
		says = "TOO SOON" if run.level >= 2 else "SCARED IT"
		col = Palette.WARN if run.level >= 2 else Palette.DIM
	elif missed_for >= 0.0 and missed_for < SAYS_MS:
		says = "IT GOT AWAY"
		col = Palette.WARN
	if says != "":
		MiniView.words(o, says, Vector2(spot.x, b.end.y - 14.0), 8, col)
	for i in int(mem.get("caught", 0)):
		_fish(o, Vector2(b.end.x - 14.0 - i * 18.0, b.position.y + 12.0), accent, 0.0, 0.6)


## The float: a red cap, a white body and a thin stick on top. Drawn before the water, which covers whatever is under it.
static func _float(o, at: Vector2) -> void:
	o.draw_line(at + Vector2(0.0, -FLOAT_R), at + Vector2(0.0, -FLOAT_R - 5.0), Palette.INK, 1.0)
	o.draw_circle(at + Vector2(0.0, FLOAT_R * 0.5), FLOAT_R * 0.9, Palette.INK)
	o.draw_circle(at, FLOAT_R, Palette.WARN)
	o.draw_rect(Rect2(at.x - FLOAT_R, at.y, FLOAT_R * 2.0, 1.5), Color.BLACK)


## The line from the rod's tip: hanging slack, or drawn straight when `taut` is 1.
static func _line(o, from: Vector2, to: Vector2, taut: float) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var p := i / 12.0
		pts.append(from.lerp(to, p) + Vector2(0.0, sin(p * PI) * SAG_PX * (1.0 - taut)))
	o.draw_polyline(pts, Color(LINE, 0.55 + 0.4 * taut), 1.0 + taut)


## A ring on the water: an ellipse, wide and flat.
static func _ring(o, mid: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 25:
		var a := TAU * i / 24.0
		pts.append(mid + Vector2(cos(a) * rx, sin(a) * ry))
	o.draw_polyline(pts, col, 1.5)


## A fish in the monster's colour, `tilt` from -1 (nose down) to 1 (nose up).
static func _fish(o, at: Vector2, col: Color, tilt: float, scale := 1.0) -> void:
	var d := Vector2(1.0, -0.5 * tilt).normalized()
	var side := Vector2(-d.y, d.x)
	var body := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		body.append(at + d * cos(a) * 9.0 * scale + side * sin(a) * 4.5 * scale)
	o.draw_colored_polygon(body, col)
	var tail := at - d * 8.0 * scale
	o.draw_colored_polygon(PackedVector2Array([tail, tail - d * 6.0 * scale + side * 5.0 * scale, tail - d * 6.0 * scale - side * 5.0 * scale]), col)
	o.draw_circle(at + d * 5.0 * scale - side * 1.2 * scale, 1.2 * scale, Color.BLACK)
