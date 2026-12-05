## Tightrope's bot: it works out where it will be a moment from now if it presses nothing, under the wind it can see (the
## gust blowing, and the next one once it is shown; past that it guesses the wind stays as it is), and shoves back toward
## the middle when that is off it.
extends RefCounted

const Sway = preload("res://src/rules/minigames/sway.gd")

const AHEAD_MS := 260.0
const STEPS := 13
const OFF := 0.1 # a guess this far off the middle is worth a shove


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.is_empty() or t < mem.hold:
		return ""
	var now := Sway.wind(run, t)
	var blowing := Sway.gust(run, t)
	var next := Sway.coming(run, t)
	var known_to: float = blowing.to if not blowing.is_empty() else t
	if not next.is_empty():
		known_to = INF
	var x: float = mem.x
	var v: float = mem.v
	var h := AHEAD_MS / STEPS
	var s: float = h / 1000.0 * mem.tempo
	for i in STEPS:
		var at := t + (i + 1) * h
		var w := Sway.wind(run, at) if at < known_to else now
		v += (w + Sway.TIP * x - Sway.DRAG * v) * s
		x += v * s
	if x > OFF:
		return "left"
	if x < -OFF:
		return "right"
	return ""
