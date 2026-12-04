## Echo's picture: four big pads round the middle of the darkened box, each with its arrow. While you watch, the lit pad
## glows in the monster's colour and the middle says WATCH; on your turn the middle says YOUR TURN inside a ring that runs
## down with your time, and each pad you press flashes blue (or red, with the right one ringed in gold). Pips under the words
## count the lights: shown so far while you watch, played back on your turn.
extends RefCounted

const Echo = preload("res://src/rules/minigames/echo.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const DIRS := [Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0)] # left, down, up, right
const PAD_OFF_PX := 60.0 # from the box's middle to a pad's
const PAD_PX := 48.0
const ARROW_PX := 24.0
const GLOW_PX := 5.0
const PRESS_MS := 280.0
const RING_PX := 30.0
const PIP_PX := 8.0
const WORD_PX := 8


static func draw(o, run, accent: Color) -> void:
	var b: Rect2 = MiniView.box(o)
	var c := b.get_center()
	var now: float = o.clock_ms
	var mem: Dictionary = run.mem
	o.draw_rect(b, Color(0, 0, 0, 0.82))
	var ready := not mem.is_empty()
	var lit: int = Echo.lit_at(mem, now) if ready and now < mem.turn_at else -1
	var press := 1.0 - MiniView.since(o, mem.press_at, PRESS_MS) if ready else 0.0
	var done: bool = ready and mem.how == "done"
	var cheer := 1.0 - MiniView.since(o, mem.press_at, PRESS_MS * 2.0) if done else 0.0
	for i in DIRS.size():
		var at: Vector2 = c + DIRS[i] * PAD_OFF_PX
		var pad := Rect2(at - Vector2(PAD_PX, PAD_PX) / 2.0, Vector2(PAD_PX, PAD_PX))
		if i == lit:
			var k := _light_left(mem, now)
			o.draw_rect(pad.grow(GLOW_PX * k), Color(accent, 0.25 * k))
			o.draw_rect(pad, accent)
			MiniView.arrow(o, at, DIRS[i], ARROW_PX, Color(0, 0, 0, 0.9), true)
		elif ready and press > 0.0 and i == mem.press_lane:
			var col: Color = Palette.YOU if mem.press_ok else Palette.WARN
			o.draw_rect(pad.grow(GLOW_PX * press), Color(col, 0.25 * press))
			o.draw_rect(pad, Color(col, 0.35 + 0.6 * press))
			MiniView.arrow(o, at, DIRS[i], ARROW_PX, Color(0, 0, 0, 0.9), true)
		else:
			var col: Color = Palette.MERCY if cheer > 0.0 else accent
			o.draw_rect(pad, Color(col, 0.08 + 0.5 * cheer))
			o.draw_rect(pad, Color(col, 0.5), false, 1.0)
			MiniView.arrow(o, at, DIRS[i], ARROW_PX, Color(Palette.INK, 0.55))
		if ready and mem.how == "wrong" and i == mem.seq[mem.idx]:
			var beat := 0.5 + 0.5 * sin(now * 0.015)
			o.draw_rect(pad.grow(2.0), Color(Palette.MERCY, 0.5 + 0.5 * beat), false, 2.0)
	if not ready:
		return
	var turn: bool = now >= mem.turn_at
	if turn and not mem.over:
		var left := clampf((mem.deadline - now) / maxf(1.0, mem.deadline - mem.turn_at), 0.0, 1.0)
		o.draw_arc(c, RING_PX, -PI / 2.0, -PI / 2.0 + TAU * left, 40, Color(Palette.YOU, 0.6), 2.0)
	match str(mem.how):
		"done":
			MiniView.words(o, "WELL", c + Vector2(0, -6), WORD_PX, Palette.MERCY)
			MiniView.words(o, "DONE", c + Vector2(0, 4), WORD_PX, Palette.MERCY)
		"wrong":
			MiniView.words(o, "WRONG", c + Vector2(0, -1), WORD_PX, Palette.WARN)
		"slow":
			MiniView.words(o, "TOO", c + Vector2(0, -6), WORD_PX, Palette.WARN)
			MiniView.words(o, "SLOW", c + Vector2(0, 4), WORD_PX, Palette.WARN)
		_:
			if turn:
				MiniView.words(o, "YOUR", c + Vector2(0, -6), WORD_PX, Palette.YOU)
				MiniView.words(o, "TURN", c + Vector2(0, 4), WORD_PX, Palette.YOU)
			else:
				MiniView.words(o, "WATCH", c + Vector2(0, -1), WORD_PX, accent)
	var n: int = mem.seq.size()
	for i in n:
		var at := c + Vector2((i - (n - 1) / 2.0) * PIP_PX, 15.0)
		var filled: bool = i < mem.idx if turn else now >= mem.lights[i]
		if filled:
			MiniView.diamond(o, at, 3.0, Palette.YOU if turn else accent)
		else:
			var col: Color = Palette.INK if turn and i == mem.idx and not mem.over else Palette.DIM
			o.draw_arc(at, 2.4, 0.0, TAU, 10, Color(col, 0.8), 1.0)


## How much of the lit pad's light is left, 1 as it comes on: it dims a little toward its end.
static func _light_left(mem: Dictionary, now: float) -> float:
	for i in mem.lights.size():
		if now >= mem.lights[i] and now < mem.lights[i] + mem.show:
			return 1.0 - 0.4 * (now - mem.lights[i]) / mem.show
	return 0.0
