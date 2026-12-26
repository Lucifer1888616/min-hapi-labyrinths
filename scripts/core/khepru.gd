class_name Khepru
extends Node3D
## Khepru, the Wandering Spark. Procedural model and pose-based animation.

const SKINS := [
	{"name": "Emerald Spark", "body": Color(0.09, 0.66, 0.40), "mark": Color(0.10, 0.78, 0.76), "need": 0},
	{"name": "Lapis Night", "body": Color(0.14, 0.30, 0.74), "mark": Color(0.95, 0.78, 0.30), "need": 3},
	{"name": "Red Ochre", "body": Color(0.74, 0.28, 0.16), "mark": Color(0.98, 0.90, 0.60), "need": 6},
	{"name": "Alabaster Dawn", "body": Color(0.90, 0.88, 0.80), "mark": Color(0.14, 0.70, 0.55), "need": 9},
]
const ANIMS := ["idle", "walk", "run", "turn", "absorb", "power", "victory", "damage",
	"defeat", "respawn", "puzzle", "teleport", "surprise", "celebrate"]
const GOLD := Color(0.98, 0.76, 0.24)

var root: Node3D
var body: Node3D
var mouth: Node3D
var hands: Array[Node3D] = []
var feet: Array[Node3D] = []
var eyes: Array[Node3D] = []
var aura: MeshInstance3D
var anim := "idle"
var t := 0.0
var clock := 0.0
var gulp := 0.0
var yaw := 0.0
var target_yaw := 0.0
var moving := false
var powered := false

func _init(skin := 0) -> void:
	var s: Dictionary = SKINS[clampi(skin, 0, SKINS.size() - 1)]
	var green: Color = s.body
	var mark: Color = s.mark
	Gfx.blob(self, 0.82)
	root = Gfx.pivot(self)
	body = Gfx.pivot(root, Vector3(0, 0.42, 0))
	var skin_mat := Gfx.mat("", Color.WHITE, 0.45)
	var gold := Gfx.mat("gold", Color.WHITE, 0.8)
	Gfx.node(Gfx.ball(0.31, 0.30, 0.30, green, 14, 10), skin_mat, Vector3.ZERO, body)
	# Turquoise band and forehead scarab.
	Gfx.node(Gfx.loft([[-0.16, 0.268, 0.260, mark], [-0.11, 0.292, 0.283, mark]], 14, false), skin_mat, Vector3.ZERO, body)
	var scarab := Gfx.pivot(body, Vector3(0, 0.165, 0.262))
	scarab.rotation.x = -0.55
	Gfx.node(Gfx.ball(0.045, 0.06, 0.022, GOLD, 8, 6), gold, Vector3.ZERO, scarab)
	for side in [-1, 1]:
		var w := Gfx.node(Gfx.box(Vector3(0.075, 0.014, 0.012), GOLD), gold, Vector3(side * 0.07, 0.008, 0), scarab)
		w.rotation.z = side * 0.45
		var eye := Gfx.pivot(body, Vector3(side * 0.112, 0.055, 0.25))
		eye.rotation.y = side * 0.38
		eyes.append(eye)
		var glow := Gfx.mat("", Color.WHITE, 0.0, 0.85)
		Gfx.node(Gfx.ball(0.077, 0.09, 0.04, Color(1.0, 0.83, 0.18), 10, 8), glow, Vector3.ZERO, eye)
		Gfx.node(Gfx.ball(0.031, 0.046, 0.016, Color(0.05, 0.03, 0.02), 8, 6), glow, Vector3(0, -0.006, 0.036), eye)
		Gfx.node(Gfx.ball(0.012, 0.014, 0.006, Color.WHITE, 6, 4), Gfx.mat("", Color.WHITE, 0.0, 1.0), Vector3(-0.012, 0.014, 0.053), eye)
		var liner := Gfx.node(Gfx.box(Vector3(0.07, 0.015, 0.012), Color(0.03, 0.02, 0.03)), skin_mat, Vector3(side * 0.095, -0.012, 0.006), eye)
		liner.rotation.z = side * 0.12
		var hand := Gfx.pivot(root, Vector3(side * 0.40, 0.34, 0.04))
		Gfx.node(Gfx.ball(0.075, 0.07, 0.075, green.lightened(0.08), 8, 6), skin_mat, Vector3.ZERO, hand)
		Gfx.node(Gfx.loft([[-0.02, 0.06, 0.06, GOLD], [0.02, 0.062, 0.062, GOLD]], 8, false), gold, Vector3(-side * 0.04, 0, 0), hand).rotation.z = PI / 2
		hands.append(hand)
		var foot := Gfx.pivot(root, Vector3(side * 0.14, 0.06, 0.04))
		Gfx.node(Gfx.ball(0.095, 0.06, 0.13, GOLD, 10, 6), gold, Vector3.ZERO, foot)
		feet.append(foot)
	mouth = Gfx.pivot(body, Vector3(0, -0.075, 0.272))
	Gfx.node(Gfx.ball(0.085, 0.05, 0.03, Color(0.24, 0.03, 0.08), 10, 6), Gfx.mat(), Vector3.ZERO, mouth)
	Gfx.node(Gfx.ball(0.045, 0.018, 0.012, Color(0.93, 0.38, 0.42), 8, 4), Gfx.mat(), Vector3(0, -0.02, 0.024), mouth)
	var crown := Gfx.pivot(body, Vector3(0, 0.255, -0.01))
	Gfx.node(Gfx.loft([[0.0, 0.16, 0.155, GOLD], [0.05, 0.155, 0.15, GOLD]], 12, false), gold, Vector3.ZERO, crown)
	for i in [-2, -1, 0, 1, 2]:
		var a: float = i * 0.55
		var h := 0.15 if i == 0 else 0.10
		Gfx.node(Gfx.tube(0.032, 0.0, h, GOLD, 6), gold, Vector3(sin(a) * 0.15, 0.04, cos(a) * 0.145), crown)
	Gfx.node(Gfx.ball(0.04, 0.04, 0.02, Color(0.9, 0.15, 0.2), 8, 6), gold, Vector3(0, 0.03, 0.158), crown)
	aura = Gfx.node(Gfx.quad(1.5), Gfx.flat("glow", Color(1.0, 0.85, 0.3, 0.55)), Vector3(0, 0.04, 0), self)
	aura.visible = false
	mouth.scale.y = 0.35

func play(name: String) -> void:
	if anim != name:
		anim = name
		t = 0.0

func face(dir: Vector2i) -> void:
	if dir != Vector2i.ZERO:
		target_yaw = atan2(dir.x, dir.y)

func absorb() -> void:
	gulp = 0.16

func _process(dt: float) -> void:
	pose(dt)

func pose(dt: float) -> void:
	t += dt
	clock += dt
	gulp = maxf(0.0, gulp - dt)
	yaw = lerp_angle(yaw, target_yaw, minf(1.0, dt * 16.0))
	root.rotation = Vector3(0, yaw, angle_difference(yaw, target_yaw) * -0.12)
	root.position = Vector3.ZERO
	root.scale = Vector3.ONE
	body.position = Vector3(0, 0.42 + sin(clock * 2.6) * 0.018, 0)
	body.rotation = Vector3.ZERO
	body.scale = Vector3.ONE
	var hand_pos := [Vector3(-0.40, 0.34, 0.04), Vector3(0.40, 0.34, 0.04)]
	var foot_pos := [Vector3(-0.14, 0.06, 0.04), Vector3(0.14, 0.06, 0.04)]
	var open := 0.35
	var eye_s := 1.0
	match anim:
		"idle", "turn":
			hand_pos[0].y += sin(clock * 2.2) * 0.02
			hand_pos[1].y += sin(clock * 2.2 + 1.0) * 0.02
			# Now and then Khepru looks about.
			body.rotation.y = sin(clock * 0.9) * 0.25 if fmod(clock, 7.0) > 4.5 else 0.0
		"walk", "run":
			var f := clock * (11.0 if anim == "walk" else 15.0)
			body.position.y = 0.42 + absf(sin(f)) * 0.09
			body.scale = Vector3(1.0 + (1.0 - absf(sin(f))) * 0.06, 0.94 + absf(sin(f)) * 0.10, 1.0)
			body.rotation.x = 0.10
			for i in 2:
				var s := 1.0 if i == 0 else -1.0
				foot_pos[i].z += sin(f) * 0.14 * s
				foot_pos[i].y += maxf(0.0, cos(f) * s) * 0.09
				hand_pos[i].z -= sin(f) * 0.13 * s
		"power":
			root.rotation.y = yaw + t * 14.0
			var k := 1.0 + sin(minf(t * 5.0, PI)) * 0.35
			root.scale = Vector3(k, k, k)
			for i in 2:
				hand_pos[i].y = 0.72
			open = 1.1
		"victory", "celebrate":
			var hop := absf(sin(t * 6.0))
			root.position.y = hop * 0.35
			root.rotation.y = sin(t * 3.0) * 0.9 + (t * 6.0 if fmod(t, 3.0) > 2.2 else 0.0)
			for i in 2:
				hand_pos[i] = Vector3((-1 if i == 0 else 1) * 0.36, 0.62 + sin(t * 12.0 + i * PI) * 0.12, 0.05)
			open = 1.0
			eye_s = 0.45
		"damage", "surprise":
			body.position.x = sin(t * 45.0) * 0.06 * maxf(0.0, 1.0 - t)
			eye_s = 1.35
			open = 1.3
			for i in 2:
				hand_pos[i].y = 0.6
		"defeat":
			var k := clampf(t / 0.9, 0.0, 1.0)
			root.rotation.y = yaw + k * 9.0
			root.scale = Vector3.ONE * (1.0 - k * 0.92)
			body.rotation.z = k * 1.4
			eye_s = 0.2
		"respawn":
			var k := clampf(t / 0.6, 0.0, 1.0)
			root.scale = Vector3.ONE * (k + sin(k * PI) * 0.25)
			root.position.y = (1.0 - k) * 1.2
		"teleport":
			var k := clampf(t / 0.45, 0.0, 1.0)
			root.scale = Vector3(k, 2.0 - k, k)
		"puzzle":
			body.rotation.x = 0.28
			for i in 2:
				hand_pos[i] = Vector3((-1 if i == 0 else 1) * 0.17, 0.38, 0.38)
		"absorb":
			open = 1.0
	if gulp > 0.0:
		open = 0.35 + sin(gulp / 0.16 * PI) * 0.95
	mouth.scale = Vector3(1.0, open, 1.0)
	var blink := 0.12 if fmod(clock, 3.7) < 0.1 else 1.0
	for e in eyes:
		e.scale = Vector3(1.0, eye_s * blink, 1.0)
	for i in 2:
		hands[i].position = hand_pos[i]
		feet[i].position = foot_pos[i]
	aura.visible = powered
	if powered:
		aura.scale = Vector3.ONE * (1.0 + sin(clock * 12.0) * 0.12)
