## Statues' bot (rules/minigames/statues.gd): while the eye is shut it walks the shortest way round the pillars to the star;
## the moment the lids stir, and until they are down again, it touches nothing. It reads the eye as the picture shows it, so a
## feint stops it as it would stop anyone.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Statues = preload("res://src/rules/minigames/statues.gd")

const WAYS := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}


static func key(run, t: float) -> String:
	if run.mem.is_empty() or Statues.eye_at(run, t).open > 0.0:
		return ""
	var goal: Vector2i = run.mem.star
	if run.soul == goal:
		return ""
	# the first step of a shortest way, found by walking back from the star
	var dist := {goal: 0}
	var queue := [goal]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for key in WAYS:
			var n: Vector2i = c + WAYS[key]
			if Dodge.in_box(n.x, n.y) and not run.blocked.has(Dodge.index(n.x, n.y)) and not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	if not dist.has(run.soul):
		return ""
	for key in WAYS:
		var n: Vector2i = run.soul + WAYS[key]
		if dist.has(n) and dist[n] < dist[run.soul]:
			return key
	return ""
