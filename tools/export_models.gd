extends SceneTree
## Writes the procedural characters as .glb for Blender and other tools:
##   godot --headless --path . -s tools/export_models.gd

func _initialize() -> void:
	var list := {"khepru": Khepru.new(), "min_hapi": MinHapi.new()}
	for kind in EnemyModel.NAMES:
		if kind != "hunter":
			list[kind] = EnemyModel.new(kind)
	for name in list:
		var n: Node3D = list[name]
		n.name = name.to_pascal_case()
		_plain(n)
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_scene(n, state)
		if err == OK:
			err = doc.write_to_filesystem(state, "res://assets/models/%s.glb" % name)
		print(name, " ", error_string(err))
		n.free()
	quit()

## Game shaders do not travel; keep vertex colours in a standard material.
## Effects (shadows, glows) and hidden parts are dropped.
func _plain(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.material_override is ShaderMaterial and c.material_override.shader == Gfx.FLAT:
			n.remove_child(c)
			c.free()
		elif c is Node3D and not c.visible:
			n.remove_child(c)
			c.free()
		else:
			_plain(c)
	if n is MeshInstance3D:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.8
		n.material_override = null
		var mesh: Mesh = n.mesh.duplicate()
		if mesh is ArrayMesh:
			for s in mesh.get_surface_count():
				mesh.surface_set_material(s, m)
		n.mesh = mesh
