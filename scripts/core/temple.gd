class_name Temple
extends Node3D
## The Goddess's dimensional sanctuary: backdrop for title, menus and cinematics.

var camera := Camera3D.new()
var goddess: MinHapi
var khepru: Khepru
var clock := 0.0
var shot := "title"

func _init(skin := 0) -> void:
	var env := Environment.new()
	var sm := PanoramaSkyMaterial.new()
	sm.panorama = Gfx.sky(Color(0.03, 0.04, 0.18), Color(0.55, 0.28, 0.55), Color(0.05, 0.14, 0.24), 1.0, "pyramids")
	var sky := Sky.new()
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	RenderingServer.global_shader_parameter_set("fog_color", Color(0.20, 0.12, 0.32))
	RenderingServer.global_shader_parameter_set("fog_range", Vector2(9, 34))
	# Dais in three steps, and the river behind.
	for i in 3:
		var r := 2.4 - i * 0.45
		Gfx.node(Gfx.loft([[0.0, r, r, Color(0.80, 0.60, 0.40)], [0.16, r - 0.04, r - 0.04, Color(0.92, 0.74, 0.50)]], 20), Gfx.mat("blocks"), Vector3(0, -0.48 + i * 0.16, 0), self)
	Gfx.node(Gfx.quad(70.0, Color(0.10, 0.36, 0.56)), Gfx.mat("water", Color.WHITE, 0.3, 0.0, Vector2(0.4, 0.25)), Vector3(0, -0.5, 0), self)
	for side in [-1, 1]:
		for i in 4:
			var at := Vector3(side * (2.6 + i * 0.35), -0.5, 1.0 - i * 2.0)
			Gfx.node(Gfx.loft([[0.0, 0.42, 0.42, Color(0.99, 0.78, 0.24)], [0.2, 0.30, 0.30, Color(0.92, 0.70, 0.46)],
				[2.9, 0.25, 0.25, Color(0.96, 0.78, 0.52)], [3.1, 0.46, 0.46, Color(0.14, 0.70, 0.52)], [3.3, 0.40, 0.40, Color(0.99, 0.78, 0.24)]], 12), Gfx.mat("glyph"), at, self)
		var glow := Gfx.node(Gfx.quad(2.4), Gfx.flat("glow", Color(1.0, 0.65, 0.2, 0.5)), Vector3(side * 1.9, -0.1, 0.6), self)
		glow.rotation.x = 0.3
	var halo := Gfx.node(Gfx.quad(4.2), Gfx.flat("glow", Color(1.0, 0.8, 0.35, 0.55)), Vector3(0, 1.75, -0.6), self)
	halo.rotation.x = PI / 2
	goddess = MinHapi.new()
	add_child(goddess)
	khepru = Khepru.new(skin)
	khepru.position = Vector3(0.95, 0.0, 0.95)
	khepru.target_yaw = -0.35
	add_child(khepru)
	camera.fov = 38
	add_child(camera)

func _process(dt: float) -> void:
	clock += dt
	var sway := sin(clock * 0.25) * 0.22
	var pos := Vector3(sway * 2.0, 1.75, 6.2)
	var look := Vector3(0, 1.22, 0)
	match shot:
		"title":
			pos = Vector3(sway * 2.0, 2.0, 7.1)
			look = Vector3(0, 1.55, 0)
		"menu":
			pos = Vector3(1.6 + sway, 1.7, 7.0)
			look = Vector3(1.65, 1.2, 0)
		"cinematic", "goddess":
			pos = Vector3(0.3 + sway, 1.9, 4.6)
			look = Vector3(0, 1.3, 0)
		"gallery_goddess":
			pos = Vector3(-1.2 + sway * 0.4, 1.8, 5.4)
			look = Vector3(-1.2, 1.25, 0)
		"gallery_khepru":
			pos = Vector3(-0.1 + sway * 0.4, 0.95, 3.9)
			look = Vector3(-0.05, 0.5, 0.9)
		"khepru":
			pos = Vector3(1.4 + sway, 0.9, 3.6)
			look = Vector3(0.8, 0.3, 0.9)
	if camera.is_inside_tree():
		camera.look_at_from_position(camera.position.lerp(pos, minf(1.0, dt * 4.0)) if camera.position != Vector3.ZERO else pos, look)
