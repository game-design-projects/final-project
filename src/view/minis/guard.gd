## Shield's picture: the two arms the bolts fly along, faintly lit; your soul in the middle with a gold shield bar on the side
## it faces; bolts as arrows sliding in (a hollow one an outline, with a faint ghost on the far arm where it will jump to); a
## spark where one is blocked, a red burst where one gets through, and the ward's ring after a hit.
extends RefCounted

const Guard = preload("res://src/rules/minigames/guard.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const BOLT_PX := 16.0
const SHIELD_OUT := 0.42 # the shield bar's distance from the middle, in squares
const SHIELD_HALF := 0.42 # half its length, in squares
const FLASH_MS := 240.0
const TURN_MS := 90.0 # the shield swings in this long


static func draw(o, run, accent: Color) -> void:
	var size: float = MiniView.cell_size(o)
	var mid: Vector2 = MiniView.at(o, 3, 3)
	var now: float = o.clock_ms
	var mem: Dictionary = run.mem
	for i in 7:
		if i != 3:
			o.draw_rect(MiniView.cell(o, 3 * 7 + i).grow(-1), Color(accent, 0.07))
			o.draw_rect(MiniView.cell(o, i * 7 + 3).grow(-1), Color(accent, 0.07))
	if now < float(mem.get("ward_until", -1e9)):
		var left: float = (float(mem.ward_until) - now) / Guard.WARD_MS
		o.draw_arc(mid, size * 0.95, 0.0, TAU, 32, Color(Palette.MERCY, 0.25 + 0.4 * left), 1.5)
	for b in mem.get("bolts", []):
		_bolt(o, b, now, mid, size, accent)
	MiniView.soul(o, run, mid, 8.0)
	_shield(o, mem, now, mid, size)
	_flash(o, mem, now, mid, size)


static func _bolt(o, b: Dictionary, now: float, mid: Vector2, size: float, accent: Color) -> void:
	var at: Dictionary = Guard.place(b, now)
	if at.is_empty():
		return
	var side := Vector2(at.side)
	var pos: Vector2 = mid + side * _dist(at.dist) * size
	var dir := -side
	var r: float = _dist(at.dist) * size
	var edge: float = 3.5 * size - 1.0
	var tails := 2 if b.slow else 1
	for i in tails:
		var near: float = minf(edge, r + BOLT_PX * 0.5 + 2.0 + i * 5.0)
		var far: float = minf(edge, r + BOLT_PX * 0.5 + 8.0 + i * 5.0)
		if far > near:
			o.draw_line(mid + side * near, mid + side * far, Color(accent, 0.45 - 0.15 * i), 2.0)
	if b.hollow:
		if at.p < 0.5:
			var ghost: Vector2 = mid + Vector2(b.side) * _dist(at.dist) * size
			MiniView.arrow(o, ghost, -Vector2(b.side), BOLT_PX, Color(accent, 0.18 + 0.3 * at.p / 0.5))
		elif at.p < 0.58:
			var was: Vector2 = mid + Vector2(b.from) * _dist(at.dist) * size
			o.draw_line(was, pos, Color(accent, 0.5 * (1.0 - (at.p - 0.5) / 0.08)), 1.0)
		MiniView.arrow(o, pos, dir, BOLT_PX, accent)
	else:
		MiniView.arrow(o, pos, dir, BOLT_PX, accent, true)


## A bolt's place along its arm (3.5 squares at the edge, 0.5 at the shield), drawn so its tail stays in the box and its tip
## meets the shield.
static func _dist(d: float) -> float:
	return remap(d, 3.5, 0.5, 3.2, 0.75)


static func _shield(o, mem: Dictionary, now: float, mid: Vector2, size: float) -> void:
	var face := Vector2(mem.get("face", Vector2i(0, -1)))
	var swing: float = clampf((now - float(mem.get("turned_at", -1e9))) / TURN_MS, 0.0, 1.0)
	var c: Vector2 = mid + face * size * SHIELD_OUT * lerpf(0.6, 1.0, swing)
	var along := Vector2(-face.y, face.x) * size * SHIELD_HALF
	o.draw_line(c - along, c + along, Color(Palette.MERCY, 0.35 + 0.65 * swing), 4.0)
	o.draw_line(c - along - face * 2.5, c + along - face * 2.5, Color(Palette.MERCY, 0.35), 1.0)


static func _flash(o, mem: Dictionary, now: float, mid: Vector2, size: float) -> void:
	var since: float = now - float(mem.get("flash", -1e9))
	if since < 0.0 or since > FLASH_MS:
		return
	var fade: float = 1.0 - since / FLASH_MS
	var side := Vector2(mem.flash_side)
	match str(mem.flash_kind):
		"blocked":
			var at: Vector2 = mid + side * size * (SHIELD_OUT + 0.08)
			for i in 6:
				var a: float = side.angle() + (i - 2.5) * 0.45
				var d := Vector2(cos(a), sin(a))
				o.draw_line(at + d * 3.0, at + d * (5.0 + 9.0 * (1.0 - fade)), Color(Palette.MERCY, fade), 1.5)
		"hit":
			o.draw_circle(mid + side * size * 0.3, 5.0 + 7.0 * (1.0 - fade), Color(Palette.WARN, 0.6 * fade))
		"warded":
			o.draw_arc(mid, size * (0.7 + 0.4 * (1.0 - fade)), 0.0, TAU, 32, Color(Palette.MERCY, 0.7 * fade), 2.0)
