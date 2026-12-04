## Statues' picture (rules/minigames/statues.gd): a large eye across the top of the box. Shut, it is a line with its lashes
## down and the word GO; opening, the lids part over a white eye and STOP shows; wide open, the iris (the monster's colour)
## follows you, the box is tinted red and STILL shows. The star you are crossing to waits at the far edge, and bursts when
## you reach it.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Statues = preload("res://src/rules/minigames/statues.gd")

const EYE_W := 66.0 # half the eye's width
const EYE_H := 15.0 # half its height, wide open
const EYE_Y := 24.0 # its middle, down from the box's top
const LASHES := 7
const WHITE := Color(0.95, 0.93, 0.86)
const BURST_MS := 450.0


static func draw(o, run, accent: Color) -> void:
	if run.mem.is_empty():
		return
	var b: Rect2 = MiniView.box(o)
	var now: float = o.clock_ms
	var eye: Dictionary = Statues.eye_at(run, now)
	if eye.wide:
		o.draw_rect(b, Color(Palette.WARN, 0.13))
		o.draw_rect(b.grow(-2.0), Color(Palette.WARN, 0.55 + 0.25 * absf(sin(now / 120.0))), false, 2.0)
	_star(o, run, now)
	_eye(o, run, b, eye, accent, now)
	var word := "STILL" if eye.wide else ("STOP" if eye.open > 0.0 else "GO")
	var col: Color = Palette.WARN if eye.wide else (Palette.MERCY if eye.open > 0.0 else Palette.YOU)
	var mid := Vector2(b.get_center().x, b.end.y - 7.0)
	o.draw_rect(Rect2(mid.x - 30.0, mid.y - 10.0, 60.0, 13.0), Color(0, 0, 0, 0.75))
	MiniView.words(o, word, mid, 8, col)


static func _star(o, run, now: float) -> void:
	var at: Vector2 = MiniView.at(o, run.mem.star.x, run.mem.star.y)
	var beat: float = 0.5 + 0.5 * sin(now / 160.0)
	o.draw_rect(MiniView.cell(o, run.mem.star.y * 7 + run.mem.star.x).grow(-1), Color(Palette.MERCY, 0.12 + 0.12 * beat))
	_star_shape(o, at, 8.5 + beat, Palette.MERCY)
	var got: float = MiniView.since(o, run.mem.got, BURST_MS)
	if got < 1.0:
		var was: Vector2 = MiniView.at(o, run.mem.last.x, run.mem.last.y)
		o.draw_arc(was, 6.0 + 7.0 * got, 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - got), 2.0)


static func _star_shape(o, at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI / 2.0
		pts.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.44))
	o.draw_colored_polygon(pts, col)


## The eye, `eye.open` from 0 (a line) to 1 (wide).
static func _eye(o, run, b: Rect2, eye: Dictionary, accent: Color, now: float) -> void:
	var mid := Vector2(b.get_center().x, b.position.y + EYE_Y)
	var k: float = clampf(eye.open, 0.0, 1.0)
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in 17:
		var x := -1.0 + i / 8.0
		var bulge := 1.0 - x * x
		upper.append(mid + Vector2(x * EYE_W, -(0.12 + k) * EYE_H * bulge))
		lower.append(mid + Vector2(x * EYE_W, (0.12 + 0.8 * k) * EYE_H * bulge))
	var almond := upper.duplicate()
	for i in range(lower.size() - 1, -1, -1):
		almond.append(lower[i])
	o.draw_colored_polygon(almond, Color(0, 0, 0, 0.8))
	if k > 0.04:
		var inner := PackedVector2Array()
		for i in upper.size():
			var x := -1.0 + i / 8.0
			inner.append(mid + Vector2(x * EYE_W, -k * EYE_H * (1.0 - x * x)))
		for i in range(lower.size() - 1, -1, -1):
			var x := -1.0 + i / 8.0
			inner.append(mid + Vector2(x * EYE_W, 0.8 * k * EYE_H * (1.0 - x * x)))
		o.draw_colored_polygon(inner, WHITE)
		var you: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
		var look: Vector2 = (you - mid).normalized() * Vector2(14.0, 3.0) * k
		var r: float = minf(11.0, k * EYE_H * 0.85)
		o.draw_circle(mid + look, r, accent if eye.wide else accent.darkened(0.35))
		o.draw_circle(mid + look, r * 0.45, Color.BLACK)
		o.draw_circle(mid + look + Vector2(-r * 0.3, -r * 0.35), r * 0.16, Color(1, 1, 1, 0.9))
	var line := Palette.WARN if eye.wide else Palette.INK
	o.draw_polyline(upper, line, 2.0)
	o.draw_polyline(lower, Color(line, 0.6 + 0.4 * k), 1.5)
	for i in LASHES:
		var x := -0.75 + 1.5 * i / float(LASHES - 1)
		var root: Vector2 = mid + Vector2(x * EYE_W, -(0.12 + k) * EYE_H * (1.0 - x * x))
		var way := Vector2(x * 0.6, -1.0).normalized() if k > 0.3 else Vector2(x * 0.5, 1.0).normalized()
		var long: float = 5.0 + (2.0 if k > 0.3 else 0.0)
		if k <= 0.3:
			root = mid + Vector2(x * EYE_W, 0.12 * EYE_H * (1.0 - x * x))
		o.draw_line(root, root + way * long, line, 1.5)
	if eye.stirring: # it is about to look: rays of warning
		var beat: float = 0.5 + 0.5 * absf(sin(now / 70.0))
		for side in [-1.0, 1.0]:
			var tip := mid + Vector2(side * (EYE_W + 4.0), 0.0)
			o.draw_line(tip, tip + Vector2(side * 9.0, -5.0), Color(Palette.MERCY, beat), 1.5)
			o.draw_line(tip, tip + Vector2(side * 10.0, 0.0), Color(Palette.MERCY, beat), 1.5)
			o.draw_line(tip, tip + Vector2(side * 9.0, 5.0), Color(Palette.MERCY, beat), 1.5)
