## Every page of the main menu and the pause menu, as builders for menu_panel.gd. A page function takes the panel and `ctx`,
## a Dictionary of Callables the owner provides (the owner is the scene that really starts runs and writes saves):
##   new_game()           start a run                    load_slot(slot)   load that save and play it
##   save_slot(slot)      write the run into a slot      resume()          (pause) close the menu
##   to_main_menu()       (pause) leave for the main menu    quit()        leave the program (absent on the web)
## `save_slot` and `resume` exist only while a run is on screen, and `save_slot` only while walking, so the pages show what fits.
extends RefCounted

const Achievements = preload("res://src/rules/achievements.gd")
const Content = preload("res://src/rules/content.gd")
const Flags = preload("res://src/utils/flags.gd")
const Legacy = preload("res://src/rules/legacy.gd")
const Progress = preload("res://src/menu/progress.gd")
const Saves = preload("res://src/menu/saves.gd")
const Settings = preload("res://src/menu/settings.gd")

const KEYS_HINT := "UP / DOWN CHOOSE · ENTER PICK · ESC BACK"
const ADJUST_HINT := "UP / DOWN CHOOSE · LEFT / RIGHT CHANGE · ESC BACK"


static func _go(panel, builder: Callable) -> Callable:
	return func(): panel.push(builder)


# ---------------------------------------------------------------- the two top pages

static func main(panel, ctx: Dictionary) -> Dictionary:
	var latest := Saves.latest()
	var any_save := not Saves.list().filter(func(i): return not i.empty).is_empty()
	var items := [
		{
			"label": "CONTINUE", "disabled": latest.is_empty(),
			"sub": ("%s  %s" % [latest.summary, Saves.when(latest.saved_at)]) if not latest.is_empty() else "No save yet",
			"act": func(): ctx.load_slot.call(latest.slot),
		},
		{"label": "NEW GAME", "sub": "Five floors down to the Last Door", "act": func(): ctx.new_game.call()},
		{"label": "LOAD GAME", "disabled": not any_save, "act": _go(panel, func(): return slot_list(panel, ctx, "load"))},
		{"label": "SAVE MANAGER", "sub": "Copy, rename, delete", "act": _go(panel, func(): return slot_list(panel, ctx, "manage"))},
	]
	if Flags.enabled("legacy"):
		items.append({"label": "LEGACY", "sub": "Embers to spend: %d" % Progress.embers(), "act": _go(panel, func(): return legacy(panel))})
	if Flags.enabled("achievements") and ctx.has("achievements"):
		items.append(_achievements_row(ctx))
	if Flags.enabled("test-room") and ctx.has("test_room"):
		var room: Dictionary = Content.table("floors").test_room
		items.append({"label": str(room.menu), "sub": str(room.menu_sub), "act": func(): ctx.test_room.call()})
	items.append_array([
		{"label": "SETTINGS", "act": _go(panel, func(): return settings(panel))},
		{"label": "CREDITS", "act": _go(panel, func(): return credits())},
		{"label": "LICENCES", "act": _go(panel, func(): return licences())},
	])
	if ctx.has("quit"):
		items.append({"label": "QUIT GAME", "act": func(): ctx.quit.call()})
	return {"title": "DONJON", "items": items, "hint": KEYS_HINT}


static func pause(panel, ctx: Dictionary) -> Dictionary:
	var can_save: bool = ctx.has("save_slot")
	var kept: bool = not ctx.has("no_save") # `no_save` says why nothing here can be saved (the test room): then leaving loses nothing
	var lost := "Progress since the last save is lost" if kept else ""
	var items := [
		{"label": "RESUME", "act": func(): ctx.resume.call()},
		{"label": "SAVE GAME", "disabled": not can_save, "sub": "" if can_save else str(ctx.get("no_save", "Only while walking, not in a fight")), "act": _go(panel, func(): return slot_list(panel, ctx, "save"))},
		{"label": "LOAD GAME", "act": _go(panel, func(): return slot_list(panel, ctx, "load"))},
	]
	if Flags.enabled("achievements") and ctx.has("achievements"):
		items.append(_achievements_row(ctx))
	items.append_array([
		{"label": "SETTINGS", "act": _go(panel, func(): return settings(panel))},
		{
			"label": "MAIN MENU", "sub": lost,
			"act": _go(panel, func(): return confirm(panel, "LEAVE THE RUN?", "Anything since your last save is lost.", "MAIN MENU", func(): ctx.to_main_menu.call())) if kept else func(): ctx.to_main_menu.call(),
		},
	])
	if ctx.has("quit"):
		items.append({
			"label": "QUIT GAME", "sub": lost,
			"act": _go(panel, func(): return confirm(panel, "QUIT THE GAME?", "Anything since your last save is lost.", "QUIT GAME", func(): ctx.quit.call())) if kept else func(): ctx.quit.call(),
		})
	return {"title": "PAUSED", "items": items, "hint": pause_hint(ctx), "back": func(): ctx.resume.call()}


## The pause menu's hint: the keys, and the seed the run was made from, so a bug report can be played again (`ctx.seed`).
static func pause_hint(ctx: Dictionary) -> String:
	var hint := "UP / DOWN CHOOSE · ENTER PICK · ESC RESUME"
	if ctx.has("seed"):
		hint += " · SEED %d" % int(ctx.seed)
	return hint


## Something the player has to be told: a page with the text where the hint goes, and OK back.
static func notice(panel, title: String, text: String) -> Dictionary:
	return {"title": title, "hint": text, "items": [{"label": "OK", "act": func(): panel.pop()}]}


## NO comes first, so it is the one highlighted.
static func confirm(panel, title: String, text: String, yes_label: String, on_yes: Callable) -> Dictionary:
	return {"title": title, "hint": text, "items": [
		{"label": "NO, GO BACK", "act": func(): panel.pop()},
		{"label": yes_label, "act": on_yes},
	]}


# ---------------------------------------------------------------- saves

## `mode`: "load" (Enter loads), "save" (Enter writes), "manage" (Enter opens the slot's actions).
static func slot_list(panel, ctx: Dictionary, mode: String) -> Dictionary:
	var items := []
	for i in Saves.list():
		var info: Dictionary = i
		var slot: String = info.slot
		var label := slot_label(info)
		var item := {"label": label, "value": Saves.when(info.saved_at), "sub": "EMPTY" if info.empty else info.summary}
		match mode:
			"load":
				item.disabled = info.empty or info.corrupt
				item.act = func(): _load(panel, ctx, info)
			"save":
				item.disabled = slot == Saves.AUTO
				item.act = func(): _save(panel, ctx, info)
			_:
				item.disabled = info.empty
				item.act = _go(panel, func(): return slot_actions(panel, ctx, slot))
		items.append(item)
	var titles := {"load": "LOAD GAME", "save": "SAVE GAME", "manage": "SAVE MANAGER"}
	var enter := {"load": "LOADS", "save": "SAVES HERE", "manage": "OPENS THE SLOT"}
	return {"title": titles[mode], "items": items, "hint": "ENTER %s · ESC BACK" % enter[mode]}


static func _load(panel, ctx: Dictionary, info: Dictionary) -> void:
	if ctx.has("resume"): # in a run: loading throws the run away, so ask
		panel.push(func(): return confirm(panel, "LOAD THIS SAVE?", "Anything since your last save is lost.", "LOAD", func(): ctx.load_slot.call(info.slot)))
	else:
		ctx.load_slot.call(info.slot)


static func _save(panel, ctx: Dictionary, info: Dictionary) -> void:
	if info.empty:
		ctx.save_slot.call(info.slot)
		panel.refresh()
	else:
		panel.push(func(): return confirm(panel, "OVERWRITE SLOT %s?" % info.slot, "The old save is replaced.", "OVERWRITE", _do_overwrite.bind(panel, ctx, info.slot)))


static func _do_overwrite(panel, ctx: Dictionary, slot: String) -> void:
	ctx.save_slot.call(slot)
	panel.pop() # the confirm
	panel.refresh()


## "SLOT 2  BOSS RUN": the slot and its name, the same on the list and on the slot's page.
static func slot_label(info: Dictionary) -> String:
	var label: String = "AUTOSAVE" if info.slot == Saves.AUTO else "SLOT " + info.slot
	if info.name != "":
		label += "  " + info.name.to_upper()
	return label


static func slot_actions(panel, ctx: Dictionary, slot: String) -> Dictionary:
	var info := Saves.info(slot)
	var manual := slot != Saves.AUTO
	var unreadable: bool = info.empty or info.corrupt
	var items := [
		{"label": "LOAD", "disabled": unreadable, "act": func(): _load(panel, ctx, info)},
		{"label": "COPY TO...", "disabled": unreadable, "act": _go(panel, func(): return copy_target(panel, slot))},
		{"label": "RENAME", "disabled": not manual or info.corrupt, "act": func(): panel.push(func(): return rename_page(panel, slot, info.name))},
		{"label": "DELETE", "act": func(): panel.push(func(): return confirm(panel, "DELETE THIS SAVE?", "It can't be brought back.", "DELETE", _do_delete.bind(panel, slot)))},
	]
	var hint := ("%s  %s" % [info.summary, Saves.when(info.saved_at)]) if not info.empty else ""
	return {"title": slot_label(info), "items": items, "hint": hint}


static func rename_page(panel, slot: String, current: String) -> Dictionary:
	return {"title": "NAME THIS SAVE", "items": [], "hint": "ENTER KEEPS THE NAME · ESC CANCELS", "input": {"text": current, "submit": _do_rename.bind(slot)}}


static func _do_rename(text: String, slot: String) -> void:
	Saves.rename(slot, text)


## Back from the confirm and the slot's actions to the list.
static func _do_delete(panel, slot: String) -> void:
	Saves.delete(slot)
	panel.pop()
	panel.pop()
	panel.refresh()


static func copy_target(panel, from: String) -> Dictionary:
	var items := []
	for i in Saves.list():
		var info: Dictionary = i
		if info.slot == Saves.AUTO or info.slot == from:
			continue
		var to: String = info.slot
		var item := {"label": slot_label(info), "sub": "EMPTY" if info.empty else "Replaces: " + info.summary}
		if info.empty:
			item.act = _do_copy.bind(panel, from, to, false)
		else:
			item.act = func(): panel.push(func(): return confirm(panel, "REPLACE SLOT %s?" % to, "%s is replaced." % slot_label(info), "REPLACE", _do_copy.bind(panel, from, to, true)))
		items.append(item)
	return {"title": "COPY TO", "items": items, "hint": KEYS_HINT}


static func _do_copy(panel, from: String, to: String, confirmed: bool) -> void:
	var copied := Saves.copy(from, to)
	if confirmed:
		panel.pop() # overwrite confirmation
	if not copied:
		panel.push(func(): return notice(panel, "CAN'T COPY", "The destination slot was not changed."))
		return
	panel.pop() # destination list
	panel.pop() # source slot actions
	panel.refresh()


# ---------------------------------------------------------------- settings

static func _setting(key: String, label: String, sub := "") -> Dictionary:
	return {"label": label, "sub": sub, "value": Settings.label(key), "adjust": func(dir): Settings.set_value(key, Settings.cycled(key, dir))}


static func settings(panel) -> Dictionary:
	return {"title": "SETTINGS", "hint": KEYS_HINT + " · Changes save at once.", "items": [
		{"label": "DISPLAY", "sub": "Window, sync, frame rate", "act": _go(panel, func(): return display())},
		{"label": "EFFECTS", "sub": "The glow, hit flashes, shaking", "act": _go(panel, func(): return effects())},
		{"label": "GAMEPLAY", "sub": "Easier dodges, tips", "act": _go(panel, func(): return gameplay())},
		{"label": "SOUND", "act": _go(panel, func(): return sound())},
		{"label": "CONTROLS", "act": _go(panel, func(): return controls())},
		{"label": "DATA", "sub": "Saves and settings", "act": _go(panel, func(): return data(panel))},
	]}


static func display() -> Dictionary:
	return {"title": "DISPLAY", "hint": ADJUST_HINT, "items": [
		_setting("window_mode", "WINDOW"),
		_setting("vsync", "VSYNC", "Stops tearing; off can lower input lag"),
		_setting("fps_cap", "FRAME RATE"),
	]}


static func effects() -> Dictionary:
	return {"title": "EFFECTS", "hint": ADJUST_HINT, "items": [
		_setting("crt", "CRT GLOW", "The glow and scanlines over the picture"),
		_setting("calm", "CALM HITS", "Softer flashes and no colour split on hits"),
		_setting("shake", "SCREEN SHAKE"),
	]}


static func gameplay() -> Dictionary:
	return {"title": "GAMEPLAY", "hint": ADJUST_HINT, "items": [
		_setting("text_size", "TEXT SIZE", "The log and what monsters say, wherever the larger size fits"),
		_setting("easy", "EASY DODGE", "Attacks come slower, with longer warnings, and mini-games ask less"),
		_setting("tips", "TIPS", "Short tips the first time you meet something; off skips the tutorial"),
		_setting("story_cg", "STORY PICTURES", "A drawing over the screen at each moment of the story; off puts the words on a banner"),
		{"label": "SHOW THE TIPS AGAIN", "sub": "Forget which tips you have seen", "act": func(): Settings.set_value("seen_tips", [])},
	]}


static func sound() -> Dictionary:
	return {"title": "SOUND", "hint": ADJUST_HINT, "items": [
		_setting("sfx", "SOUND EFFECTS", "Effects and music"),
		_setting("sfx_volume", "VOLUME"),
		_setting("voice_volume", "MONSTER VOICES", "How loud monsters speak, under the volume above; 0 is silent"),
	]}


static func controls() -> Dictionary:
	var gold := "[color=#ffd27a]"
	var body := gold + "Walking[/color]\nUp / W  forward      Down / S  back\nLeft / A  turn left      Right / D  turn right\n\n"
	body += gold + "Menus[/color]\nUp / Down  choose      Enter / Space / Z  pick\nEsc / X  back      1-9  pick that one (numpad too)\nPage Up / Page Down  scroll a text page\n\n"
	body += gold + "In a fight[/color]\nFight: Enter when the line crosses the middle\nDodge: arrows or WASD move your heart\nEsc  pause menu (walking and the fight menu)\n\n"
	body += gold + "Info[/color]\nI  the foe's mood and what it answered, then each ally, then the map's legend; I again moves on, any other key closes it\n\n"
	body += gold + "Mouse and touch[/color]\nHover a command to pick it and read what it does; click it to use it\nClick the picture to strike when the line crosses the middle; on the title card it starts the run\nHover or tap the foe, an ally or the map for details\nRight click  step a setting back      Click beside a menu  back\nOn a touch screen (or with the flag pad) a pad shows arrows, INFO, BACK and OK"
	return {"title": "CONTROLS", "body": body, "items": [], "hint": "UP / DOWN SCROLL · ESC BACK"}


static func data(panel) -> Dictionary:
	var items := []
	if not OS.has_feature("web") and not Saves.in_memory(): # with `nosave` the saves are not in that folder
		items.append({"label": "OPEN SAVE FOLDER", "act": func(): OS.shell_open(ProjectSettings.globalize_path(Saves.dir_path))})
	items.append({"label": "RESET SETTINGS", "act": func(): panel.push(func(): return confirm(panel, "RESET SETTINGS?", "Everything on the settings pages goes back to its default.", "RESET", _do_reset.bind(panel)))})
	items.append({"label": "DELETE ALL SAVES", "act": func(): panel.push(func(): return confirm(panel, "DELETE ALL SAVES?", "Every slot, the autosave too. It can't be brought back.", "DELETE ALL", _do_delete_all.bind(panel)))})
	return {"title": "DATA", "items": items, "hint": KEYS_HINT}


static func _do_reset(panel) -> void:
	Settings.reset()
	panel.pop()
	panel.refresh()


static func _do_delete_all(panel) -> void:
	Saves.delete_all()
	panel.pop()
	panel.refresh()


# ---------------------------------------------------------------- credits

## What the embers buy: a line per boon, with its next cost. Picking one buys that rank at once.
static func legacy(panel) -> Dictionary:
	var ranks := Progress.ranks()
	var items := []
	for id in Legacy.boons():
		var rank: int = ranks.get(id, 0)
		var cost := Legacy.next_cost(id, rank)
		var name := str(Legacy.boons()[id].label)
		var shown := "%s %d/%d" % [name, rank, Legacy.top_rank(id)]
		items.append({
			"label": "%s · FULL" % shown if cost < 0 else "%s · %d EMBERS" % [shown, cost],
			"sub": Legacy.describe(id, mini(rank + 1, Legacy.top_rank(id))),
			"disabled": cost < 0 or cost > Progress.embers(),
			"act": func():
				Progress.buy(id)
				panel.refresh(),
		})
	return {"title": "LEGACY · EMBERS %d" % Progress.embers(), "items": items, "hint": KEYS_HINT + " · Every run that ends leaves embers."}


## The row that opens the achievements' own panel (view/trophy_panel.gd), which whoever owns the menu shows over it
## (`ctx.achievements`). It says how many are earned.
static func _achievements_row(ctx: Dictionary) -> Dictionary:
	return {"label": "ACHIEVEMENTS", "sub": "%d of %d earned" % [Progress.earned().size(), Achievements.ids().size()], "act": func(): ctx.achievements.call()}


## What the credits name, in full: the licences that require their text to travel with what they cover — the two fonts' SIL
## Open Font License, and the Creative Commons text the reference voices are under. Read from
## the files themselves, so the page says what a build carries (a file missing from a build says so rather than going quiet).
const LICENCE_FILES := [
	"res://assets/fonts/OFL-PressStart2P.txt",
	"res://assets/fonts/OFL-VT323.txt",
	"res://assets/LICENSES/CC-BY-4.0.txt",
]


static func licences() -> Dictionary:
	var parts := []
	for path in LICENCE_FILES:
		var title := str(path).get_file().to_upper()
		var text := FileAccess.get_file_as_string(str(path))
		parts.append("%s\n%s\n\n%s" % [title, "=".repeat(title.length()), text.strip_edges()] if text.strip_edges() != "" else "%s\n\n(missing from this build)" % title)
	return {"title": "LICENCES", "body": "\n\n".join(parts).replace("[", "[lb]"), "items": [], "hint": "UP / DOWN SCROLL · ESC BACK"}


static func credits() -> Dictionary:
	var text := FileAccess.get_file_as_string("res://assets/CREDITS.txt").replace("[", "[lb]")
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	return {"title": "CREDITS", "body": "[color=#ffd27a]Donjon %s[/color]\n\n%s\n\nThe full texts are on the LICENCES page." % [version, text], "items": [], "hint": "UP / DOWN SCROLL · ESC BACK"}
