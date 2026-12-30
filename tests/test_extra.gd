extends RefCounted
## Generator, model and interface checks, run by run_tests.gd.

func run(t: Object) -> void:
	var fallback := 0
	for depth in range(1, 21):
		var s := MazeGen.make(depth, depth * 101)
		t.check(Validator.validate(s).ok, "endless depth %d validates" % depth)
		if s.data.id != "endless":
			fallback += 1
	t.check(fallback == 0, "generator never fell back (%d)" % fallback)

	var m := MinHapi.new()
	t.check(m.arms.size() == 7, "Min-Hapi has exactly seven arms")
	t.check(m.arms.filter(func(a): return a.side == -1).size() == 3 and m.arms.filter(func(a): return a.side == 1).size() == 3, "three mirrored pairs")
	t.check(m.arms.filter(func(a): return a.side == 0).size() == 1, "one central arm")
	# Hands must stay apart through the whole gesture cycle.
	var closest := 100.0
	for step in 300:
		m.pose(1.0 / 30.0)
		var pts: Array[Vector3] = []
		for a in m.arms:
			pts.append((a.shoulder.transform * a.elbow.transform * a.hand.transform).origin)
		for i in pts.size():
			for j in range(i + 1, pts.size()):
				closest = minf(closest, pts[i].distance_to(pts[j]))
	t.check(closest > 0.12, "hands never touch (closest %.3f)" % closest)
	var tris := Gfx.triangles(m)
	t.check(tris >= 2000 and tris <= 4500, "Min-Hapi triangle budget (%d)" % tris)
	var k := Khepru.new()
	var kt := Gfx.triangles(k)
	t.check(kt >= 300 and kt <= 2200, "Khepru triangle budget (%d)" % kt)
	for anim in Khepru.ANIMS:
		k.play(anim)
		k.pose(0.2)
	t.check(Khepru.ANIMS.size() == 14, "fourteen animation states")
	print("  triangles: Min-Hapi %d, Khepru %d" % [tris, kt])
	for kind in EnemyModel.NAMES:
		var e := EnemyModel.new(kind)
		print("    %s %d" % [kind, Gfx.triangles(e)])
		e.free()
	m.free()
	k.free()
	_mechanics(t)
	var hunter := EnemyModel.new("crimson")
	hunter.set_mode("frightened")
	var blue: int = 0
	for pair in hunter.meshes:
		var paint: ShaderMaterial = pair[0].material_override
		if float(paint.get_shader_parameter("solid")) == 1.0:
			blue += 1
		else:
			t.check(float(paint.get_shader_parameter("emissive")) >= 1.0, "only eyes keep their colour when frightened")
	t.check(blue > 3, "a frightened hunter's body is solid blue")
	hunter.free()

## Features the campaign stages do not exercise yet.
func _mechanics(t: Object) -> void:
	for ch in Stage.ENEMIES:
		var s := Sim.new().setup(Stage.from_dict({"rows": ["###########", "#K....#...#", "#.###.#.#.#", "#.........#", "#.###.###.#", "#....%s....#" % ch, "###########"]}))
		var home := s.enemies[0].cell
		var moved := false
		for i in 300:
			s.players[0].invuln = 1.0
			s.step(1.0 / 60.0)
			moved = moved or s.enemies[0].cell != home
		t.check(moved, "%s leaves its spawn" % Stage.ENEMIES[ch])

	var tp := Sim.new().setup(Stage.from_dict({"rows": ["#########", "#KO.#.O.#", "#########"]}))
	for i in 20:
		tp.set_input(0, Vector2i.RIGHT)
		tp.step(1.0 / 60.0)
	t.check(tp.players[0].cell.x >= 6, "teleport gate carries Khepru across")

	var ice := Sim.new().setup(Stage.from_dict({"rows": ["########", "#K___..#", "##.#####", "########"]}))
	for i in 25:
		ice.set_input(0, Vector2i.RIGHT)
		ice.step(1.0 / 60.0)
	t.check(ice.tile(ice.players[0].cell) == Stage.T.ICE, "standing on ice")

	var sh := Sim.new().setup(Stage.from_dict({"rows": ["###########", "#K.V.....w#", "###########"]}))
	var was := sh.shift_closed
	for i in 360:
		sh.players[0].invuln = 1.0
		sh.step(1.0 / 60.0)
	t.check(sh.shift_closed != was, "Mantid Watcher shifts the walls")

	var lot := Sim.new().setup(Stage.from_dict({"rows": ["##########", "#KL..c...#", "##########"]}))
	lot.enemies[0].timer = 0.0
	lot.players[0].invuln = 0.0
	for i in 90:
		lot.set_input(0, Vector2i.RIGHT)
		lot.step(1.0 / 60.0)
	t.check(lot.players[0].lives == 3 and not lot.players[0].shield, "Emerald Lotus absorbs one blow")
	_sovereign(t)

## The World II boss: shielded while anchored, and each phase raises new anchors.
func _sovereign(t: Object) -> void:
	var s := Sim.new().setup(Stage.load_file("res://resources/stages/w2boss.json"))
	s.powers[4] = true
	s.powers[7] = true
	var planted := false
	for i in 60 * 20:
		s.players[0].invuln = 1.0
		s.step(1.0 / 60.0)
		planted = planted or not s.thorns.is_empty()
	t.check(planted and s.thorns.size() <= 10, "the Sovereign plants a limited number of thorns")
	t.check(s.boss.state == "roam" and s.boss_hp == 3, "shielded while anchors stand")
	for c in s.items.keys():
		if s.items[c] == "anchor":
			s.items.erase(c)
	s.anchors_left = 0
	s.step(1.0 / 60.0)
	t.check(s.boss.state == "stunned", "exposed once the anchors are gone")
	for i in 60 * 10:
		s.players[0].invuln = 1.0
		s.players[0].cell = s.players[0].home
		s.step(1.0 / 60.0)
	t.check(s.anchors_left == 2 and s.boss.state == "roam", "anchors return if the chance is missed")
