## Checks the drawn look with no window: that the atlases say what the game needs, how a figure moves (a change of mood never makes its
## eyes jump), how warm the halls are and what that does, what a face shows, and Wick from her first hop to a saved game.
## Prints one line per check and exits with 1 if any failed.
##   godot --headless --path . -s res://tools/art_test.gd -- nosave nosound
extends "res://tools/test_base.gd"

const Ally = preload("res://src/game/ally.gd")
const BattleArt = preload("res://src/view/battle_art.gd")
const Combat = preload("res://src/rules/combat.gd")
const Content = preload("res://src/rules/content.gd")
const Decor = preload("res://src/view/decor.gd")
const DungeonMesh = preload("res://src/view/dungeon_mesh.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Figure = preload("res://src/view/figure.gd")
const Palette = preload("res://src/view/palette.gd")
const FigureAnim = preload("res://src/view/figure_anim.gd")
const Flags = preload("res://src/utils/flags.gd")
const FloorGen = preload("res://src/rules/floor_gen.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Floors = preload("res://src/rules/floors.gd")
const Flow = preload("res://src/game/flow.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const Monster = preload("res://src/rules/monster.gd")
const Moods = preload("res://src/rules/moods.gd")
const Opening = preload("res://src/view/opening.gd")
const Overlay = preload("res://src/view/overlay.gd")
const Rng = preload("res://src/utils/rng.gd")
const Sprites = preload("res://src/view/sprites.gd")
const StoryCg = preload("res://src/view/story_cg.gd")
const Trinkets = preload("res://src/rules/trinkets.gd")
const Lore = preload("res://src/rules/lore.gd")
const Texts = preload("res://src/game/texts.gd")
const Transitions = preload("res://src/game/transitions.gd")
const Vignette = preload("res://src/view/vignette.gd")
const State = preload("res://src/game/state.gd")
const WallArt = preload("res://src/view/wall_art.gd")
const Warmth = preload("res://src/rules/warmth.gd")

const FIGURES := ["slime", "bandit", "snake", "rock", "dragon", "witch"] # and every kind in data/kinds.json (_figures)
const ACTIONS := ["idle", "hop", "happy", "scared", "angry", "hurt", "lunge", "hollow"]
const FRAME := 1.0 / 60.0


func _name() -> String:
	return "art_test"


func _run() -> void:
	_the_atlases_are_whole()
	_the_lords_have_their_own_drawings()
	_what_the_walk_stops_at_is_drawn()
	_a_figure_moves_without_jumps()
	_warmth_is_read_off_the_deeds()
	_no_plain_wall_carries_a_crack()
	_moods_are_read_off_the_meters()
	_figure_nodes()
	_wall_art_answers_the_warmth()
	await _wick()
	await _the_set_wears_it()
	_the_battle_screen_shows_the_face()
	_the_party_stands_beside_the_box()
	_the_opening()
	_the_menu_has_her()
	_every_moment_of_the_story_is_drawn()
	await _a_moment_is_told_once()
	_finish()


func _flow(seed_value: int, words := []):
	var all := PackedStringArray(["nosave", "nosound", "seed=%d" % seed_value])
	all.append_array(PackedStringArray(words))
	Flags.set_args(all)
	return Flow.new(Rng.new(seed_value), LocalMind.new())


func _monster(species := "slime", boss := false):
	var sp := Content.species(species)
	var m = Monster.make(Rng.new(3), {"species": species, "genre": "bullet", "hp": 10, "boss": boss, "name": "SOMEONE"}, Vector2i(1, 1))
	_check(sp != null, "there is a %s to make" % species)
	return m


## Every figure that fights or walks with you: the species', Wick, and each kind of monster's own drawing.
static func _figures() -> Array:
	var out: Array = FIGURES.duplicate()
	for kind in Content.table("kinds").kinds:
		if not out.has(kind):
			out.append(kind)
	return out


func _the_atlases_are_whole() -> void:
	for name in _figures():
		var sheet := Sprites.sheet(name)
		var tex := Sprites.texture(name)
		_check(tex != null and tex.get_size() == Vector2(sheet.size[0], sheet.size[1]), "%s's atlas is the size its table says" % name)
		var imported := ConfigFile.new()
		imported.load(str(sheet.file) + ".import")
		_check(imported.get_value("params", "mipmaps/generate", false), "%s's atlas has mipmaps: a figure far off is small" % name)
		var bounds := Rect2(Vector2.ZERO, tex.get_size())
		for act in ACTIONS:
			_check(Sprites.has_action(name, act), "%s can %s" % [name, act])
			var a := Sprites.action(name, act)
			_check(bounds.encloses(Sprites.frame_rect(name, act, int(a.count) - 1)), "%s's last %s frame is on its atlas" % [name, act])
		_check(float(sheet.world_h) > 0.0 and float(sheet.body_h) > 0.0, "%s has a height" % name)
	_check(Sprites.has_action("trader", "idle"), "the trader has a drawing")
	for sheet_name in ["decor", "flame", "props"]:
		var sheet := Sprites.sheet(sheet_name)
		var bounds := Rect2(Vector2.ZERO, Sprites.texture(sheet_name).get_size())
		for drawing in sheet.frames:
			_check(bounds.encloses(Sprites.drawing_rect(sheet_name, drawing)), "%s %s is on its atlas" % [sheet_name, drawing])
	for drawing in WallArt.SIZE:
		_check(Sprites.sheet("decor").frames.has(drawing) and WallArt.DOWN.has(drawing), "the wall has a %s to hang" % drawing)
	_check(Sprites.texture("keyart") != null, "the title has its picture")


## A clan's lord is drawn from its own sheet, made from one drawing: it breathes and blinks, and stands taller than its kind.
func _the_lords_have_their_own_drawings() -> void:
	for clan in Envoys.clans():
		var species := str(Envoys.entry(clan).species)
		var look := Sprites.lord_look(species)
		_check(look == "lord_%s" % species and Sprites.has(look), "the lord of %s has a drawing of its own (%s)" % [clan, look])
		var sheet := Sprites.sheet(look)
		var imported := ConfigFile.new()
		imported.load(str(sheet.file) + ".import")
		_check(imported.get_value("params", "mipmaps/generate", false), "%s's atlas has mipmaps" % look)
		_check(Sprites.has_action(look, "idle") and int(Sprites.action(look, "idle").count) == 6, "%s breathes and blinks: an idle of six frames" % look)
		_check(Rect2(Vector2.ZERO, Sprites.texture(look).get_size()).encloses(Sprites.frame_rect(look, "idle", 5)), "%s's last frame is on its atlas" % look)
		_check(float(sheet.world_h) > float(Sprites.sheet(species).world_h), "%s stands taller than a %s (%.2f against %.2f)" % [look, species, float(sheet.world_h), float(Sprites.sheet(species).world_h)])
		var body = Figure.make(look, Palette.MERCY, 3)
		_check(body.top() >= float(sheet.world_h), "its name floats over its head, not across it (%.2f)" % body.top())
		var anim = FigureAnim.new(look, 3)
		var seen := {}
		for at in _watch(anim, 0.0, 12.0):
			seen[int(at.frame)] = true
		_check(seen.has(0) and seen.has(2) and seen.has(5), "over twelve seconds it breathes in and blinks (frames %s)" % str(seen.keys()))
		anim.hurt(1.0) # it has no drawing of a hit or a hop: neither may reach for one
		anim.hop(1.0)
		_check(str(anim.tick(1.05).act) == "idle", "a hit and a hop keep the one drawing it has")
		body.free()
	_check(Sprites.lord_look("dragon") == "dragon", "a species with no lord's drawing keeps its own")


## Every picture a stage may stop at (view/vignette.gd) is a drawing of the events sheet, and so is each part that moves.
func _what_the_walk_stops_at_is_drawn() -> void:
	var sheet := Sprites.sheet(Vignette.SHEET)
	var imported := ConfigFile.new()
	imported.load(str(sheet.file) + ".import")
	_check(imported.get_value("params", "mipmaps/generate", false), "the events atlas has mipmaps: its pictures are drawn small")
	var bounds := Rect2(Vector2.ZERO, Sprites.texture(Vignette.SHEET).get_size())
	for id in Vignette.KNOWN + ["gate_bars", "gate_chain", "keepsake_things", "keepsake_stands"]:
		_check(sheet.frames.has(id) and bounds.encloses(Sprites.drawing_rect(Vignette.SHEET, id)), "the events sheet has a drawing of the %s" % id)
	var box := Rect2(40.0, 20.0, 200.0, 100.0)
	for id in Vignette.KNOWN:
		var to := Vignette.fit(id, box)
		_check(box.grow(0.01).encloses(to) and (is_equal_approx(to.size.x, box.size.x) or is_equal_approx(to.size.y, box.size.y)), "the %s fills its box and stays inside it (%s)" % [id, to])
	for part in Vignette.KEEPSAKE_EACH + Vignette.DOOR_HANDLES + Vignette.RAYS + [Vignette.FLAME_FOOT, Vignette.GATE_BARS, Vignette.GATE_CHAIN, Vignette.DOORWAY, Vignette.KEEPSAKE_THINGS, Vignette.KEEPSAKE_STANDS]:
		_check(Rect2(0, 0, 1, 1).grow(0.001).encloses(part), "a part of a drawing lies inside it (%s)" % part)
	# the keepsakes are gold from top to tip: what lies on the stands and the stands are drawings of their own, and between them
	# they are the whole drawing, so neither is coloured by a box laid across the other
	var whole := Sprites.ink(Vignette.SHEET, "keepsakes").size
	for layer in [["keepsake_things", Vignette.KEEPSAKE_THINGS], ["keepsake_stands", Vignette.KEEPSAKE_STANDS]]:
		var ink := Sprites.ink(Vignette.SHEET, str(layer[0])).size
		var place: Rect2 = layer[1]
		_check(absf(ink.x - place.size.x * whole.x) < 1.5 and absf(ink.y - place.size.y * whole.y) < 1.5, "the %s are drawn at their own size where they belong in the keepsakes (%s against %s)" % [layer[0], ink, place.size * whole])
	var each: Array = Vignette.KEEPSAKE_EACH
	_check(each.size() == 3 and is_zero_approx(each[0].position.x) and is_equal_approx(each[0].end.x, each[1].position.x) and is_equal_approx(each[1].end.x, each[2].position.x) and is_equal_approx(each[2].end.x, 1.0), "the three things share their drawing out between them, side by side")
	_check(Vignette.KEEPSAKE_THINGS.end.y > Vignette.KEEPSAKE_STANDS.position.y, "a thing's tip sits down inside its stand's rim, which is why a box could not colour it")
	var gate := Vignette.fit("gate", box)
	_check((Vignette.GATE_BARS.end.y + Vignette.GATE_DROP) * gate.size.y < gate.size.y, "the bars stop short of the floor when they are all the way down")
	for step in Vignette.STEPS_DOWN + Vignette.STEPS_UP:
		_check(step.x > 0.0 and step.x < 1.0 and step.y >= 0.0 and step.y < 1.0, "a tread is on its stairs (%s)" % step)


## A figure's frames at 60 steps a second: which it shows, and that the frame moves by at most one at a time within an action.
func _watch(anim, from: float, seconds: float) -> Array:
	var out := []
	for i in int(seconds * 60.0):
		var at: Dictionary = anim.tick(from + i * FRAME)
		out.append(at)
	return out


func _a_figure_moves_without_jumps() -> void:
	var anim = FigureAnim.new("bandit", 11)
	var seen := {}
	for at in _watch(anim, 0.0, 14.0):
		seen[at.frame] = true
		_check_quietly(at.act == "idle", "at rest it is idle")
	_check(seen.has(0) and seen.has(2) and seen.has(4) and seen.has(5), "at rest it breathes and blinks (%s)" % [seen.keys()])

	anim = FigureAnim.new("bandit", 1)
	anim.set_mood("happy", 0.0)
	var happy := _watch(anim, 0.0, 2.0)
	_check(happy[0].act == "happy" and happy[0].frame == 0, "a new mood starts from the resting frame")
	_check(_steps_fine(happy), "and it goes frame by frame")
	var last: int = int(Sprites.action("bandit", "happy").count) - 1
	_check(happy[-1].frame >= last - 1, "and stays at its end (%d)" % happy[-1].frame)
	anim.set_mood("angry", 2.0)
	var change := _watch(anim, 2.0, 2.0)
	var first_angry := change.find_custom(func(a): return a.act == "angry")
	_check(change[0].act == "happy" and first_angry > 0 and change[first_angry].frame == 0, "a change of mood goes back to rest before the next")
	_check(_steps_fine(change.slice(0, first_angry)) and _steps_fine(change.slice(first_angry)), "without a jump either way")
	_check(anim.mood_act() == "angry", "and says what it is going to")

	anim = FigureAnim.new("bandit", 1)
	anim.set_mood("hollow", 0.0)
	var blank := _watch(anim, 0.0, 6.0)
	var end_frame: int = int(Sprites.action("bandit", "hollow").count) - 1
	_check(blank[-1].act == "hollow" and blank[-1].frame == end_frame and blank[-40].frame == end_frame, "a blank face holds still")

	anim = FigureAnim.new("slime", 1)
	anim.hop(0.0)
	_check(anim.tick(0.01).act == "hop", "a hop at rest is the drawn hop")
	var hop := _watch(anim, 0.01, 1.0)
	_check(hop[-1].act == "idle" and _steps_fine(hop.slice(0, 20)), "and it lands back at rest")
	anim = FigureAnim.new("slime", 1)
	anim.set_mood("angry", 0.0)
	anim.hop(1.0)
	var arc: Dictionary = anim.tick(1.0 + FigureAnim.HOP_S / 2.0)
	_check(arc.act == "angry" and arc.lift > 0.1, "angry, it hops in code and keeps its face")

	anim = FigureAnim.new("rock", 1)
	anim.notice(0.0)
	var start := _watch(anim, 0.0, 1.5)
	var top := 0
	for at in start:
		if at.act == "happy":
			top = maxi(top, at.frame)
	_check(top == FigureAnim.NOTICE_FRAME and start[-1].act == "idle", "a start goes part of the way into its reaction and back (%d)" % top)

	anim = FigureAnim.new("dragon", 1)
	anim.set_mood("happy", 0.0)
	anim.hurt(0.2)
	_check(anim.tick(0.21).act == "hurt" and anim.tick(0.21).shake != 0.0, "a hit cuts in, shaking")
	_check(anim.tick(3.0).act == "happy", "and the face is back after it")
	anim.lunge(4.0)
	_check(anim.tick(4.01).act == "lunge", "and so does a lunge")

	for species in _figures():
		anim = FigureAnim.new(species, 1)
		anim.set_mood("hollow", 0.0)
		_watch(anim, 0.0, 3.0)
		anim.hurt(3.0)
		var hit := _watch(anim, 3.0, 0.6)
		_check_quietly(hit.all(func(a): return a.act == "hollow"), "%s: a blank face hit never shows the hurt drawing, which has eyes" % species)
		_check_quietly(hit.slice(0, 12).any(func(a): return a.shake != 0.0 and a.sy < 1.0), "%s: it shakes and flinches instead" % species)
		anim.lunge(4.0)
		var lurch := _watch(anim, 4.0, 0.6)
		_check_quietly(lurch.all(func(a): return a.act == "hollow") and lurch.any(func(a): return a.sx > 1.05), "%s: and lunges by swelling, with no eyes either" % species)
	_check(true, "a blank face takes a hit and lunges without the drawings that have eyes, for every figure")

	anim = FigureAnim.new("trader", 1)
	anim.set_mood("hollow", 0.0)
	_check(anim.tick(0.5).act == "idle", "someone with no such drawing stays calm")


var _quiet_fails := []


func _check_quietly(ok: bool, what: String) -> void:
	if not ok and not _quiet_fails.has(what):
		_quiet_fails.append(what)
		_check(false, what)


static func _steps_fine(frames: Array) -> bool:
	for i in range(1, frames.size()):
		if frames[i].act == frames[i - 1].act and absi(frames[i].frame - frames[i - 1].frame) > 1:
			return false
	return true


func _warmth_is_read_off_the_deeds() -> void:
	var s = State.new()
	var table := Warmth.table()
	_check(is_equal_approx(Warmth.of(s), float(table.start)), "a run starts at %.2f" % table.start)
	_check(Warmth.level_id(Warmth.level(Warmth.of(s))) == "kind", "and that is the kind level, so a first torch looks at you")
	s.tally.spared = 4
	_check(Warmth.level_id(Warmth.level(Warmth.of(s))) == "beloved", "sparing warms the halls (%.2f)" % Warmth.of(s))
	s.tally.spared = 0
	s.tally.slain = 2
	_check(Warmth.level_id(Warmth.level(Warmth.of(s))) == "wary", "two killed and the torches look away (%.2f)" % Warmth.of(s))
	s.tally.slain = 4
	_check(Warmth.level_id(Warmth.level(Warmth.of(s))) == "shut", "four, and they shut their eyes (%.2f)" % Warmth.of(s))
	s.tally.slain = 6
	_check(Warmth.level(Warmth.of(s)) == 0 and Warmth.of(s) == 0.0, "six, and the halls are cold wire")
	# a kill the party was glad of is not held against you (#174)
	s.tally.blessed = 6
	_check(is_equal_approx(Warmth.of(s), float(table.start)), "six kills a friend approved of leave the halls as they were (%.2f)" % Warmth.of(s))
	s.tally.blessed = 3
	s.tally.slain = 6
	_check(Warmth.level_id(Warmth.level(Warmth.of(s))) == "wary", "and the ones it did not are still counted (%.2f)" % Warmth.of(s))
	s.tally.blessed = 9 # more than were killed: it cannot warm the halls past the kills made
	_check(Warmth.of(s) >= float(table.start) - 1e-6, "a blessed count past the kills adds nothing")
	s.tally.blessed = 0
	s.tally.slain = 0
	s.butchered = [{"species": "slime", "name": "A"}]
	var after_one := Warmth.of(s)
	_check(after_one < float(table.start) - 0.2, "a friend in the bag costs more than a kill")
	s.meals = 1
	_check(Warmth.of(s) < after_one, "and feeding them to the others more")
	s.left_behind = ["B"]
	_check(Warmth.of(s) < after_one - 0.1, "leaving one at the gate too")
	var back = State.from_dict(_saved_state_with(s))
	_check(back != null and is_equal_approx(Warmth.of(back), Warmth.of(s)), "and it all comes back with a save, which keeps no warmth of its own")
	var levels: Array = table.levels
	for i in levels.size():
		for words in [levels[i].up, levels[i].down]:
			_check(words == "" or Overlay.banner_fits(words), "'%s' fits the banner" % words)
	_check(Warmth.line(3, 2) == levels[2].down and Warmth.line(2, 3) == levels[3].up and Warmth.line(2, 2) == "", "the words depend on the way it moved")


func _saved_state_with(s) -> Dictionary:
	var flow = _flow(5, ["no-wick"])
	flow.state = State.new()
	flow.state.depth = 1
	flow.state.floor_map = FloorGen.generate(Rng.new(5))
	flow.state.cell = flow.state.floor_map.start
	flow.state.tally = s.tally
	flow.state.butchered = s.butchered
	flow.state.meals = s.meals
	flow.state.left_behind = s.left_behind
	return flow.state.to_dict()


func _moods_are_read_off_the_meters() -> void:
	var m = _monster("bandit")
	m.meters = {"friendliness": 0.0, "anger": 0.0, "fear": 0.0}
	m.threshold = 50.0
	_check(Moods.of(m) == "calm", "nothing strong: calm")
	m.meters.friendliness = 60.0
	_check(Moods.of(m) == "happy", "friendly enough: happy")
	m.meters.fear = 70.0
	_check(Moods.of(m) == "scared", "afraid beats friendly")
	m.meters.anger = 70.0
	_check(Moods.of(m) == "angry", "angry beats both")
	m.meters = {"friendliness": 0.0, "anger": 0.0, "fear": 0.0}
	m.hunting = true
	_check(Moods.of(m) == "angry", "and hunting you is angry")
	m.hunting = false
	_check(not Moods.hollow(m, Moods.HOLLOW_TO + 0.01), "warm halls: no face is blank")
	_check(Moods.hollow(m, Moods.HOLLOW_FROM), "cold ones: every plain monster's is")
	_check(Moods.hollow(m, 0.2) == Moods.hollow(m, 0.2), "one goes at the same point each time")
	var boss = _monster("dragon", true)
	_check(not Moods.hollow(boss, Moods.HOLLOW_FROM) and Moods.hollow(boss, 0.0), "a champion's goes last")
	var at := {}
	for n in ["A", "BOB", "GLOP", "HISS", "OLD SHALE", "MOTH", "RUST", "VEX"]:
		var other = _monster("rock")
		other.name = n
		var w := Moods.HOLLOW_TO
		while w > Moods.HOLLOW_FROM and not Moods.hollow(other, w):
			w -= 0.01
		at[snappedf(w, 0.05)] = true
	_check(at.size() >= 3, "faces go one at a time, not all at once (%s)" % [at.keys()])


func _figure_nodes() -> void:
	var f: Node3D = Figure.make("slime", Color.WHITE, 4)
	var body: MeshInstance3D = f.get_node("Rig/Body")
	var quad: QuadMesh = body.mesh
	var s := Sprites.sheet("slime")
	var per_px := Sprites.world_per_px("slime")
	_check(is_equal_approx(quad.size.y, float(s.cell[1]) * per_px), "a quad the size of its frame")
	var feet_y := body.position.y - quad.size.y / 2.0 + (float(s.cell[1]) - float(s.feet[1])) * per_px
	_check(absf(feet_y) < 0.001, "its feet at the node's origin (%.3f)" % feet_y)
	_check(f.top() > float(s.world_h) * 0.8, "a name floats over it (%.2f)" % f.top())
	f.anim.hurt(0.0)
	f.pose(0.1)
	_check(f.get_meta("material").get_shader_parameter("cell") == Sprites.uv_rect("slime", Sprites.frame_rect("slime", "hurt", 1)), "pose shows the frame of the moment")
	f.free()
	var chest: Node3D = Figure.prop("props", "chest", Color.WHITE, 0.7)
	var part: MeshInstance3D = chest.get_node("Rig/Body")
	var ink := Sprites.ink("props", "chest")
	var cell_h: float = part.mesh.size.y
	var per: float = 0.7 / ink.size.y
	var ink_bottom := part.position.y + cell_h / 2.0 - ink.end.y * per
	_check(absf(ink_bottom) < 0.001, "a chest's drawing stands on the floor (%.3f)" % ink_bottom)
	chest.free()


func _wall_art_answers_the_warmth() -> void:
	Flags.set_args(PackedStringArray(["nosave", "nosound"]))
	var f = FloorGen.generate(Rng.new(9))
	var torches := []
	var warm: Node3D = WallArt.build(f, Color.WHITE, Color.WHITE, torches, 3)
	var placed: int = Decor.placements(f).filter(func(p): return p.kind == "torch").size()
	_check(torches.size() == placed and torches.size() > 0, "every torch of a floor is lit (%d)" % torches.size())
	var props: MeshInstance3D = warm.get_node("Props")
	_check(props.material_override.get_shader_parameter("sheet") == Sprites.texture("decor"), "what hangs on the wall comes from the decor atlas")
	var flames: MeshInstance3D = warm.get_node("Flames")
	_check(flames.material_override.get_shader_parameter("eyes") == WallArt.EYES_AT_LEVEL[3], "warm, the flames look at you")
	warm.free()
	var cold: Node3D = WallArt.build(f, Color.WHITE, Color.WHITE, [], 0)
	_check(cold.get_node("Flames").material_override.shader != load("res://src/view/shaders/flame_drawn.gdshader"), "at the coldest they are the old wire flames")
	cold.free()
	_check(WallArt.EYES_AT_LEVEL.size() == Warmth.table().levels.size(), "there is a face for every level")


## No plain wall carries a crack: testers learned the decorative ones were decoration and stopped walking into the walls that
## break (#160). A wall that can break still shows the fissure, and the slot the crack had draws the moss and the bats the
## walls were proud of (`docs/ART.md`), so neither drawing is left hanging nowhere.
func _no_plain_wall_carries_a_crack() -> void:
	var f = FloorGen.generate(Rng.new(9))
	_check(not Decor.KINDS.has("crack"), "the crack is not one of the things a plain wall may carry")
	var placed: Array = Decor.placements(f)
	_check(placed.all(func(p): return str(p.kind) != "crack"), "and no plain wall is decorated with one (%d decorations)" % placed.size())
	var kinds := {}
	for seed_value in range(1, 21):
		for p in Decor.placements(FloorGen.generate(Rng.new(seed_value))):
			kinds[str(p.kind)] = true
	_check(kinds.has("moss") and kinds.has("bat"), "a plain wall still carries moss and a bat (%s)" % str(kinds.keys()))
	_check(not kinds.has("blemish"), "and every kind it carries names a drawing the wall art hangs")
	# the one wall that may be cracked: mark a wall by a corridor and look at its face
	var marked := false
	for y in f.size:
		for x in f.size:
			var wall := Vector2i(x, y)
			if marked or f.is_open(wall):
				continue
			for side in 4:
				var from: Vector2i = wall + FloorMap.DIRS[side]
				if not f.is_open(from):
					continue
				f.grid[wall.y][wall.x] = FloorMap.CRACKED # a wall that can break, until it is broken
				var faces: Array = Decor.placements(f).filter(func(p): return p.cell == from and int(p.side) == (side + 2) % 4)
				_check(faces.size() == 1 and str(faces[0].kind) == "fissure", "a wall that can break shows its fissure, not a decoration (%s)" % str(faces))
				marked = true
				break
	_check(marked, "(a wall by a corridor was found to crack)")


func _wick() -> void:
	var friend := Floors.friend()
	_check(Overlay.banner_fits(friend.line) and Overlay.banner_fits(friend.line_film), "her words, and the ones after the opening film, fit the banner")
	var flow = _flow(5)
	await flow.new_run()
	var s = flow.state
	_check(s.has_ally("witch") and s.allies.size() == 1, "a run opens with her")
	_check(s.party_size() == 0 and s.allies[0].name == str(Content.table("friends").witch.name), "and she takes nobody's place")
	_check(s.allies[0].charm().name != "" and Content.species("witch") != null, "she has a charm and a card")
	_check(s.banner != null and s.banner.title == Floors.premise().title, "the words about the door come first")
	flow.tick(float(s.banner.t0) + 100.0)
	_check(s.banner.title == Floors.premise().title, "and stay while they are up")
	flow.tick(float(s.banner.t0) + Flow.DOOR_THEN_WICK_MS + 1.0)
	_check(s.banner.title == friend.title and s.banner.text == friend.line, "then hers")
	_check(s.lines.any(func(l): return l.text == friend.joined) and s.lines.size() == 2, "and the log says she came along, and where you are")
	var again = s.banner.t0
	flow.tick(float(again) + Flow.WICK_BANNER_MS + 1.0)
	_check(s.banner.t0 == again, "once")
	for i in 3:
		s.allies.append(Ally.make("rock", "R%d" % i, 70.0))
	_check(s.party_size() == Combat.PARTY_MAX, "three monsters are a full party with her along")
	var back = State.from_dict(s.to_dict())
	_check(back != null and back.has_ally("witch") and back.allies.size() == 4, "a save keeps her and all three")
	var crowded: Dictionary = s.to_dict()
	crowded.allies.append(crowded.allies[1].duplicate())
	back = State.from_dict(crowded)
	_check(back != null and back.party_size() == Combat.PARTY_MAX and back.has_ally("witch"), "a save with too many keeps her and three")
	var old: Dictionary = s.to_dict()
	old.allies = []
	back = State.from_dict(old)
	_check(back != null and back.allies.is_empty(), "a save from before her goes on without her")
	s.allies = [s.allies[0]]
	s.left_behind = ["Wick"]
	_check(Warmth.of(s) < float(Warmth.table().start), "leaving her at a gate is a cold thing to do")
	flow = _flow(6, ["no-wick"])
	await flow.new_run()
	_check(flow.state.allies.is_empty() and flow.state.banner.title == Floors.premise().title, "no-wick: you start alone")
	_check(flow.state.banner.ms == Flow.STORY_BANNER_MS, "and the door's words have the time to themselves")


func _the_set_wears_it() -> void:
	var flow = _flow(7)
	await flow.new_run()
	var s = flow.state
	var stage = load("res://src/view/stage.gd").new()
	root.add_child(stage)
	stage.update(s, 0.0, FRAME)
	var m = s.floor_map.monsters.filter(func(o): return not o.lurking and not o.boss)[0]
	m.cell = s.floor_map.start + Vector2i(1, 0)
	stage.update(s, 0.1, FRAME)
	_check(stage._models[m] is Figure, "a monster is a figure")
	var champion = s.floor_map.monsters.filter(func(o): return o.boss)[0]
	var champion_model: Node3D = stage._models[champion]
	_check(is_equal_approx(champion_model.scale.y, stage.CHAMPION_SCALE), "a champion stands taller than its kind (%.2f)" % champion_model.scale.y)
	var lift: float = stage._tags[champion].position.y - champion_model.position.y
	_check(is_equal_approx(lift, stage._top_of(champion_model) * champion_model.scale.y + stage.TAG_GAP), "and its name sits over its taller head (%.2f above its feet)" % lift)
	var tag_color: Color = stage._tags[champion].modulate
	_check(Color(tag_color.r, tag_color.g, tag_color.b) == Color(Palette.BOSS.r, Palette.BOSS.g, Palette.BOSS.b), "and its name is the boss colour (%s)" % tag_color)
	var plain_color: Color = stage._tags[m].modulate
	_check(Color(plain_color.r, plain_color.g, plain_color.b) != Color(Palette.BOSS.r, Palette.BOSS.g, Palette.BOSS.b), "while a monster's is its own")
	var plain_lift: float = stage._tags[m].position.y - stage._models[m].position.y
	_check(is_equal_approx(plain_lift, stage._top_of(stage._models[m]) + stage.TAG_GAP), "and its name sits on its own head (%.2f above its feet)" % plain_lift)
	_check(stage._wall_mat.get_shader_parameter("drawn") == 1.0 and stage._flat_mat.get_shader_parameter("drawn") == 1.0, "the walls and floors have their stones")
	_check(stage._decor.get_node("Props").material_override.get_shader_parameter("sheet") == Sprites.texture("decor"), "what hangs on them is drawn")
	m.meters.anger = 90.0
	stage.update(s, 0.2, FRAME)
	_check(stage._models[m].anim.mood_act() == "angry", "its face follows its meters")
	stage.update(s, 1.2, FRAME) # the hop that brought it next to you has landed
	var goal: Vector3 = DungeonMesh.center(m.cell + Vector2i(0, 1))
	m.cell += Vector2i(0, 1)
	stage.update(s, 1.3, FRAME)
	var anim = stage._models[m].anim
	_check(anim._code_hop == 1.3 or anim._shot == "hop", "it hops to the next cell (%s, %s, %s)" % [anim._code_hop, anim._shot, anim.mood_act()])
	for i in 20:
		stage.update(s, 1.3 + i * FRAME, FRAME)
	_check(stage._models[m].position == goal, "and arrives in the time of a step")
	var was_decor: Node3D = stage._decor
	var torches: int = stage._torches.size()
	s.tally.slain = 2
	stage.update(s, 2.0, FRAME)
	_check(stage._decor != was_decor and stage._torches.size() == torches, "the halls cooling hangs the walls again, with as many torches")
	_check(stage._warmth_shown > Warmth.of(s), "and the stones fade slowly (%.2f)" % stage._warmth_shown)
	s.tally.slain = 6
	stage.update(s, 2.1, FRAME)
	_check(stage._models[m].anim.mood_act() == "hollow", "cold enough, the face is gone")
	for i in 600:
		stage.update(s, 2.2 + i * 0.1, 0.1)
	_check(stage._wall_mat.get_shader_parameter("warmth") == 0.0, "and at the end only the wire is left")
	stage.off_set = m
	stage.update(s, 70.0, FRAME)
	_check(not stage._models[m].visible and not stage._tags[m].visible, "the foe on the battle screen is not on the set too")
	stage.off_set = null
	stage.free()


func _the_battle_screen_shows_the_face() -> void:
	Flags.set_args(PackedStringArray(["nosave", "nosound"]))
	var overlay = Overlay.new()
	root.add_child(overlay)
	var s = State.new()
	s.stage = "menu"
	var m = _monster("bandit")
	m.meters = {"friendliness": 0.0, "anger": 0.0, "fear": 0.0}
	m.threshold = 50.0
	s.foe = m
	overlay.state = s
	var art = overlay._art
	overlay.clock_ms = 1000.0
	_check(overlay.drawn_foe(), "a foe with a drawing is drawn")
	art._process(FRAME)
	_check(art.face() == "idle", "calm, it is at rest")
	overlay.emote("good")
	art._process(FRAME)
	_check(art.face() == "happy", "a deed that lands makes it glad")
	overlay.clock_ms += Overlay.EMOTE_MS + 1.0
	overlay.emote("bad")
	art._process(FRAME)
	_check(art.face() == "angry", "one that doesn't, angry")
	overlay.clock_ms += Overlay.EMOTE_MS + 1.0
	s.tally.slain = 6
	art._process(FRAME)
	_check(art.face() == "hollow", "and in cold halls its face is gone")
	overlay.hurt_until = overlay.clock_ms + 300.0
	art._process(FRAME)
	_check(art._anim.tick(overlay.clock_ms / 1000.0 + 0.05).act == "hollow", "hit in cold halls, the blank face stays blank (no eyes in the hurt)")
	overlay.clock_ms += 400.0
	s.tally.slain = 0
	m.gone = "spared"
	art._process(FRAME)
	_check(art.face() == "happy", "spared, glad")
	m.gone = "slain"
	art._process(FRAME)
	_check(art.face() == "hollow", "slain, blank")
	m.gone = ""
	art._process(FRAME) # its face comes back before the hit, as it does in a fight
	overlay.hurt_until = overlay.clock_ms + 300.0
	art._process(FRAME)
	_check(art._anim.tick(overlay.clock_ms / 1000.0 + 0.01).act == "hurt", "a hit shows")
	m.gone = "slain"
	overlay.clock_ms += 400.0
	overlay.hurt_until = overlay.clock_ms + 300.0
	art._process(FRAME)
	_check(art._anim.tick(overlay.clock_ms / 1000.0 + 0.01).act == "hurt", "a killing blow still hurts, with its eyes, before the face goes blank")
	m.gone = ""
	s.dodge = {"genre": "bullet"}
	art._process(FRAME)
	_check(art._small > 0.0, "and for a dodge it shrinks up out of the way")
	s.dodge = null
	s.foe = _monster("no such thing") if false else null
	art._process(FRAME)
	_check(art._anim == null, "out of the fight there is nothing to draw")
	_check(not BattleArt.can_draw("no such thing"), "and a foe with no drawing keeps the line art")
	overlay.free()


## The fight screen's party, a card to each member beside the dodge box (#321): the member's own face, a charm's ring for those who
## lend one (Wick lends none), a spent charm greyed, and every card inside the space between the box and the status row.
func _the_party_stands_beside_the_box() -> void:
	var overlay = Overlay.new()
	var s = _flow(3).state
	s.dodge = {"soul": Vector2i(1, 1), "genre": "bullet", "shield": true}
	s.allies = [Ally.make("bandit", "SLY TAM", 60.0), Ally.make("slime", "GLOP", 60.0), Ally.make("witch", "WICK", 90.0)]
	overlay.state = s
	var banner: Rect2 = overlay.banner_rect()
	var cards: Array = overlay.charm_rows()
	_check(cards.size() == 3 and cards.map(func(c): return c.name) == s.allies.map(func(a): return a.charm().name), "a card for each member, with the charm it lends (%s)" % [cards.map(func(c): return c.name)])
	_check(cards.map(func(c): return c.face) == ["bandit", "slime", "witch"], "each card has that member's drawing")
	_check(cards[0].ring and cards[1].ring and not cards[2].ring, "the two monsters' charms are ringed and Wick's is not: she lends no strength")
	_check(not cards[1].used, "the slime's shield is not spent yet")
	s.dodge.shield = false
	_check(overlay.charm_rows()[1].used, "and its card says so once it is")
	var foot: float = Overlay.H
	for i in cards.size():
		var square: Rect2 = overlay.card_rect(i)
		_check(square.position.x >= 0.0 and square.end.x <= Overlay.BOX_X and square.end.y <= foot, "card %d stands beside the box and above the picture's foot (%s)" % [i, square])
	## The row is the box's: the heading and the worth stand in its top, and the first card starts under them, not above the
	## box's top where it stood before #333 when the row was a constant worked out from the box's old place. Nothing compared the
	## two, so the row could drift from the box unseen (#334); the test reads the places from the drawing, which reads the box.
	## But the drawing reads the row from the box the moment it is asked: while the box is up it starts under its top, and while
	## it is down the drawing has no box to stand under, so its first card may fall above that line by as much as BOX_Y. Before
	## #333 that was a whole box: the row's top was a constant worked out from BOX_Y 71 and stayed there when the box moved to 85.
	var dodge_box: Rect2 = overlay.dodge_box_rect()
	var row_top: float = overlay.card_rect(0).position.y
	## The row stands where the box would put it, whichever way the drawing reads it, so moving BOX_Y moves the party: a row
	## worked out once from the box's old place stays put and fails here (the drift #333 fixed).
	var row_expected: float = Overlay.BOX_Y + Overlay.CARD_LEAD
	_check(absf(row_top - row_expected) < 0.001, "the row starts where the box puts it, from BOX_Y and the heading's band (%f vs %f)" % [row_top, row_expected])
	# the row's spacing is the drawing's own: each card one gap under the one before
	for i in cards.size():
		_check(absf(overlay.card_slot(i).position.y - (row_top + i * (Overlay.CARD_S + Overlay.CARD_GAP))) < 0.001, "card %d keeps its place in the row's spacing (%f)" % [i, overlay.card_slot(i).position.y])
	var tallest: Rect2 = overlay.drawn_party()
	_check(not banner.intersects(tallest), "a fight's banner covers none of them (%s)" % banner)
	_check(banner.end.y <= foot, "and a banner of its height stays above the picture's foot too (%s)" % banner)
	# in a fight the banner keeps a band above the party; the cards are compact there and must clear it
	_check(overlay.drawn_party().size.x > 0.0 and overlay.drawn_party().position.y == row_top, "the party as drawn is the row the picture paints (%s)" % overlay.drawn_party())
	s.foe = _monster("bandit")
	_check(overlay.drawn_foe(), "the bandit is drawn rather than line art")
	# the fight layout compacts the faces for the whole fight, so this is not how the banner is found: set once here and read
	# again after the fight, it would stay compact and the last check below could not fail
	_check(overlay.card_size() == Overlay.CARD_S_BANNER, "and in a fight the cards are drawn compact (%f)" % overlay.card_size())
	var party: Rect2 = overlay.drawn_party()
	_check(party.position.y == row_top, "the compact cards keep the row's top line, closing from the bottom (%f vs %f)" % [party.position.y, row_top])
	_check(not overlay.banner_rect().intersects(party), "the banner drawn as they are covers none of them (%s vs %s)" % [overlay.banner_rect(), party])
	# a compact card's square is drawn short, inside its slot: every one starts in the slot and ends above its bottom
	for i in cards.size():
		var short: Rect2 = overlay.card_rect(i)
		_check(short.position == overlay.card_slot(i).position and short.end.y <= overlay.card_slot(i).end.y, "compact card %d is drawn in its slot (%s in %s)" % [i, short, overlay.card_slot(i)])
	## The check the previous one could not make: a square that closes from the bottom never leaves the banner room, so the
	## banner has to stand above the party's own top line (card_y) rather than merely miss the drawn squares. It reads card_y,
	## which follows the box the banner gives room to, so a banner put back over the cards fails here rather than passing.
	_check(overlay.banner_rect().end.y <= party.position.y, "and stands above the party's own top line rather than over the first card (%f vs %f)" % [overlay.banner_rect().end.y, party.position.y])
	# out of a fight the banner sits low, so the cards keep their full square and it still clears them
	s.dodge = null
	## The party stands beside the box for the whole walk, not only in a fight: with the box down the drawing has no box to ask,
	## so the row reads its place and `drawn_party` still paints the party -- the bottom of the last card is the face's line
	## wherever the row starts.
	_check(overlay.card_size() == Overlay.CARD_S and not overlay.banner_rect().intersects(overlay.drawn_party()), "out of a fight the cards keep their full square and the banner is clear of them (%s vs %s)" % [overlay.banner_rect(), overlay.drawn_party()])
	## And the walk has them too. `drawn_party` said the party stands on any stage, while `_charms` -- the only thing that paints a
	## card -- was called in the fight alone, and its rows read `state.dodge.shield` with no dodge to read: a friend on the walk
	## broke the screen with a null. `_draw` now paints them out of a fight too, and the walk's rows are the party's, with nothing
	## spent where no fight spends a charm. The walk's stage is one the transition table says is no fight. (That the walk draws them is read in the picture: a headless run hands
	## back none, and `tools/party_cards_shots.gd` takes the walk's with a window.)
	s.stage = Transitions.WALK[0] # a stage's name is a key of the transition table, not the word on it
	_check(not overlay.in_fight(), "the walk is no fight to the drawing (%s)" % s.stage)
	_check(overlay.charm_rows().size() == 3 and not overlay.charm_rows()[1].used, "the walk's cards are the party's, with no charm spent where no fight spends one")
	_check(overlay.charm_rows()[1].color == Color(Content.species("slime").color), "and the slime keeps its charm's colour on the walk")
	## The walk's two heading lines stand at the picture's margin, above the box, and the banner out of a fight stands up from the
	## picture's foot: neither line may sit under it. #338 had `card_heading_x` move a line right of the banner, and put this check
	## in as `over_x >= 0.0 and above_x >= 0.0`, which every answer passes -- a check that makes none. The lines are taken where
	## `_charms` draws them (BOX_Y + 8 at 7 px, BOX_Y + 17 at 6 px), each as a box from its top to two pixels under its baseline.
	var walk_banner: Rect2 = overlay.banner_rect()
	var rows := [[Overlay.BOX_Y + 8.0, 7, "PARTY"], [Overlay.BOX_Y + 17.0, 6, "+2 STRIKE -1 HURT"]]
	for row in rows:
		var y: float = row[0]
		var box := Rect2(overlay.card_heading_x(row[2], y, row[1]), y - row[1], 1.0, row[1] + 2.0)
		_check(not walk_banner.intersects(box), "the walk's %s stands clear of the banner (%s vs %s)" % [row[2], box, walk_banner])
		## And it stands where the row is drawn: the margin, left of the box's column, not shoved aside to dodge a banner that is
		## nowhere near it (the fix #338 shipped moved it to x 360, over the dodge box, which this catches).
		_check(box.position.x == Overlay.CARD_X, "and the walk's %s keeps to the row's margin (%s vs %s)" % [row[2], box.position.x, Overlay.CARD_X])
	overlay.free()


func _the_opening() -> void:
	var f = FloorGen.generate(Rng.new(9))
	var cell: Vector2i = f.start
	var facing: int = f.start_facing()
	var way: Array = Opening.path(f, cell, facing)
	var stop: Vector3 = way[-1]
	_check(stop.distance_to(DungeonMesh.center(cell)) <= Opening.STOP_AHEAD + 0.01, "she stops within reach")
	_check(way.size() <= Opening.MOST_CELLS + 1, "and comes from no farther than she can be seen (%d)" % way.size())
	for i in range(1, way.size()):
		_check(way[i].distance_to(stop) < way[i - 1].distance_to(stop), "each hop nearer")
	var o: Node3D = Opening.begin(f, cell, facing, Color.WHITE, 0.0)
	root.add_child(o)
	var camera: Vector3 = stop + Vector3(0, 0.85, 2.0)
	var t := 0.0
	while not o.given() and t < 10.0:
		_check_quietly(o.tick(t, camera, false), "she doesn't leave before she arrives")
		t += FRAME
	_check(o.given() and o._figure.position == stop, "she reaches you (%.1f s)" % t)
	_check(o.tick(t, camera, false) and o.tick(t + Opening.GIVE_S / 2.0, camera, false), "and stands there with the heart")
	var still: bool = o.tick(t + Opening.GIVE_S / 2.0 + 0.01, camera, true)
	_check(still, "moving makes her go")
	_check(not o.tick(t + Opening.GIVE_S / 2.0 + Opening.GOING_S + 0.1, camera, true), "and soon she is gone: she is with you")
	o.free()


func _the_menu_has_her() -> void:
	var wick = load("res://src/menu/menu_wick.gd").new()
	wick.size = Vector2(1180, 820)
	_check(wick.stands_at().x > 890.0 and wick.stands_at().x < 1180.0, "beside the menu's page, Wick stands in the room it leaves")
	wick.size = Vector2(700, 820)
	_check(wick.stands_at().x < 0.0, "and a narrow window leaves her out")
	wick.free()


## Every id the game can tell (flow.story) has a picture: a tint in data/story.json, a sheet cg_<id> in the atlas data, a texture
## with mipmaps (it is drawn smaller than it is), and no picture there that the game never asks for.
func _every_moment_of_the_story_is_drawn() -> void:
	var told := ["premise", "gate", "door", "behind_door", "vexalith", "vexalith_cries", "vexalith_bones", "vexalith_revived", "last_question", "vexalith_hope", "wick_gold", "end_true", "relic", "premise_melted", str(Texts.lonely_ending().id)]
	for tally in [{"spared": 0, "slain": 0}, {"spared": 2, "slain": 0}, {"spared": 0, "slain": 2}, {"spared": 1, "slain": 1}]:
		told.append(str(Texts.ending({"spared": tally.spared, "slain": tally.slain, "fled": 0, "recruited": 0, "left": 0}, []).id))
	for clan in Envoys.table().clans:
		told.append("lord_" + str(clan))
		told.append(str(Trinkets.ending(str(clan)).id))
	for depth in Lore.depths():
		for tone in ["warm", "wary", "cold"]:
			told.append("lore_" + Lore.piece(depth, tone).id.replace("-", "_"))
	var pictures: Dictionary = StoryCg.table().pictures
	_check(told.size() == 42, "the game tells 42 moments (%d)" % told.size())
	for id in told:
		if StoryCg.text_only(id): # words alone: no drawing to have
			_check_quietly(pictures.has(id), "the story moment %s, which is only words, is in the table" % id)
			continue
		var sheet := Sprites.sheet(StoryCg.sheet(id)) # its own drawing, or the one it borrows
		var imported := ConfigFile.new()
		imported.load(str(sheet.get("file", "")) + ".import")
		_check_quietly(pictures.has(id) and not sheet.is_empty() and ResourceLoader.exists(str(sheet.get("file", ""))) \
			and imported.get_value("params", "mipmaps/generate", false), "the story moment %s has its picture, with mipmaps" % id)
	for id in pictures:
		_check_quietly(id in told, "the story picture %s is one the game tells" % id)


## flow.story: a moment is told once a run, a run's new start tells them again, the test room tells none, and words that would have
## had a banner keep it when there is no drawing.
func _a_moment_is_told_once() -> void:
	var flow = _flow(7)
	var heard := []
	flow.happened.connect(func(name, data):
		if name == "story":
			heard.append(data))
	flow.story_pictures = func(id: String) -> bool: return id != "lore_1_warm"
	await flow.new_run()
	_check(heard.size() == 1 and heard[0].id == "premise" and heard[0].pictured, "a new run with no film tells its premise, as a drawing (%s)" % [heard])
	heard.clear()
	flow.film_played = true
	await flow.new_run()
	_check(heard.is_empty(), "a run the opening film opened doesn't tell the premise again")
	flow.story("gate", "THE GATE", "words")
	flow.story("gate", "THE GATE", "words")
	_check(heard.size() == 1, "a moment is told once a run (%d)" % heard.size())
	flow.state.banner = null
	flow.story("lore_2_cold", "T", "words", 3000.0)
	_check(flow.state.banner == null, "a moment with a drawing puts up no banner as well")
	flow.story("lore_1_warm", "T", "words", 3000.0)
	_check(flow.state.banner != null and str(flow.state.banner.title) == "T" and not heard[-1].pictured, "a moment with no drawing keeps its banner")
	heard.clear()
	await flow.test_room()
	flow.story("gate", "THE GATE", "words")
	_check(heard.is_empty(), "the test room tells no story")
