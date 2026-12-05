## Snuff's picture: each lit bomb is a black ball with a fuse and a spark at its end; the fuse shortens as it burns and a ring
## round the square runs out with it, gold while there is time and turning red as it runs short. In its last half, faint lines
## along its row and column show where it will blow. Snuffing one puffs out smoke and a gold ring; a bomb that burns down
## becomes the box's own bomb mark on a warned cross (view/overlay.gd), so the one turns into the other where it stood.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const RING := 11.5 # the timer ring round a bomb
const FUSE_PX := 7.0 # a fresh fuse's length
const PREVIEW_FROM := 0.5 # the cross shows faintly once the fuse is this far gone
const PUFF_MS := 420.0
const DASH := 4.0


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return
	var now: float = o.clock_ms
	for h in mem.bombs:
		if h.get("taken", false) or now >= float(h.end) or now < float(h.hit):
			continue
		var left: float = clampf((float(h.end) - now) / maxf(1.0, float(h.end) - float(h.hit)), 0.0, 1.0)
		if left < PREVIEW_FROM:
			_cross(o, int(h.at), accent, 1.0 - left / PREVIEW_FROM)
	for h in mem.bombs:
		if h.get("taken", false) or now >= float(h.end) or now < float(h.hit):
			continue
		_bomb(o, h, now)
	for p in mem.puffs:
		var age: float = now - float(p.t)
		if age >= 0.0 and age < PUFF_MS:
			_puff(o, int(p.at), age / PUFF_MS, bool(p.won))


static func _bomb(o, h: Dictionary, now: float) -> void:
	var cell: Rect2 = MiniView.cell(o, int(h.at))
	var c := cell.get_center()
	var left: float = clampf((float(h.end) - now) / maxf(1.0, float(h.end) - float(h.hit)), 0.0, 1.0)
	var urgent: float = clampf((0.45 - left) / 0.45, 0.0, 1.0)
	var col: Color = Palette.MERCY.lerp(Palette.WARN, urgent)
	var blink: float = 1.0 if urgent < 0.5 or int(now / 90.0) % 2 == 0 else 0.45
	var born: float = MiniView.since(o, float(h.hit), 160.0) # it fades in
	o.draw_rect(cell.grow(-1), Color(col, (0.1 + 0.15 * urgent) * born))
	o.draw_arc(c, RING, -PI / 2.0, -PI / 2.0 + TAU * left, 28, Color(col, blink * born), 2.0)
	var body := c + Vector2(-1.0, 3.0)
	o.draw_circle(body, 6.5, Color.BLACK)
	o.draw_arc(body, 6.5, 0.0, TAU, 20, Palette.INK, 1.5)
	o.draw_arc(body + Vector2(-2.0, -2.0), 2.5, PI, PI * 1.5, 6, Color(Palette.INK, 0.7), 1.0) # its shine
	var from := body + Vector2(4.0, -5.0)
	var fuse := PackedVector2Array()
	var n := 6
	var length: float = FUSE_PX * maxf(0.12, left)
	for i in n + 1:
		var f := float(i) / n
		fuse.append(from + Vector2(f * length * 0.7, -f * length * 0.8 + sin(f * PI) * 1.5))
	o.draw_polyline(fuse, Palette.INK.darkened(0.2), 1.5)
	var tip: Vector2 = fuse[n]
	var flick: float = 0.5 + 0.5 * sin(now / 37.0 + float(h.at))
	o.draw_circle(tip, 2.2 + flick, Color(Palette.MERCY, 0.9))
	o.draw_circle(tip, 1.2, Color.WHITE)
	for i in 4: # the spark's sparks
		var a := TAU * i / 4.0 + now / 60.0
		o.draw_line(tip + Vector2(cos(a), sin(a)) * 2.5, tip + Vector2(cos(a), sin(a)) * (3.5 + 1.0 * flick), Color(MiniView.HOT, 0.8), 1.0)


## Faint dashes along the bomb's row and column, stronger as its fuse runs out: where it will blow.
static func _cross(o, k: int, accent: Color, strength: float) -> void:
	var b := MiniView.box(o)
	var size := MiniView.cell_size(o)
	var c := MiniView.cell(o, k).get_center()
	var col := Color(accent, 0.15 + 0.3 * strength)
	for way in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var d := size * 0.55
		while true:
			var p: Vector2 = c + way * d
			if not b.grow(-1.0).has_point(p):
				break
			var q: Vector2 = c + way * minf(d + DASH, _to_edge(b, c, way))
			o.draw_line(p, q, col, 1.5)
			d += DASH * 2.0


static func _to_edge(b: Rect2, c: Vector2, way: Vector2) -> float:
	if way.x > 0.0:
		return b.end.x - 1.0 - c.x
	if way.x < 0.0:
		return c.x - b.position.x - 1.0
	if way.y > 0.0:
		return b.end.y - 1.0 - c.y
	return c.y - b.position.y - 1.0


## A bomb put out: smoke rising, and a gold ring when it was you that did it. All of it within the bomb's square.
static func _puff(o, k: int, p: float, won: bool) -> void:
	var cell: Rect2 = MiniView.cell(o, k)
	var c := cell.get_center()
	for i in 3:
		var r := 2.0 + 3.0 * p
		var at := c + Vector2((i - 1) * 4.5, 2.0 - 8.0 * p - i * 1.5)
		at = at.clamp(cell.position + Vector2(r, r), cell.end - Vector2(r, r))
		o.draw_circle(at, r, Color(Palette.DIM.lightened(0.3), 0.55 * (1.0 - p)))
	if won:
		o.draw_arc(c, 5.0 + 7.0 * p, 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - p), 2.0)
