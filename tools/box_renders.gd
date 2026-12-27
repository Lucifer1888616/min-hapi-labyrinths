extends SceneTree
## High-resolution renders for the box art:
##   godot --path . -s tools/box_renders.gd -- OUTDIR

var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run()

func _run() -> void:
	await process_frame
	RenderingServer.global_shader_parameter_set("fog_color", Color(0.7, 0.6, 0.6))
	RenderingServer.global_shader_parameter_set("fog_range", Vector2(500, 900))
	var g := MinHapi.new()
	await _shot("goddess", g, Vector3(0, 1.55, 4.9), Vector3(0, 1.32, 0), 34, Vector2i(1800, 2200))
	for pose in [["khepru", "victory", 0.42, -0.30], ["khepru_run", "run", 0.2, 0.55]]:
		var k := Khepru.new()
		await _shot(pose[0], k, Vector3(0, 1.0, 2.7), Vector3(0, 0.45, 0), 36, Vector2i(1600, 1600), func():
			k.play(pose[1])
			k.target_yaw = pose[3]
			k.yaw = pose[3]
			k.clock = 0.6
			k.pose(pose[2])
			# The scarab's wings read as frowning brows at cover size.
			for part in k.body.get_children():
				if part is Node3D and part.position.is_equal_approx(Vector3(0, 0.165, 0.262)):
					for i in range(1, part.get_child_count()):
						part.get_child(i).visible = false
			if pose[1] == "victory":
				k.root.rotation.y = pose[3]
				k.mouth.scale.y = 0.6
				for e in k.eyes:
					e.scale = Vector3.ONE)
	for kind in ["crimson", "azure", "violet", "amber", "scarab_king"]:
		var e := EnemyModel.new(kind)
		var king: bool = kind == "scarab_king"
		await _shot(kind, e, Vector3(0.9, 1.6 if king else 1.0, 4.2 if king else 2.6), Vector3(0, 0.6 if king else 0.45, 0), 34, Vector2i(1200, 1200))
	await _maze()
	quit()

func _viewport(size: Vector2i, clear: bool) -> SubViewport:
	var v := SubViewport.new()
	v.size = size
	v.own_world_3d = true
	v.transparent_bg = clear
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	return v

func _save(v: SubViewport, name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("rendered ", name)
	v.queue_free()

func _shot(name: String, model: Node3D, from: Vector3, at: Vector3, fov: float, size: Vector2i, setup := Callable()) -> void:
	var v := _viewport(size, true)
	v.add_child(model)
	model.process_mode = Node.PROCESS_MODE_DISABLED
	# Blob shadows and glows are for the game floor, not for cut-outs.
	for c in model.get_children():
		if c is MeshInstance3D and c.material_override is ShaderMaterial and c.material_override.shader == Gfx.FLAT:
			c.visible = false
	if setup.is_valid():
		setup.call()
		if model is Khepru:
			model.aura.visible = false
	var cam := Camera3D.new()
	cam.fov = fov
	v.add_child(cam)
	cam.look_at_from_position(from, at)
	await _save(v, name)

func _maze() -> void:
	var v := _viewport(Vector2i(2400, 2400), false)
	var sim := Sim.new().setup(Stage.load_file("res://resources/stages/w1s1.json"), "guardian", {"no_enemies": true})
	var view := MazeView.new(sim)
	v.add_child(view)
	RenderingServer.global_shader_parameter_set("fog_range", Vector2(14, 48))
	for a in view.actors:
		a.free()
	view.actors.clear()
	view.set_process(false)
	# Place the sparks once, since the view no longer updates itself.
	for c in view.spark_index:
		view.spark_mm.set_instance_transform(view.spark_index[c], Transform3D(Basis(), MazeView.wc(c) + Vector3(0, 0.3, 0)))
	var cam := Camera3D.new()
	cam.fov = 52
	v.add_child(cam)
	cam.look_at_from_position(Vector3(9.5, 6.2, 23.0), Vector3(9.5, 2.2, 6.0))
	await _save(v, "maze")
