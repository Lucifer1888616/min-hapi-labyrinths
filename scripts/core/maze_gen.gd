class_name MazeGen
extends RefCounted
## Endless Multiverse: mirrored, braided mazes. Every result passes Validator.

const THEME_LIST := ["nile", "temple", "garden", "sanctum", "throne"]

static func make(depth: int, seed: int) -> Stage:
	for attempt in 20:
		var s := _try(depth, seed + attempt * 7919)
		if Validator.validate(s).ok:
			return s
	return Stage.load_file("res://resources/stages/classic1.json")

static func _try(depth: int, seed: int) -> Stage:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var w := 19
	var h := 15
	var g: Array = []
	for y in h:
		var row: Array = []
		row.resize(w)
		row.fill("#")
		g.append(row)
	var mid := w / 2
	# Depth-first carve of the left half on odd cells, then mirror.
	var stack: Array[Vector2i] = [Vector2i(1, 1)]
	g[1][1] = "."
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var next: Array[Vector2i] = []
		for d in Sim.DIRS:
			var n := c + d * 2
			if n.x >= 1 and n.x <= mid and n.y >= 1 and n.y <= h - 2 and g[n.y][n.x] == "#":
				next.append(n)
		if next.is_empty():
			stack.pop_back()
			continue
		var n: Vector2i = next[rng.randi() % next.size()]
		g[(c.y + n.y) / 2][(c.x + n.x) / 2] = "."
		g[n.y][n.x] = "."
		stack.append(n)
	for y in h:
		for x in mid:
			g[y][w - 1 - x] = g[y][x]
	for x in [mid - 1, mid, mid + 1]:
		g[h - 2][x] = "."
	# Braid: no dead ends, so a chase always has a way out.
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if g[y][x] != ".":
				continue
			var walls: Array[Vector2i] = []
			for d in Sim.DIRS:
				if g[y + d.y][x + d.x] == "#":
					walls.append(d)
			if walls.size() >= 3:
				var opts := walls.filter(func(d):
					var far: Vector2i = Vector2i(x, y) + d * 2
					return far.x > 0 and far.y > 0 and far.x < w - 1 and far.y < h - 1)
				if not opts.is_empty():
					var d: Vector2i = opts[rng.randi() % opts.size()]
					g[y + d.y][x + d.x] = "."
					g[y + d.y][w - 1 - x - d.x] = "."
	g[h - 2][mid] = "K"
	g[1][1] = "A"
	g[1][w - 2] = "A"
	if g[h - 2][1] == ".":
		g[h - 2][1] = "A"
		g[h - 2][w - 2] = "A"
	var kinds := ["c", "z", "m", "v", "c", "g"]
	var count := clampi(2 + depth / 2, 2, 6)
	var placed := 0
	var spots: Array[Vector2i] = []
	for y in [3, 1, 5]:
		for x in [mid, mid - 2, mid + 2, mid - 4, mid + 4]:
			spots.append(Vector2i(x, y))
	for s in spots:
		if placed < count and g[s.y][s.x] == ".":
			g[s.y][s.x] = kinds[placed]
			placed += 1
	if depth % 3 == 0:
		g[5][1] = "S" if g[5][1] == "." else g[5][1]
	var rows: Array = []
	for row in g:
		rows.append("".join(PackedStringArray(row)))
	return Stage.from_dict({"id": "endless", "name": "Endless Multiverse - Depth %d" % depth,
		"theme": THEME_LIST[(depth - 1) % THEME_LIST.size()], "music": ["sanctuary", "temple", "garden", "sanctum", "boss"][(depth - 1) % 5],
		"mode": "classic", "par": 120, "rows": rows})
