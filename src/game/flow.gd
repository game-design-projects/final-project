## Runs a game: one state, one stage at a time, moves between stages checked against transitions.gd. Nothing here draws
## or plays a sound; the picture reads `state` and the sound listens to `event`. Time comes in from outside (`tick`), so
## a headless run can drive the whole game by calling `press` and `tick`.
##
## `press`, `tick` and `submit_text` may take time while a mind answers; callers can `await` them or ignore that, and
## input is dropped while one is still working (`busy`).
extends RefCounted

const Ally = preload("res://src/game/ally.gd")
const Clans = preload("res://src/rules/clans.gd")
const Coach = preload("res://src/game/coach.gd")
const Content = preload("res://src/rules/content.gd")
const Trophies = preload("res://src/game/trophies.gd")
const Dice = preload("res://src/utils/dice.gd")
const Encounter = preload("res://src/game/encounter.gd")
const Events = preload("res://src/game/events.gd")
const FloorGen = preload("res://src/rules/floor_gen.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Flags = preload("res://src/utils/flags.gd")
const Floors = preload("res://src/rules/floors.gd")
const Stakes = preload("res://src/rules/stakes.gd")
const Items = preload("res://src/rules/items.gd")
const Legacy = preload("res://src/rules/legacy.gd")
const Trinkets = preload("res://src/rules/trinkets.gd")
const ClanHall = preload("res://src/rules/clan_hall.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Practice = preload("res://src/rules/practice.gd")
const TestRoom = preload("res://src/rules/test_room.gd")
const Requests = preload("res://src/rules/requests.gd")
const Rng = preload("res://src/utils/rng.gd")
const Skills = preload("res://src/rules/skills.gd")
const State = preload("res://src/game/state.gd")
const Texts = preload("res://src/game/texts.gd")
const Survival = preload("res://src/rules/survival.gd")
const Transitions = preload("res://src/game/transitions.gd")
const Vision = preload("res://src/rules/vision.gd")
const Warmth = preload("res://src/rules/warmth.gd")

## The features the picture and the HUD show, which they read from the state (see State.views).
const VIEW_FEATURES := ["dungeon-reveal", "roaming", "wick", "nerve"]
const BANNER_MS := 3000.0
const WICK_LOYALTY := 75.0
const DOOR_THEN_WICK_MS := 3000.0 # the words about the door, with a friend on her way
const WICK_BANNER_MS := 4500.0
const WARMTH_TITLE := "THE HALLS"
const WALK_HEAL_STEPS := 6
const AFTER_FIGHT_MS := 350.0 # how long keys do nothing once a fight is over
const BEFORE_KEEPSAKE_MS := 900.0 # and longer before a keepsake is chosen: a press meant for the strike bar must not take one unread
const DIALOGUE_BUFFER_MS := 300.0
const STORY_BANNER_MS := 6000.0
const PRACTICE_SEEN := "practice" # its id among the tips seen
## What the test room puts back after a fight: the party's fields of the state, as State.to_dict keeps them. Every field a save
## keeps is one of these or one of the few the room leaves as walking left them (the run's seed and colours, the practice floor,
## where you stand and which way you face, the cells you have walked and seen, the floor and the map of it, and the log; the
## floor's monsters, pickups and asker come back with them, and so does the floor the fight ran on); tools/features_test.gd reads
## the save after a fight against the one on walking in, so one this list leaves out fails there however the save carries it, and
## a new field cannot colour the next fight unread.
const ROOM_PARTY := [
	"hp", "max_hp", "gold", "allies", "tally", "reputation", "deeds", "items", "sharpened", "xp", "heavy_known",
	"keepsakes", "skills", "hunger", "starved_steps", "butchered", "meals", "left_behind", "found_out",
	"recent_social", "questers_met", "lords_met", "lords_sworn", "lords_warren",
	"evidence", "observations", "theories", "active_evidence",
]

const Investigation = preload("res://src/rules/investigation.gd")

func select_evidence(id: String) -> void:
	if state.evidence.has(id):
		state.active_evidence = id
		event("journal", {"what": "selected", "id": id})

func record_observation(id: String, words: String) -> void:
	if Investigation.note(state, id, words):
		event("journal", {"what": "observation", "id": id})

func record_theory(words: String, links: Array) -> void:
	if Investigation.theory(state, words, links):
		event("journal", {"what": "theory"})

func revise_theory(index: int, words: String, links: Array) -> void:
	if Investigation.revise(state, index, words, links):
		event("journal", {"what": "theory"})

const STAGES := {
	"social": preload("res://src/game/stages/social.gd"),
	"explore": preload("res://src/game/stages/explore.gd"),
	"intro": preload("res://src/game/stages/intro.gd"),
	"menu": preload("res://src/game/stages/menu.gd"),
	"ask": preload("res://src/game/stages/ask.gd"),
	"act": preload("res://src/game/stages/act.gd"),
	"items": preload("res://src/game/stages/items.gd"),
	"skills": preload("res://src/game/stages/skills.gd"),
	"trade": preload("res://src/game/stages/trade.gd"),
	"camp": preload("res://src/game/stages/camp.gd"),
	"request": preload("res://src/game/stages/request.gd"),
	"envoy": preload("res://src/game/stages/envoy.gd"),
	"envoy_say": preload("res://src/game/stages/envoy_say.gd"),
	"last_say": preload("res://src/game/stages/last_say.gd"),
	"talk": preload("res://src/game/stages/talk.gd"),
	"fightbar": preload("res://src/game/stages/fightbar.gd"),
	"keepsake": preload("res://src/game/stages/keepsake.gd"),
	"wait": preload("res://src/game/stages/wait.gd"),
	"dodge": preload("res://src/game/stages/dodge.gd"),
	"dead": preload("res://src/game/stages/dead.gd"),
	"end": preload("res://src/game/stages/end.gd"),
}

## Something happened that the picture or the sound should react to (see events.gd). Emit with `event()`, which checks
## the name and fields first.
signal happened(name: String, data: Dictionary)

var state # State
var rng
## Where the chances of an interaction are drawn (see dice.gd); a test may pin it.
var dice: Dice
var mind
var encounter
## The game clock in ms, as last given to `tick`.
var clock := 0.0
var busy := false
## The setting EASY DODGE, which the scene hands in: the game doesn't read settings itself.
var coach # the first-time tips
var trophies # the achievements
## The boons bought between runs (boon id -> rank), which the scene hands in: the game doesn't read what is kept itself.
var legacy_ranks := {}
var trinkets: Array = [] # the clans whose trinket is held, on every run (rules/trinkets.gd); the scene keeps them
var trinkets_grey: Array = [] # the ones spent on bringing the last champion back: cracked and grey, no help until their lord mends them
var gold_melted := false # the true ending was reached: the hoard is in the walls on every run after (the scene keeps it)
var relic := false # VEXALITH'S RELIC, kept after the true ending: everyone believes what you type on every run after (the scene keeps it)
## The writing read on any run so far (piece id -> true, rules/lore.gd), which the scene hands in and hears of through the event "found".
var lore_read := {}
var easy_dodge := false
## Whether the scene will put a moment of the story up as a drawing (view/story_cg.gd), asked with its id: then the moment's words
## go on the drawing and not on a banner as well. The scene hands it in; with none (the tests), every moment is a banner.
var story_pictures: Callable = func(_id: String) -> bool: return false
var _told := {} # the moments of the story told this run (id -> true): a retried fight or a door come back to doesn't tell one twice
## The monsters still to fight, back to back, with no walk between (the social-demo playtest). A new floor, a load or fleeing
## clears it.
var fight_queue: Array = []
var _room_start := {} # the test room's party and monsters as they were on walking in (State.to_dict): put back after every fight

var _stages := {}
var _since := 0.0 # clock when the current stage began
var _wick_comes := false # a new run: she is on her way, and her words wait for the ones up now
var film_played := false # the opening film ran before this run, watched or skipped: the premise needs no drawing of its own
var film_seen := false # the opening film (menu/intro_cg.gd) showed her to the end: she needn't hop in again, and her words follow it
var _teach_walk := false # on the practice floor: Wick says how to walk once her welcome is gone
var _keys_back_at := -1.0 # keys do nothing until the clock says this, once a fight is over
var repeating := false # the key being handled is one repeating by itself, not one just pressed
var _held_over := false # a key still held from the fight stays dropped until something is pressed afresh
## The gameplay scene's short visual transition when the player steps onto a pad.
var pad_transition: Callable


func _init(game_rng, game_mind) -> void:
	rng = game_rng
	dice = Dice.new(game_rng)
	mind = game_mind
	encounter = Encounter.new(self)
	coach = Coach.new(self)
	trophies = Trophies.new(self)
	for name in STAGES:
		_stages[name] = STAGES[name].new()
	state = State.new()


## Whether a feature is on for this game (flags.gd).
func feature(name: String) -> bool:
	return Flags.enabled(name)


## A fresh run: a new floor, standing at its start. With `practice` (the scene asks for it until it has been played once) and
## the tips on, the run starts on the practice floor above B1F (rules/practice.gd).
func new_run(practice := false) -> void:
	await _leave_current()
	fight_queue = []
	state = State.new()
	state.depth = maxi(1, int(Flags.value("floor", "1")))
	state.run_seed = rng.seed_value
	state.practice = practice and practice_allowed()
	if state.practice:
		coach.seen[PRACTICE_SEEN] = true
		event("coach", {"id": PRACTICE_SEEN}) # the scene remembers it with the tips, so SHOW THE TIPS AGAIN brings it back
	_apply_features()
	if feature("legacy"):
		Legacy.apply(state, legacy_ranks)
	if trinkets.has("burrow") and not state.practice: # the Burrow's orange
		state.max_hp += Trinkets.ORANGE_MAX_HP
		state.hp = state.max_hp
	if feature("wick"):
		_meet_wick()
	_make_floor()
	encounter.pending_notes = []
	encounter.pending_rows = []
	print("flow: new run, seed %d%s" % [rng.seed_value, ", on the practice floor" if state.practice else ""])
	event("state_replaced", {"how": "new"})
	_told = {}
	var lines := _arrival()
	var premise: Dictionary = Floors.premise().duplicate()
	if gold_melted and premise.has("melted"): # there is no bait left to reach for
		premise.merge(premise.melted, true)
		story("premise_melted", str(premise.title), str(premise.line))
	elif not film_played: # the opening film is this moment already
		story("premise", str(premise.title), str(premise.line))
	film_played = false
	# the log has room for two: why you are here says more than where, and what you carry is news the floor's name is not
	lines = [State.sys_line(premise.line), lines[0] if trinkets.is_empty() and trinkets_grey.is_empty() and not relic else lines[-1]]
	announce(premise.title, premise.door if feature("last-door") else premise.banner, DOOR_THEN_WICK_MS if feature("wick") else STORY_BANNER_MS)
	if feature("wick"):
		_wick_comes = true
		_teach_walk = state.practice
	await go("explore", {"lines": lines})


## The test room (rules/test_room.gd): every monster there is in one hall, to fight in any order. It is not a run: nothing in it
## is saved, earned or counted, and after every fight the room and the party are put back as they were (`_in_test_room`).
func test_room() -> void:
	await _leave_current()
	fight_queue = []
	state = State.new()
	state.testing = true
	state.run_seed = rng.seed_value
	_apply_features()
	state.floors_of = 0 # the header names the room, not a floor of five
	var words := TestRoom.table()
	state.gold = int(words.gold)
	if feature("wick"):
		_meet_wick()
	_make_floor()
	_room_start = state.to_dict()
	encounter.pending_notes = []
	encounter.pending_rows = []
	_wick_comes = false
	_teach_walk = false
	print("flow: the test room, seed %d, %d monsters" % [rng.seed_value, state.floor_map.monsters.size()])
	event("state_replaced", {"how": "test"})
	_told = {}
	announce(str(words.title), str(words.banner), STORY_BANNER_MS)
	await go("explore", {"lines": [State.sys_line(str(words.line))]})


## The test room's two rules, as the stage changes. A fight begins: it runs at the pace of the floor its monster is from. The
## walk resumes after one, however it ended: everyone is back in their place, whole and as they first were, and so is the party
## (its health, gold, bag, friends, what the clans think of it, what a heavy blow has shown it and the lords it has met).
## Whoever is asking, and the thing a favour wants, come back with them. Where you stand, the map and the log stay.
func _in_test_room(from: String, to: String, args: Dictionary) -> void:
	if to == "intro":
		state.depth = TestRoom.depth_of(args.foe)
		print("flow: test room, %s fights as on B%dF" % [args.foe.name, state.depth])
	elif to == "explore" and (from in Transitions.FIGHT or from == "keepsake"):
		var fresh = State.from_dict(_room_start)
		if fresh == null:
			push_error("flow: the test room's start can't be read back, the room stays as the fight left it")
			return
		for field in ROOM_PARTY:
			state.set(field, fresh.get(field))
		state.floor_map.monsters = fresh.floor_map.monsters
		state.floor_map.quester = fresh.floor_map.quester
		state.floor_map.pickups = fresh.floor_map.pickups
		state.depth = 1
		state.struggle = 0.0
		state.nerve = 0
		state.keepsake_due = ""
		state.look()
		args["lines"] = args.get("lines", []) + [State.sys_line(str(TestRoom.table().reset))]
		print("flow: test room put back after %s (%d monsters, HP %d/%d, %d gold)" % [from, state.floor_map.monsters_left(), state.hp, state.max_hp, state.gold])


## Whether a run may start on the practice floor: it needs floors to go down to and the tips to teach it, and a run told to start
## deeper (`floor=N`) or to meet a given species (`meet=`) skips it.
func practice_allowed() -> bool:
	if Flags.on("notips"):
		return false
	if Flags.value("floor") != "" or Flags.value("meet") != "" or Flags.on("social-demo"):
		print("flow: no practice floor, the flags ask for another start")
		return false
	return true


## She reaches you as the words about the door fade: alone, and then not.
func _wick_arrives() -> void:
	if not _wick_comes or banner_up() or not state.has_ally("witch"):
		return
	_wick_comes = false
	var friend: Dictionary = Floors.friend()
	announce(friend.title, friend.line_film if film_seen else friend.line, WICK_BANNER_MS)
	film_seen = false
	state.say(state.lines.slice(-1) + [State.sys_line(friend.joined)]) # the log has room for two


## On the practice floor she is the one who teaches: first how to walk, as soon as her welcome is gone (the tips after it come from
## coach.gd, in her voice).
func _wick_teaches() -> void:
	if not _teach_walk or banner_up() or _wick_comes:
		return
	_teach_walk = false
	if state.practice:
		coach.say("walk")


## Your first friend: she is in the party from the first moment, and leaves the way any of them does.
func _meet_wick() -> void:
	var wick: Dictionary = Content.table("friends").witch
	state.allies.append(Ally.make("witch", str(wick.name), WICK_LOYALTY))
	print("flow: Wick joins, loyalty %.0f" % WICK_LOYALTY)


## Take the stairs: the next floor of this run, keeping health, gold, allies and the tally, with a rest on the way down. `way` is
## which way down was chosen (Floors.paths), if there was a choice.
func next_floor(way := {}) -> void:
	await _leave_current()
	state.visiting = "" # a clan's hall is left by its stairs, which go on down as the floor's own would have
	if state.practice: # its stairs lead to B1F, and the run starts there whole
		state.practice = false
		state.hp = state.max_hp
	else:
		state.depth = mini(state.depth + 1, State.DEPTH_MAX)
	state.foe = null
	state.hp = mini(state.max_hp, state.hp + Floors.rest_heal() + int(way.get("rest", 0)))
	state.gold += int(way.get("gold", 0))
	Survival.rest(state)
	_make_floor(way)
	encounter.pending_notes = []
	encounter.pending_rows = []
	print("flow: down to B%dF (%s)" % [state.depth, state.summary()])
	event("state_replaced", {"how": "floor"})
	var biome: Dictionary = Floors.biome_named(state.floor_map.biome)
	if not biome.is_empty():
		announce(biome.name, biome.line)
	if Floors.is_last(state.depth):
		event("reached_last")
	await go("explore", {"lines": _arrival()})


## Through a clan's teleporter (rules/envoys.gd) to its hall, which is off the run's count: the floor's number stays, and the
## hall's stairs go down to the next one.
func visit_hall(clan: String) -> void:
	await _leave_current()
	state.gates.erase(clan)
	state.visiting = clan
	state.foe = null
	_make_floor()
	encounter.pending_notes = []
	encounter.pending_rows = []
	print("flow: through the teleporter to the hall of %s" % clan)
	event("state_replaced", {"how": "floor"})
	event("teleport", {"to": "hall"})
	var hall: Dictionary = Envoys.entry(clan).hall
	story("lord_" + clan, str(hall.name), str(hall.line), BANNER_MS)
	await go("explore", {"lines": [State.sys_line(str(Envoys.table().hall.arrive) % str(hall.name))]})


## This run is over for good: at the last stairs, or given up after a fall. What it earned in all (0 without the feature legacy). The scene
## pays it; a run left and loaded again pays only what is new.
func close_run(cleared: bool) -> int:
	if not feature("legacy") or state.testing: # the test room is not a run
		return 0
	var embers := Legacy.earned(state, cleared)
	print("flow: run closed, %d embers" % embers)
	event("run_closed", {"embers": embers})
	return embers


## What the views read from the state rather than ask the flags.
func _apply_features() -> void:
	state.rotate_mini_games = true
	var asked := Flags.value("mini")
	if asked != "" and not Stakes.is_mini(asked):
		push_warning("flow: mini=%s is not a mini-game (one of %s)" % [asked, ", ".join(Stakes.ids())])
		asked = ""
	state.mini_asked = asked
	state.mini_level_asked = clampi(int(Flags.value("mini-level")), 0, Stakes.LEVELS) if Flags.value("mini-level") != "" else 0
	state.floors_of = Floors.run_floors()
	for name in VIEW_FEATURES:
		state.views[name] = feature(name)
	state.views["gold-walls"] = gold_melted
	state.relic = relic
	if feature("skill-combat") and state.skills.is_empty(): # a new run, or a save from before: the starting skills
		state.skills = Skills.start()
	if not feature("keepsakes") and not state.keepsakes.is_empty(): # a save made with them, played without: they stay behind
		print("flow: keepsakes are off, leaving %s behind" % [state.keepsakes])
		state.keepsakes = []


## What the log says on arriving on this floor.
func _arrival() -> Array:
	if state.practice:
		return [State.sys_line(Practice.line("line"))]
	if state.testing:
		return [State.sys_line(str(TestRoom.table().line))]
	var lines := [State.sys_line(Texts.floor_story(state.depth, Floors.run_floors(), Floors.plan(state.depth).champion))]
	var biome: Dictionary = Floors.biome_named(state.floor_map.biome)
	if not biome.is_empty():
		lines.append(State.sys_line(biome.line))
	if state.depth == 1 and not trinkets_grey.is_empty():
		lines.append(State.sys_line(str(Trinkets.table().lines.grey) % Trinkets.words(trinkets_grey)))
	if state.depth == 1 and not trinkets.is_empty():
		lines.append(State.sys_line(str(Trinkets.table().lines.carry) % Trinkets.words(trinkets)))
	if state.depth == 1 and relic:
		lines.append(State.sys_line(str(Trinkets.table().lines.relic)))
	var vault_due := _vault_due()
	if vault_due != "":
		lines.append(State.sys_line(vault_due))
	var senders := elites_from(state.floor_map)
	if not senders.is_empty():
		lines.append(State.sys_line(str(Clans.elite().arrival) % " and ".join(senders.map(func(c): return Clans.title(c)))))
	return lines


## The line about this run's vault while the floor still hides it (#161), or "" for a floor that holds none: the vault is
## hidden by its cracked wall until the wall is broken into, whichever way the party walked into it. The wall is the floor's
## own cell and is saved with it, so a run saved after that does not hear it is walled up when it is loaded.
func _vault_due() -> String:
	if state.floor_map == null:
		return ""
	for t in state.floor_map.treasure:
		if bool(t.get("vault", false)) and _vault_walled(t.cell):
			return str(Content.table("keepsakes").vault.due)
	return ""


## Whether the vault's room is still walled up: a cracked cell beside it is the wall, and a broken one is open floor.
func _vault_walled(cell: Vector2i) -> bool:
	for d in FloorMap.DIRS:
		if state.floor_map.is_cracked(cell + d):
			return true
	return false


## The clans that sent elites to this floor, in the order their elites stand.
static func elites_from(floor_map) -> Array:
	var out := []
	for m in floor_map.monsters:
		var clan := Clans.of(m.species)
		if m.elite and not out.has(clan):
			out.append(clan)
	return out


## The clans furious with you send their elites to a floor made now: its monsters of their kinds (never the champion) are
## tougher and hit harder. A floor made earlier keeps who it had, and so does a save.
func _send_elites() -> void:
	var scale := float(Clans.elite().hp_scale)
	for m in state.floor_map.monsters:
		if not m.boss and Clans.sends_elites(state, m.species):
			m.become_elite(scale)
	var senders := elites_from(state.floor_map)
	if not senders.is_empty():
		print("flow: B%dF has %d elites, sent by %s" % [state.depth, state.floor_map.monsters.filter(func(m): return m.elite).size(), ", ".join(senders)])


## Whether this floor is the run's first of its biome: a lord is at home there, and where the biome comes back (`Floors.biome`
## repeats every three floors) the same lord asks its second favour (rules/lords.gd).
func _first_floor_of_its_biome(state, biome: Dictionary) -> bool:
	var id := str(biome.get("id", ""))
	if id == "":
		return false
	for d in range(1, state.depth):
		if str(Floors.biome(state.run_seed, d).get("id", "")) == id:
			return false
	return true


## The floor for `state.depth`, with the party at its start.
func _make_floor(way := {}) -> void:
	if state.practice:
		state.floor_map = Practice.make(Rng.new(Floors.floor_seed(state.run_seed, 0, Practice.SEED)))
	elif state.testing:
		state.floor_map = TestRoom.make(Rng.new(Floors.floor_seed(state.run_seed, 0, TestRoom.SEED)))
	elif state.visiting != "":
		state.floor_map = ClanHall.make(Rng.new(Floors.floor_seed(state.run_seed, state.depth, ClanHall.SEED)), state.visiting, state.names_met())
	else:
		var floor_rng = Rng.new(Floors.floor_seed(state.run_seed, state.depth, int(way.get("path", 0))))
		var plan: Dictionary = Floors.plan(state.depth, way)
		plan.boss_at_exit = true
		plan.biome = Floors.biome(state.run_seed, state.depth)
		plan.secrets = Floors.secrets(plan.get("biome", {}))
		plan.vault = state.depth == Floors.vault_floor(state.run_seed) and feature("keepsakes") # one floor of the run hides the Hoard's keepsakes
		plan.items = true
		plan.food = true
		plan.shop = Items.shop_on(state.depth) or way.get("shop", false)
		plan.lurkers = true
		plan.request = Requests.due(state.depth)
		plan.lords = _first_floor_of_its_biome(state, plan.biome)
		plan.lords_return = not plan.lords # where the biome comes back, its lord asks its second favour
		plan.lords_done = state.lords_met.duplicate()
		plan.lords_sworn = state.lords_sworn.duplicate()
		plan.lords_standing = state.reputation.duplicate() # a clan that is angry at home here has its lord offer a way back
		if feature("clan-requests"): # the clans' askers stand here, in place of the stray asker and the lord on its floor (rules/envoys.gd)
			plan.lords = false
			plan.lords_return = false
			plan.envoys = Envoys.due(state, state.depth)
		plan.lore = true
		plan.names_taken = state.names_met()
		state.floor_map = FloorGen.generate(floor_rng, plan)
		_send_elites()
	state.palette_id = Floors.palette(state.floor_map.biome, state.floor_map.seed_value)
	state.cell = state.floor_map.start
	state.facing = state.floor_map.start_facing()
	state.quarter_turns = 0
	state.visited = {state.cell: true}
	state.seen = {}
	state.charted = {}
	state.reveal_fresh = true
	state.look()


## Continue a saved state (from State.to_dict). False, and nothing changes, if it isn't one of ours.
func load_state(saved: Dictionary) -> bool:
	_wick_comes = false
	var loaded = State.from_dict(saved)
	if loaded == null:
		return false
	await _leave_current()
	fight_queue = []
	state = loaded
	_apply_features()
	encounter.pending_notes = []
	encounter.pending_rows = []
	print("flow: loaded a run (%s)" % state.summary())
	event("state_replaced", {"how": "load"})
	_told = {}
	var lines := [State.sys_line(Texts.welcome_back(state.summary()))]
	var due := _vault_due() # a run left on the vault's floor hears of it again (#161), until its wall is broken
	if due != "":
		lines.append(State.sys_line(due))
	await go("explore", {"lines": lines})
	return true


## Whether the scene may write a save (the AUTO one when the walk resumes, or a slot from the pause menu): not in the
## social-demo playtest, and never from the test room, which is not a run.
func autosave_allowed() -> bool:
	return not Flags.on("social-demo") and not state.testing


## Move to another stage. Moves the table doesn't allow are refused and reported.
func go(to: String, args := {}) -> void:
	var from: String = state.stage
	if not Transitions.allowed(from, to):
		push_error("flow: %s -> %s is not a move the game allows" % [from if from != "" else "start", to])
		return
	await _leave_current()
	if state.testing:
		_in_test_room(from, to, args)
	if to in ["explore", "keepsake"] and from in Transitions.FIGHT:
		_keys_back_at = clock + (BEFORE_KEEPSAKE_MS if to == "keepsake" else AFTER_FIGHT_MS)
		_held_over = true
	state.stage = to
	state.vignette = "" # the stage says what it has stopped at, if anything
	_since = clock
	state.selected = 0
	print("flow: %s -> %s" % [from if from != "" else "start", to])
	event("stage", {"from": from, "to": to})
	await _stages[to].enter(self, args)
	if to == "explore":
		_note_warmth()


## The halls have changed their mind about you: say so on the way back from whatever did it.
func _note_warmth() -> void:
	var now := Warmth.level(Warmth.of(state))
	var was: int = state.warmth_level
	state.warmth_level = now
	if was < 0 or was == now:
		return
	print("flow: warmth %s -> %s (%.2f)" % [Warmth.level_id(was), Warmth.level_id(now), Warmth.of(state)])
	event("warmth", {"from": was, "to": now})
	var said := Warmth.line(was, now)
	var does := Warmth.effect(now) # what the turn means for the fights, for the log (#291)
	if said != "" and not banner_up():
		announce(WARMTH_TITLE, said) # the torches' line alone: it and the level's rule together run past the banner's two lines
	if does != "" and not state.testing:
		state.say(state.lines + [State.sys_line(does)])


## A moment of the story: the scene puts it up as a drawing over everything, once a run, if it has one (`story_pictures`).
## With `banner_ms` set the words were going on a banner anyway, and still do when there is no drawing for them.
func story(id: String, title: String, text: String, banner_ms := -1) -> void:
	if state.testing or _told.has(id):
		if banner_ms >= 0:
			announce(title, text, banner_ms)
		return
	_told[id] = true
	var pictured: bool = story_pictures.call(id)
	print("flow: story %s (%s)" % [id, "a drawing" if pictured else "no drawing"])
	event("story", {"id": id, "title": title, "text": text, "pictured": pictured})
	if not pictured and banner_ms >= 0:
		announce(title, text, banner_ms)


## Put a moment worth stopping for on the picture: a banner that fades by itself.
func announce(title: String, text: String, ms := BANNER_MS) -> void:
	state.banner = {"title": title, "text": text, "t0": clock, "ms": ms}
	print("flow: banner %s: %s" % [title, text])


## Whether a banner is showing now.
func banner_up() -> bool:
	return state.banner != null and clock - state.banner.t0 < state.banner.ms


## Announce an event to whoever listens.
func event(name: String, data := {}) -> void:
	if Events.valid(name, data):
		happened.emit(name, data)


## `held` says it is a key repeating by itself, not one just pressed.
func press(key: String, held := false) -> void:
	if busy:
		if not held and state.stage == "intro" and state.hint == "ANY KEY CONTINUE":
			_stages["intro"].queue_continue()
		return
	if state.stage == "":
		return
	if _keys_dropped(held):
		print_verbose("flow: %s dropped, the fight has only just ended" % key)
		return
	busy = true
	repeating = held
	await _stages[state.stage].handle(self, key)
	busy = false


func _keys_dropped(held: bool) -> bool:
	if clock < _keys_back_at or (held and _held_over):
		return true
	if not held:
		_held_over = false
	return false


## Run `action` (a Callable that may await stage changes) the way a key press runs: once any press or tick still working has
## finished, and with input held off until it is done. For callers that move the game from outside a press (the first fight a
## testing flag asks for, a loaded save): a tick arriving while a mind is still answering would otherwise run the stage's own
## tick in the middle of its `enter`.
func exclusive(action: Callable) -> void:
	while busy:
		await Engine.get_main_loop().process_frame
	busy = true
	await action.call()
	busy = false


## The pointer is over command `index` of the menu: it becomes the picked one, as if the arrows had moved there. Nothing
## else happens, so hovering never does anything the player didn't ask for.
func select(index: int) -> void:
	if state.stage == "" or state.stage in Transitions.TYPING or index < 0 or index >= state.menu.size() or index == state.selected or state.menu[index].get("disabled", false):
		return
	state.selected = index
	print_verbose("flow: %s -> command %d picked by the pointer" % [state.stage, index])


## The player sent a line of text in the talk stage.
func submit_text(text: String) -> void:
	if busy or not (state.stage in Transitions.TYPING or state.stage == "social"):
		return
	busy = true
	await _stages[state.stage].submit(self, text)
	busy = false


func tick(t: float) -> void:
	clock = t
	_wick_arrives()
	_wick_teaches()
	if busy or state.stage == "":
		return
	busy = true
	await _stages[state.stage].tick(self, t)
	busy = false


## How long the current stage has been going, in ms.
func stage_ms() -> float:
	return clock - _since


func _leave_current() -> void:
	if state.stage != "":
		_stages[state.stage].leave(self)
