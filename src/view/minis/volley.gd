## Volley's picture: your lane along the bottom, a muzzle over your soul (dim while it reloads) and a faint dotted line up your
## column to what it would hit; the things as darts sliding down (an armoured one with a second outline, cracked once hit);
## the shot as a quick bright line, a burst where one is shot down, a splat where one lands.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Volley = preload("res://src/rules/minigames/volley.gd")

const SHOT_SHOWS_MS := 120.0
const BURST_MS := 320.0
const DART_W := 7.0 # half its width
const DART_H := 10.0 # from its middle to its tip


static func draw(o, run, accent: Color) -> void:
	var now: float = o.clock_ms
	var mem: Dictionary = run.mem
	for c in 7:
		o.draw_rect(MiniView.cell(o, Volley.ROW * 7 + c).grow(-1), Color(Palette.YOU, 0.05))
	var x: int = run.soul.x
	var foot: Vector2 = MiniView.at(o, x, Volley.ROW)
	var aim_to := -0.5
	var mine: Dictionary = Volley.lowest(run, x, now)
	if not mine.is_empty():
		aim_to = Volley.row_at(mine, now)
	var top: Vector2 = MiniView.at(o, x, aim_to)
	var y: float = foot.y - 18.0
	while y > top.y + 4.0:
		o.draw_circle(Vector2(foot.x, y), 1.0, Color(Palette.YOU, 0.3))
		y -= 9.0
	for d in mem.get("drops", []):
		_drop(o, d, now, accent)
	_shot(o, mem, now)
	var ready: bool = now - float(mem.get("shot_at", -1e9)) >= Volley.SHOT_GAP_MS
	var tip := foot + Vector2(0.0, -15.0)
	o.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(4.0, 5.0), tip + Vector2(-4.0, 5.0)]), Color(Palette.YOU, 1.0 if ready else 0.35))


static func _drop(o, d: Dictionary, now: float, accent: Color) -> void:
	match str(d.state):
		"falling":
			_dart(o, MiniView.at(o, d.col, Volley.row_at(d, now)), d, accent)
		"shot":
			_burst(o, MiniView.at(o, d.col, Volley.row_at(d, d.at)), now - float(d.at), Palette.MERCY)
		"broke":
			var fade: float = 1.0 - clampf((now - float(d.at)) / BURST_MS, 0.0, 1.0)
			var at: Vector2 = MiniView.at(o, d.col, Volley.row_at(d, d.at)) + Vector2(0.0, 8.0 * (1.0 - fade))
			o.draw_arc(at, DART_W, 0.0, TAU, 12, Color(Palette.DIM, fade), 1.0)
		"landed":
			var fade: float = 1.0 - clampf((now - float(d.at)) / BURST_MS, 0.0, 1.0)
			var at: Vector2 = MiniView.at(o, d.col, Volley.ROW) + Vector2(0.0, 9.0)
			var b: Rect2 = MiniView.box(o)
			var reach: float = 12.0 * (2.0 - fade)
			o.draw_line(Vector2(maxf(b.position.x + 1.0, at.x - reach), at.y), Vector2(minf(b.end.x - 1.0, at.x + reach), at.y), Color(accent, fade), 2.0)


## A dart pointing down: the monster's colour inside a white line, so it reads on a lit square and a dark one.
static func _dart(o, at: Vector2, d: Dictionary, accent: Color) -> void:
	var pts := PackedVector2Array([at + Vector2(0.0, DART_H), at + Vector2(DART_W, -2.0), at + Vector2(0.0, -DART_H * 0.6), at + Vector2(-DART_W, -2.0)])
	if d.most > 1 and d.armour > 1:
		var outer := PackedVector2Array([at + Vector2(0.0, DART_H + 4.0), at + Vector2(DART_W + 4.0, -2.0), at + Vector2(0.0, -DART_H * 0.6 - 4.0), at + Vector2(-DART_W - 4.0, -2.0)])
		outer.append(outer[0])
		o.draw_polyline(outer, Palette.INK, 1.5)
	o.draw_colored_polygon(pts, accent)
	pts.append(pts[0])
	o.draw_polyline(pts, Color.WHITE, 1.5)
	if d.most > 1 and d.armour == 1:
		o.draw_polyline(PackedVector2Array([at + Vector2(-4.0, -3.0), at + Vector2(-1.0, 0.0), at + Vector2(-3.0, 3.0), at + Vector2(1.0, 6.0)]), Color.BLACK, 1.5)


static func _burst(o, at: Vector2, since: float, col: Color) -> void:
	if since > BURST_MS:
		return
	var fade: float = 1.0 - since / BURST_MS
	for i in 8:
		var a: float = TAU * i / 8.0 + 0.2
		var dir := Vector2(cos(a), sin(a))
		o.draw_line(at + dir * (3.0 + 6.0 * (1.0 - fade)), at + dir * (6.0 + 7.0 * (1.0 - fade)), Color(col, fade), 1.5)


static func _shot(o, mem: Dictionary, now: float) -> void:
	var since: float = now - float(mem.get("shot_at", -1e9))
	if since < 0.0 or since > SHOT_SHOWS_MS:
		return
	var fade: float = 1.0 - since / SHOT_SHOWS_MS
	var from: Vector2 = MiniView.at(o, mem.shot_col, Volley.ROW) + Vector2(0.0, -16.0)
	var to: Vector2 = MiniView.at(o, mem.shot_col, mem.shot_to)
	to.y = maxf(to.y, MiniView.box(o).position.y + 2.0)
	o.draw_line(from, to, Color(Palette.YOU, fade), 2.5)
	o.draw_line(from, to, Color(Color.WHITE, 0.7 * fade), 1.0)
