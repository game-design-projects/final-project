## Drums' picture: four lanes over the darkened box, the line near the bottom that the notes fall to, and the four arrows
## printed under it. Notes are solid arrows in the monster's colour, falling smoothly; two that land together are tied by a
## bar. A note struck flashes gold on the line, one let past runs on red and fades, and a stray press lights its arrow grey (red
## from level 3, where it hurts).
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const DIRS := [Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0)] # the lanes, left to right
const NOTE_PX := 22.0
const KEY_PX := 16.0
const TOP_PX := 13.0 # where a note first shows, below the box's top
const LINE_UP_PX := 54.0 # the line, above the box's bottom
const KEYS_UP_PX := 19.0 # the printed arrows, above the box's bottom
const FLASH_MS := 240.0
const MISS_MS := 300.0
const PAST_PX := 18.0 # how far below the line a missed note runs before it is gone


static func draw(o, run, accent: Color) -> void:
	var b: Rect2 = MiniView.box(o)
	var lw := b.size.x / DIRS.size()
	var top := b.position.y + TOP_PX
	var line_y := b.end.y - LINE_UP_PX
	var now: float = o.clock_ms
	var mem: Dictionary = run.mem
	o.draw_rect(b, Color(0, 0, 0, 0.82))
	for i in range(1, DIRS.size()):
		var x := b.position.x + i * lw
		o.draw_line(Vector2(x, b.position.y + 4.0), Vector2(x, b.end.y - 4.0), Color(Palette.DIM, 0.28), 1.0)
	var pulse: float = maxf(0.0, 1.0 - (now - run.pulse) / 200.0) if run.pulse > 0.0 else 0.0
	for i in DIRS.size():
		var x := _lane_x(b, lw, i)
		var flash: float = 1.0 - MiniView.since(o, mem.flash[i], FLASH_MS) if not mem.is_empty() else 0.0
		var stray: float = 1.0 - MiniView.since(o, mem.stray[i], FLASH_MS) if not mem.is_empty() else 0.0
		# the lane's mark on the line: where its note is to be struck
		o.draw_rect(Rect2(x - lw / 2.0 + 4.0, line_y - 12.0, lw - 8.0, 24.0), Color(Palette.YOU, 0.10 + 0.08 * pulse), false, 1.0)
		if flash > 0.0:
			var grow := (1.0 - flash) * 8.0
			var burst := Rect2(x - lw / 2.0 + 4.0 - grow, line_y - 12.0 - grow, lw - 8.0 + grow * 2.0, 24.0 + grow * 2.0)
			o.draw_rect(burst.intersection(b.grow(-1.0)), Color(Palette.MERCY, 0.55 * flash))
		# the key that strikes it, printed under the line
		var key_col: Color = Palette.YOU
		if stray > flash:
			key_col = Palette.WARN if run.level >= 3 else Palette.DIM
		var lit := maxf(flash, stray)
		MiniView.arrow(o, Vector2(x, b.end.y - KEYS_UP_PX), DIRS[i], KEY_PX, Color(key_col, 0.55 + 0.45 * lit), lit > 0.0)
	o.draw_line(Vector2(b.position.x + 2.0, line_y), Vector2(b.end.x - 2.0, line_y), Color(Palette.INK, 0.55 + 0.4 * pulse), 2.0 + pulse)
	if mem.is_empty():
		return
	var span := line_y - top
	var chords := {} # a landing time -> the x of a note there, to tie a chord's two notes
	for n in mem.notes:
		var x := _lane_x(b, lw, n.lane)
		var y: float = line_y - (n.t - now) / mem.fall * span
		if n.state == 0:
			if now < n.t - mem.fall:
				continue
			y = minf(y, line_y + PAST_PX)
			if chords.has(n.t):
				o.draw_line(Vector2(chords[n.t], y), Vector2(x, y), Color(accent, 0.6), 3.0)
			chords[n.t] = x
			var near: float = clampf(1.0 - absf(n.t - now) / mem.window, 0.0, 1.0)
			if near > 0.0:
				o.draw_circle(Vector2(x, y), NOTE_PX * 0.62, Color(accent, 0.22 * near))
			MiniView.arrow(o, Vector2(x, y), DIRS[n.lane], NOTE_PX, accent, true)
		elif n.state == 1:
			var k := MiniView.since(o, n.done_at, FLASH_MS)
			if k < 1.0:
				MiniView.arrow(o, Vector2(x, line_y), DIRS[n.lane], NOTE_PX * (1.0 + 0.4 * k), Color(Palette.MERCY, 1.0 - k), true)
		else:
			var k := MiniView.since(o, n.done_at, MISS_MS)
			if k < 1.0:
				y = minf(y, line_y + PAST_PX)
				MiniView.arrow(o, Vector2(x, y), DIRS[n.lane], NOTE_PX, Color(Palette.WARN, 1.0 - k), true)
				o.draw_rect(Rect2(x - lw / 2.0 + 4.0, line_y - 1.5, lw - 8.0, 3.0), Color(Palette.WARN, 0.8 * (1.0 - k)))


static func _lane_x(b: Rect2, lw: float, i: int) -> float:
	return b.position.x + (i + 0.5) * lw
