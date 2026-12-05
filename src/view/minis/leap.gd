## Leap's picture: a floor of stone under the bottom row, so the box reads as a room seen from the side; your shadow stays on
## the floor while you are in the air, with a streak from it to you; from level 2 the beams' row is marked at both walls by
## the lamps they come from, and a beam that is sweeping is a bar of light, not a block. Stones and beams are the box's own
## hazards (the rock rolls square to square, the squares ahead of it lit).
extends RefCounted

const Leap = preload("res://src/rules/minigames/leap.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const FLOOR_PX := 5.0 # how thick the floor's stone is, inside the bottom row
const SHADOW := Vector2(9.0, 2.5) # the shadow's half-width and half-height


static func draw(o, run, accent: Color) -> void:
	var b: Rect2 = MiniView.box(o)
	var size := MiniView.cell_size(o)
	_floor(o, b)
	if run.level >= 2:
		_lamps(o, b, accent)
	_beams(o, run)
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return
	var j: float = mem.get("jump", -1.0)
	if j >= 0.0 and o.clock_ms - j < Leap.JUMP_LAND_MS:
		var a: float = clampf((o.clock_ms - j) / Leap.JUMP_LAND_MS, 0.0, 1.0)
		var ground: Vector2 = MiniView.at(o, run.soul.x, Leap.FLOOR) + Vector2(0.0, size * 0.5 - FLOOR_PX - SHADOW.y)
		var lift := sin(a * PI) # the shadow shrinks as you rise
		_ellipse(o, ground, SHADOW * (1.0 - 0.35 * lift), Color(0, 0, 0, 0.75))
		_ellipse(o, ground, SHADOW * (1.0 - 0.35 * lift), Color(Palette.YOU, 0.35), true)
		var you: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
		o.draw_line(ground - Vector2(0, 3), you + Vector2(0, 9), Color(Palette.YOU, 0.25 * (1.0 - a)), 3.0)


static func _floor(o, b: Rect2) -> void:
	var top := b.end.y - FLOOR_PX
	o.draw_rect(Rect2(b.position.x, top, b.size.x, FLOOR_PX), MiniView.ROCK)
	o.draw_line(Vector2(b.position.x, top), Vector2(b.end.x, top), MiniView.ROCK_LINE, 1.5)
	var x := b.position.x + 4.0
	while x < b.end.x - 2.0:
		o.draw_line(Vector2(x, top + 1.5), Vector2(x - 3.0, b.end.y), Color(MiniView.ROCK_LINE, 0.45), 1.0)
		x += 7.0


## A small lamp at each wall on the beams' row: where the light comes from, before any comes.
static func _lamps(o, b: Rect2, accent: Color) -> void:
	var y: float = MiniView.at(o, 0, Leap.BEAM_ROW).y
	var glow := 0.45 + 0.25 * sin(o.clock_ms / 260.0)
	for side: float in [-1.0, 1.0]:
		var x: float = b.position.x + 2.0 if side < 0.0 else b.end.x - 2.0
		var inward := -side
		var pts := PackedVector2Array([Vector2(x, y - 6.0), Vector2(x + inward * 5.0, y), Vector2(x, y + 6.0)])
		o.draw_colored_polygon(pts, Color(accent, glow))
	# the row itself, faintly: where a jump is at its height
	o.draw_line(Vector2(b.position.x + 8.0, y), Vector2(b.end.x - 8.0, y), Color(accent, 0.12), 1.0)


## A beam over a square while it is lit: a bright bar through the middle of the lit block, flickering a little.
static func _beams(o, run) -> void:
	for h in run.hazards:
		if h.kind != "beam" or o.clock_ms < h.hit or o.clock_ms >= h.end:
			continue
		var r: Rect2 = MiniView.cell(o, int(h.at))
		var mid := r.get_center()
		var flick := 0.8 + 0.2 * sin(o.clock_ms / 40.0 + float(h.at))
		o.draw_rect(Rect2(r.position.x, mid.y - 3.0, r.size.x, 6.0), Color(1, 1, 1, 0.35 * flick))
		o.draw_line(Vector2(r.position.x, mid.y), Vector2(r.end.x, mid.y), Color(1, 1, 1, flick), 2.0)


static func _ellipse(o, at: Vector2, half: Vector2, col: Color, outline := false) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(at + Vector2(cos(a) * half.x, sin(a) * half.y))
	if outline:
		pts.append(pts[0])
		o.draw_polyline(pts, col, 1.0)
	else:
		o.draw_colored_polygon(pts, col)
