class_name EnemyModel
extends Node3D
## One silhouette per hunter, so each can be told apart at a glance.

const NAMES := {"crimson": "Crimson Archon", "azure": "Azure Sentinel", "violet": "Violet Deceiver",
	"amber": "Amber Stalker", "guard": "Amphibinoid Guard", "watcher": "Mantid Watcher",
	"sphere": "Saturnian Sphere", "echo": "Hollow Echo", "scarab_king": "Corrupted Scarab King",
	"thorn_sovereign": "Thorn Sovereign", "hunter": "Player Archon"}

var kind := "crimson"
var root: Node3D
var body: Node3D
var eyes_only: Node3D
var parts: Array[Node3D] = []
var meshes: Array = []
var clock := 0.0
var yaw := 0.0
var target_yaw := 0.0
var mode := "patrol"
var flash := false

func _init(p_kind := "crimson") -> void:
	kind = p_kind
	Gfx.blob(self, 1.7 if kind in ["scarab_king", "thorn_sovereign"] else 0.85)
	root = Gfx.pivot(self)
	body = Gfx.pivot(root)
	match kind:
		"crimson", "hunter": _crimson(Color(0.84, 0.08, 0.12) if kind == "crimson" else Color(0.95, 0.2, 0.55))
		"azure": _azure()
		"violet": _violet(Color(0.55, 0.22, 0.85), false)
		"watcher": _violet(Color(0.45, 0.52, 0.18), true)
		"amber": _amber()
		"guard": _guard()
		"sphere": _sphere()
		"echo": _echo()
		"scarab_king": _king()
		"thorn_sovereign": _thorn()
	_gather(body)
	eyes_only = Gfx.pivot(root, Vector3(0, 0.45, 0))
	for side in [-1, 1]:
		_eye(eyes_only, Vector3(side * 0.11, 0, 0.1), Color(1, 1, 0.7), 0.07)
	eyes_only.visible = false

func _gather(n: Node) -> void:
	if n is MeshInstance3D:
		meshes.append([n, n.material_override])
	for c in n.get_children():
		_gather(c)

func _m(mesh: Mesh, pos: Vector3, gloss := 0.3, parent: Node3D = null) -> MeshInstance3D:
	return Gfx.node(mesh, Gfx.mat("", Color.WHITE, gloss), pos, parent if parent != null else body)

func _eye(parent: Node, pos: Vector3, c: Color, r := 0.06) -> void:
	Gfx.node(Gfx.ball(r, r * 1.15, r * 0.6, c, 8, 6), Gfx.mat("", Color.WHITE, 0.0, 1.0), pos, parent)
	Gfx.node(Gfx.ball(r * 0.45, r * 0.5, r * 0.3, Color(0.08, 0.02, 0.05), 6, 4), Gfx.mat("", Color.WHITE, 0.0, 1.0), pos + Vector3(0, 0, r * 0.55), parent)

func _crimson(c: Color) -> void:
	_m(Gfx.loft([[0.14, 0.10, 0.10, c.darkened(0.4)], [0.34, 0.30, 0.26, c], [0.56, 0.27, 0.24, c.lightened(0.1)], [0.72, 0.08, 0.08, c]], 6), Vector3.ZERO, 0.7)
	_m(Gfx.box(Vector3(0.34, 0.09, 0.06), Color(0.12, 0.03, 0.05)), Vector3(0, 0.46, 0.23))
	for side in [-1, 1]:
		_eye(body, Vector3(side * 0.09, 0.46, 0.26), Color(1.0, 0.85, 0.2), 0.045)
		var horn := _m(Gfx.tube(0.07, 0.0, 0.30, Color(0.98, 0.76, 0.24), 6), Vector3(side * 0.18, 0.64, 0), 0.8)
		horn.rotation.z = -side * 0.55
		var claw := Gfx.pivot(body, Vector3(side * 0.36, 0.34, 0.05))
		_m(Gfx.ball(0.08, 0.08, 0.12, c.darkened(0.2), 6, 4), Vector3.ZERO, 0.7, claw)
		parts.append(claw)

func _azure() -> void:
	var c := Color(0.12, 0.42, 0.92)
	_m(Gfx.loft([[0.20, 0.18, 0.18, c.darkened(0.35)], [0.30, 0.24, 0.24, c], [0.66, 0.22, 0.22, c.lightened(0.15)], [0.78, 0.12, 0.12, c]], 8), Vector3.ZERO, 0.7)
	_eye(body, Vector3(0, 0.56, 0.22), Color(0.75, 1.0, 1.0), 0.10)
	var ring := Gfx.pivot(body, Vector3(0, 0.40, 0))
	for i in 8:
		var a := TAU * i / 8.0
		_m(Gfx.box(Vector3(0.11, 0.05, 0.07), Color(0.75, 0.78, 0.86)), Vector3(cos(a) * 0.36, 0, sin(a) * 0.36), 0.8, ring).rotation.y = -a + PI / 2
	parts.append(ring)
	_m(Gfx.tube(0.02, 0.0, 0.2, Color(0.75, 0.78, 0.86), 6), Vector3(0, 0.76, 0))

func _violet(c: Color, tool: bool) -> void:
	_m(Gfx.loft([[0.10, 0.04, 0.04, c.darkened(0.3)], [0.34, 0.17, 0.22, c], [0.52, 0.10, 0.11, c], [0.60, 0.05, 0.05, c]], 8), Vector3(0, 0, -0.05))
	var h := Gfx.pivot(body, Vector3(0, 0.68, 0.06))
	_m(Gfx.loft([[-0.10, 0.04, 0.05, c], [0.06, 0.23, 0.11, c.lightened(0.12)], [0.14, 0.14, 0.08, c]], 6), Vector3.ZERO, 0.5, h)
	for side in [-1, 1]:
		_eye(h, Vector3(side * 0.13, 0.05, 0.09), Color(0.85, 1.0, 0.5), 0.065)
		var ant := _m(Gfx.tube(0.012, 0.004, 0.28, c.lightened(0.3), 4), Vector3(side * 0.07, 0.12, 0), 0.3, h)
		ant.rotation.z = -side * 0.5
		var arm := Gfx.pivot(body, Vector3(side * 0.19, 0.46, 0.06))
		_m(Gfx.box(Vector3(0.05, 0.24, 0.05), c.lightened(0.2)), Vector3(0, -0.04, 0.06), 0.3, arm).rotation.x = -0.9
		_m(Gfx.tube(0.045, 0.0, 0.24, Color(0.9, 0.9, 1.0) if not tool else Color(0.98, 0.76, 0.24), 4), Vector3(0, -0.12, 0.16), 0.8, arm).rotation.x = 0.5
		parts.append(arm)

func _amber() -> void:
	var c := Color(0.98, 0.56, 0.08)
	_m(Gfx.ball(0.28, 0.26, 0.31, c, 10, 8, Color(1.0, 0.80, 0.35)), Vector3(0, 0.36, 0), 0.4)
	for i in 4:
		var s := _m(Gfx.tube(0.07, 0.0, 0.18 - i * 0.02, c.darkened(0.35), 4), Vector3(0, 0.58 - i * 0.05, 0.08 - i * 0.12))
		s.rotation.x = -0.3 - i * 0.3
	for side in [-1, 1]:
		_eye(body, Vector3(side * 0.11, 0.43, 0.27), Color(1.0, 1.0, 0.85), 0.07)
		var leg := Gfx.pivot(body, Vector3(side * 0.18, 0.18, 0))
		_m(Gfx.ball(0.07, 0.11, 0.10, c.darkened(0.3), 6, 4), Vector3.ZERO, 0.2, leg)
		parts.append(leg)
	var tail := Gfx.pivot(body, Vector3(0, 0.32, -0.3))
	_m(Gfx.tube(0.09, 0.0, 0.36, c, 6), Vector3.ZERO, 0.3, tail).rotation.x = -1.2
	parts.append(tail)

func _guard() -> void:
	var c := Color(0.36, 0.56, 0.16)
	_m(Gfx.loft([[0.12, 0.16, 0.14, Color(0.3, 0.1, 0.1)], [0.40, 0.21, 0.17, Color(0.45, 0.14, 0.12)], [0.52, 0.16, 0.13, c]], 8), Vector3.ZERO)
	_m(Gfx.ball(0.25, 0.14, 0.20, c, 10, 6, Color(0.75, 0.78, 0.45)), Vector3(0, 0.62, 0.04))
	for side in [-1, 1]:
		_eye(body, Vector3(side * 0.14, 0.75, 0.12), Color(1.0, 0.75, 0.1), 0.06)
		var leg := Gfx.pivot(body, Vector3(side * 0.13, 0.12, 0))
		_m(Gfx.ball(0.08, 0.10, 0.12, c.darkened(0.2), 6, 4), Vector3.ZERO, 0.2, leg)
		parts.append(leg)
	_m(Gfx.box(Vector3(0.04, 0.70, 0.04), Color(0.2, 0.18, 0.2)), Vector3(0.30, 0.46, 0.05))
	_m(Gfx.tube(0.06, 0.0, 0.18, Color(0.12, 0.10, 0.14), 4), Vector3(0.30, 0.80, 0.05), 0.9)

func _sphere() -> void:
	var c := Color(0.26, 0.27, 0.33)
	_m(Gfx.ball(0.26, 0.26, 0.26, c, 12, 8), Vector3(0, 0.55, 0), 0.9)
	_eye(body, Vector3(0, 0.55, 0.25), Color(1.0, 0.2, 0.15), 0.09)
	var ring := Gfx.pivot(body, Vector3(0, 0.55, 0))
	_m(Gfx.loft([[-0.015, 0.40, 0.40, Color(0.7, 0.6, 0.4)], [0.015, 0.40, 0.40, Color(0.7, 0.6, 0.4)]], 16, false), Vector3.ZERO, 0.9, ring)
	ring.rotation.z = 0.35
	parts.append(ring)

func _echo() -> void:
	var c := Color(0.20, 0.10, 0.30)
	_m(Gfx.ball(0.29, 0.28, 0.28, c, 12, 8), Vector3(0, 0.42, 0), 0.8)
	for side in [-1, 1]:
		_eye(body, Vector3(side * 0.11, 0.47, 0.25), Color(0.75, 0.3, 1.0), 0.07)
		var hand := Gfx.pivot(body, Vector3(side * 0.38, 0.34, 0))
		_m(Gfx.ball(0.07, 0.07, 0.07, c, 6, 4), Vector3.ZERO, 0.8, hand)
		parts.append(hand)

func _king() -> void:
	var shell := Color(0.14, 0.09, 0.22)
	var gold := Color(0.98, 0.72, 0.18)
	var purple := Color(0.5, 0.15, 0.75)
	_m(Gfx.ball(0.62, 0.46, 0.72, shell, 16, 10), Vector3(0, 0.58, -0.08), 0.9)
	_m(Gfx.box(Vector3(0.05, 0.05, 1.3), gold), Vector3(0, 1.03, -0.08), 0.8)
	_m(Gfx.ball(0.34, 0.26, 0.28, shell.lightened(0.12), 12, 8), Vector3(0, 0.52, 0.66), 0.8)
	var disc := _m(Gfx.ball(0.24, 0.24, 0.05, gold, 14, 8), Vector3(0, 1.00, 0.72), 0.9)
	disc.rotation.x = -0.25
	for side in [-1, 1]:
		_eye(body, Vector3(side * 0.16, 0.60, 0.91), Color(1.0, 0.25, 0.6), 0.09)
		var pincer := Gfx.pivot(body, Vector3(side * 0.24, 0.40, 0.88))
		_m(Gfx.tube(0.09, 0.0, 0.46, gold, 5), Vector3.ZERO, 0.8, pincer).rotation = Vector3(PI / 2, 0, side * 0.0)
		parts.append(pincer)
		for i in 3:
			var leg := Gfx.pivot(body, Vector3(side * 0.55, 0.45, 0.30 - i * 0.40))
			_m(Gfx.box(Vector3(0.36, 0.07, 0.07), shell.lightened(0.2)), Vector3(side * 0.12, 0, 0), 0.5, leg).rotation.z = -side * 0.5
			_m(Gfx.box(Vector3(0.07, 0.40, 0.07), gold.darkened(0.3)), Vector3(side * 0.30, -0.24, 0), 0.5, leg)
			parts.append(leg)
	for p in [Vector3(-0.3, 0.98, -0.3), Vector3(0.32, 0.95, 0.05), Vector3(-0.1, 1.04, 0.2)]:
		var cube := _m(Gfx.box(Vector3(0.17, 0.17, 0.17), purple), p, 0.9)
		cube.rotation = Vector3(0.7, 0.6, 0.5)

func _thorn() -> void:
	var stem := Color(0.16, 0.36, 0.14)
	var bloom := Color(0.62, 0.08, 0.40)
	var thorn := Color(0.86, 0.80, 0.52)
	_m(Gfx.loft([[0.05, 0.46, 0.46, stem.darkened(0.3)], [0.45, 0.56, 0.56, stem], [0.85, 0.34, 0.34, stem.lightened(0.1)], [1.0, 0.16, 0.16, stem]], 12), Vector3.ZERO, 0.4)
	for i in 12:
		var a := TAU * i / 12.0
		var spike := _m(Gfx.tube(0.07, 0.0, 0.34, thorn, 5), Vector3(cos(a) * 0.48, 0.45 + (i % 2) * 0.2, sin(a) * 0.48), 0.6)
		spike.rotation = Vector3(sin(a) * 1.2, 0, -cos(a) * 1.2)
	for i in 8:
		var petal := Gfx.pivot(body, Vector3(0, 1.12, 0.05))
		petal.rotation.y = TAU * i / 8.0
		var leaf := _m(Gfx.loft([[0.0, 0.08, 0.04, bloom.darkened(0.3)], [0.28, 0.20, 0.05, bloom], [0.56, 0.0, 0.0, Color(0.95, 0.35, 0.55)]], 8), Vector3.ZERO, 0.5, petal)
		leaf.rotation.x = 0.95
	_m(Gfx.ball(0.27, 0.27, 0.27, Color(0.22, 0.05, 0.20), 14, 10), Vector3(0, 1.22, 0), 0.6)
	for side in [-1, 1]:
		_eye(body, Vector3(side * 0.12, 1.28, 0.24), Color(1.0, 0.82, 0.15), 0.085)
		for i in 2:
			var root_leg := Gfx.pivot(body, Vector3(side * 0.44, 0.22, 0.25 - i * 0.5))
			_m(Gfx.tube(0.10, 0.02, 0.55, stem.darkened(0.2), 6), Vector3.ZERO, 0.3, root_leg).rotation.z = -side * 2.0
			parts.append(root_leg)

func face(dir: Vector2i) -> void:
	if dir != Vector2i.ZERO:
		target_yaw = atan2(dir.x, dir.y)

func set_mode(m: String, p_flash := false) -> void:
	if m == mode and p_flash == flash:
		return
	mode = m
	flash = p_flash
	body.visible = m != "retreat"
	eyes_only.visible = m == "retreat"
	var override: Material = null
	if m == "frightened":
		override = Gfx.mat("", Color(0.92, 0.95, 1.0) if p_flash else Color(0.16, 0.34, 1.0), 0.5, 0.0, Vector2.ZERO, 0.0, 1.0)
	elif m == "stunned":
		override = Gfx.mat("", Color(1.0, 0.9, 0.45), 0.8)
	for pair in meshes:
		# Eyes and other self-lit parts stay, so a blue hunter still has a face.
		var lit: bool = float(pair[1].get_shader_parameter("emissive")) >= 1.0
		pair[0].material_override = override if override != null and not lit else pair[1]

func _process(dt: float) -> void:
	clock += dt
	yaw = lerp_angle(yaw, target_yaw, minf(1.0, dt * 10.0))
	root.rotation.y = yaw
	var hover := kind in ["azure", "violet", "sphere", "echo"]
	body.position.y = 0.06 + sin(clock * 4.0) * 0.05 if hover else absf(sin(clock * 8.0)) * 0.04
	body.position.x = 0.0
	if mode == "frightened" or mode == "stunned" or mode == "telegraph":
		body.position.x = sin(clock * 30.0) * 0.035
	if mode == "regen":
		body.scale = Vector3.ONE * (0.75 + sin(clock * 5.0) * 0.05)
	else:
		body.scale = Vector3.ONE
	for i in parts.size():
		if kind in ["azure", "sphere"]:
			parts[i].rotation.y += dt * 3.0
		else:
			parts[i].rotation.x = sin(clock * 9.0 + i * 2.1) * 0.35
