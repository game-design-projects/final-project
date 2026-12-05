## Runaway's picture: a fading trail behind you so you read as running, an arrow on you for your heading, and the square you
## will run onto next, drawn as a ghost of you that firms up as the step comes. When the way ahead is an edge or a pillar,
## the face you will hit glows red instead, brighter as the step comes. A bump throws sparks off that face and leaves you
## dazed (three dots circling) until you run again.
extends RefCounted

const Dash = preload("res://src/rules/minigames/dash.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const BUMP_FLASH_MS := 320.0


static func draw(o, run, _accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return
	var size := MiniView.cell_size(o)
	var here: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
	var dir := Vector2(Vector2i(mem.heading))
	var side := Vector2(-dir.y, dir.x)
	var coming: float = clampf((o.clock_ms - float(mem.last)) / maxf(1.0, float(mem.next) - float(mem.last)), 0.0, 1.0)
	_trail(o, mem, here)
	var to: Vector2i = Dash.ahead(run)
	if Dash.open(run, to):
		var there: Vector2 = MiniView.at(o, to.x, to.y)
		o.draw_line(here + dir * 17.0, there - dir * 8.0, Color(Palette.YOU, 0.2 + 0.3 * coming), 1.5)
		var r := 3.0 + 4.0 * coming
		var pts := PackedVector2Array([there + Vector2(0, -r), there + Vector2(r, 0), there + Vector2(0, r), there + Vector2(-r, 0), there + Vector2(0, -r)])
		o.draw_polyline(pts, Color(Palette.YOU, 0.35 + 0.5 * coming), 1.5)
	else:
		var face: Vector2 = here + dir * (size * 0.5 - 2.0)
		var hot := (0.45 + 0.55 * coming) * (0.75 + 0.25 * absf(sin(o.clock_ms / 60.0)))
		o.draw_line(face - side * (size * 0.42), face + side * (size * 0.42), Color(Palette.WARN, hot), 3.0)
	MiniView.arrow(o, here + dir * (12.0 if Dash.open(run, to) else 9.0), dir, 9.0, Palette.YOU, true) # kept inside the box at its edge
	if float(mem.next) - float(mem.last) > float(mem.step) + 1.0 and o.clock_ms < float(mem.next):
		for i in 3: # dazed
			var a: float = o.clock_ms / 140.0 + TAU * i / 3.0
			o.draw_circle(here + Vector2(cos(a) * 9.0, -9.0 + sin(a) * 2.0), 1.6, Palette.MERCY)
	var age: float = o.clock_ms - float(mem.bump_at)
	if age >= 0.0 and age < BUMP_FLASH_MS:
		var k := age / BUMP_FLASH_MS
		var hit_dir := Vector2(Vector2i(mem.bump_dir))
		var hit_side := Vector2(-hit_dir.y, hit_dir.x)
		var face: Vector2 = here + hit_dir * (size * 0.5 - 2.0)
		o.draw_line(face - hit_side * (size * 0.42), face + hit_side * (size * 0.42), Color(Palette.WARN, 1.0 - k), 3.0)
		for i in 5:
			var ray := (-hit_dir + hit_side * (i - 2) * 0.5).normalized()
			var p: Vector2 = face + ray * (3.0 + 10.0 * k)
			o.draw_line(p, p + ray * 4.0, Color(Palette.WARN, 1.0 - k), 1.5)


## The last few squares run over, fading behind you.
static func _trail(o, mem: Dictionary, here: Vector2) -> void:
	var trail: Array = mem.trail
	var prev := here
	for i in range(trail.size() - 1, -1, -1):
		var c: Vector2i = trail[i]
		var p: Vector2 = MiniView.at(o, c.x, c.y)
		var fade := float(i + 1) / float(trail.size() + 1)
		o.draw_line(prev, p, Color(Palette.YOU, 0.3 * fade), 1.0 + 3.0 * fade)
		MiniView.diamond(o, p, 2.0 + 2.0 * fade, Color(Palette.YOU, 0.3 * fade))
		prev = p
