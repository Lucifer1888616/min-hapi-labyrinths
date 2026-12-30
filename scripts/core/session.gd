class_name Session
extends Node
## One stage from dialogue to results. Owns the Sim, its view and the HUD.

const POWER_TEXT := ["", "RADIANCE - hunters flee. Absorb them!", "DISCERNMENT - false walls are revealed",
	"COMPASSION - walk into cages to open them", "TRANSFORMATION - choking reeds become lotus paths",
	"EQUILIBRIUM - sacred fire cannot harm you", "CONTINUITY - press Action to shift realities",
	"LIBERATION - break the black anchors"]

var main: Node
var cfg: Dictionary
var stage: Stage
var sim: Sim
var view: MazeView
var cam: CameraRig
var hud: Hud
var layer := CanvasLayer.new()
var state := "intro"
var timer := 0.0
var held_order: Array = [[], [], [], []]
var pause_menu: Control
var demo_bot: Bot

## cfg: stage (Stage), mode, difficulty, players, versus, chase, speed_scale,
## lives (override), limit (seconds), on_done: Callable(result: String)
func _init(p_main: Node, p_cfg: Dictionary) -> void:
	main = p_main
	cfg = p_cfg
	stage = cfg.stage

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var opts := {"players": cfg.get("players", 1), "chase": cfg.get("chase", false),
		"speed_scale": cfg.get("speed_scale", 1.0), "seed": randi()}
	sim = Sim.new().setup(stage, cfg.get("difficulty", "guardian"), opts)
	if cfg.has("lives"):
		for p in sim.players:
			p.lives = cfg.lives
	view = MazeView.new(sim, int(Save.data.skin))
	view.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(view)
	cam = CameraRig.new(sim, view)
	add_child(cam)
	cam.make_current()
	add_child(layer)
	hud = Hud.new(sim, stage.data.get("name", "Labyrinth"))
	layer.add_child(hud)
	Sound.play_music(stage.data.get("music", "sanctuary"))
	var intro: Array = stage.data.get("intro", [])
	if cfg.get("mode", "story") == "story" and not intro.is_empty():
		_dialog(intro, _ready_up)
	else:
		_ready_up()

func _dialog(lines: Array, then: Callable) -> void:
	state = "dialog"
	var d := Dialog.new(lines)
	layer.add_child(d)
	d.finished.connect(func():
		# Deferred so the closing key press does not leak into play.
		then.call_deferred())

func _ready_up() -> void:
	state = "ready"
	timer = 2.0
	cam.intro = 2.0
	hud.flash(stage.data.get("name", "Labyrinth"), 2.0)
	Sound.sfx("ready")

func _read_dir(i: int) -> Vector2i:
	var pressed: Array[Vector2i] = []
	if sim.players.size() == 1:
		var names := ["up", "left", "down", "right"]
		for k in 4:
			if Input.is_action_pressed(names[k]):
				pressed.append(Sim.DIRS[k])
	else:
		var keys: Array = Config.P_KEYS[i]
		var pads := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT]
		var stick := Vector2(Input.get_joy_axis(i, JOY_AXIS_LEFT_X), Input.get_joy_axis(i, JOY_AXIS_LEFT_Y))
		for k in 4:
			if Input.is_physical_key_pressed(keys[k]) or Input.is_joy_button_pressed(i, pads[k]) or stick.dot(Vector2(Sim.DIRS[k])) > 0.55:
				pressed.append(Sim.DIRS[k])
	# The most recently pressed direction wins.
	var order: Array = held_order[i]
	for d in order.duplicate():
		if not pressed.has(d):
			order.erase(d)
	for d in pressed:
		if not order.has(d):
			order.append(d)
	return order.back() if not order.is_empty() else Vector2i.ZERO

func _physics_process(dt: float) -> void:
	if get_tree().paused:
		return
	match state:
		"ready":
			timer -= dt
			if timer <= 0.0:
				state = "play"
		"play":
			for i in sim.players.size():
				var d := _read_dir(i)
				sim.set_input(i, cam.to_grid(d) if d != Vector2i.ZERO else d)
			sim.step(dt)
			_events()
			if cfg.has("limit") and sim.time > cfg.limit and not sim.won:
				sim.lost = true
				_end("lose")
		"ending":
			timer -= dt
			if timer <= 0.0:
				_results()

func _events() -> void:
	var events := sim.events.duplicate()
	sim.events.clear()
	for ev in events:
		view.handle(ev)
		var t: String = ev.type
		match t:
			"spark": Sound.sfx("spark", 1.0 + 0.04 * (sim.sparks_left % 3))
			"ankh", "radiance": Sound.sfx("ankh")
			"crystal", "scarab", "lotus", "fragment", "item_spawn": Sound.sfx("item")
			"shrine": Sound.sfx("shrine")
			"cage": Sound.sfx("cage")
			"anchor", "boss_hit": Sound.sfx("stun", 0.7)
			"eat": Sound.sfx("eat")
			"push", "transform": Sound.sfx("push")
			"gate", "shift": Sound.sfx("gate")
			"teleport": Sound.sfx("teleport")
			"death": Sound.sfx("death")
			"shield_break": Sound.sfx("shield")
			"exit_open":
				Sound.sfx("exit")
				hud.flash("The way is open!")
			"phase": Sound.sfx("phase")
			"denied": Sound.sfx("denied")
			"boss_telegraph": Sound.sfx("telegraph")
			"boss_charge": Sound.sfx("charge")
			"boss_thud": Sound.sfx("thud")
			"thorn_grow": Sound.sfx("push", 1.4)
			"boss_exposed":
				Sound.sfx("stun")
				hud.flash("The anchors are broken. Touch it!", 2.5)
			"boss_stunned":
				Sound.sfx("stun")
				hud.flash("Dazed! Touch him!", 2.5)
		if t == "power":
			hud.flash(POWER_TEXT[ev.power], 3.0)
		elif t == "scarab":
			hud.flash("Sacred Scarab!")
		elif t == "fragment":
			hud.flash("A Black Cube Fragment")
		elif t == "eat":
			hud.flash("+%d" % ev.points, 0.8)
		elif t == "win" or t == "lose":
			_end(t)

func _end(what: String) -> void:
	if state == "ending":
		return
	state = "ending"
	timer = 2.2 if what == "win" else 1.6
	if what == "win":
		Sound.play_music("victory")
		var chasing: bool = sim.players.size() > 1
		hud.flash("LIBERATED!" if not chasing else "ROUND OVER", 3.0)
	else:
		hud.flash("The spark gutters...", 3.0)

func _results() -> void:
	state = "results"
	var mode: String = cfg.get("mode", "story")
	var outro: Array = stage.data.get("outro", [])
	if sim.won and mode == "story" and not outro.is_empty():
		_dialog(outro, _score_card)
	else:
		_score_card()

func _score_card() -> void:
	state = "results"
	var mode: String = cfg.get("mode", "story")
	var id: String = stage.data.get("id", "custom")
	var p := sim.players[0]
	var rows: Array = []
	if sim.players.size() > 1:
		var order := sim.players.duplicate()
		order.sort_custom(func(a, b): return a.score > b.score)
		for q in order:
			rows.append(UI.label("%s   %d" % ["Archon" if q.kind == "hunter" else "Player %d" % (q.index + 1), q.score], 16))
		if not cfg.get("versus", false) and not cfg.get("chase", false):
			rows.append(UI.label("Together: %d" % sim.players.reduce(func(a, q): return a + q.score, 0), 16, UI.GOLD))
	elif sim.won:
		var bonus := maxi(0, int(stage.data.get("par", 90) - sim.time)) * 20 + p.lives * 500
		p.score += bonus
		rows.append(UI.label("Time  %.1f s     Bonus  %d" % [sim.time, bonus], 14))
		rows.append(UI.label("Score  %d" % p.score, 20, UI.GOLD))
		match mode:
			"story":
				var rating: int = Save.record(id, sim.time, p.score, sim.deaths, stage.data.get("par", 90), sim.scarabs_got > 0)
				rows.append(UI.label("Rating  %s" % "* ".repeat(rating), 20, UI.GOLD))
				Save.data.crystals = int(Save.data.crystals) + _count("crystal")
				if sim.boss != null:
					Save.data.ng_plus = maxi(1, int(Save.data.ng_plus))
				Save.write()
				Save.add_score("story " + id, "Slot %d" % (Save.slot + 1), p.score)
			"time":
				Save.add_score("time " + id, "Slot %d" % (Save.slot + 1), snappedf(sim.time, 0.1), true)
				rows.append(UI.label("Best  %.1f s" % Save.scores("time " + id)[0].value, 14))
			"classic", "scarab":
				Save.add_score(mode + " " + id, "Slot %d" % (Save.slot + 1), p.score)
			"endless":
				Save.add_score("endless", "Depth %d" % cfg.depth, p.score + cfg.get("carried", 0))
	else:
		rows.append(UI.label("Score  %d" % p.score, 18))
		if mode == "endless":
			Save.add_score("endless", "Depth %d" % cfg.depth, p.score + cfg.get("carried", 0))
	var done: Callable = cfg.on_done
	if sim.won and cfg.has("has_next"):
		rows.append(UI.button("Continue", func(): done.call("next", sim)))
	rows.append(UI.button("Try again", func(): done.call("retry", sim)))
	rows.append(UI.button("Leave", func(): done.call("quit", sim)))
	var root := UI.root()
	layer.add_child(root)
	UI.panel(root, "Victory" if sim.won else "Defeat", rows)

func _count(item: String) -> int:
	var total := 0
	for y in stage.h:
		for x in stage.w:
			if Stage.ITEMS.get(stage.char_at(x, y), "") == item and not sim.items.has(Vector2i(x, y)):
				total += 1
	return total

func _unhandled_input(e: InputEvent) -> void:
	if state in ["dialog", "results"]:
		return
	if e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_pause(not get_tree().paused)
	elif get_tree().paused:
		if e.is_action_pressed("ui_cancel"):
			_pause(false)
	elif e.is_action_pressed("cam_left") and Config.values.cam_rotate and sim.players.size() == 1:
		cam.turn(-1)
	elif e.is_action_pressed("cam_right") and Config.values.cam_rotate and sim.players.size() == 1:
		cam.turn(1)
	elif e.is_action_pressed("action") and state == "play":
		sim.toggle_phase()

func _pause(on: bool) -> void:
	get_tree().paused = on
	if is_instance_valid(pause_menu):
		pause_menu.queue_free()
	if not on:
		return
	pause_menu = UI.root()
	layer.add_child(pause_menu)
	var done: Callable = cfg.on_done
	var vol := func(key: String, label: String) -> Button:
		var b := UI.button("%s: %d%%" % [label, roundi(Config.values[key] * 100)], func(): pass)
		b.pressed.connect(func():
			Config.values[key] = 0.0 if Config.values[key] >= 0.99 else minf(1.0, Config.values[key] + 0.2)
			b.text = "%s: %d%%" % [label, roundi(Config.values[key] * 100)]
			Sound.apply()
			Config.save())
		return b
	UI.panel(pause_menu, "Paused", [
		UI.button("Resume", func(): _pause(false)),
		UI.button("Restart stage", func():
			_pause(false)
			done.call("retry", sim)),
		vol.call("music", "Music"), vol.call("sfx", "Effects"),
		UI.button("Leave stage", func():
			_pause(false)
			done.call("quit", sim)),
		UI.label("Move: arrows / WASD / stick\nTurn camera: Q E / shoulders", 11, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER),
	])
