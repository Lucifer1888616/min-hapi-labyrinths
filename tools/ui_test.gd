extends Node
## End-to-end interface run:  godot --headless --path . -- --uitest
## Overwrites save slot 3, so run it with a throwaway HOME (tools/test.sh does).

var main: Node
var fails := 0

func _init(p_main: Node) -> void:
	main = p_main

func _ready() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("  UI FAIL: ", what)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func buttons(n: Node, out: Array = []) -> Array:
	if n is Button:
		out.append(n)
	for c in n.get_children():
		if not c.is_queued_for_deletion():
			buttons(c, out)
	return out

func press(text: String) -> bool:
	for b in buttons(main):
		if b.text.trim_prefix("> ").begins_with(text) and not b.disabled:
			b.pressed.emit()
			return true
	check(false, "no button '%s'" % text)
	return false

func tap(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
	await wait(0.15)

func finish_stage() -> void:
	var s: Session = main.session
	for i in 40:
		if s.state != "dialog":
			break
		await tap("back")
	var bot := Bot.new(s.sim)
	bot.attach()
	var t := 0.0
	while s.state != "ending" and s.state != "results" and t < 150.0:
		s.sim.players[0].invuln = 1.0
		await wait(0.1)
		t += 0.1
	for i in 40:
		await wait(0.2)
		if s.state == "dialog":
			await tap("back")
		if not buttons(s).is_empty():
			break
	check(s.sim.won, "stage %s won through the session" % s.stage.data.get("id"))
	check(s.state == "results", "results card reached (state %s)" % s.state)
	print("  played %s: won=%s state=%s sparks_left=%d lives=%d" % [s.stage.data.get("id"), s.sim.won, s.state, s.sim.sparks_left, s.sim.players[0].lives])

func _run() -> void:
	Engine.max_fps = 0   # with --fixed-fps this runs as fast as the machine can
	Save.data = Save.blank()
	Save.erase(2)
	await wait(0.3)
	press("Press Start")
	await wait(0.2)
	press("Slot 3")
	await wait(0.2)
	press("Guardian")
	await wait(0.2)
	for label in ["Other Modes", "Encyclopedia", "Gallery", "High Scores", "Settings", "Credits", "Difficulty"]:
		main.show_screen("menu")
		await wait(0.2)
		press(label)
		await wait(0.3)
	main.show_screen("controls")
	await wait(0.2)
	for name in ["multi", "modes", "cinematic"]:
		main.show_screen(name, "intro" if name == "cinematic" else null)
		await wait(0.3)

	main.show_screen("menu")
	await wait(0.2)
	press("Story Adventure")
	await wait(0.2)
	press("1.")
	await wait(0.2)
	press("The Lotus Causeway")
	await wait(0.5)
	check(is_instance_valid(main.session), "story session starts")
	# Pause and resume.
	for i in 10:
		if main.session.state == "dialog":
			await tap("back")
	await tap("pause")
	check(get_tree().paused, "pause")
	await tap("pause")
	check(not get_tree().paused, "resume")
	await finish_stage()
	check(Save.done("w1s1"), "progress recorded")
	check(Save.read_slot(2).stages.has("w1s1"), "progress written to disk and read back")
	press("Continue")
	await wait(0.5)
	check(main.session.stage.data.id == "w1s2", "continue goes to the next stage")

	for i in [1, 2, 3, 4]:
		main.play_story(i)
		await wait(0.3)
		await finish_stage()
	check(Save.done("w1boss") and int(Save.data.ng_plus) >= 1, "boss clear unlocks New Game+")

	# World II, carrying straight on from World I.
	for i in range(5, 10):
		main.play_story(i)
		await wait(0.3)
		await finish_stage()
	check(Save.done("w2boss"), "World II can be cleared")
	main.world = 1
	main.show_screen("stages")
	await wait(0.3)
	press("The Thorn Sovereign")
	await wait(0.3)

	main.endless = {"depth": 1, "score": 0, "seed": 5}
	main.play_endless()
	await wait(0.3)
	await finish_stage()
	press("Continue")
	await wait(0.5)
	check(main.endless.depth == 2, "endless goes deeper")
	main.play(main.scarab_stage("w1s1"), {"mode": "scarab", "lives": 1, "limit": 100.0})
	await wait(0.5)
	check(main.session.sim.scarabs_total >= 3, "scarab challenge adds scarabs")
	main.play(main.load_stage("w1s1"), {"mode": "time"})
	await wait(0.3)
	await finish_stage()
	check(not Save.scores("time w1s1").is_empty(), "time trial records a time")
	for kind in 3:
		main.play(main.load_stage("arena1"), {"mode": "multi", "players": 4, "versus": kind == 1, "chase": kind == 2})
		await wait(3.0)
		check(main.session.sim.players.size() == 4, "multiplayer seats four")

	main.show_screen("editor")
	await wait(0.3)
	var ed: Editor = main.screen
	check(ed.check(), "editor's starting layout validates")
	ed.save()
	check(FileAccess.file_exists(Editor.SLOT), "editor saves")
	ed.test_play()
	await wait(0.5)
	check(is_instance_valid(main.session), "editor test play starts")
	print("UI test: %d failures" % fails)
	get_tree().quit(1 if fails else 0)
