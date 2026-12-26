class_name MinHapi
extends Node3D
## The seven-armed Goddess: three mirrored pairs and one central ceremonial arm.

const SKIN := Color(0.07, 0.52, 0.32)
const LINEN := Color(0.96, 0.94, 0.86)
const GOLD := Color(0.98, 0.76, 0.24)
const TURQUOISE := Color(0.12, 0.72, 0.72)
const LAPIS := Color(0.13, 0.22, 0.62)
const HAIR := Color(0.035, 0.03, 0.055)

## [side, shoulder height, upper angle from hanging, forearm angle]
const PAIRS := [[1.56, 2.28, 2.60], [1.42, 1.50, 1.68], [1.28, 0.70, 0.86]]

var arms: Array[Dictionary] = []
var head: Node3D
var clock := 0.0
var gesture := "bless"

func _init(statue := false) -> void:
	var skin := Gfx.mat("", Color.WHITE, 0.25)
	var cloth := Gfx.mat("", Color.WHITE, 0.08)
	var gold := Gfx.mat("gold", Color.WHITE, 0.8)
	if statue:
		skin = Gfx.mat("blocks", Color(0.55, 1.0, 0.85), 0.3)
	Gfx.blob(self, 1.5)
	# Robe, sash and torso.
	Gfx.node(Gfx.loft([[0.02, 0.40, 0.30, LINEN.darkened(0.1)], [0.10, 0.38, 0.29, GOLD], [0.14, 0.37, 0.28, LINEN],
		[0.60, 0.25, 0.19, LINEN], [0.92, 0.215, 0.15, LINEN], [1.04, 0.15, 0.11, LINEN]], 14), cloth, Vector3.ZERO, self)
	Gfx.node(Gfx.loft([[1.00, 0.158, 0.118, GOLD], [1.07, 0.152, 0.114, GOLD]], 14, false), gold, Vector3.ZERO, self)
	Gfx.node(Gfx.box(Vector3(0.09, 0.72, 0.02), TURQUOISE), cloth, Vector3(0, 0.66, 0.215), self).rotation.x = -0.16
	for i in 5:
		Gfx.node(Gfx.box(Vector3(0.10, 0.025, 0.025), GOLD), gold, Vector3(0, 0.40 + i * 0.13, 0.262 - i * 0.021), self)
	Gfx.node(Gfx.loft([[1.06, 0.145, 0.108, LINEN], [1.25, 0.18, 0.13, LINEN], [1.40, 0.215, 0.135, LINEN],
		[1.55, 0.23, 0.12, SKIN], [1.63, 0.13, 0.09, SKIN], [1.66, 0.062, 0.058, SKIN], [1.78, 0.058, 0.056, SKIN]], 14), skin, Vector3.ZERO, self)
	# Wesekh collar: banded rings in gold, lapis and turquoise.
	var bands := [[1.66, 0.085, GOLD], [1.625, 0.15, LAPIS], [1.59, 0.205, TURQUOISE], [1.555, 0.245, GOLD], [1.525, 0.255, GOLD]]
	var rings := []
	for b in bands:
		rings.push_front([b[0], b[1], b[1] * 0.66, b[2]])
	Gfx.node(Gfx.loft(rings, 18, false), gold, Vector3(0, 0, 0.012), self)
	# Head, hair, eyes and Atef crown.
	head = Gfx.pivot(self, Vector3(0, 1.91, 0))
	Gfx.node(Gfx.ball(0.14, 0.168, 0.138, SKIN, 14, 10), skin, Vector3.ZERO, head)
	Gfx.node(Gfx.ball(0.162, 0.15, 0.13, HAIR, 12, 8), cloth, Vector3(0, 0.055, -0.055), head)
	Gfx.node(Gfx.loft([[-0.55, 0.15, 0.04, HAIR], [-0.05, 0.19, 0.075, HAIR], [0.10, 0.16, 0.07, HAIR]], 10), cloth, Vector3(0, 0, -0.09), head)
	for side in [-1, 1]:
		Gfx.node(Gfx.loft([[-0.38, 0.028, 0.025, HAIR], [-0.02, 0.05, 0.055, HAIR], [0.10, 0.03, 0.05, HAIR]], 8), cloth, Vector3(side * 0.142, 0, -0.005), head)
		var eye := Gfx.pivot(head, Vector3(side * 0.052, 0.018, 0.128))
		eye.rotation.y = side * 0.30
		Gfx.node(Gfx.ball(0.032, 0.017, 0.010, Color(1.0, 0.85, 0.2), 8, 6), Gfx.mat("", Color.WHITE, 0.0, 0.85), Vector3.ZERO, eye)
		Gfx.node(Gfx.ball(0.009, 0.012, 0.005, HAIR, 6, 4), cloth, Vector3(0, 0, 0.010), eye)
		Gfx.node(Gfx.box(Vector3(0.082, 0.009, 0.008), HAIR), cloth, Vector3(side * 0.012, 0.018, 0.006), eye)
		Gfx.node(Gfx.box(Vector3(0.04, 0.009, 0.008), HAIR), cloth, Vector3(side * 0.045, -0.002, 0.002), eye).rotation.z = -side * 0.35
		var plume := Gfx.node(Gfx.loft([[0.0, 0.035, 0.012, GOLD], [0.20, 0.062, 0.012, TURQUOISE], [0.34, 0.05, 0.012, GOLD], [0.42, 0.01, 0.008, GOLD]], 8), gold, Vector3(side * 0.12, 0.17, -0.02), head)
		plume.rotation.z = -side * 0.14
		var horn := Gfx.node(Gfx.tube(0.022, 0.004, 0.17, GOLD, 6), gold, Vector3(side * 0.09, 0.17, 0.01), head)
		horn.rotation.z = -side * 1.35
	Gfx.node(Gfx.ball(0.026, 0.008, 0.010, Color(0.30, 0.10, 0.12), 8, 4), cloth, Vector3(0, -0.075, 0.125), head)
	Gfx.node(Gfx.tube(0.012, 0.018, 0.05, SKIN.lightened(0.1), 6), skin, Vector3(0, -0.038, 0.130), head)
	Gfx.node(Gfx.loft([[0.14, 0.11, 0.11, GOLD], [0.17, 0.108, 0.108, GOLD]], 12, false), gold, Vector3.ZERO, head)
	Gfx.node(Gfx.loft([[0.16, 0.095, 0.095, LINEN], [0.30, 0.085, 0.085, LINEN], [0.45, 0.045, 0.045, LINEN], [0.50, 0.052, 0.052, GOLD], [0.54, 0.01, 0.01, GOLD]], 12), cloth, Vector3.ZERO, head)
	Gfx.node(Gfx.ball(0.052, 0.052, 0.02, Color(0.95, 0.35, 0.15), 10, 8), gold, Vector3(0, 0.215, 0.10), head)
	for side in [-1, 1]:
		for i in PAIRS.size():
			var p: Array = PAIRS[i]
			# The pairs sit a little behind one another so they never cross.
			_arm(Vector3(side * 0.215, p[0], -0.02 - i * 0.012), side, p[1], p[2], skin, gold)
	_arm(Vector3(0.0, 1.30, 0.13), 0, 0.0, 0.0, skin, gold)

func _arm(at: Vector3, side: int, upper: float, fore: float, skin: Material, gold: Material) -> void:
	var sh := Gfx.pivot(self, at)
	var up := 0.30
	var lo := 0.29
	Gfx.node(Gfx.loft([[-up, 0.032, 0.032, SKIN], [0.0, 0.048, 0.048, SKIN]], 8), skin, Vector3.ZERO, sh)
	Gfx.node(Gfx.loft([[-0.13, 0.049, 0.049, GOLD], [-0.08, 0.052, 0.052, GOLD]], 8, false), gold, Vector3.ZERO, sh)
	var elbow := Gfx.pivot(sh, Vector3(0, -up, 0))
	Gfx.node(Gfx.loft([[-lo, 0.022, 0.022, SKIN], [0.0, 0.033, 0.033, SKIN]], 8), skin, Vector3.ZERO, elbow)
	Gfx.node(Gfx.loft([[-lo + 0.02, 0.031, 0.031, GOLD], [-lo + 0.09, 0.033, 0.033, GOLD]], 8, false), gold, Vector3.ZERO, elbow)
	var hand := Gfx.pivot(elbow, Vector3(0, -lo, 0))
	Gfx.node(Gfx.ball(0.036, 0.055, 0.022, SKIN, 8, 6), skin, Vector3(0, -0.035, 0), hand)
	Gfx.node(Gfx.ball(0.012, 0.026, 0.012, SKIN, 6, 4), skin, Vector3(0.035, -0.02, 0.01), hand)
	if side == 0:
		# The ceremonial arm holds the ankh.
		var ankh := Gfx.pivot(hand, Vector3(0, -0.07, 0))
		ankh.name = "Ankh"
		Gfx.node(Gfx.box(Vector3(0.028, 0.22, 0.028), GOLD), gold, Vector3(0, -0.06, 0), ankh)
		Gfx.node(Gfx.box(Vector3(0.14, 0.028, 0.028), GOLD), gold, Vector3(0, 0.05, 0), ankh)
		var loop := TorusMesh.new()
		loop.inner_radius = 0.033
		loop.outer_radius = 0.060
		loop.rings = 12
		loop.ring_segments = 6
		var lm := Gfx.node(loop, Gfx.mat("gold", GOLD, 0.8), Vector3(0, 0.12, 0), ankh)
		lm.rotation.x = PI / 2
		ankh.rotation.x = PI
	arms.append({"shoulder": sh, "elbow": elbow, "hand": hand, "side": side, "upper": upper, "fore": fore})
	_pose_arm(arms.size() - 1, 0.0)

func _pose_arm(i: int, sway: float) -> void:
	var a: Dictionary = arms[i]
	if a.side == 0:
		a.shoulder.rotation = Vector3(-0.35 - sway, 0, 0)
		a.elbow.rotation = Vector3(-1.45 - sway, 0, 0)
		return
	var lift := 0.0
	if gesture == "open":
		lift = 0.12
	var u: float = a.upper * 0.82 + lift + sway
	a.shoulder.rotation = Vector3(-0.10, 0, a.side * u)
	a.elbow.rotation = Vector3(-0.22, 0, a.side * (a.fore - a.upper * 0.82 + sway * 0.8))

func _process(dt: float) -> void:
	pose(dt)

func pose(dt: float) -> void:
	clock += dt
	for i in arms.size():
		# A slow wave that travels down the arms, like a temple dance.
		var row := i % 3 if i < 6 else 0
		_pose_arm(i, sin(clock * 1.3 - row * 0.7) * 0.07)
	head.rotation.z = sin(clock * 0.6) * 0.03
