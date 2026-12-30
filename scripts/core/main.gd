extends Node
## Screen flow: title, slots, menus, stages and the backdrop behind them.

const CAMPAIGN := ["w1s1", "w1s2", "w1s3", "w1s4", "w1boss", "w2s1", "w2s2", "w2s3", "w2s4", "w2boss"]
const PER_WORLD := 5
const BUILT_WORLDS := 2
const WORLDS := ["Sanctuary of the Emerald Nile", "Gardens of the Seven Arms", "Hyperborean Crystal Citadel",
	"Pleiadian Star Gardens", "Subterranean Agartha", "Martian Empire", "Mantid Dream Laboratory", "Terran Enclosure",
	"Orion Free Systems", "Ocean of Conditioned Worlds", "Saturnian Dominion", "Heart of the Black Cube"]

var temple: Temple
var screen: Node
var layer := CanvasLayer.new()
var session: Session
var rebinding := ""
var endless := {"depth": 1, "score": 0, "seed": 0}
var multi := {"players": 2, "kind": 0}
var last_menu := "menu"
var world := 0

func _ready() -> void:
	add_child(layer)
	for a in ["ui_accept", "ui_cancel"]:
		var b := InputEventJoypadButton.new()
		b.device = -1
		b.button_index = JOY_BUTTON_A if a == "ui_accept" else JOY_BUTTON_B
		InputMap.action_add_event(a, b)
	var args := OS.get_cmdline_user_args()
	if args.has("--shots"):
		add_child(load("res://tools/screenshots.gd").new(self))
		return
	show_screen("title")
	if args.has("--uitest") and ResourceLoader.exists("res://tools/ui_test.gd"):
		add_child(load("res://tools/ui_test.gd").new(self))
	if args.has("--smoke"):
		_smoke()

## Release check: every campaign stage must load and run in the built game.
func _smoke() -> void:
	for id in CAMPAIGN + ["w1secret", "classic1", "arena1"]:
		play(load_stage(id), {"mode": "classic"})
		await get_tree().create_timer(0.4).timeout
		print("ran ", id, " sparks=", session.sim.sparks_total, " music=", Sound.music.stream != null)
	print("smoke ok")
	get_tree().quit()

func load_stage(id: String) -> Stage:
	return Stage.load_file("res://resources/stages/%s.json" % id)

func _backdrop(shot: String) -> void:
	if not is_instance_valid(temple):
		temple = Temple.new(int(Save.data.skin))
		add_child(temple)
		temple.camera.make_current()
	temple.shot = shot
	Sound.play_music("title")

func _clear() -> void:
	get_tree().paused = false
	if is_instance_valid(screen):
		screen.queue_free()
	screen = null
	if is_instance_valid(session):
		session.queue_free()
	session = null

func show_screen(name: String, arg: Variant = null) -> void:
	_clear()
	rebinding = ""
	if name == "editor":
		if is_instance_valid(temple):
			temple.queue_free()
		screen = Editor.new(self)
		layer.add_child(screen)
		last_menu = "editor"
		return
	_backdrop({"title": "title", "gallery": "gallery_goddess", "cinematic": "cinematic"}.get(name, "menu"))
	var root := UI.root()
	layer.add_child(root)
	screen = root
	call("_screen_" + name, root, arg)

func _unhandled_input(e: InputEvent) -> void:
	if rebinding != "":
		var code := -1
		if e is InputEventKey and e.pressed:
			code = e.physical_keycode
			if code != KEY_ESCAPE:
				Config.rebind(rebinding, "key", code)
		elif e is InputEventJoypadButton and e.pressed:
			Config.rebind(rebinding, "pad", e.button_index)
		else:
			return
		rebinding = ""
		get_viewport().set_input_as_handled()
		show_screen("controls")
		return
	if is_instance_valid(session) or screen is Editor or not is_instance_valid(screen):
		return
	if e.is_action_pressed("ui_cancel") and screen.has_meta("back"):
		Sound.sfx("back")
		get_viewport().set_input_as_handled()
		show_screen(screen.get_meta("back"))

# ---------------------------------------------------------------- screens

func _screen_title(root: Control, _a: Variant) -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 8
	root.add_child(v)
	v.add_child(UI.label("MIN-HAPI", 52, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label("LABYRINTHS OF THE MULTIVERSE", 20, Color(0.5, 1.0, 0.78), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label("The Pleiadian Wars  -  Adventures of the Wandering Spark", 11, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER))
	var b := UI.button("Press Start", func(): show_screen("slots"), 190)
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.anchor_top = 0.88
	b.anchor_bottom = 0.88
	b.offset_left = -95
	b.offset_right = 95
	root.add_child(b)
	b.grab_focus.call_deferred()

func _screen_slots(root: Control, _a: Variant) -> void:
	root.set_meta("back", "title")
	var items: Array = []
	for i in 3:
		var d := Save.read_slot(i)
		var text := "Slot %d  -  New pilgrimage" % (i + 1)
		if not d.is_empty():
			text = "Slot %d  -  %d%%  %d pts" % [i + 1, completion(d), int(d.total_score)]
		items.append(UI.button(text, func():
			Save.use_slot(i)
			if Save.data.stages.is_empty():
				show_screen("difficulty")
			else:
				show_screen("menu"), 290))
		if not d.is_empty():
			var del := UI.button("Erase slot %d" % (i + 1), func(): pass, 290)
			del.pressed.connect(func():
				if del.text.begins_with("Really"):
					Save.erase(i)
					show_screen("slots")
				else:
					del.text = "Really erase slot %d?" % (i + 1))
			items.append(del)
	UI.panel(root, "Choose a save", items, 0, true)

static func completion(d: Dictionary) -> int:
	var done := 0
	var total := CAMPAIGN.size() * 2 + 2
	for id in CAMPAIGN:
		if d.stages.has(id):
			done += 1
			if int(d.stages[id].get("rating", 0)) >= 3:
				done += 1
	if d.stages.has("w1secret"):
		done += 2
	return done * 100 / total

func _screen_difficulty(root: Control, _a: Variant) -> void:
	root.set_meta("back", "slots" if Save.data.stages.is_empty() else "menu")
	var items: Array = []
	for d in [["pilgrim", "Pilgrim - gentle, five lives"], ["guardian", "Guardian - three lives"], ["liberator", "Liberator - swift, two lives"]]:
		items.append(UI.button(("> " if Save.data.difficulty == d[0] else "") + d[1], func():
			Save.data.difficulty = d[0]
			Save.write()
			show_screen("menu"), 290))
	if int(Save.data.ng_plus) > 0:
		var ng := UI.button("New Game+ speed: %s" % ("on" if int(Save.data.ng_plus) > 1 else "off"), func(): pass, 290)
		ng.pressed.connect(func():
			Save.data.ng_plus = 1 if int(Save.data.ng_plus) > 1 else 2
			ng.text = "New Game+ speed: %s" % ("on" if int(Save.data.ng_plus) > 1 else "off")
			Save.write())
		items.append(ng)
	UI.panel(root, "Difficulty", items, 0, true)

func _screen_menu(root: Control, _a: Variant) -> void:
	root.set_meta("back", "title")
	last_menu = "menu"
	UI.panel(root, "Sanctuary", [
		UI.button("Story Adventure", func(): show_screen("worlds")),
		UI.button("Other Modes", func(): show_screen("modes")),
		UI.button("Labyrinth Maker", func(): show_screen("editor")),
		UI.button("Encyclopedia", func(): show_screen("encyclopedia")),
		UI.button("Gallery", func(): show_screen("gallery")),
		UI.button("High Scores", func(): show_screen("scores")),
		UI.button("Difficulty: %s" % String(Save.data.difficulty).capitalize(), func(): show_screen("difficulty")),
		UI.button("Settings", func(): show_screen("settings")),
		UI.button("Credits", func(): show_screen("credits")),
		UI.button("Quit", func(): get_tree().quit()),
	], 0, true)

func _screen_worlds(root: Control, _a: Variant) -> void:
	root.set_meta("back", "menu")
	var items: Array = []
	for i in WORLDS.size():
		var open: bool = i < BUILT_WORLDS and unlocked(i * PER_WORLD)
		var note := "" if open else ("  (clear World %d)" % i if i < BUILT_WORLDS else "  (sealed)")
		var b := UI.button("%d. %s%s" % [i + 1, WORLDS[i], note], func():
			world = i
			show_screen("stages"), 340)
		b.disabled = not open
		b.add_theme_font_size_override("font_size", 13)
		items.append(b)
	items.append(UI.label("Worlds III-XII are not built yet.", 11, Color(0.7, 0.75, 0.9)))
	UI.panel(root, "Worlds", items, 340, true)

func unlocked(i: int) -> bool:
	return i == 0 or Save.done(CAMPAIGN[i - 1])

func _screen_stages(root: Control, _a: Variant) -> void:
	root.set_meta("back", "worlds")
	last_menu = "stages"
	var items: Array = []
	for i in range(world * PER_WORLD, (world + 1) * PER_WORLD):
		var st := load_stage(CAMPAIGN[i])
		var rec: Dictionary = Save.data.stages.get(CAMPAIGN[i], {})
		var b := UI.button("%s  %s" % [st.data.name, "*".repeat(int(rec.get("rating", 0)))], func(): play_story(i), 320)
		b.disabled = not unlocked(i)
		b.add_theme_font_size_override("font_size", 14)
		items.append(b)
	if world != 0:
		UI.panel(root, "Seven Arms", items, 0, true)
		return
	var secret_open: bool = Save.data.scarabs.size() >= 3
	var s := UI.button("The Twofold Court (secret)" if secret_open else "??? - find %d more scarabs" % (3 - Save.data.scarabs.size()), func():
		play(load_stage("w1secret"), {"mode": "story"}), 320)
	s.disabled = not secret_open
	s.add_theme_font_size_override("font_size", 14)
	items.append(s)
	UI.panel(root, "Emerald Nile", items, 0, true)

func _screen_modes(root: Control, _a: Variant) -> void:
	root.set_meta("back", "menu")
	last_menu = "modes"
	UI.panel(root, "Modes", [
		UI.button("Classic Labyrinth", func(): play(load_stage("classic1"), {"mode": "classic"})),
		UI.button("Endless Multiverse", func():
			endless = {"depth": 1, "score": 0, "seed": randi()}
			play_endless()),
		UI.button("Time Trial", func(): show_screen("pick", "time")),
		UI.button("Sacred Scarab Challenge", func(): show_screen("pick", "scarab")),
		UI.button("Local Multiplayer", func(): show_screen("multi")),
	], 0, true)

func _screen_pick(root: Control, mode: Variant) -> void:
	root.set_meta("back", "modes")
	var items: Array = []
	for id: String in CAMPAIGN.filter(func(c): return not c.ends_with("boss")):
		var st := load_stage(id)
		var b := UI.button(st.data.name, func():
			if mode == "time":
				play(load_stage(id), {"mode": "time"})
			else:
				play(scarab_stage(id), {"mode": "scarab", "lives": 1, "limit": 100.0}), 300)
		b.disabled = not Save.done(id)
		items.append(b)
	items.append(UI.label("Clear a stage in Story to open it here." if mode == "time" else
		"One life, 100 seconds, three extra scarabs.", 11, Color(0.7, 0.75, 0.9)))
	UI.panel(root, "Time Trial" if mode == "time" else "Scarab Challenge", items, 320, true)

## A campaign stage with three more scarabs hidden in its far corners.
func scarab_stage(id: String) -> Stage:
	var st := load_stage(id)
	var rows: Array = st.data.rows.duplicate()
	var placed := 0
	for spot in [[1, 1], [st.w - 2, 1], [1, st.h - 2], [st.w - 2, st.h - 2], [st.w / 2, 3]]:
		var row: String = rows[spot[1]]
		if placed < 3 and row[spot[0]] in [".", "A", "L", "C"]:
			rows[spot[1]] = row.substr(0, spot[0]) + "S" + row.substr(spot[0] + 1)
			placed += 1
	st.data.rows = rows
	st.data.name = "Scarab Challenge: " + st.data.name
	st.data.id = "scarab_" + id
	return st

func _screen_multi(root: Control, _a: Variant) -> void:
	root.set_meta("back", "modes")
	var kinds := ["Cooperative", "Versus score", "Chase the Spark"]
	var n := UI.button("Players: %d" % multi.players, func(): pass, 300)
	n.pressed.connect(func():
		multi.players = 2 + (multi.players - 1) % 3
		n.text = "Players: %d" % multi.players)
	var k := UI.button("Game: " + kinds[multi.kind], func(): pass, 300)
	k.pressed.connect(func():
		multi.kind = (multi.kind + 1) % 3
		k.text = "Game: " + kinds[multi.kind])
	UI.panel(root, "Local Multiplayer", [n, k,
		UI.button("Begin", func():
			play(load_stage("arena1"), {"mode": "multi", "players": multi.players,
				"versus": multi.kind == 1, "chase": multi.kind == 2}), 300),
		UI.paragraph("P1 WASD, P2 arrows, P3 IJKL, P4 numpad 8456, or gamepads 1-4. In Chase, the last player is the Archon.", 290, 11),
	], 0, true)

func _screen_settings(root: Control, _a: Variant) -> void:
	root.set_meta("back", "menu")
	var items: Array = []
	for pair in [["music", "Music"], ["sfx", "Effects"]]:
		var b := UI.button("%s: %d%%" % [pair[1], roundi(Config.values[pair[0]] * 100)], func(): pass, 300)
		b.pressed.connect(func():
			var v: float = Config.values[pair[0]]
			Config.values[pair[0]] = 0.0 if v >= 0.99 else minf(1.0, v + 0.2)
			b.text = "%s: %d%%" % [pair[1], roundi(Config.values[pair[0]] * 100)]
			Sound.apply()
			Config.save())
		items.append(b)
	for t in [["widescreen", "Screen", "16:9", "4:3"], ["sharp", "Resolution", "Window native", "640x480"],
			["fullscreen", "Display", "Fullscreen", "Window"], ["cam_rotate", "Camera turning", "On", "Off"]]:
		var b := UI.button("%s: %s" % [t[1], t[2] if Config.values[t[0]] else t[3]], func(): pass, 300)
		b.pressed.connect(func():
			Config.values[t[0]] = not Config.values[t[0]]
			b.text = "%s: %s" % [t[1], t[2] if Config.values[t[0]] else t[3]]
			Config.apply_video()
			Config.save())
		items.append(b)
	items.append(UI.button("Controls", func(): show_screen("controls"), 300))
	UI.panel(root, "Settings", items, 0, true)

func _screen_controls(root: Control, _a: Variant) -> void:
	root.set_meta("back", "settings")
	var items: Array = []
	for a in Config.ACTIONS:
		var names: Array = []
		for e in InputMap.action_get_events(a):
			if e is InputEventKey:
				names.append(OS.get_keycode_string(e.physical_keycode))
			elif e is InputEventJoypadButton:
				names.append("Pad %d" % e.button_index)
		var b := UI.button("%s:  %s" % [String(a).capitalize(), " / ".join(PackedStringArray(names))], func(): pass, 340)
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func():
			b.text = "Press a key or pad button..."
			# Wait a frame so the confirming press is not captured.
			(func(): rebinding = a).call_deferred())
		items.append(b)
	items.append(UI.button("Restore defaults", func():
		Config.values.bindings = {}
		Config.build_input_map()
		Config.save()
		show_screen("controls"), 340))
	UI.panel(root, "Controls", items, 340, true)

func lore_open(entry: Dictionary) -> bool:
	match entry.need:
		"": return true
		"scarab": return not Save.data.scarabs.is_empty()
		"fragment": return Save.done("w1secret") or Save.done("w1s4")
	return Save.done(entry.need)

func _screen_encyclopedia(root: Control, _a: Variant) -> void:
	root.set_meta("back", "menu")
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://resources/config/lore.json"))
	var items: Array = []
	for e in all:
		var b := UI.button(e.title if lore_open(e) else "- sealed -", func(): show_screen("entry", e), 280)
		b.disabled = not lore_open(e)
		items.append(b)
	UI.panel(root, "Multiverse Encyclopedia", items, 320, true)

func _screen_entry(root: Control, e: Variant) -> void:
	root.set_meta("back", "encyclopedia")
	UI.panel(root, e.title, [UI.paragraph(e.text, 330), UI.button("Return", func(): show_screen("encyclopedia"), 330)], 0, true)

func _screen_gallery(root: Control, _a: Variant) -> void:
	root.set_meta("back", "menu")
	var items: Array = []
	for i in Khepru.SKINS.size():
		var s: Dictionary = Khepru.SKINS[i]
		var open: bool = int(Save.data.crystals) >= s.need
		var b := UI.button(s.name if open else "%s - %d crystals" % [s.name, s.need], func():
			Save.data.skin = i
			Save.write()
			temple.queue_free()
			temple = null
			show_screen("gallery"), 250)
		b.disabled = not open
		items.append(b)
	for v in [["goddess", "View the Goddess"], ["khepru", "View Khepru"]]:
		items.append(UI.button(v[1], func(): temple.shot = "gallery_" + v[0], 250))
	for c in [["intro", "Cinematic: The Waking"], ["ending", "Cinematic: A New Morning"]]:
		var b := UI.button(c[1], func(): show_screen("cinematic", c[0]), 250)
		b.disabled = c[0] == "ending" and not Save.done("w1boss")
		items.append(b)
	items.append(UI.label("Crystals held: %d" % int(Save.data.crystals), 12, UI.GOLD))
	for it in items:
		it.add_theme_font_size_override("font_size", 12)
	var box := UI.panel(root, "Gallery", items, 0, false)
	var holder: Control = box.get_parent().get_parent().get_parent()
	holder.anchor_right = 0.42

func _screen_cinematic(root: Control, which: Variant) -> void:
	var lines: Array = [
		{"who": "Narrator", "text": "In the age of the Pleiadian Wars, the Mantid Architects and the Empire of Mars folded living worlds into labyrinths."},
		{"who": "Narrator", "text": "Each was pinned by the Black Cube, and ran upon one lie: that what is here has always been, and will not cease."},
		{"who": "Min-Hapi", "text": "I will not break these worlds, for people live in them. I will send something small enough to walk their roads."},
		{"who": "Khepru", "text": "( a golden eye opening )  ...?"},
		{"who": "Min-Hapi", "text": "Yes. You. Go gently, gather what was scattered, and leave the doors open behind you."}]
	if which == "ending":
		lines = load_stage("w1boss").data.outro
	var d := Dialog.new(lines)
	d.speaker.connect(func(who): temple.shot = "khepru" if who == "Khepru" else "goddess")
	d.finished.connect(func(): show_screen.call_deferred("gallery"))
	root.add_child(d)

func _screen_scores(root: Control, _a: Variant) -> void:
	root.set_meta("back", "menu")
	var items: Array = []
	var tables := [["endless", "Endless"], ["classic classic1", "Classic"]]
	for id in CAMPAIGN:
		tables.append(["story " + id, load_stage(id).data.name])
		tables.append(["time " + id, "Time: " + load_stage(id).data.name])
	for t in tables:
		var list := Save.scores(t[0])
		if list.is_empty():
			continue
		items.append(UI.label(t[1], 14, UI.GOLD))
		for e in list.slice(0, 3):
			items.append(UI.label("   %s   %s" % [e.name, ("%.1f s" % e.value) if t[0].begins_with("time") else str(int(e.value))], 12))
	if items.is_empty():
		items.append(UI.label("No scores yet."))
	items.append(UI.button("Return", func(): show_screen("menu"), 300))
	UI.panel(root, "High Scores", items, 330, true)

func _screen_credits(root: Control, _a: Variant) -> void:
	root.set_meta("back", "menu")
	UI.panel(root, "Credits", [
		UI.paragraph("World of The Pleiadian Wars by The Logos / Moshe Reed.\n\nMin-Hapi: Labyrinths of the Multiverse. Code, models, textures, music and sound were generated for this project with Claude Code.\n\nBuilt with Godot Engine (MIT).\nCinzel typeface by Natanael Gama (SIL OFL 1.1).\n\nAn independent work. Not affiliated with Sega or any arcade publisher.", 340, 13),
		UI.button("Return", func(): show_screen("menu"), 340),
	], 0, true)

# ---------------------------------------------------------------- playing

func play(stage: Stage, cfg: Dictionary) -> void:
	_clear()
	if is_instance_valid(temple):
		temple.queue_free()
		temple = null
	cfg.stage = stage
	if not cfg.has("difficulty"):
		cfg.difficulty = Save.data.difficulty
	if cfg.get("mode", "") == "story" and int(Save.data.ng_plus) > 1:
		cfg.speed_scale = 1.15
	cfg.on_done = func(result: String, sim: Sim): _finished.call_deferred(result, sim, stage, cfg)
	session = Session.new(self, cfg)
	add_child(session)

func play_story(i: int) -> void:
	world = i / PER_WORLD
	play(load_stage(CAMPAIGN[i]), {"mode": "story", "index": i, "has_next": i < CAMPAIGN.size() - 1})

func play_endless() -> void:
	play(MazeGen.make(endless.depth, endless.seed + endless.depth * 977), {"mode": "endless", "depth": endless.depth,
		"carried": endless.score, "has_next": true, "speed_scale": 1.0 + minf(0.3, endless.depth * 0.025)})

func _finished(result: String, sim: Sim, stage: Stage, cfg: Dictionary) -> void:
	var mode: String = cfg.mode
	match result:
		"next":
			if mode == "endless":
				endless.depth += 1
				endless.score += sim.players[0].score
				play_endless()
			else:
				play_story(cfg.index + 1)
		"retry":
			var again := cfg.duplicate()
			play(stage, again)
		_:
			match mode:
				"editor": show_screen("editor")
				"story": show_screen("stages")
				_: show_screen("modes")
