## Sigils' picture: the row of arrows on a tablet in the middle of the darkened box. Arrows pressed are filled blue, the next
## one is outlined bright in a gold frame, the rest wait in grey. Under the row the fuse burns from right to left, a spark at
## its end, turning red near the last of it. A wrong key shakes the row red; a row done flashes gold; a fuse out flashes red.
## The rows done so far are gold diamonds over the tablet.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const DIRS := [Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0)]
const SLOT_MOST_PX := 28.0
const SIDE_PX := 10.0 # room each side of the row inside the box
const ROW_UP_PX := 8.0 # the row sits this far above the box's middle
const FUSE_GAP_PX := 18.0 # from the row's middle to the fuse
const FUSE_H := 4.0
const LOW_FUSE := 0.3 # the share of fuse left where it turns red
const SHAKE_MS := 260.0
const SHAKE_PX := 4.0
const DONE_MS := 320.0
const PIP_PX := 9.0


static func draw(o, run, accent: Color) -> void:
	var b: Rect2 = MiniView.box(o)
	var now: float = o.clock_ms
	var mem: Dictionary = run.mem
	o.draw_rect(b, Color(0, 0, 0, 0.82))
	if mem.is_empty() or mem.row.is_empty():
		return
	var row: Array = mem.row
	var slot := minf(SLOT_MOST_PX, (b.size.x - SIDE_PX * 2.0) / row.size())
	var size := slot - 5.0
	var mid := b.get_center() - Vector2(0.0, ROW_UP_PX)
	var wrong := 1.0 - MiniView.since(o, mem.wrong_at, SHAKE_MS)
	var out := 1.0 - MiniView.since(o, mem.out_at, DONE_MS)
	var done := 1.0 - MiniView.since(o, mem.done_at, DONE_MS)
	var shake := sin(now * 0.09) * SHAKE_PX * wrong
	var x0 := mid.x - slot * row.size() / 2.0 + slot / 2.0 + shake
	# the tablet
	var tablet := Rect2(x0 - slot / 2.0 - 4.0, mid.y - slot / 2.0 - 4.0, slot * row.size() + 8.0, slot + 8.0)
	var edge: Color = Palette.WARN if maxf(wrong, out) > 0.0 else accent
	o.draw_rect(tablet, Color(accent, 0.07))
	o.draw_rect(tablet, Color(edge, 0.45 + 0.5 * maxf(wrong, out)), false, 1.0)
	for i in row.size():
		var at := Vector2(x0 + i * slot, mid.y)
		var dir: Vector2 = DIRS[row[i]]
		if not mem.active:
			# between rows: the last one stays a moment, gold if done, red if its fuse ran out
			var col: Color = Palette.MERCY if done > 0.0 else (Palette.WARN if out > 0.0 else Color(Palette.DIM, 0.4))
			var lift := (1.0 - done) * 4.0 if done > 0.0 else 0.0
			MiniView.arrow(o, at - Vector2(0.0, lift), dir, size, Color(col, maxf(0.35, maxf(done, out))), done > 0.0)
		elif i < mem.idx:
			MiniView.arrow(o, at, dir, size, Palette.YOU, true)
		elif i == mem.idx:
			var beat := 0.5 + 0.5 * sin(now * 0.012)
			o.draw_rect(Rect2(at - Vector2(slot, slot) / 2.0 + Vector2(1.0, 1.0), Vector2(slot - 2.0, slot - 2.0)), Color(Palette.MERCY, 0.55 + 0.4 * beat), false, 1.5)
			MiniView.arrow(o, at, dir, size + 1.0, Color(Palette.WARN, 1.0) if wrong > 0.0 else Palette.INK)
		else:
			MiniView.arrow(o, at, dir, size, Color(Palette.INK, 0.4))
	# the fuse
	var fuse_y := mid.y + slot / 2.0 + FUSE_GAP_PX
	var whole := Rect2(tablet.position.x, fuse_y, tablet.size.x, FUSE_H)
	o.draw_rect(whole, Color(Palette.DIM, 0.25))
	if mem.active:
		var left := clampf((mem.deadline - now) / maxf(1.0, mem.fuse), 0.0, 1.0)
		var col: Color = Palette.WARN if left < LOW_FUSE else accent
		o.draw_rect(Rect2(whole.position, Vector2(whole.size.x * left, FUSE_H)), col)
		var spark := Vector2(whole.position.x + whole.size.x * left, fuse_y + FUSE_H / 2.0)
		var flick := 2.5 + 1.5 * absf(sin(now * 0.05))
		o.draw_circle(spark, flick + 1.5, Color(Palette.MERCY, 0.35))
		o.draw_circle(spark, flick * 0.6, Color(1, 1, 1, 0.9))
	# rows done
	var pip_y := tablet.position.y - 12.0
	for i in mem.rows:
		MiniView.diamond(o, Vector2(mid.x + (i - (mem.rows - 1) / 2.0) * PIP_PX, pip_y), 3.2, Palette.MERCY)
