class_name Bot
extends RefCounted
## A simple autoplayer that drives Sim through its public input, used by the
## tests to prove stages can be finished and by the title-screen attract mode.

var sim: Sim
var plan: Array[Vector2i] = []
var avoid_enemies := false

func _init(p_sim: Sim, p_avoid := false) -> void:
	sim = p_sim
	avoid_enemies = p_avoid

func attach(player := 0) -> void:
	sim.players[player].brain = decide

func decide(a: Sim.Actor) -> Vector2i:
	if not plan.is_empty():
		return plan.pop_front()
	if sim.boss != null:
		return _boss_move(a)
	for g in ["a", "b"]:
		if sim.gate_open[g] or sim.plates[g].is_empty():
			continue
		for plate in sim.plates[g]:
			if sim.block_at(plate) >= 0:
				continue
			for i in sim.blocks.size():
				var p := Validator.push_plan(sim, a.cell, i, plate)
				if not p.is_empty():
					plan = p
					return plan.pop_front()
	return _nearest(a)

func _goal(c: Vector2i) -> bool:
	if sim.items.has(c):
		var it: String = sim.items[c]
		if it == "anchor":
			return sim.powers.has(7)
		if it == "cage":
			return sim.powers.has(3)
		return it != "ankh" or sim.sparks_left < 3
	return c == sim.exit_cell and sim.exit_open()

## Breadth-first over (cell, reality), so Continuity can be planned for.
func _nearest(a: Sim.Actor) -> Vector2i:
	var start := [a.cell, sim.phase]
	var first := {start: Vector2i.ZERO}
	var queue := [start]
	var head := 0
	while head < queue.size():
		var s: Array = queue[head]
		head += 1
		var moves: Array = []
		for d in Sim.DIRS:
			moves.append(d)
		if sim.powers.has(6):
			moves.append("swap")
		for m in moves:
			var n: Array
			if m is String:
				var here := sim.tile(s[0])
				if here == Stage.T.PHASE_A or here == Stage.T.PHASE_B:
					continue
				n = [s[0], 1 - s[1]]
			else:
				var c := sim.wrap_cell(s[0] + m)
				var keep := sim.phase
				sim.phase = s[1]
				var ok := sim.open_cell(c, true) and sim.block_at(c) < 0
				sim.phase = keep
				if sim.tile(c) == Stage.T.HAZARD and not sim.powers.has(5):
					ok = false
				if avoid_enemies and sim.radiant <= 1.0:
					for e in sim.enemies:
						if e.state != "regen" and e.state != "retreat" and e.pos().distance_to(Vector2(c)) < 2.0:
							ok = false
				if not ok:
					continue
				n = [c, s[1]]
				if sim.teleports.has(c):
					n = [sim.teleports[(sim.teleports.find(c) + 1) % sim.teleports.size()], s[1]]
			if first.has(n):
				continue
			var f: Variant = first[s] if s != start else m
			first[n] = f
			if not (m is String) and _goal(sim.wrap_cell(s[0] + m)):
				if f is String:
					# A hunter in the way can block the shift; wait and try again.
					return _nearest(a) if sim.toggle_phase() else Vector2i.ZERO
				return f
			queue.append(n)
	if avoid_enemies:
		for d in Sim.DIRS:
			if sim.can_move(a, d, false):
				return d
	return Vector2i.ZERO

func _boss_move(a: Sim.Actor) -> Vector2i:
	var b := sim.boss
	var bp := b.pos()
	if b.state == "stunned":
		return _path(a, [sim.wrap_cell(b.cell)], Vector2.INF)
	if b.kind == "thorn_sovereign":
		# Take the hands first, then break the anchors.
		var goals: Array = []
		for c in sim.items:
			if String(sim.items[c]).begins_with("shrine"):
				goals.append(c)
		if goals.is_empty():
			for c in sim.items:
				if sim.items[c] == "anchor":
					goals.append(c)
		return _path(a, goals, bp)
	if b.state == "charge" or b.state == "telegraph":
		# Get off the line of the charge.
		var in_line: bool = (a.cell.x == b.cell.x and b.dir.x == 0) or (a.cell.y == b.cell.y and b.dir.y == 0)
		if not in_line:
			return Vector2i.ZERO
		for d in [Vector2i(b.dir.y, b.dir.x), Vector2i(-b.dir.y, -b.dir.x), b.dir]:
			if sim.can_move(a, d, false):
				return d
		return Vector2i.ZERO
	var danger := _threats()
	for t in danger:
		if a.cell.distance_squared_to(t.cell) <= 6 or (b.state == "roam" and bp.distance_to(Vector2(a.cell)) < 2.6):
			return _flee(a)
	# Bait: stand between the king and an obelisk, on the same clear line.
	var spots: Array = []
	var near: Array = []
	for d in Sim.DIRS:
		var line: Array = []
		var c := b.cell
		for _i in sim.w:
			c = sim.wrap_cell(c + d)
			if sim.tile(c) == Stage.T.OBELISK:
				spots.append_array(line)
				break
			if not sim.open_cell(c, false):
				break
			if Vector2(c).distance_to(bp) > 1.9:
				line.append(c)
	if spots.has(a.cell):
		return Vector2i.ZERO
	if not spots.is_empty():
		var go := _path(a, spots, bp)
		if go != Vector2i.ZERO:
			return go
	# Otherwise wait beside an obelisk and let him come.
	for y in sim.h:
		for x in sim.w:
			var o := Vector2i(x, y)
			if sim.terrain[sim.idx(o)] == Stage.T.OBELISK:
				for d in Sim.DIRS:
					var c := sim.wrap_cell(o + d)
					if sim.open_cell(c, true) and Vector2(c).distance_to(bp) > 3.0:
						near.append(c)
	if near.has(a.cell):
		return Vector2i.ZERO
	return _path(a, near, bp)

func _path(a: Sim.Actor, goals: Array, keep_away: Vector2) -> Vector2i:
	var first := {a.cell: Vector2i.ZERO}
	var queue: Array[Vector2i] = [a.cell]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d in Sim.DIRS:
			var n := sim.wrap_cell(c + d)
			if first.has(n) or not sim.open_cell(n, true) or Vector2(n).distance_to(keep_away) < 1.8 or _near_threat(n):
				continue
			first[n] = d if c == a.cell else first[c]
			if goals.has(n):
				return first[n]
			queue.append(n)
	# Cornered: back away from the king.
	var best := Vector2i.ZERO
	var far := Vector2(a.cell).distance_to(keep_away) if keep_away != Vector2.INF else 0.0
	for d in Sim.DIRS:
		if sim.can_move(a, d, false) and Vector2(a.cell + d).distance_to(keep_away) > far:
			best = d
	return best

func _threats() -> Array:
	return sim.enemies.filter(func(e): return e.state in ["pursue", "patrol", "intercept"])

func _near_threat(c: Vector2i) -> bool:
	for e in _threats():
		if e.pos().distance_to(Vector2(c)) < 1.6:
			return true
	return false

## Step to the neighbour that ends furthest (by path) from everything hostile.
func _flee(a: Sim.Actor) -> Vector2i:
	var fields: Array = []
	for e in _threats():
		fields.append(sim.distance_field(e.cell))
	fields.append(sim.distance_field(sim.boss.cell))
	var best := Vector2i.ZERO
	var far := -1.0
	for d in Sim.DIRS:
		if not sim.can_move(a, d, false):
			continue
		var n := sim.wrap_cell(a.cell + d)
		var v := 1e9
		for f in fields:
			v = minf(v, f[sim.idx(n)])
		var exits := 0
		for dd in Sim.DIRS:
			if sim.open_cell(n + dd, true):
				exits += 1
		v += exits * 0.4
		if v > far:
			far = v
			best = d
	return best
