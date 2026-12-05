## Hot and cold's picture (rules/minigames/freeze.gd): each bar in its colour with its mark on every square, so it never rests
## on colour alone: a snowflake on the cold (blue: freeze), a flame on the hot (orange: keep stepping). A bar's next line fades
## in ahead of it, so it reads as moving; a strip at the edge says where the next one comes in from before it does. On a bar,
## a word over the box says what it asks of you.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const LIVE_FILL := 0.62
const COMING_FILL := 0.3
const MARK_R := 6.5
const EDGE_W := 5.0


static func draw(o, run, _accent: Color) -> void:
	var now: float = o.clock_ms
	var here: int = run.soul.y * 7 + run.soul.x
	var under := ""
	for h in run.hazards:
		if not h.kind in ["cold", "hot"] or now >= h.end:
			continue
		var col: Color = MiniView.COLD if h.kind == "cold" else MiniView.HOT
		if now >= h.hit:
			_line(o, h, col, LIVE_FILL, 1.0)
			if h.cells.has(here):
				under = h.kind
			continue
		if int(h.line) == 0 and now >= h.warn:
			_edge(o, h, col, now)
		var shows: float = float(h.shows)
		if h.hit - now <= shows:
			var a: float = 1.0 - (h.hit - now) / shows
			_line(o, h, col, COMING_FILL * a, a * a)
	if under != "":
		_status(o, run, under)


## A line of a bar: its squares filled to `fill`, a frame round them and its mark on each square at `marks` (0 to 1).
static func _line(o, h: Dictionary, col: Color, fill: float, marks: float) -> void:
	var span := Rect2()
	var first := true
	for k in h.cells:
		var cell: Rect2 = MiniView.cell(o, k)
		o.draw_rect(cell.grow(-1), Color(col, fill))
		span = cell if first else span.merge(cell)
		first = false
	if first:
		return
	o.draw_rect(span.grow(-1.5), Color(col, 0.35 + 0.65 * marks), false, 2.0 if marks >= 1.0 else 1.0)
	if marks <= 0.05:
		return
	for k in h.cells:
		var at: Vector2 = MiniView.cell(o, k).get_center()
		if h.kind == "cold":
			snowflake(o, at, MARK_R, marks)
		else:
			flame(o, at, MARK_R, marks, o.clock_ms + k * 37.0)


## Before a bar's first line shows: a strip along the edge it comes in at, beating, with an arrow the way it will go.
static func _edge(o, h: Dictionary, col: Color, now: float) -> void:
	var b: Rect2 = MiniView.box(o)
	var beat: float = 0.55 + 0.45 * absf(sin(now / 110.0))
	var strip: Rect2
	var way: Vector2
	if h.across:
		strip = Rect2(b.position.x, b.position.y if h.forward else b.end.y - EDGE_W, b.size.x, EDGE_W)
		way = Vector2.DOWN if h.forward else Vector2.UP
	else:
		strip = Rect2(b.position.x if h.forward else b.end.x - EDGE_W, b.position.y, EDGE_W, b.size.y)
		way = Vector2.RIGHT if h.forward else Vector2.LEFT
	o.draw_rect(strip, Color(col, beat))
	var mid: Vector2 = strip.get_center() + way * 12.0
	MiniView.arrow(o, mid, way, 12.0, Color(col, beat), true)
	if h.kind == "cold":
		snowflake(o, mid + way * 15.0, 5.0, beat)
	else:
		flame(o, mid + way * 15.0, 5.0, beat, now)


## The cold's mark: six spokes with a fork at each end.
static func snowflake(o, at: Vector2, r: float, alpha: float) -> void:
	var ink := Color(1, 1, 1, alpha)
	var back := Color(0, 0, 0, 0.6 * alpha)
	for pass_i in 2:
		var w := 3.0 if pass_i == 0 else 1.3
		var c := back if pass_i == 0 else ink
		for i in 3:
			var d := Vector2.from_angle(PI / 2.0 + i * PI / 3.0) * r
			o.draw_line(at - d, at + d, c, w)
		for i in 6:
			var d := Vector2.from_angle(PI / 2.0 + i * PI / 3.0)
			var tip := at + d * r * 0.62
			o.draw_line(tip, tip + d.rotated(0.8) * r * 0.38, c, w * 0.8)
			o.draw_line(tip, tip + d.rotated(-0.8) * r * 0.38, c, w * 0.8)


## The hot's mark: a zigzag of three tongues of flame, flickering with the clock (`clock` is offset per square).
static func flame(o, at: Vector2, r: float, alpha: float, clock: float) -> void:
	var f := sin(clock / 70.0) * 0.12
	var g := sin(clock / 53.0 + 1.3) * 0.12
	var pts := PackedVector2Array([
		at + Vector2(-0.8, 0.75) * r,
		at + Vector2(-0.62, -0.35 + f) * r,
		at + Vector2(-0.25, 0.1) * r,
		at + Vector2(0.0, -1.0 + g) * r,
		at + Vector2(0.25, 0.1) * r,
		at + Vector2(0.62, -0.35 - f) * r,
		at + Vector2(0.8, 0.75) * r,
	])
	o.draw_colored_polygon(pts, Color(1.0, 0.92, 0.55, alpha))
	pts.append(pts[0])
	o.draw_polyline(pts, Color(0.25, 0.05, 0, alpha), 1.2)


## You are on a bar: a dark ground under your soul so it reads on the colour, and the bar's word over the box.
static func _status(o, run, kind: String) -> void:
	var b: Rect2 = MiniView.box(o)
	o.draw_circle(MiniView.at(o, run.soul.x, run.soul.y), 11.0, Color(0, 0, 0, 0.7))
	var cold := kind == "cold"
	var word := "FREEZE" if cold else "KEEP STEPPING"
	var col: Color = MiniView.COLD if cold else MiniView.HOT
	var mid := Vector2(b.get_center().x, b.position.y + 15.0)
	o.draw_rect(Rect2(mid.x - 52.0, mid.y - 10.0, 104.0, 14.0), Color(0, 0, 0, 0.8))
	MiniView.words(o, word, mid, 8, col)
