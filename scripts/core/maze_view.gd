class_name MazeView
extends Node3D
## Draws a Sim. Reads state each frame and turns sim events into effects.

const THEMES := {
	"nile": {"wall": Color(0.93, 0.72, 0.42), "cap": Color(0.14, 0.70, 0.52), "trim": Color(0.99, 0.78, 0.24),
		"floor": Color(0.82, 0.70, 0.50), "ground": Color(0.10, 0.52, 0.66), "surround": "water",
		"sky": [Color(0.10, 0.30, 0.78), Color(0.98, 0.78, 0.50), Color(0.10, 0.40, 0.52)], "stars": 0.1, "shapes": "pyramids", "fog": Color(0.78, 0.70, 0.62)},
	"temple": {"wall": Color(0.88, 0.58, 0.36), "cap": Color(0.16, 0.36, 0.76), "trim": Color(0.99, 0.80, 0.30),
		"floor": Color(0.70, 0.56, 0.46), "ground": Color(0.82, 0.60, 0.34), "surround": "grain",
		"sky": [Color(0.22, 0.14, 0.52), Color(0.98, 0.52, 0.34), Color(0.50, 0.30, 0.22)], "stars": 0.3, "shapes": "pyramids", "fog": Color(0.74, 0.46, 0.40)},
	"garden": {"wall": Color(0.20, 0.66, 0.30), "cap": Color(0.36, 0.82, 0.30), "trim": Color(0.99, 0.56, 0.68),
		"floor": Color(0.86, 0.80, 0.64), "ground": Color(0.22, 0.56, 0.24), "surround": "grass",
		"sky": [Color(0.14, 0.46, 0.90), Color(0.70, 0.94, 0.90), Color(0.18, 0.46, 0.24)], "stars": 0.0, "shapes": "palms", "fog": Color(0.66, 0.86, 0.82)},
	"sanctum": {"wall": Color(0.46, 0.34, 0.66), "cap": Color(0.12, 0.66, 0.70), "trim": Color(0.96, 0.74, 0.28),
		"floor": Color(0.42, 0.40, 0.56), "ground": Color(0.14, 0.10, 0.28), "surround": "crystal",
		"sky": [Color(0.02, 0.02, 0.12), Color(0.24, 0.12, 0.40), Color(0.06, 0.04, 0.14)], "stars": 1.0, "shapes": "palms", "fog": Color(0.16, 0.10, 0.30)},
	"grove": {"wall": Color(0.26, 0.50, 0.42), "cap": Color(0.62, 0.36, 0.68), "trim": Color(0.99, 0.84, 0.44),
		"floor": Color(0.66, 0.64, 0.58), "ground": Color(0.14, 0.34, 0.26), "surround": "grass",
		"sky": [Color(0.16, 0.10, 0.40), Color(0.96, 0.58, 0.56), Color(0.12, 0.22, 0.18)], "stars": 0.4, "shapes": "palms", "fog": Color(0.58, 0.42, 0.56)},
	"moon": {"wall": Color(0.62, 0.70, 0.82), "cap": Color(0.18, 0.52, 0.56), "trim": Color(0.90, 0.92, 1.0),
		"floor": Color(0.36, 0.46, 0.62), "ground": Color(0.06, 0.18, 0.34), "surround": "water",
		"sky": [Color(0.01, 0.03, 0.14), Color(0.26, 0.40, 0.66), Color(0.03, 0.08, 0.18)], "stars": 1.0, "shapes": "palms", "fog": Color(0.16, 0.24, 0.42)},
	"throne": {"wall": Color(0.58, 0.26, 0.26), "cap": Color(0.22, 0.14, 0.30), "trim": Color(0.98, 0.70, 0.18),
		"floor": Color(0.62, 0.46, 0.36), "ground": Color(0.16, 0.05, 0.16), "surround": "crystal",
		"sky": [Color(0.06, 0.0, 0.12), Color(0.72, 0.18, 0.20), Color(0.14, 0.02, 0.10)], "stars": 0.7, "shapes": "pyramids", "fog": Color(0.34, 0.08, 0.18)},
}
const POWER_COLORS := [Color.WHITE, Color(1.0, 0.85, 0.2), Color(0.45, 0.75, 1.0), Color(1.0, 0.45, 0.65),
	Color(0.7, 0.45, 1.0), Color(0.3, 0.95, 0.65), Color(0.25, 0.95, 1.0), Color(1.0, 0.95, 0.9)]
const WALL_H := 0.62

var sim: Sim
var theme: Dictionary
var actors: Array = []        # Khepru or EnemyModel per sim player
var enemy_nodes: Array = []
var boss_node: EnemyModel
var item_nodes := {}
var block_nodes: Array = []
var dynamic := {}             # terrain cell -> node that changes
var lotus_pads := {}
var gate_nodes := {"a": [], "b": []}
var exit_node: Node3D
var deco: Array = []
var particles: Array = []
var spark_mm: MultiMesh
var spark_index := {}
var clock := 0.0
var skin := 0
var freeze := {}              # player -> seconds a one-shot animation holds
var last_illusion: Node3D

static func world(p: Vector2) -> Vector3:
	return Vector3(p.x + 0.5, 0.0, p.y + 0.5)

static func wc(c: Vector2i) -> Vector3:
	return world(Vector2(c))

func _init(p_sim: Sim, p_skin := 0) -> void:
	sim = p_sim
	skin = p_skin
	theme = THEMES.get(sim.stage.data.get("theme", "nile"), THEMES.nile)

func _ready() -> void:
	_environment()
	_floor_and_walls()
	_surroundings()
	_features()
	_items()
	for i in sim.players.size():
		var p := sim.players[i]
		var n: Node3D
		if p.kind == "hunter":
			n = EnemyModel.new("hunter")
		else:
			n = Khepru.new((skin + i) % Khepru.SKINS.size() if sim.players.size() > 1 else skin)
		add_child(n)
		n.scale = Vector3.ONE * 1.22
		actors.append(n)
		n.position = world(p.pos())
	_sync_enemies()
	if sim.boss != null:
		boss_node = EnemyModel.new(sim.boss.kind)
		add_child(boss_node)
		boss_node.position = world(sim.boss.pos())

func _environment() -> void:
	var env := Environment.new()
	var sky_mat := PanoramaSkyMaterial.new()
	var s: Array = theme.sky
	sky_mat.panorama = Gfx.sky(s[0], s[1], s[2], theme.stars, theme.shapes)
	var sk := Sky.new()
	sk.sky_material = sky_mat
	sk.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sk
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	RenderingServer.global_shader_parameter_set("fog_color", theme.fog)
	RenderingServer.global_shader_parameter_set("fog_range", Vector2(17, 46))

func _floor_and_walls() -> void:
	var floor_st := SurfaceTool.new()
	var wall_st := SurfaceTool.new()
	var cap_st := SurfaceTool.new()
	var trim_st := SurfaceTool.new()
	for st in [floor_st, wall_st, cap_st, trim_st]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for y in sim.h:
		for x in sim.w:
			var c := Vector2i(x, y)
			var t: int = sim.terrain[sim.idx(c)]
			# Floor, with corners darkened beside walls (baked occlusion).
			var corners := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
			var cols: Array[Color] = []
			for k in corners:
				var shade := 1.0
				for dy in [-1, 0]:
					for dx in [-1, 0]:
						var n := Vector2i(x + k.x + dx, y + k.y + dy)
						if n.x >= 0 and n.y >= 0 and n.x < sim.w and n.y < sim.h and sim.terrain[sim.idx(n)] == Stage.T.WALL:
							shade -= 0.13
				cols.append((theme.floor as Color) * Color(shade, shade, shade))
			for k in [0, 1, 2, 0, 2, 3]:
				var p := Vector3(x + corners[k].x, 0, y + corners[k].y)
				floor_st.set_normal(Vector3.UP)
				floor_st.set_color(cols[k])
				floor_st.set_uv(Vector2(p.x, p.z) * 0.5)
				floor_st.add_vertex(p)
			if t == Stage.T.WALL:
				var tone := 0.94 + rng.randf() * 0.1
				var lo := Vector3(x, 0, y)
				Gfx.box_into(wall_st, lo, lo + Vector3(1, WALL_H, 1), (theme.wall as Color) * Color(tone, tone, tone), 0.62)
				Gfx.box_into(trim_st, lo + Vector3(0.02, WALL_H, 0.02), lo + Vector3(0.98, WALL_H + 0.05, 0.98), theme.trim, 0.8)
				Gfx.box_into(cap_st, lo + Vector3(0.10, WALL_H + 0.05, 0.10), lo + Vector3(0.90, WALL_H + 0.10, 0.90), (theme.cap as Color) * Color(tone, tone, tone), 0.9)
	Gfx.node(floor_st.commit(), Gfx.mat("paving"), Vector3.ZERO, self)
	Gfx.node(wall_st.commit(), Gfx.mat("glyph"), Vector3.ZERO, self)
	Gfx.node(trim_st.commit(), Gfx.mat("gold", Color.WHITE, 0.5), Vector3.ZERO, self)
	Gfx.node(cap_st.commit(), Gfx.mat("blocks", Color.WHITE, 0.2), Vector3.ZERO, self)

func _surroundings() -> void:
	var liquid: bool = theme.surround == "water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, 90)
	plane.subdivide_width = 44
	plane.subdivide_depth = 44
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arr := plane.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
		st.set_normal(Vector3.UP)
		st.set_color(theme.ground)
		st.set_uv(Vector2(verts[i].x, verts[i].z) * 0.3)
		st.add_vertex(verts[i])
	Gfx.node(st.commit(), Gfx.mat(theme.surround, Color.WHITE, 0.3 if liquid else 0.0, 0.0,
		Vector2(0.03, 0.02) if liquid else Vector2.ZERO, 0.05 if liquid else 0.0), Vector3(sim.w / 2.0, -0.35, sim.h / 2.0), self)
	# Plinth under the maze.
	var base := SurfaceTool.new()
	base.begin(Mesh.PRIMITIVE_TRIANGLES)
	Gfx.box_into(base, Vector3(-0.35, -0.6, -0.35), Vector3(sim.w + 0.35, -0.02, sim.h + 0.35), (theme.wall as Color).darkened(0.25), 0.5)
	Gfx.node(base.commit(), Gfx.mat("blocks"), Vector3.ZERO, self)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in 46:
		var side := i % 4
		var along := rng.randf()
		var off := rng.randf_range(1.6, 6.0)
		var at := Vector3(along * sim.w, -0.35, -off)
		if side == 1:
			at = Vector3(along * sim.w, -0.35, sim.h + off)
		elif side == 2:
			at = Vector3(-off, -0.35, along * sim.h)
		elif side == 3:
			at = Vector3(sim.w + off, -0.35, along * sim.h)
		var prop := Gfx.pivot(self, at)
		match theme.surround:
			"water":
				if i % 3 == 0: _palm(prop, rng)
				else: _lily(prop, rng)
			"grass":
				if i % 2 == 0: _palm(prop, rng)
				else: _lily(prop, rng)
			"grain":
				if i % 3 == 0: _obelisk(prop, rng.randf_range(1.4, 2.6))
				else: _column(prop, rng)
			_:
				if i % 4 == 0: _obelisk(prop, rng.randf_range(1.0, 2.0))
				else: _crystal(prop, rng)
		deco.append(prop)
	# Two statues of the Goddess watch from the far side.
	for x in [-2.2, sim.w + 2.2]:
		var plinth := Gfx.pivot(self, Vector3(x, -0.35, 1.0))
		Gfx.node(Gfx.box(Vector3(1.8, 0.8, 1.4), theme.wall), Gfx.mat("glyph"), Vector3(0, 0.4, 0), plinth)
		var statue := MinHapi.new(true)
		statue.scale = Vector3.ONE * 1.25
		statue.position.y = 0.8
		statue.set_process(false)
		plinth.add_child(statue)
		deco.append(plinth)

func _palm(p: Node3D, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(1.3, 2.3)
	Gfx.node(Gfx.tube(0.14, 0.08, h, Color(0.55, 0.36, 0.18), 6), Gfx.mat("blocks"), Vector3.ZERO, p)
	for i in 6:
		var leaf := Gfx.pivot(p, Vector3(0, h, 0))
		leaf.rotation = Vector3(0, TAU * i / 6.0 + rng.randf(), 0)
		var blade := Gfx.node(Gfx.loft([[0.0, 0.04, 0.02, Color(0.16, 0.6, 0.24)], [0.45, 0.19, 0.02, Color(0.24, 0.74, 0.28)], [1.0, 0.0, 0.0, Color(0.5, 0.86, 0.3)]], 6), Gfx.mat("grass"), Vector3.ZERO, leaf)
		blade.rotation.x = 1.35 + rng.randf() * 0.35

func _lily(p: Node3D, rng: RandomNumberGenerator) -> void:
	Gfx.node(Gfx.loft([[0.0, 0.42, 0.42, Color(0.12, 0.50, 0.24)], [0.03, 0.45, 0.45, Color(0.22, 0.68, 0.32)]], 10), Gfx.mat(), Vector3.ZERO, p)
	if rng.randf() < 0.65:
		_lotus(p, Vector3(0, 0.06, 0), 1.3)

func _lotus(p: Node3D, at: Vector3, s: float) -> void:
	var flower := Gfx.pivot(p, at)
	for i in 8:
		var petal := Gfx.pivot(flower)
		petal.rotation.y = TAU * i / 8.0
		var leaf := Gfx.node(Gfx.loft([[0.0, 0.02, 0.01, Color(1.0, 0.95, 0.9)], [0.12, 0.065, 0.014, Color(1.0, 0.66, 0.78)], [0.22, 0.0, 0.0, Color(0.95, 0.35, 0.6)]], 6), Gfx.mat("", Color.WHITE, 0.2), Vector3.ZERO, petal)
		leaf.rotation.x = 0.85
	Gfx.node(Gfx.ball(0.05, 0.05, 0.05, Color(1.0, 0.82, 0.2), 8, 6), Gfx.mat("", Color.WHITE, 0.5), Vector3(0, 0.06, 0), flower)
	flower.scale = Vector3.ONE * s

func _obelisk(p: Node3D, h: float) -> void:
	Gfx.node(Gfx.loft([[0.0, 0.26, 0.26, theme.wall], [h, 0.17, 0.17, (theme.wall as Color).lightened(0.15)], [h + 0.3, 0.0, 0.0, theme.trim]], 4), Gfx.mat("glyph", Color.WHITE, 0.3), Vector3.ZERO, p)

func _column(p: Node3D, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(0.6, 1.8)
	Gfx.node(Gfx.tube(0.28, 0.24, h, theme.wall, 10), Gfx.mat("glyph"), Vector3.ZERO, p)
	Gfx.node(Gfx.tube(0.26, 0.40, 0.2, theme.cap, 10), Gfx.mat("gold"), Vector3(0, h, 0), p)

func _crystal(p: Node3D, rng: RandomNumberGenerator) -> void:
	for i in 3:
		var c: Color = (theme.cap as Color).lightened(rng.randf() * 0.4)
		var h := rng.randf_range(0.4, 1.4)
		var k := Gfx.node(Gfx.loft([[0.0, 0.14, 0.14, c.darkened(0.3)], [h, 0.16, 0.16, c], [h + 0.25, 0.0, 0.0, Color.WHITE]], 5), Gfx.mat("crystal", Color.WHITE, 0.8), Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), p)
		k.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))

func _wall_block(color: Color, tex: String, h := WALL_H) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Gfx.box_into(st, Vector3(-0.5, 0, -0.5), Vector3(0.5, h, 0.5), color, 0.62)
	return st.commit()

func _features() -> void:
	for y in sim.h:
		for x in sim.w:
			var c := Vector2i(x, y)
			var t: int = sim.terrain[sim.idx(c)]
			var at := wc(c)
			match t:
				Stage.T.ILLUSORY:
					var n := Gfx.pivot(self, at)
					var solid := Gfx.node(_wall_block(theme.wall, "glyph"), Gfx.mat("glyph"), Vector3.ZERO, n)
					Gfx.node(Gfx.box(Vector3(0.8, 0.1, 0.8), theme.cap), Gfx.mat("blocks"), Vector3(0, WALL_H + 0.05, 0), n)
					var ghost := Gfx.node(Gfx.box(Vector3(0.96, WALL_H, 0.96), Color.WHITE), Gfx.flat("", Color(0.45, 0.8, 1.0, 0.25)), Vector3(0, WALL_H / 2, 0), n)
					ghost.visible = false
					dynamic[c] = {"kind": "illusory", "node": n, "ghost": ghost, "solid": solid}
				Stage.T.THORN:
					_add_thorn(c)
				Stage.T.HAZARD:
					var n := Gfx.pivot(self, at)
					Gfx.node(Gfx.quad(1.0, Color(1.0, 0.42, 0.08)), Gfx.mat("fire", Color.WHITE, 0.0, 0.9, Vector2(0.1, 0.45)), Vector3(0, 0.012, 0), n)
					for i in 3:
						var f := Gfx.node(Gfx.tube(0.12, 0.0, 0.34, Color(1.0, 0.75, 0.15), 5), Gfx.mat("fire", Color.WHITE, 0.0, 0.9, Vector2(0, 1.2)), Vector3((i - 1) * 0.27, 0, ((i * 2) % 3 - 1) * 0.22), n)
						f.set_meta("flame", i + x + y)
					dynamic[c] = {"kind": "fire", "node": n}
				Stage.T.GATE_A, Stage.T.GATE_B:
					var g := "a" if t == Stage.T.GATE_A else "b"
					var n := Gfx.pivot(self, at)
					var col := Color(0.99, 0.78, 0.24) if g == "a" else Color(0.3, 0.85, 0.95)
					for i in 4:
						Gfx.node(Gfx.tube(0.06, 0.06, WALL_H + 0.15, col, 6), Gfx.mat("gold", Color.WHITE, 0.8), Vector3(-0.36 + i * 0.24, 0, 0), n)
						Gfx.node(Gfx.tube(0.06, 0.06, WALL_H + 0.15, col, 6), Gfx.mat("gold", Color.WHITE, 0.8), Vector3(0, 0, -0.36 + i * 0.24), n)
					Gfx.node(Gfx.box(Vector3(1.0, 0.1, 0.16), col), Gfx.mat("gold"), Vector3(0, WALL_H, 0), n)
					gate_nodes[g].append(n)
				Stage.T.PHASE_A, Stage.T.PHASE_B:
					var n := Gfx.pivot(self, at)
					var col := Color(0.15, 0.85, 0.8) if t == Stage.T.PHASE_A else Color(0.95, 0.35, 0.75)
					var solid := Gfx.node(_wall_block(col, "crystal"), Gfx.mat("crystal", Color.WHITE, 0.6), Vector3.ZERO, n)
					var ghost := Gfx.node(Gfx.box(Vector3(0.9, 0.04, 0.9), Color.WHITE), Gfx.flat("", Color(col, 0.35)), Vector3(0, 0.05, 0), n)
					dynamic[c] = {"kind": "phase", "phase": 1 if t == Stage.T.PHASE_A else 0, "node": n, "solid": solid, "ghost": ghost}
				Stage.T.SHIFT:
					var n := Gfx.node(_wall_block(Color(0.45, 0.55, 0.2), "crystal"), Gfx.mat("crystal"), at, self)
					dynamic[c] = {"kind": "shift", "node": n}
				Stage.T.ICE:
					Gfx.node(Gfx.quad(0.98, Color(0.72, 0.92, 1.0)), Gfx.mat("crystal", Color.WHITE, 1.0), at + Vector3(0, 0.01, 0), self)
				Stage.T.OBELISK:
					_add_obelisk(c)
	for g in ["a", "b"]:
		for c in sim.plates[g]:
			var col := Color(0.99, 0.78, 0.24) if g == "a" else Color(0.3, 0.85, 0.95)
			Gfx.node(Gfx.loft([[0.0, 0.40, 0.40, col.darkened(0.3)], [0.045, 0.34, 0.34, col]], 12), Gfx.mat("gold", Color.WHITE, 0.6), wc(c), self)
	for b in sim.blocks:
		var n := Gfx.pivot(self, wc(b))
		Gfx.node(Gfx.box(Vector3(0.82, 0.66, 0.82), Color(0.62, 0.72, 0.78), 0.6), Gfx.mat("glyph", Color.WHITE, 0.3), Vector3(0, 0.34, 0), n)
		Gfx.node(Gfx.box(Vector3(0.6, 0.06, 0.6), Color(0.14, 0.70, 0.52)), Gfx.mat("blocks"), Vector3(0, 0.69, 0), n)
		block_nodes.append(n)
	for c in sim.teleports:
		var n := Gfx.pivot(self, wc(c))
		Gfx.node(Gfx.quad(1.2), Gfx.flat("glow", Color(0.4, 0.9, 1.0, 0.9)), Vector3(0, 0.03, 0), n)
	if sim.exit_cell.x >= 0:
		exit_node = Gfx.pivot(self, wc(sim.exit_cell))
		var torus := TorusMesh.new()
		torus.inner_radius = 0.34
		torus.outer_radius = 0.46
		torus.rings = 18
		torus.ring_segments = 8
		var ring := Gfx.node(torus, Gfx.mat("gold", Color(0.99, 0.78, 0.24), 0.8), Vector3(0, 0.55, 0), exit_node)
		ring.rotation.x = PI / 2
		ring.name = "Ring"
		var veil := Gfx.node(Gfx.ball(0.34, 0.34, 0.03, Color(0.4, 1.0, 0.85), 14, 8), Gfx.mat("water", Color.WHITE, 0.0, 1.0, Vector2(0.2, 0.3)), Vector3(0, 0.55, 0), exit_node)
		veil.name = "Veil"
		veil.visible = false

func _add_thorn(c: Vector2i) -> void:
	if dynamic.has(c):
		return
	var n := Gfx.pivot(self, wc(c))
	var rng := RandomNumberGenerator.new()
	rng.seed = c.x * 31 + c.y
	for i in 9:
		var reed := Gfx.node(Gfx.tube(0.05, 0.0, rng.randf_range(0.4, 0.7), Color(0.45, 0.25, 0.5), 4), Gfx.mat(), Vector3((i % 3 - 1) * 0.3, 0, (i / 3 - 1) * 0.3), n)
		reed.rotation = Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
	dynamic[c] = {"kind": "thorn", "node": n}

func _add_obelisk(c: Vector2i) -> void:
	var n := Gfx.pivot(self, wc(c))
	Gfx.node(Gfx.loft([[0.0, 0.34, 0.34, Color(0.95, 0.72, 0.3)], [1.0, 0.24, 0.24, Color(1.0, 0.85, 0.4)], [1.3, 0.0, 0.0, Color.WHITE]], 4), Gfx.mat("glyph", Color.WHITE, 0.6), Vector3.ZERO, n)
	Gfx.node(Gfx.ball(0.14, 0.14, 0.14, Color(1.0, 0.9, 0.4), 8, 6), Gfx.mat("", Color.WHITE, 0.0, 1.0), Vector3(0, 1.5, 0), n)
	dynamic[c] = {"kind": "obelisk", "node": n}

func _items() -> void:
	spark_mm = MultiMesh.new()
	spark_mm.transform_format = MultiMesh.TRANSFORM_3D
	spark_mm.mesh = Gfx.loft([[-0.15, 0.0, 0.0, Color(1.0, 0.72, 0.1)], [0.0, 0.115, 0.115, Color(1.0, 0.93, 0.35)], [0.15, 0.0, 0.0, Color(1.0, 1.0, 0.9)]], 5, false)
	var sparks: Array = sim.items.keys().filter(func(c): return sim.items[c] == "spark")
	spark_mm.instance_count = sparks.size()
	for i in sparks.size():
		spark_index[sparks[i]] = i
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = spark_mm
	mmi.material_override = Gfx.mat("", Color.WHITE, 0.8, 0.85)
	add_child(mmi)
	for c in sim.items:
		if sim.items[c] != "spark":
			_add_item(c, sim.items[c])

func _add_item(c: Vector2i, it: String) -> void:
	var n := Gfx.pivot(self, wc(c))
	var spin := Gfx.pivot(n, Vector3(0, 0.38, 0))
	var gold := Gfx.mat("gold", Color.WHITE, 0.9, 0.25)
	var g := Color(1.0, 0.82, 0.25)
	n.set_meta("spin", true)
	match it:
		"ankh":
			Gfx.node(Gfx.box(Vector3(0.09, 0.32, 0.09), g), gold, Vector3(0, -0.08, 0), spin)
			Gfx.node(Gfx.box(Vector3(0.30, 0.09, 0.09), g), gold, Vector3(0, 0.08, 0), spin)
			var loop := TorusMesh.new()
			loop.inner_radius = 0.06
			loop.outer_radius = 0.13
			loop.rings = 12
			loop.ring_segments = 6
			Gfx.node(loop, Gfx.mat("gold", g, 0.9, 0.3), Vector3(0, 0.23, 0), spin).rotation.x = PI / 2
			Gfx.node(Gfx.quad(1.1), Gfx.flat("glow", Color(1.0, 0.85, 0.3, 0.7)), Vector3(0, 0.03, 0), n)
		"scarab":
			Gfx.node(Gfx.ball(0.17, 0.11, 0.22, Color(0.1, 0.75, 0.75), 10, 6), Gfx.mat("", Color.WHITE, 0.9, 0.2), Vector3.ZERO, spin)
			Gfx.node(Gfx.ball(0.09, 0.07, 0.09, g, 8, 6), gold, Vector3(0, 0.02, 0.2), spin)
			for side in [-1, 1]:
				Gfx.node(Gfx.box(Vector3(0.24, 0.03, 0.12), g), gold, Vector3(side * 0.2, 0.02, 0), spin).rotation.z = side * 0.4
			spin.rotation.x = 0.5
		"lotus":
			_lotus(spin, Vector3(0, -0.2, 0), 1.6)
		"crystal":
			Gfx.node(Gfx.loft([[-0.2, 0.0, 0.0, Color(0.4, 0.6, 1.0)], [0.0, 0.13, 0.13, Color(0.7, 0.85, 1.0)], [0.22, 0.0, 0.0, Color.WHITE]], 6, false), Gfx.mat("crystal", Color.WHITE, 1.0, 0.35), Vector3.ZERO, spin)
		"fragment":
			Gfx.node(Gfx.box(Vector3(0.24, 0.24, 0.24), Color(0.10, 0.07, 0.16)), Gfx.mat("", Color.WHITE, 1.0), Vector3.ZERO, spin).rotation = Vector3(0.7, 0.7, 0)
			Gfx.node(Gfx.quad(0.9), Gfx.flat("glow", Color(0.6, 0.2, 1.0, 0.8)), Vector3(0, 0.03, 0), n)
		"anchor":
			Gfx.node(Gfx.box(Vector3(0.44, 0.44, 0.44), Color(0.07, 0.05, 0.10)), Gfx.mat("crystal", Color.WHITE, 1.0), Vector3(0, 0.05, 0), spin).rotation = Vector3(0.62, 0.78, 0)
			Gfx.node(Gfx.tube(0.1, 0.02, 0.2, Color(0.4, 0.1, 0.55), 4), Gfx.mat(), Vector3.ZERO, n)
			Gfx.node(Gfx.quad(1.2), Gfx.flat("glow", Color(0.75, 0.1, 0.6, 0.8)), Vector3(0, 0.03, 0), n)
		"cage":
			n.set_meta("spin", false)
			for i in 10:
				var a := TAU * i / 10.0
				Gfx.node(Gfx.tube(0.022, 0.022, 0.62, g, 4), gold, Vector3(cos(a) * 0.38, -0.38, sin(a) * 0.38), spin)
			Gfx.node(Gfx.loft([[0.24, 0.42, 0.42, g], [0.40, 0.0, 0.0, g]], 10), gold, Vector3.ZERO, spin)
			# The captive: a small ibis.
			Gfx.node(Gfx.ball(0.14, 0.11, 0.18, Color(0.97, 0.97, 0.92), 8, 6), Gfx.mat(), Vector3(0, -0.16, 0), spin)
			Gfx.node(Gfx.ball(0.065, 0.065, 0.065, Color(0.1, 0.1, 0.14), 8, 6), Gfx.mat(), Vector3(0, 0.02, 0.12), spin)
			Gfx.node(Gfx.tube(0.025, 0.0, 0.2, Color(0.1, 0.1, 0.14), 4), Gfx.mat(), Vector3(0, 0.01, 0.16), spin).rotation.x = 2.1
		_:
			var num := int(it.substr(6))
			var col: Color = POWER_COLORS[num]
			n.set_meta("spin", false)
			Gfx.node(Gfx.loft([[0.0, 0.36, 0.36, Color(0.99, 0.78, 0.24)], [0.12, 0.22, 0.22, Color(0.99, 0.78, 0.24)]], 8), gold, Vector3.ZERO, n)
			# One of the Goddess's hands, holding the power.
			Gfx.node(Gfx.ball(0.14, 0.05, 0.12, MinHapi.SKIN, 8, 6), Gfx.mat("", Color.WHITE, 0.4), Vector3(0, -0.16, 0), spin)
			for i in 4:
				Gfx.node(Gfx.ball(0.025, 0.09, 0.025, MinHapi.SKIN, 6, 4), Gfx.mat(), Vector3(-0.09 + i * 0.06, -0.08, -0.09), spin)
			var orb := Gfx.node(Gfx.ball(0.11, 0.11, 0.11, col, 10, 8), Gfx.mat("", Color.WHITE, 0.0, 1.0), Vector3(0, 0.08, 0), spin)
			orb.name = "Orb"
			Gfx.node(Gfx.quad(1.4), Gfx.flat("glow", Color(col, 0.8)), Vector3(0, 0.02, 0), n)
	item_nodes[c] = n

func _sync_enemies() -> void:
	while enemy_nodes.size() < sim.enemies.size():
		var e := sim.enemies[enemy_nodes.size()]
		var n := EnemyModel.new(e.kind)
		add_child(n)
		n.scale = Vector3.ONE * 1.18
		n.position = world(e.pos())
		enemy_nodes.append(n)
	while enemy_nodes.size() > sim.enemies.size():
		enemy_nodes.pop_back().queue_free()

func burst(at: Vector3, color: Color, count := 10, speed := 2.4) -> void:
	for i in count:
		var m := Gfx.node(Gfx.quad(0.22), Gfx.flat("glow", color), at + Vector3(0, 0.4, 0), self)
		m.rotation.x = 0.9
		var a := TAU * i / count
		particles.append({"node": m, "vel": Vector3(cos(a) * speed * 0.6, 1.6 + (i % 3) * 0.5, sin(a) * speed * 0.6), "life": 0.55})

func handle(ev: Dictionary) -> void:
	var c: Vector2i = ev.cell
	var at := wc(c)
	var pl: int = ev.get("player", 0)
	var k: Node = actors[pl] if pl < actors.size() else null
	match ev.type:
		"spark":
			if spark_index.has(c):
				spark_mm.set_instance_transform(spark_index[c], Transform3D(Basis.from_scale(Vector3.ZERO), at))
				spark_index.erase(c)
			if k is Khepru:
				k.absorb()
		"ankh", "scarab", "lotus", "crystal", "fragment", "anchor", "cage", "shrine":
			if item_nodes.has(c):
				item_nodes[c].queue_free()
				item_nodes.erase(c)
			var col := Color(1.0, 0.85, 0.3)
			if ev.type == "anchor": col = Color(0.8, 0.2, 1.0)
			if ev.type == "cage": col = Color(0.9, 1.0, 1.0)
			burst(at, col, 14)
			if k is Khepru and ev.type == "shrine":
				_hold(pl, "power", 0.8)
			elif k is Khepru and ev.type == "cage":
				_hold(pl, "celebrate", 0.5)
		"radiance":
			for i in actors.size():
				if actors[i] is Khepru:
					_hold(i, "power", 0.45)
		"eat":
			burst(at, Color(0.5, 0.7, 1.0), 16)
		"push":
			if k is Khepru:
				_hold(0, "puzzle", 0.25)
		"transform":
			if dynamic.has(c):
				dynamic[c].node.queue_free()
				dynamic.erase(c)
				if not lotus_pads.has(c):
					lotus_pads[c] = Gfx.pivot(self, at + Vector3(0, 0.01, 0))
					_lotus(lotus_pads[c], Vector3.ZERO, 0.9)
				burst(at, Color(0.8, 0.5, 1.0))
		"teleport":
			burst(at, Color(0.4, 0.9, 1.0), 14)
			_hold(pl, "teleport", 0.45)
		"death":
			burst(at, Color(1.0, 0.3, 0.3), 18, 3.0)
			if k is Khepru:
				_hold(pl, "respawn", 0.6)
		"shield_break":
			burst(at, Color(0.4, 1.0, 0.7), 18, 3.0)
			_hold(pl, "surprise", 0.5)
		"illusion":
			# The Deceiver leaves a phantom of itself behind.
			if is_instance_valid(last_illusion):
				last_illusion.queue_free()
			last_illusion = EnemyModel.new("violet")
			add_child(last_illusion)
			last_illusion.position = at
			get_tree().create_timer(2.5).timeout.connect(last_illusion.queue_free)
		"item_spawn":
			_add_item(c, ev.item)
			burst(at, Color(1.0, 0.85, 0.3))
		"exit_open":
			burst(at, Color(0.4, 1.0, 0.85), 24, 3.0)
		"boss_telegraph":
			burst(at, Color(1.0, 0.2, 0.4), 8)
		"boss_stunned":
			var o: Vector2i = ev.obelisk
			if dynamic.has(o):
				dynamic[o].node.queue_free()
				dynamic.erase(o)
			burst(wc(o), Color(1.0, 0.9, 0.4), 30, 4.0)
		"thorn_grow":
			_add_thorn(c)
		"thorn_wither":
			if dynamic.has(c):
				dynamic[c].node.queue_free()
				dynamic.erase(c)
		"boss_exposed":
			burst(at, Color(1.0, 0.9, 0.4), 30, 4.0)
		"boss_hit":
			burst(at, Color(0.8, 0.3, 1.0), 30, 4.0)
		"obelisk_regrow":
			_add_obelisk(c)

func _hold(i: int, anim: String, secs: float) -> void:
	if i < actors.size() and actors[i] is Khepru:
		actors[i].play(anim)
		actors[i].t = 0.0
		freeze[i] = secs

func _process(dt: float) -> void:
	clock += dt
	var dance := sim.won
	for i in sim.players.size():
		var p := sim.players[i]
		var n: Node3D = actors[i]
		n.position = world(p.pos())
		n.visible = not p.out and (p.invuln <= 0.0 or fmod(clock, 0.16) < 0.11)
		n.face(p.facing)
		if n is Khepru:
			freeze[i] = maxf(0.0, float(freeze.get(i, 0.0)) - dt)
			n.powered = sim.radiant > 0.0
			if dance:
				n.play("victory")
				n.target_yaw = 0.0
			elif freeze[i] <= 0.0:
				n.play("idle" if p.dir == Vector2i.ZERO else ("run" if sim.radiant > 0.0 else "walk"))
	_sync_enemies()
	for i in sim.enemies.size():
		var e := sim.enemies[i]
		var n: EnemyModel = enemy_nodes[i]
		n.position = world(e.pos())
		n.face(e.dir)
		n.set_mode(e.state, e.state == "frightened" and sim.radiant < 2.0 and fmod(clock, 0.3) < 0.15)
		n.visible = not (e.kind == "violet" and e.state == "pursue" and fmod(e.timer, 7.0) > 5.6 and fmod(clock, 0.1) < 0.07)
	if boss_node != null:
		var b := sim.boss
		boss_node.position = world(b.pos())
		boss_node.face(b.facing)
		boss_node.set_mode(b.state)
		boss_node.visible = true
		if b.state == "defeated":
			# Healed, he is only a small scarab again.
			boss_node.scale = boss_node.scale.lerp(Vector3.ONE * 0.35, dt * 2.0)
	for i in block_nodes.size():
		block_nodes[i].position = block_nodes[i].position.lerp(wc(sim.blocks[i]), minf(1.0, dt * 14.0))
	for g in ["a", "b"]:
		for n in gate_nodes[g]:
			n.position.y = move_toward(n.position.y, -0.85 if sim.gate_open[g] else 0.0, dt * 2.5)
	for c in dynamic:
		var d: Dictionary = dynamic[c]
		match d.kind:
			"illusory":
				var seen: bool = sim.powers.has(2)
				d.ghost.visible = seen
				for ch in d.node.get_children():
					if ch != d.ghost:
						ch.visible = not seen
			"phase":
				d.solid.visible = sim.phase == d.phase
				d.ghost.visible = sim.phase != d.phase
			"shift":
				d.node.position.y = move_toward(d.node.position.y, 0.0 if sim.shift_closed else -0.7, dt * 2.0)
			"fire":
				for f in d.node.get_children():
					if f.has_meta("flame"):
						f.scale.y = 0.7 + absf(sin(clock * 6.0 + f.get_meta("flame") * 1.7)) * (0.25 if sim.powers.has(5) else 0.8)
	for c in spark_index:
		var i: int = spark_index[c]
		spark_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, clock * 3.0 + i), wc(c) + Vector3(0, 0.3 + sin(clock * 3.0 + i * 0.6) * 0.04, 0)))
	for c in item_nodes:
		var n: Node3D = item_nodes[c]
		var spin: Node3D = n.get_child(0)
		if n.get_meta("spin", false):
			spin.rotation.y = clock * 2.0
		spin.position.y = 0.40 + sin(clock * 2.5 + c.x) * 0.05
	if exit_node != null:
		var open := sim.exit_open()
		exit_node.get_node("Veil").visible = open
		var ring: Node3D = exit_node.get_node("Ring")
		ring.scale = Vector3.ONE * (1.0 + (sin(clock * 5.0) * 0.08 if open else 0.0))
	for p in particles.duplicate():
		p.life -= dt
		p.vel.y -= dt * 4.0
		p.node.position += p.vel * dt
		p.node.scale = Vector3.ONE * maxf(0.05, p.life / 0.55)
		if p.life <= 0.0:
			p.node.queue_free()
			particles.erase(p)

## Hides scenery standing between the camera and the maze.
func cull_deco(yaw: float) -> void:
	var toward := Vector2(sin(yaw), cos(yaw))
	var mid := Vector2(sim.w, sim.h) / 2.0
	for d in deco:
		var rel := (Vector2(d.position.x, d.position.z) - mid) / mid
		d.visible = rel.dot(toward) < 0.85
