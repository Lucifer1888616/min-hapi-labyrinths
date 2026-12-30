class_name Gfx
extends RefCounted
## Procedural textures, materials and low-poly mesh building.

const DC := preload("res://shaders/dc.gdshader")
const FLAT := preload("res://shaders/flat.gdshader")

static var _tex := {}
static var _mat := {}

# ------------------------------------------------------------- textures

static func _noise(seed: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	return n

## Grey-scale detail maps (colour comes from vertex colours) plus a few masks.
static func tex(name: String) -> ImageTexture:
	if _tex.has(name):
		return _tex[name]
	var s := 64 if name in ["grain", "blob", "glow", "gold"] else 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var n := _noise(hash(name) % 1000, 0.06)
	for y in s:
		for x in s:
			var v := 0.9 + n.get_noise_2d(x, y) * 0.12
			var a := 1.0
			match name:
				"blocks":
					var row := y / 32
					var bx := (x + (row % 2) * 32) % 64
					if y % 32 < 3 or bx < 3:
						v *= 0.62
					elif y % 32 < 6:
						v *= 1.1
				"paving":
					if x % 64 < 2 or y % 64 < 2:
						v *= 0.7
					elif (x / 64 + y / 64) % 2 == 0:
						v *= 0.94
				"glyph":
					if y < 8 or y > 119 or (y > 14 and y < 18) or (y > 109 and y < 113):
						v *= 0.6
					else:
						var cx := x / 32
						var cy := (y - 22) / 28
						var lx := x % 32 - 16
						var ly := (y - 22) % 28 - 14
						var k := (cx * 7 + cy * 3) % 5
						var ink := false
						match k:
							0: ink = absi(int(sqrt(lx * lx + (ly + 4) * (ly + 4))) - 6) < 2 or (absi(lx) < 2 and ly > 1 and ly < 12) or (absi(ly - 4) < 2 and absi(lx) < 8)
							1: ink = absi(ly - int(sin(lx * 0.55) * 4.0)) < 2 and absi(lx) < 11
							2: ink = absi(int(sqrt(lx * lx * 2.0 + ly * ly)) - 9) < 2 or (absi(lx) < 1 and absi(ly) < 9)
							3: ink = (absi(lx) + absi(ly) < 11 and absi(lx) + absi(ly) > 7)
							4: ink = (absi(lx) < 2 and absi(ly) < 11) or (absi(ly + absi(lx) - 2) < 2 and absi(lx) < 9)
						if ink:
							v *= 0.55
				"water":
					var w := sin((x + n.get_noise_2d(x, y) * 30.0) * TAU / 32.0) * sin((y + n.get_noise_2d(y, x) * 30.0) * TAU / 42.6)
					v = 0.82 + (0.35 if w > 0.55 else w * 0.08)
				"grass":
					v = 0.85 + n.get_noise_2d(x * 5.0, y * 2.0) * 0.3
				"crystal":
					v = 0.8 + (0.35 if (x + y * 2) % 40 < 3 or (x * 2 - y + 256) % 56 < 3 else n.get_noise_2d(x, y) * 0.2)
				"fire":
					v = 0.8 + n.get_noise_2d(x * 2.0, y * 0.7) * 0.6
				"gold":
					v = 0.82 + sin((x + y) * TAU / 32.0) * 0.18
				"blob", "glow":
					var d := Vector2(x - s / 2.0 + 0.5, y - s / 2.0 + 0.5).length() / (s / 2.0)
					v = 0.0 if name == "blob" else 1.0
					a = clampf(1.0 - d, 0.0, 1.0)
					a = minf(1.0, a * 1.8) if name == "blob" else a * a
			v = clampf(v, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v, a))
	img.generate_mipmaps()
	_tex[name] = ImageTexture.create_from_image(img)
	return _tex[name]

## A painted 360-degree sky: gradient, stars, distant pyramids and dunes.
static func sky(top: Color, horizon: Color, ground: Color, stars: float, shapes: String) -> ImageTexture:
	var key := "sky%s%s%s" % [top, horizon, shapes]
	if _tex.has(key):
		return _tex[key]
	var sw := 512
	var sh := 256
	var img := Image.create(sw, sh, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := _noise(3, 0.02)
	for y in sh:
		for x in sw:
			var t := y / float(sh)
			var c := top.lerp(horizon, clampf(t * 2.0, 0.0, 1.0)) if t < 0.5 else horizon.lerp(ground, clampf((t - 0.5) * 3.0, 0.0, 1.0))
			if t < 0.48:
				c = c.lightened(clampf(n.get_noise_2d(x, y * 4.0), 0.0, 1.0) * 0.25)
			img.set_pixel(x, y, c)
	for i in int(stars * 300):
		img.set_pixel(rng.randi() % sw, rng.randi() % 100, Color(1, 0.95, 0.85))
	# The Seven Stars.
	for p in [[40, 30], [52, 24], [66, 34], [58, 44], [80, 28], [46, 52], [72, 52]]:
		for dx in range(-1, 2):
			img.set_pixel(p[0] + dx, p[1], Color(0.85, 0.95, 1.0))
			img.set_pixel(p[0], p[1] + dx, Color(0.85, 0.95, 1.0))
	for i in 9:
		var cx := rng.randi_range(0, sw - 1)
		var hh := rng.randi_range(12, 34)
		var col := horizon.darkened(0.3 + rng.randf() * 0.15)
		for y in hh:
			var half := y if shapes == "pyramids" else maxi(1, int(y * 0.25) + (3 if y > hh / 2 else 0))
			for dx in range(-half, half + 1):
				img.set_pixel(posmod(cx + dx, sw), 130 - hh + y, col if dx < 0 else col.lightened(0.12))
	_tex[key] = ImageTexture.create_from_image(img)
	return _tex[key]

# ------------------------------------------------------------- materials

static func mat(texture := "", tint := Color.WHITE, gloss := 0.0, emissive := 0.0, scroll := Vector2.ZERO, wobble := 0.0, solid := 0.0) -> ShaderMaterial:
	var key := "%s|%s|%s|%s|%s|%s|%s" % [texture, tint, gloss, emissive, scroll, wobble, solid]
	if _mat.has(key):
		return _mat[key]
	var m := ShaderMaterial.new()
	m.shader = DC
	if texture != "":
		m.set_shader_parameter("albedo_tex", tex(texture))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("emissive", emissive)
	m.set_shader_parameter("scroll", scroll)
	m.set_shader_parameter("wobble", wobble)
	m.set_shader_parameter("solid", solid)
	_mat[key] = m
	return m

static func flat(texture: String, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FLAT
	if texture != "":
		m.set_shader_parameter("albedo_tex", tex(texture))
	m.set_shader_parameter("tint", tint)
	return m

static func node(mesh: Mesh, material: Material, pos := Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	if parent != null:
		parent.add_child(mi)
	return mi

static func pivot(parent: Node, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

# ------------------------------------------------------------- meshes

## Stack of elliptical rings: the one primitive most characters are made from.
## rings: [y, radius_x, radius_z, colour] from bottom to top.
static func loft(rings: Array, seg := 10, caps := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vert := func(i: int, j: int) -> void:
		var r: Array = rings[i]
		var a := TAU * j / seg
		var lo: Array = rings[maxi(0, i - 1)]
		var hi: Array = rings[mini(rings.size() - 1, i + 1)]
		var slope: float = ((lo[1] + lo[2]) - (hi[1] + hi[2])) * 0.5 / maxf(0.001, hi[0] - lo[0])
		var nrm := Vector3(cos(a) / maxf(0.01, r[1]), 0, sin(a) / maxf(0.01, r[2])).normalized()
		st.set_normal(Vector3(nrm.x, slope, nrm.z).normalized())
		st.set_color(r[3])
		st.set_uv(Vector2(float(j) / seg * 2.0, -r[0]))
		st.add_vertex(Vector3(cos(a) * r[1], r[0], sin(a) * r[2]))
	for i in rings.size() - 1:
		for j in seg:
			for v in [[i, j], [i, j + 1], [i + 1, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				vert.call(v[0], v[1])
	if caps:
		for end in [0, rings.size() - 1]:
			var r: Array = rings[end]
			if r[1] < 0.005:
				continue
			for j in seg:
				var a := TAU * j / seg
				var b := TAU * (j + 1) / seg
				var tri := [Vector3(0, r[0], 0), Vector3(cos(a) * r[1], r[0], sin(a) * r[2]), Vector3(cos(b) * r[1], r[0], sin(b) * r[2])]
				if end != 0:
					tri = [tri[0], tri[2], tri[1]]
				for k in [0, 2, 1] if false else [0, 1, 2]:
					st.set_normal(Vector3.DOWN if end == 0 else Vector3.UP)
					st.set_color(r[3])
					st.set_uv(Vector2(tri[k].x, tri[k].z))
					st.add_vertex(tri[k])
	return st.commit()

static func ball(rx: float, ry: float, rz: float, color: Color, seg := 12, rows := 8, color2 := Color(0, 0, 0, 0)) -> ArrayMesh:
	var rings := []
	for i in rows + 1:
		var a := -PI / 2 + PI * i / rows
		var c := color
		if color2.a > 0.0 and i < rows / 2:
			c = color2
		rings.append([sin(a) * ry, cos(a) * rx, cos(a) * rz, c])
	return loft(rings, seg, false)

static func tube(r0: float, r1: float, height: float, color: Color, seg := 8) -> ArrayMesh:
	return loft([[0.0, r0, r0, color], [height, r1, r1, color]], seg)

## Adds an axis-aligned box. `shade` darkens the foot of the sides (baked AO).
static func box_into(st: SurfaceTool, lo: Vector3, hi: Vector3, color: Color, shade := 0.72, uv_scale := 1.0) -> void:
	var foot := color.darkened(1.0 - shade)
	var faces := [
		[Vector3.UP, Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)],
		[Vector3.BACK, Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z)],
		[Vector3.FORWARD, Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z)],
		[Vector3.RIGHT, Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z)],
		[Vector3.LEFT, Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, lo.y, lo.z)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		for k in [1, 2, 3, 1, 3, 4]:
			var v: Vector3 = f[k]
			st.set_normal(n)
			st.set_color(color if n == Vector3.UP or v.y == hi.y else foot)
			var uv := Vector2(v.x, v.z) if n == Vector3.UP else Vector2(v.x if n.z != 0.0 else v.z, -v.y)
			st.set_uv(uv * uv_scale)
			st.add_vertex(v)

static func box(size: Vector3, color: Color, shade := 0.8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	box_into(st, -size / 2.0, size / 2.0, color, shade)
	return st.commit()

static func quad(size: float, color := Color.WHITE) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size / 2.0
	var p := [Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h), Vector3(-h, 0, h)]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.set_color(color)
		st.set_uv(uv[k])
		st.add_vertex(p[k])
	return st.commit()

static func blob(parent: Node, size: float, alpha := 0.45) -> MeshInstance3D:
	return node(quad(size), flat("blob", Color(1, 1, 1, alpha)), Vector3(0, 0.015, 0), parent)

static func triangles(n: Node) -> int:
	var total := 0
	if n is MeshInstance3D and n.mesh != null:
		for s in n.mesh.get_surface_count():
			total += n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size() / 3
	for c in n.get_children():
		total += triangles(c)
	return total
