## The mini-games (#320): the rule that picks one and says what it asks (rules/stakes.gd), and every game played whole by
## someone who knows its rule (tools/mini_bot.gd), by the same hands a little late, and by nobody at all.
##   every game   has a name, a rule in plain words, a file, a floor it comes from and a tone
##   it lasts     between LEAST_MS and MOST_MS, at any level and pace
##   the card     nothing comes and no key counts while the card that names it is up
##   it is fair   the one who knows the rule is hardly hit at level 1, and can still play level 5
##   it asks      doing nothing never counts as played well, and never costs more than IDLE_HITS hits
##   it holds     the same seed plays the same game twice
##   it scales    late hands do no better at level 5 than at level 1, and no worse at an easy pace than a hard one
## It prints a line a game and level: hits a dodge for the sharp hands, the late ones and nobody, and how long it ran.
##   godot --headless --path . -s res://tools/minigames_test.gd -- nosave nosound [only=beats,guard] [seeds=8]
extends "res://tools/test_base.gd"

const Clans = preload("res://src/rules/clans.gd")
const Content = preload("res://src/rules/content.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Flags = preload("res://src/utils/flags.gd")
const Flow = preload("res://src/game/flow.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const MiniBot = preload("res://tools/mini_bot.gd")
const Monster = preload("res://src/rules/monster.gd")
const Rng = preload("res://src/utils/rng.gd")
const Stakes = preload("res://src/rules/stakes.gd")
const State = preload("res://src/game/state.gd")

const TICK_MS := 16.0
const PRESS_GAP_MS := 90.0 # the fastest hands: eleven presses a second
const LATE_MS := 170.0 # how late the late hands press what they meant to
const LEAD_MS := 500.0
const LEAST_MS := 2500.0
const MOST_MS := 9500.0
const IDLE_HITS := 4 # the most a game may cost someone who never touches a key
const BOSS_SHARP_HITS := 1.25 # what someone who knows the rule may take at level 5 in a champion's fight
const SHARP := [[1, 0.72, 0.25], [3, 0.85, 0.5], [5, 1.0, 1.0]] # level, pace, the most hits a dodge the sharp hands may take
const BASE := ["nosave", "nosound"]

var _seeds := 8
var _only: Array = []


func _name() -> String:
	return "minigames_test"


func _run() -> void:
	var asked := OS.get_cmdline_user_args() as PackedStringArray
	Flags.set_args(asked + PackedStringArray(BASE))
	_seeds = int(Flags.value("seeds")) if Flags.value("seeds") != "" else 8
	_only = Array(Flags.value("only").split(",", false)) if Flags.value("only") != "" else []
	if _only.is_empty():
		_the_table()
		await _the_stakes()
		_the_run()
	for id in Stakes.ids():
		if _only.is_empty() or _only.has(id):
			_a_game(id)
	_finish()


# ---------------------------------------------------------------- the table and the rule

func _the_table() -> void:
	var genres: Dictionary = Content.table("encounter").genres
	var ids := Stakes.ids()
	_check(ids.size() >= 16, "there are many mini-games (%d)" % ids.size())
	var kinds := {}
	for id in ids:
		var g := Stakes.game(id)
		kinds[g.kind] = true
		_check(genres.has(id) and genres[id].has("name") and genres[id].has("plain"), "%s has a name and a rule in plain words" % id)
		_check(DodgeRun.MINI_GAMES.has(id), "%s has a file of its own" % id)
		_check(int(g.from) >= 1 and int(g.from) <= 5 and ["play", "test"].has(g.tone), "%s comes from a floor and has a tone" % id)
		_check(str(genres[id].plain).length() <= 60 and str(genres[id].get("keys", "")).length() <= 30, "%s's rule and keys fit the hint line" % id)
	_check(kinds.size() >= 10, "of many kinds (%d)" % kinds.size())
	_check(Stakes.table().games.filter(func(g): return int(g.from) == 1).size() >= 5, "the first floor has enough of them to tell apart")
	for id in DodgeRun.OWN_RULES:
		_check(ids.has(id), "%s, a game with a rule of its own, is in the table" % id)


func _the_stakes() -> void:
	var flow = Flow.new(Rng.new(13), LocalMind.new())
	await flow.new_run()
	var s = flow.state
	var m = Monster.given({"species": "snake", "genre": "shadow", "hp": 22}, Vector2i.ZERO, "TESTER", [], {"friendliness": 20.0, "anger": 10.0, "fear": 10.0})
	m.turn = 0
	_check(not Stakes.turn(m), "a fight opens with the monster's own attack")
	m.turn = 1
	_check(Stakes.turn(m), "and its second is a mini-game")
	_check(s.rotate_mini_games and Stakes.is_mini(s.genre_of(m)), "the run brings one on that turn (%s)" % s.genre_of(m))
	m.turn = 0
	_check(not Stakes.is_mini(s.genre_of(m)), "and the monster's own on the others")

	m.turn = 1
	s.depth = 1
	s.mini_played = []
	var first := Stakes.pick(s, m)
	_check(first == Stakes.pick(s, m), "the same run, monster and turn pick the same game")
	_check(int(Stakes.game(first).from) == 1, "the first floor only brings its own (%s)" % first)
	s.depth = 5
	var seen := {}
	var repeated := false
	for i in Stakes.ids().size():
		m.turn = 1 + 2 * i
		var id := Stakes.pick(s, m)
		repeated = repeated or (not s.mini_played.is_empty() and s.mini_played.back() == id)
		seen[id] = true
		Stakes.learn(s, id, 1, true)
	_check(seen.size() == Stakes.ids().size(), "a run plays every game before any twice (%d of %d)" % [seen.size(), Stakes.ids().size()])
	_check(not repeated, "and never the same one twice running")

	s.mini_played = []
	s.mini_skill = 0.0
	s.depth = 1
	s.reputation = {}
	var plain: Dictionary = Stakes.level(s, m, false, "gates")
	_check(plain.level == 1 and plain.prize == 0 and plain.why.is_empty(), "a first mini-game on the first floor is level 1, with nothing to say why")
	s.depth = 5
	var deep_floor: Dictionary = Stakes.level(s, m, false)
	_check(deep_floor.level == 3, "the last floor's is level 3")
	_check(deep_floor.why.has("B5F: THE FLOOR ADDS 2.0 LEVELS"), "the card says how much the floor adds")
	_check(Stakes.level(s, m, true).level == 2 and Stakes.level(s, m, true).why.has("EASY DODGE"), "EASY DODGE takes a level off, and says so")
	s.mini_skill = 2.0
	_check(Stakes.level(s, m, false).level == 5 and not Stakes.level(s, m, false).why.is_empty(), "clean hands raise it, and the card says so")
	s.mini_skill = -1.0
	_check(Stakes.level(s, m, false).level == 2, "hands that are hit lower it")
	s.mini_skill = 0.0
	s.depth = 1
	s.reputation[Clans.of("snake")] = -40.0
	var hated: Dictionary = Stakes.level(s, m, false)
	_check(hated.level == 2 and str(hated.why[0]).contains("FURIOUS"), "a clan you have made furious asks more of you: %s" % str(hated.why))
	_check(Stakes.tone(s, m) == "test", "and brings a test")
	s.reputation[Clans.of("snake")] = 65.0
	var liked: Dictionary = Stakes.level(s, m, false)
	_check(liked.level == 1 and liked.prize == 1 and str(liked.why[0]).contains("HEAL 2"), "a clan that trusts you plays for more: %s" % str(liked.why))
	_check(Stakes.tone(s, m) == "play", "and brings a game")
	s.reputation = {}
	m.meters.anger = 80.0
	_check(Stakes.level(s, m, false).raw > plain.raw, "an angry monster asks more")
	m.meters.anger = 10.0
	m.meters.fear = 80.0
	_check(Stakes.level(s, m, false).raw < plain.raw, "a frightened one less")
	m.meters.fear = 10.0
	s.depth = 5
	s.mini_skill = 2.0
	s.reputation[Clans.of("snake")] = -80.0
	_check(Stakes.level(s, m, false).level == Stakes.LEVELS, "and it never goes over %d" % Stakes.LEVELS)
	s.reputation = {}

	s.mini_skill = 0.0
	s.mini_played = []
	_check(Stakes.learn(s, "gates", 0, true) > 0.0, "a mini-game with no hit in it raises what the next ones ask")
	_check(Stakes.learn(s, "gates", 0, false) == 0.0, "one left unplayed does not")
	_check(Stakes.learn(s, "gates", 1, true) < 0.0 and Stakes.learn(s, "gates", 3, true) < 0.0, "hits lower it")
	for i in 20:
		Stakes.learn(s, "gates", 0, true)
	_check(s.mini_skill == float(Stakes.table().level.skill.most), "it tops out (%.1f)" % s.mini_skill)
	_check(Stakes.level(s, m, false, "gates").lead < Stakes.level(s, m, false, "stars").lead, "a game the run has met has a shorter card")
	s.depth = 2
	var saved: Dictionary = s.to_dict()
	var back = State.from_dict(JSON.parse_string(JSON.stringify(saved)))
	_check(back != null and back.mini_skill == s.mini_skill and back.mini_played == s.mini_played, "a save keeps your hands and the games played")
	saved.miniSkill = 99
	saved.miniPlayed = ["gates", "nonsense", 7]
	var mended = State.from_dict(JSON.parse_string(JSON.stringify(saved)))
	_check(mended != null and mended.mini_skill == float(Stakes.table().level.skill.most) and mended.mini_played == ["gates"], "and a save's nonsense is mended")


func _the_run() -> void:
	var run = DodgeRun.start("gates", 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 4, "why": ["A"], "prize": 2, "lead": 600.0})
	_check(run.level == 4 and run.prize == 2 and run.t0 == 600.0, "a run knows its level, its prize and when its card goes")
	_check(run.speed() > DodgeRun.start("gates", 1.0, false, 0, 0.0, {}, 1.0).speed(), "a higher level runs faster")
	var still = DodgeRun.start("gates", 1.0, false, 0, 0.0, {}, 1.0)
	still.next_t = 1e9
	still.add_hazard(0.0, [still.soul.y * 7 + still.soul.x], 100.0, 400.0, "cold", {"rule": "still"})
	var rng := Rng.new(1)
	_check(not still.update(200.0, rng).any(func(e): return e.type == "hurt"), "a thing to stand still for spares someone who does")
	still.press(0, 0, 250.0)
	_check(still.update(260.0, rng).any(func(e): return e.type == "hurt"), "and hurts someone who touches a key while it is on them")
	var hot = DodgeRun.start("gates", 1.0, false, 0, 0.0, {}, 1.0)
	hot.next_t = 1e9
	hot.add_hazard(0.0, [hot.soul.y * 7 + hot.soul.x, hot.soul.y * 7 + hot.soul.x + 1], 100.0, 400.0, "hot", {"rule": "moving"})
	hot.press(1, 0, 90.0)
	_check(not hot.update(200.0, rng).any(func(e): return e.type == "hurt"), "a thing to keep moving through spares someone who just stepped")
	_check(hot.update(460.0, rng).any(func(e): return e.type == "hurt"), "and hurts someone who has stopped")
	var guarded = DodgeRun.start("gates", 1.0, false, 0, 0.0, {"slime": true}, 1.0)
	_check(not guarded.hurt(10.0) and not guarded.hurt(20.0), "a game's own hit is taken by the slime's charm, which leaves you a moment")
	_check(guarded.hurt(800.0) and not guarded.hurt(900.0) and guarded.hits == 1, "the next one lands, and leaves you a moment too")
	guarded.win(null, 2)
	guarded.win(null, 2)
	var told: Array = guarded.update(1000.0, rng)
	_check(guarded.wins == 2 and told.filter(func(e): return e.type == "star").size() == 1, "and things done right add up to a prize")


# ---------------------------------------------------------------- every game, played

func _a_game(id: String) -> void:
	for level in [1, 3, 5]:
		for pace in [0.55, 1.0]:
			var r := _play(id, level, pace, 3, "sharp")
			_check(r.ms >= LEAST_MS and r.ms <= MOST_MS, "%s lasts %d ms at level %d, pace %.2f (%d to %d)" % [id, r.ms, level, pace, LEAST_MS, MOST_MS])
	var carded = DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 3, "lead": LEAD_MS})
	var card_rng := Rng.new(2)
	var early: Array = carded.update(LEAD_MS - 100.0, card_rng)
	carded.press(1, 0, LEAD_MS - 50.0)
	_check(early.is_empty() and carded.hazards.is_empty() and carded.pressed_at < 0.0, "%s waits for its card: nothing comes, and no key counts" % id)

	for row in SHARP:
		var sharp := _many(id, row[0], row[1], "sharp")
		_check(sharp.hits <= row[2], "%s: someone who knows the rule takes %.2f hits a dodge at level %d (at most %.2f)" % [id, sharp.hits, row[0], row[2]])
		if row[0] == 1:
			_check(sharp.done >= _seeds - 1, "%s: and does what it asks at level 1 (%d of %d dodges)" % [id, sharp.done, _seeds])
	var idle_low := _many(id, 1, 0.72, "idle")
	_check(idle_low.clean_and_done <= 2 or not DodgeRun.OWN_RULES.has(id) and id != "fuses", "%s: doing nothing is not playing it well (%d of %d dodges were)" % [id, idle_low.clean_and_done, _seeds])
	var idle_high := _many(id, 5, 1.0, "idle")
	_check(idle_high.worst <= IDLE_HITS, "%s: doing nothing costs at most %d hits, even at level 5 (%d)" % [id, IDLE_HITS, idle_high.worst])
	# a champion's fight is longer and a fifth faster: the game is still one to play, and still not one to lose whole
	var boss_sharp := _many(id, 5, 1.0, "sharp", true)
	var boss_idle := _many(id, 5, 1.0, "idle", true)
	_check(boss_sharp.hits <= BOSS_SHARP_HITS, "%s: someone who knows the rule takes %.2f hits a dodge at level 5 against a champion (at most %.2f)" % [id, boss_sharp.hits, BOSS_SHARP_HITS])
	_check(boss_idle.worst <= IDLE_HITS, "%s: doing nothing costs at most %d hits against a champion (%d)" % [id, IDLE_HITS, boss_idle.worst])
	var a := _play(id, 3, 0.85, 4242, "sharp")
	var b := _play(id, 3, 0.85, 4242, "sharp")
	_check(a == b, "%s is the same game twice on one seed" % id)
	var late_low := _many(id, 1, 0.85, "late")
	var late_high := _many(id, 5, 0.85, "late")
	_check(late_high.cost >= late_low.cost, "%s asks more at level 5 than at level 1 (late hands: %.2f, %.2f)" % [id, late_high.cost, late_low.cost])
	var late_easy := _many(id, 3, 0.55, "late")
	var late_hard := _many(id, 3, 1.0, "late")
	_check(late_easy.cost <= late_hard.cost, "%s asks less at an easy pace (late hands: %.2f, %.2f)" % [id, late_easy.cost, late_hard.cost])
	for level in [1, 3, 5]:
		var pace: float = SHARP[(level - 1) / 2][1]
		var sharp := _many(id, level, pace, "sharp")
		var late := _many(id, level, pace, "late")
		var idle := _many(id, level, pace, "idle")
		print("minigames_test: table %-8s L%d pace %.2f | sharp %.2f hits, %.1f right | late %.2f hits, %.1f right | idle %.2f hits | %d ms" % [id, level, pace, sharp.hits, sharp.wins, late.hits, late.wins, idle.hits, sharp.ms])
	if DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1}).taps or _taps(id):
		var held = DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1})
		held.update(400.0, Rng.new(5))
		held.press(1, 0, 410.0, true, true)
		_check(held.pressed_at < 0.0, "%s counts presses: a held key says nothing more" % id)


## Whether the game sets itself to count presses once it has begun.
func _taps(id: String) -> bool:
	var run = DodgeRun.start(id, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1})
	run.update(400.0, Rng.new(5))
	return run.taps


## `mode` over the seeds: mean hits and things done right, how many dodges did what the game asks, the worst dodge's hits,
## how many were both clean and done, and what it cost (hits, and one more for a dodge that did not do what was asked).
func _many(id: String, level: int, pace: float, mode: String, boss := false) -> Dictionary:
	var out := {"hits": 0.0, "wins": 0.0, "done": 0, "worst": 0, "clean_and_done": 0, "cost": 0.0, "ms": 0}
	for i in _seeds:
		var r := _play(id, level, pace, 900 + i, mode, boss)
		out.hits += float(r.hits) / _seeds
		out.wins += float(r.wins) / _seeds
		out.worst = maxi(out.worst, r.hits)
		out.ms = r.ms
		var done: bool = r.wins >= r.needs
		out.done += 1 if done else 0
		out.clean_and_done += 1 if r.hits == 0 and r.wins >= maxi(1, r.needs) else 0
		out.cost += (float(r.hits) + (0.0 if done else 1.0)) / _seeds
	return out


## One whole dodge: "sharp" presses what the bot says as it says it, "late" presses it LATE_MS after, "idle" presses nothing.
func _play(id: String, level: int, pace: float, seed_value: int, mode: String, boss := false) -> Dictionary:
	var rng := Rng.new(seed_value)
	var run = DodgeRun.start(id, 1.0, boss, seed_value % 3, 0.0, {}, pace, {}, "", {"level": level, "lead": LEAD_MS})
	var t := 0.0
	var hits := 0
	var stars := 0
	var last_press := -1e9
	var queued := ""
	var due := 0.0
	while not run.is_over(t) and t < 30000.0:
		for e in run.update(t, rng):
			hits += 1 if e.type == "hurt" else 0
			stars += 1 if e.type == "star" else 0
		if mode != "idle":
			if queued != "" and t >= due:
				_press(run, queued, t)
				queued = ""
				last_press = t
			elif queued == "" and t - last_press >= PRESS_GAP_MS:
				var key := MiniBot.key(run, t)
				if key != "":
					if mode == "sharp":
						_press(run, key, t)
						last_press = t
					else:
						queued = key
						due = t + LATE_MS
		t += TICK_MS
	return {"hits": hits, "wins": run.wins, "stars": stars, "needs": run.needs, "ms": int(run.end_t - run.t0)}


func _press(run, key: String, t: float) -> void:
	var d: Vector2i = MiniBot.KEYS[key]
	run.press(d.x, d.y, t)
