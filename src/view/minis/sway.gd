## Tightrope's picture: a rope slung between two posts across the box, dipping under you; its last stretch by each post red
## (past the post you fall). The middle of the rope is marked in gold, with a bar under it filling toward the next thing
## done right. You stand on the rope holding a balance pole that tips with your speed, and your body leans the same way.
## Wind streaks cross the box the way the wind blows, more and faster the stronger it is. The next gust is announced at the
## top before it comes: a big arrow its way, with one to three chevrons for its strength and a ring closing as it nears.
## A fall drops a ghost of you off the post's end; a shove puffs behind you.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Sway = preload("res://src/rules/minigames/sway.gd")

const POST_INSET := 12.0 # from the box's side to a post
const ROPE_AT := 0.6 # how far down the box the rope runs
const DIP := 3.0 # how far the rope dips under you
const POLE := 17.0 # half the balance pole
const STREAKS := 12 # the most wind streaks, in a full gale
const GALE := 1.75 # a wind this strong is a full gale (the strongest level's usual gust)
const FALL_MS := 420.0


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return
	var b: Rect2 = MiniView.box(o)
	var now: float = o.clock_ms
	var rope_y := b.position.y + b.size.y * ROPE_AT
	var x0 := b.position.x + POST_INSET
	var x1 := b.end.x - POST_INSET
	var mid := (x0 + x1) / 2.0
	var half := (x1 - x0) / 2.0
	var w := Sway.wind(run, now) if now >= run.t0 else 0.0
	_streaks(o, b, w, float(mem.tempo), now)
	_middle(o, mem, rope_y, mid, half)
	_posts(o, b, rope_y, x0, x1)
	var px: float = mid + clampf(float(mem.x), -1.0, 1.0) * half
	# the rope: post to you to post, its ends red
	o.draw_polyline(PackedVector2Array([Vector2(x0, rope_y), Vector2(px, rope_y + DIP), Vector2(x1, rope_y)]), Color(Palette.INK, 0.85), 2.0)
	var edge := half * 0.18
	o.draw_line(Vector2(x0, rope_y), Vector2(x0 + edge, rope_y + DIP * edge / maxf(1.0, px - x0)), Color(Palette.WARN, 0.8), 3.0)
	o.draw_line(Vector2(x1 - edge, rope_y + DIP * edge / maxf(1.0, x1 - px)), Vector2(x1, rope_y), Color(Palette.WARN, 0.8), 3.0)
	_you(o, run, mem, b, Vector2(px, rope_y + DIP), now)
	_coming(o, run, b, accent, now)
	_fall(o, b, mem, rope_y, x0, x1, now)


## Streaks of wind across the box: as many and as quick as the wind is strong, going its way. Each has its own height and
## start, so they don't move in step.
static func _streaks(o, b: Rect2, w: float, tempo: float, now: float) -> void:
	var strength := clampf(absf(w) / GALE, 0.0, 1.2)
	if strength < 0.05:
		return
	var count := int(round(2.0 + (STREAKS - 2) * minf(strength, 1.0)))
	var span := b.size.x + 40.0
	var speed := (0.06 + 0.12 * strength) * tempo # px a ms
	var length := 8.0 + 10.0 * strength
	var col := Color(Palette.INK, 0.15 + 0.25 * minf(strength, 1.0))
	for i in count:
		var y := b.position.y + 8.0 + fposmod(i * 53.3, b.size.y - 16.0)
		var u := fposmod(i * 0.381 + now * speed / span, 1.0)
		var head := b.position.x - 20.0 + u * span
		if w < 0.0:
			head = b.end.x + 20.0 - u * span
		var tail := head - signf(w) * length
		var a := clampf(minf(head, tail), b.position.x + 1.0, b.end.x - 1.0)
		var z := clampf(maxf(head, tail), b.position.x + 1.0, b.end.x - 1.0)
		if z - a > 1.0:
			o.draw_line(Vector2(a, y), Vector2(z, y), col, 1.0)


## The safe middle: a gold band over the rope, and under it a bar filling toward the next thing done right.
static func _middle(o, mem: Dictionary, rope_y: float, mid: float, half: float) -> void:
	var w := Sway.MIDDLE * half
	o.draw_rect(Rect2(mid - w, rope_y - 30.0, 2.0 * w, 40.0), Color(Palette.MERCY, 0.07))
	for side: float in [-1.0, 1.0]:
		var x := mid + side * w
		o.draw_line(Vector2(x, rope_y - 30.0), Vector2(x, rope_y + 10.0), Color(Palette.MERCY, 0.45), 1.0)
	var filled := clampf(float(mem.near) / Sway.MIDDLE_MS, 0.0, 1.0)
	o.draw_rect(Rect2(mid - w, rope_y + 13.0, 2.0 * w, 3.0), Color(Palette.MERCY, 0.2))
	o.draw_rect(Rect2(mid - w, rope_y + 13.0, 2.0 * w * filled, 3.0), Palette.MERCY)


static func _posts(o, b: Rect2, rope_y: float, x0: float, x1: float) -> void:
	for x: float in [x0, x1]:
		var r := Rect2(x - 2.5, rope_y - 4.0, 5.0, b.end.y - rope_y + 2.0)
		o.draw_rect(r, MiniView.ROCK)
		o.draw_rect(r, MiniView.ROCK_LINE, false, 1.0)


## You on the rope: the soul leaning with your speed, over a short leg to the rope, holding a pole that tips the same way.
## A shove puffs behind you.
static func _you(o, run, mem: Dictionary, b: Rect2, foot: Vector2, now: float) -> void:
	var tilt := clampf(float(mem.v) * 0.45, -0.6, 0.6)
	var body := foot + Vector2(sin(tilt) * 7.0, -11.0)
	o.draw_line(foot, body + Vector2(0, 6.0), Color(Palette.YOU, 0.8), 2.0)
	var along := Vector2(cos(tilt), sin(tilt))
	var pole := minf(POLE, minf(body.x - b.position.x, b.end.x - body.x) - 3.0) # by a post the pole is held short, inside the box
	o.draw_line(body - along * pole, body + along * pole, Palette.INK, 1.5)
	o.draw_circle(body - along * pole, 2.2, Palette.INK)
	o.draw_circle(body + along * pole, 2.2, Palette.INK)
	MiniView.soul(o, run, body, 7.0)
	var age: float = now - float(mem.shove_at)
	if age >= 0.0 and age < 160.0:
		var k := age / 160.0
		var back := -float(mem.shove_dir)
		for i in 3:
			var y := body.y - 5.0 + i * 5.0
			var x := clampf(body.x + back * (10.0 + 8.0 * k), b.position.x + 6.0, b.end.x - 6.0)
			o.draw_line(Vector2(x, y), Vector2(x + back * 5.0, y), Color(Palette.INK, 0.7 * (1.0 - k)), 1.0)


## The next gust, once it is shown: a big arrow its way at the top of the box, chevrons for how strong, a ring closing in
## as it comes, and the word.
static func _coming(o, run, b: Rect2, accent: Color, now: float) -> void:
	var g := Sway.coming(run, now)
	if g.is_empty():
		return
	var warn: float = maxf(Sway.WARN_MS, Sway.WARN_MS / float(run.mem.tempo))
	var left := clampf((float(g.from) - now) / warn, 0.0, 1.0)
	var at := Vector2(b.get_center().x, b.position.y + 24.0)
	var dir := Vector2(float(g.dir), 0.0)
	var flash := 0.7 + 0.3 * absf(sin(now / 55.0))
	var strength := float(g.power) / GALE
	var chevrons := 1 if strength < 0.6 else (2 if strength < 0.85 else 3)
	for i in chevrons:
		var c := at - dir * (20.0 + i * 7.0)
		o.draw_polyline(PackedVector2Array([c + Vector2(-dir.x * 3.0, -5.0), c + Vector2(dir.x * 3.0, 0.0), c + Vector2(-dir.x * 3.0, 5.0)]), Color(accent, flash), 2.0)
	MiniView.arrow(o, at + dir * 4.0, dir, 18.0 + 8.0 * minf(strength, 1.2), Color(accent, flash), true)
	o.draw_arc(at + dir * 4.0, 14.0 + 10.0 * left, 0.0, TAU, 24, Color(accent, 0.6), 1.0)
	MiniView.words(o, "GUST", at + Vector2(0, 26.0), 7, Color(accent, flash))


## A fall: a ghost of you dropping off the end of the rope by the post you went past.
static func _fall(o, b: Rect2, mem: Dictionary, rope_y: float, x0: float, x1: float, now: float) -> void:
	var age: float = now - float(mem.fell_at)
	if age < 0.0 or age > FALL_MS:
		return
	var k := age / FALL_MS
	var side: int = mem.fell_side
	var x: float = (x1 - 8.0) if side > 0 else (x0 + 8.0)
	var y := lerpf(rope_y - 4.0, b.end.y - 8.0, k * k)
	MiniView.diamond(o, Vector2(x, y), 6.0, Color(Palette.YOU, 1.0 - k))
	o.draw_line(Vector2(x0 if side < 0 else x1, rope_y - 6.0), Vector2(x0 if side < 0 else x1, rope_y + 6.0), Color(Palette.WARN, 1.0 - k), 4.0)
