extends SceneTree
## godot --headless --path . -s tests/run_tests.gd

var fails := 0
var checks := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("  FAIL: ", what)

func _initialize() -> void:
	var files := DirAccess.get_files_at("res://resources/stages")
	check(files.size() >= 8, "stage files present")
	for f in files:
		if not f.ends_with(".json"):
			continue
		var st := Stage.load_file("res://resources/stages/" + f)
		var v := Validator.validate(st)
		check(v.ok, "%s validates: %s" % [f, v.errors])
		if not v.ok or st.data.get("mode", "") == "multi":
			continue
		_playthrough(f, st)
	_rules()
	if ResourceLoader.exists("res://tests/test_extra.gd"):
		load("res://tests/test_extra.gd").new().run(self)
	print("%d checks, %d failures" % [checks, fails])
	quit(1 if fails else 0)

## The bot finishes each campaign stage through the real rules, without enemies
## (the boss stage keeps its boss, since beating it is the objective).
func _playthrough(f: String, st: Stage) -> void:
	var boss_stage := f.contains("boss")
	var sim := Sim.new().setup(st, "pilgrim", {"no_enemies": not boss_stage})
	var bot := Bot.new(sim)
	bot.attach()
	var steps := 0
	while not sim.won and not sim.lost and steps < 60 * 600:
		if boss_stage:
			sim.players[0].invuln = 1.0   # proves the mechanics, not the balance
		sim.step(1.0 / 60.0)
		sim.events.clear()
		steps += 1
	check(sim.won, "%s can be finished (sparks %d left, anchors %d, at %s, lives %d, boss_hp %d)" % [
		f, sim.sparks_left, sim.anchors_left, sim.players[0].cell, sim.players[0].lives, sim.boss_hp])
	print("  %-14s finished in %5.1fs  score %d  deaths %d" % [f, sim.time, sim.players[0].score, sim.deaths])

func _make(rows: Array, o := {}) -> Sim:
	return Sim.new().setup(Stage.from_dict({"rows": rows}), "guardian", o)

func _run(sim: Sim, held: Vector2i, seconds: float) -> void:
	for i in int(seconds * 60):
		sim.set_input(0, held)
		sim.step(1.0 / 60.0)

func _rules() -> void:
	# Buffered turn: ask for Down before the junction, take it on arrival.
	var s := _make(["######", "#K...#", "###.##", "###.##", "######"])
	_run(s, Vector2i.RIGHT, 0.1)
	_run(s, Vector2i.DOWN, 0.05)
	_run(s, Vector2i.ZERO, 1.2)
	check(s.players[0].cell == Vector2i(3, 3), "buffered turn, got %s" % s.players[0].cell)

	s = _make(["#######", "#KX P.#", "#######"])
	_run(s, Vector2i.RIGHT, 0.6)
	check(s.blocks[0] == Vector2i(4, 1) or s.blocks[0] == Vector2i(3, 1), "block is pushed")

	s = _make(["#######", "#K.W..E", "#######"])
	_run(s, Vector2i.RIGHT, 1.5)
	check(s.players[0].cell == Vector2i(2, 1), "illusory wall is solid without Discernment")
	s.powers[2] = true
	_run(s, Vector2i.ZERO, 0.1)
	_run(s, Vector2i.RIGHT, 1.5)
	check(s.players[0].cell.x >= 5, "Discernment opens it")

	s = _make(["#######", "#K~...#", "#######"])
	_run(s, Vector2i.ZERO, 1.6)
	_run(s, Vector2i.RIGHT, 0.5)
	check(s.deaths == 1, "hazard hurts without Equilibrium")

	s = _make(["#######", "#Ka.b.#", "#######"])
	check(not s.toggle_phase(), "no Continuity, no shift")
	s.powers[6] = true
	_run(s, Vector2i.RIGHT, 1.0)
	check(s.players[0].cell == Vector2i(1, 1), "phase wall A solid in reality 0")
	check(s.toggle_phase(), "reality shifts")
	_run(s, Vector2i.RIGHT, 1.0)
	check(s.players[0].cell == Vector2i(3, 1), "phase wall B solid in reality 1")

	s = _make(["#########", "#K.....c#", "#########"])
	for e in s.enemies:
		e.timer = 0.0
	_run(s, Vector2i.ZERO, 3.0)
	check(s.players[0].lives == 2, "pursuer catches an idle player")

	s = _make(["##########", "#KA.....c#", "##########"])
	for e in s.enemies:
		e.timer = 0.0
	_run(s, Vector2i.RIGHT, 1.6)
	check(s.players[0].score >= 260 and s.players[0].lives == 3, "Radiance lets Khepru absorb a hunter")

	var bad := Validator.validate(Stage.from_dict({"rows": ["#######", "#K.#.E#", "#######"]}))
	check(not bad.ok, "validator rejects a sealed exit")

	var sm := _make(["#######", "#K...E#", "#######"])
	_run(sm, Vector2i.RIGHT, 2.0)
	check(sm.won, "exit wins once sparks are gathered")
