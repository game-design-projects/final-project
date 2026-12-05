## Dig's picture: rock on every square but the way you have dug and the open bottom row, which glows faintly as the way out.
## Soft rock is a plain dark block with a few pebbles; hard rock is darker, double-edged and braced, and shows a crack once
## it has taken a blow. A block shakes when it is struck and bursts into grit when it gives. Buried stars glint through the
## rock. The roof is a slab coming down from the top: a row it is about to take flickers, the slab drops onto it on time, and
## its toothed edge is the line you must stay under.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const HARD_FILL := Color("#2b2824")
const FALL_MS := 180.0 # the slab's drop onto a row, the last moment before it lands
const SHAKE_MS := 140.0
const GRIT_MS := 320.0
const TOOTH := 7.0 # the roof's toothed edge, a tooth this wide


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return
	var now: float = o.clock_ms
	_way_out(o, run, now)
	for k in run.rock:
		_rock(o, run, int(k), now)
	for k in mem.broke:
		_grit(o, int(k), now - float(mem.broke[k]))
	for h in mem.stars:
		if not h.get("taken", false):
			_star(o, int(h.at), run.rock.has(h.at), now)
	_roof(o, run, accent, now)


## The bottom row: open ground, the way out.
static func _way_out(o, run, now: float) -> void:
	var b := MiniView.box(o)
	var size := MiniView.cell_size(o)
	var top: float = b.position.y + (Dodge.ROWS - 1) * size
	var out: bool = run.mem.done and run.soul.y == Dodge.ROWS - 1
	var glow: float = 0.22 if out else 0.08 + 0.05 * sin(now / 260.0)
	o.draw_rect(Rect2(b.position.x, top, b.size.x, size), Color(Palette.MERCY, glow))
	o.draw_line(Vector2(b.position.x, top), Vector2(b.end.x, top), Color(Palette.MERCY, 0.45), 1.0)
	if out:
		MiniView.words(o, "OUT", Vector2(b.position.x + b.size.x / 2.0, top + size * 0.5 + 4.0), 8, Palette.MERCY)


static func _rock(o, run, k: int, now: float) -> void:
	var r: Rect2 = MiniView.cell(o, k).grow(-1)
	var since: float = now - float(run.mem.chipped.get(k, -1e9))
	if since < SHAKE_MS:
		r.position.x += sin(since / 14.0) * 1.0 * (1.0 - since / SHAKE_MS)
	var hard: bool = run.mem.hard.has(k)
	var grain := k * 7919
	if not hard:
		o.draw_rect(r, MiniView.ROCK)
		o.draw_rect(r.grow(-0.5), Color(MiniView.ROCK_LINE, 0.35), false, 1.0)
		for i in 3:
			var p := r.position + Vector2(5.0 + float((grain >> (i * 3)) % 17), 5.0 + float((grain >> (i * 4 + 1)) % 17))
			o.draw_rect(Rect2(p, Vector2(2.0, 1.5)), Color(MiniView.ROCK_LINE, 0.45))
		return
	o.draw_rect(r, HARD_FILL)
	o.draw_rect(r.grow(-0.5), MiniView.ROCK_LINE, false, 1.5)
	o.draw_rect(r.grow(-4.0), Color(MiniView.ROCK_LINE, 0.6), false, 1.0)
	var inner := r.grow(-4.0)
	for i in 3: # braces across it
		var f := (i + 1) / 4.0
		o.draw_line(inner.position + Vector2(inner.size.x * f, 0.0), inner.position + Vector2(0.0, inner.size.y * f), Color(MiniView.ROCK_LINE, 0.35), 1.0)
		o.draw_line(inner.end - Vector2(inner.size.x * f, 0.0), inner.end - Vector2(0.0, inner.size.y * f), Color(MiniView.ROCK_LINE, 0.35), 1.0)
	for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		o.draw_rect(Rect2(corner + (r.get_center() - corner).normalized() * 3.5 - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), MiniView.ROCK_LINE)
	if int(run.rock[k]) < 2: # struck once: cracked through
		var c := r.get_center()
		var crack := PackedVector2Array([r.position + Vector2(3.0, 4.0), c + Vector2(-4.0, -2.0), c + Vector2(1.0, 1.0), c + Vector2(-1.0, 5.0), Vector2(r.end.x - 4.0, r.end.y - 3.0)])
		o.draw_polyline(crack, Color.BLACK, 2.5)
		o.draw_polyline(crack, Palette.INK, 1.0)
		o.draw_line(c + Vector2(1.0, 1.0), c + Vector2(8.0, -6.0), Palette.INK, 1.0)


## A block that has just given: grit flying out of its square.
static func _grit(o, k: int, age: float) -> void:
	if age < 0.0 or age > GRIT_MS:
		return
	var p := age / GRIT_MS
	var c: Vector2 = MiniView.cell(o, k).get_center()
	for i in 7:
		var a := TAU * i / 7.0 + k
		var at := c + Vector2(cos(a), sin(a)) * (4.0 + 8.0 * p) + Vector2(0.0, 4.0 * p * p)
		o.draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(MiniView.ROCK_LINE, 1.0 - p))


static func _star(o, k: int, buried: bool, now: float) -> void:
	var c: Vector2 = MiniView.cell(o, k).get_center()
	var pts := PackedVector2Array()
	var big := 5.5 if buried else 8.0
	for i in 10:
		var a := TAU * i / 10.0 - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * (big if i % 2 == 0 else big * 0.44))
	if buried:
		var glint: float = 0.5 + 0.3 * sin(now / 220.0 + k)
		o.draw_colored_polygon(pts, Color(Palette.MERCY, glint))
		o.draw_arc(c, 9.0, 0.0, TAU, 16, Color(Palette.MERCY, glint * 0.4), 1.0)
		return
	o.draw_rect(MiniView.cell(o, k).grow(-1), Color(Palette.MERCY, 0.3))
	o.draw_colored_polygon(pts, Palette.MERCY)


## The roof: rows it is about to take flicker in its colour; the slab drops onto each on time and stays.
static func _roof(o, run, accent: Color, now: float) -> void:
	var b := MiniView.box(o)
	var size := MiniView.cell_size(o)
	var edge: float = b.position.y
	for h in run.mem.rows:
		var r: int = int(h.row)
		var top: float = b.position.y + r * size
		if now >= float(h.hit):
			edge = maxf(edge, top + size)
			continue
		if now < float(h.warn):
			continue
		var row := Rect2(b.position.x, top, b.size.x, size)
		var coming: float = clampf((now - float(h.warn)) / maxf(1.0, float(h.hit) - float(h.warn)), 0.0, 1.0)
		o.draw_rect(row.grow(-1), Color(accent, 0.15 + 0.3 * coming))
		o.draw_rect(row.grow(-2.5), Color(accent, 0.5 + 0.5 * absf(sin(now / 90.0))), false, 1.0)
		for i in 5: # grit falling from the roof onto it
			var x: float = b.position.x + b.size.x * fposmod(i * 0.23 + r * 0.37, 1.0)
			var fall: float = fposmod(now / 420.0 + i * 0.31, 1.0)
			o.draw_rect(Rect2(x, top + fall * (size - 3.0), 2.0, 2.0), Color(MiniView.ROCK_LINE, 0.7 * (1.0 - fall)))
		var left: float = float(h.hit) - now
		if left < FALL_MS:
			var p: float = 1.0 - left / FALL_MS
			edge = maxf(edge, top + size * p * p)
	if edge <= b.position.y:
		return
	var slab := Rect2(b.position.x, b.position.y, b.size.x, edge - b.position.y)
	o.draw_rect(slab, Color(accent, 0.85))
	var y: float = b.position.y + 6.0
	while y < edge - 3.0: # its layers
		o.draw_line(Vector2(b.position.x + 2.0, y), Vector2(b.end.x - 2.0, y), Color(0, 0, 0, 0.28), 1.0)
		y += 7.0
	var teeth := PackedVector2Array([Vector2(b.position.x, edge)])
	var tx: float = b.position.x
	while tx + TOOTH <= b.end.x + 0.1:
		if edge + 4.0 <= b.end.y:
			o.draw_colored_polygon(PackedVector2Array([Vector2(tx, edge), Vector2(tx + TOOTH, edge), Vector2(tx + TOOTH / 2.0, edge + 4.0)]), accent.darkened(0.25))
		teeth.append(Vector2(tx + TOOTH / 2.0, edge + 4.0))
		teeth.append(Vector2(tx + TOOTH, edge))
		tx += TOOTH
	if edge + 4.0 <= b.end.y:
		o.draw_polyline(teeth, Color.BLACK, 1.5)
