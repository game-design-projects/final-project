## Hot and cold's bot (rules/minigames/freeze.gd): under a cold bar it touches nothing; when a hot bar is on it or about to be,
## it steps back through the bar to the line it has passed (or along it); otherwise it walks to the nearest star, never onto a
## cold bar's square while it is lit, nor onto a hot one.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")

const HOT_SOON_MS := 200.0 # a hot bar this close is stepped through now
const STEPPED_MS := 140.0 # a step this recent still covers you on a hot bar
const COLD_SOON_MS := 60.0 # a cold bar this close: a step now would land as it does


static func key(run, t: float) -> String:
	var here: Vector2i = run.soul
	if _lit(run, here, "cold", t, 0.0) != null:
		return ""
	var hot = _lit(run, here, "hot", t, HOT_SOON_MS)
	if hot != null:
		if t - run.moved_at < STEPPED_MS:
			return ""
		return _off_hot(run, hot, t)
	return _to_star(run, t)


## The bar of `kind` over square `c` now, or landing on it within `soon` ms, as it shows on the screen; null if none.
static func _lit(run, c: Vector2i, kind: String, t: float, soon: float):
	var k := Dodge.index(c.x, c.y)
	for h in run.hazards:
		if h.kind == kind and h.cells.has(k) and t < h.end and h.hit - t <= soon and _shown(h, t):
			return h
	return null


## A step that is safe to take from `here` to `c`: in the box, and no cold bar lit there (or landing as you do).
static func _can(run, c: Vector2i, t: float) -> bool:
	if not Dodge.in_box(c.x, c.y) or run.blocked.has(Dodge.index(c.x, c.y)):
		return false
	return _lit(run, c, "cold", t, COLD_SOON_MS) == null


## Back the way the hot bar came (the line it has left), else along it, else on.
static func _off_hot(run, h: Dictionary, t: float) -> String:
	var ahead: Vector2i = (Vector2i(0, 1) if h.across else Vector2i(1, 0)) * (1 if h.forward else -1)
	var side := Vector2i(ahead.y, ahead.x)
	for d in [-ahead, side, -side, ahead]:
		if _can(run, run.soul + d, t):
			return _name(d)
	return ""


## A step toward the nearest star still to be caught that is safe and off any hot bar; "" when there is none.
static func _to_star(run, t: float) -> String:
	var best := -1
	var target := Vector2i.ZERO
	for h in run.hazards:
		if h.kind != "star" or h.get("taken", false) or t >= h.end or t < h.warn:
			continue
		var c := Vector2i(int(h.at) % Dodge.COLS, floori(float(h.at) / Dodge.COLS))
		var dist: int = absi(c.x - run.soul.x) + absi(c.y - run.soul.y)
		if best < 0 or dist < best:
			best = dist
			target = c
	if best <= 0:
		return ""
	var ways := []
	if target.x != run.soul.x:
		ways.append(Vector2i(signi(target.x - run.soul.x), 0))
	if target.y != run.soul.y:
		ways.append(Vector2i(0, signi(target.y - run.soul.y)))
	for d in ways:
		var c: Vector2i = run.soul + d
		if _can(run, c, t) and _lit(run, c, "hot", t, HOT_SOON_MS) == null:
			return _name(d)
	return ""


static func _name(d: Vector2i) -> String:
	return {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}.get(d, "")


## Whether a bar's line is on the screen at `t` (as MiniBot.shown).
static func _shown(h: Dictionary, t: float) -> bool:
	if t >= h.hit:
		return true
	if h.has("shows") and h.hit - t > float(h.shows):
		return false
	return t >= h.warn
