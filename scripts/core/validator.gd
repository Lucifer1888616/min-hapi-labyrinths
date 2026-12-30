class_name Validator
extends RefCounted
## Finds stages that cannot be finished. Works by growing the set of reachable
## cells as powers are picked up and gates are opened, using the real Sim rules.

static func validate(stage: Stage) -> Dictionary:
	var errors: Array[String] = []
	if stage == null:
		return {"ok": false, "errors": ["Not a stage file."]}
	var starts := 0
	var exits := 0
	var tp := 0
	var legal := Stage.legal_chars()
	for y in stage.h:
		if String(stage.data.rows[y]).length() != stage.w:
			errors.append("Row %d has the wrong length." % y)
		for x in stage.w:
			var ch := stage.char_at(x, y)
			if not legal.contains(ch):
				errors.append("Unknown tile '%s' at %d,%d." % [ch, x, y])
			match ch:
				"K": starts += 1
				"E": exits += 1
				"O": tp += 1
	if starts < 1:
		errors.append("No player start (K).")
	if exits > 1:
		errors.append("More than one exit (E).")
	if tp == 1:
		errors.append("A teleport gate (O) needs a partner.")
	if not errors.is_empty():
		return {"ok": false, "errors": errors}

	var sim := Sim.new().setup(stage, "guardian", {"no_enemies": true})
	if sim.sparks_total == 0 and sim.boss == null:
		errors.append("No Logos Sparks to collect.")
	if sim.exit_cell.x < 0 and sim.boss == null and stage.data.get("mode", "") != "multi" and stage.data.get("mode", "") != "classic":
		errors.append("No dimensional exit (E).")
	for g in ["a", "b"]:
		var gate: int = Stage.T.GATE_A if g == "a" else Stage.T.GATE_B
		if sim.terrain.has(gate) and sim.plates[g].is_empty():
			errors.append("Gate %s has no pressure plate." % g.to_upper())

	var reach := expand(sim)
	for c in sim.items:
		if not reach.has(c):
			errors.append("Unreachable %s at %d,%d." % [sim.items[c], c.x, c.y])
	if sim.exit_cell.x >= 0 and not reach.has(sim.exit_cell):
		errors.append("Exit is disconnected.")
	for y in sim.h:
		for x in sim.w:
			var ch := stage.char_at(x, y)
			if not Stage.ENEMIES.has(ch) and ch != "k" and ch != "t":
				continue
			var c := Vector2i(x, y)
			if not reach.has(c):
				errors.append("Enemy at %d,%d is sealed off." % [x, y])
			for p in sim.players:
				if absi(p.cell.x - x) + absi(p.cell.y - y) < 4:
					errors.append("Enemy at %d,%d spawns too close to a start." % [x, y])
	return {"ok": errors.is_empty(), "errors": errors}

## Returns every cell the first player can ever reach. Mutates `sim`.
static func expand(sim: Sim) -> Dictionary:
	var reach := {}
	while true:
		reach = flood(sim, sim.players[0].cell)
		var changed := false
		for c in reach:
			var it: String = sim.items.get(c, "")
			if it.begins_with("shrine") and not sim.powers.has(int(it.substr(6))):
				sim.powers[int(it.substr(6))] = true
				changed = true
		if not changed:
			for g in ["a", "b"]:
				if sim.gate_open[g] or sim.plates[g].is_empty():
					continue
				if _solve_plates(sim, g, reach):
					sim.gate_open[g] = true
					changed = true
		if not changed:
			break
	return reach

static func flood(sim: Sim, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		var next: Array[Vector2i] = []
		for d in Sim.DIRS:
			next.append(sim.wrap_cell(c + d))
		if sim.teleports.has(c):
			next.append_array(sim.teleports)
		for n in next:
			if not seen.has(n) and passable(sim, n) and sim.block_at(n) < 0:
				seen[n] = true
				queue.append(n)
	return seen

static func passable(sim: Sim, c: Vector2i) -> bool:
	var t := sim.tile(c)
	if t == Stage.T.HAZARD:
		return sim.powers.has(5)
	if t == Stage.T.PHASE_A or t == Stage.T.PHASE_B:
		return sim.powers.has(6)
	if t == Stage.T.SHIFT:
		return true
	return sim.open_cell(c, true)

## Can each plate of group `g` get a block? Moves the blocks if so.
static func _solve_plates(sim: Sim, g: String, reach: Dictionary) -> bool:
	var saved: Array[Vector2i] = sim.blocks.duplicate()
	var player := sim.players[0].cell
	var used := {}
	for plate in sim.plates[g]:
		var ok := false
		for i in sim.blocks.size():
			if used.has(i):
				continue
			if sim.blocks[i] == plate or not push_plan(sim, player, i, plate).is_empty():
				sim.blocks[i] = plate
				used[i] = true
				ok = true
				break
		if not ok:
			sim.blocks.assign(saved)
			return false
	return true

## Shortest list of moves from `player` that pushes block `b` onto `goal`.
static func push_plan(sim: Sim, player: Vector2i, b: int, goal: Vector2i) -> Array[Vector2i]:
	var start := [player, sim.blocks[b]]
	var parent := {start: null}
	var queue := [start]
	var head := 0
	while head < queue.size() and queue.size() < 60000:
		var s: Array = queue[head]
		head += 1
		for d in Sim.DIRS:
			var p: Vector2i = sim.wrap_cell(s[0] + d)
			var blk: Vector2i = s[1]
			var other := sim.block_at(p)
			if not passable(sim, p) or (other >= 0 and other != b):
				continue
			if p == blk:
				blk = sim.wrap_cell(blk + d)
				var o := sim.block_at(blk)
				if not sim.open_cell(blk, false) or (o >= 0 and o != b) or sim.items.has(blk) or blk == sim.exit_cell:
					continue
			var n := [p, blk]
			if parent.has(n):
				continue
			parent[n] = [s, d]
			if blk == goal:
				var path: Array[Vector2i] = []
				var cur: Variant = n
				while parent[cur] != null:
					path.push_front(parent[cur][1])
					cur = parent[cur][0]
				return path
			queue.append(n)
	return []
