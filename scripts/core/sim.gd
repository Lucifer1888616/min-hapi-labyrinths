class_name Sim
extends RefCounted
## The whole rule set, with no nodes or rendering, stepped at a fixed rate.
## The view reads this state and drains `events`; tests drive it headless.

const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0)]
const NONE := Vector2i.ZERO
const DIFFICULTY := {
	"pilgrim": {"enemy": 0.80, "lives": 5, "radiant": 10.0, "scatter": 8.0},
	"guardian": {"enemy": 0.94, "lives": 3, "radiant": 8.0, "scatter": 6.0},
	"liberator": {"enemy": 1.08, "lives": 2, "radiant": 6.0, "scatter": 4.0},
}

class Actor:
	var cell := Vector2i.ZERO
	var dir := Vector2i.ZERO
	var t := 0.0
	var speed := 3.0
	var home := Vector2i.ZERO
	var held := Vector2i.ZERO   # input held this tick
	var want := Vector2i.ZERO   # buffered turn
	var facing := Vector2i(0, 1)
	var kind := "khepru"
	var state := "idle"
	var timer := 0.0
	var index := 0
	var lives := 3
	var score := 0
	var invuln := 0.0
	var shield := false
	var out := false
	var brain: Callable          # optional: func(actor) -> Vector2i, asked at each node
	var trail: Array[Vector2i] = []

	func pos() -> Vector2:
		return Vector2(cell) + Vector2(dir) * t

var stage: Stage
var rng := RandomNumberGenerator.new()
var w := 0
var h := 0
var terrain := PackedInt32Array()
var items := {}              # Vector2i -> String
var blocks: Array[Vector2i] = []
var plates := {"a": [], "b": []}
var gate_open := {"a": false, "b": false}
var teleports: Array[Vector2i] = []
var exit_cell := Vector2i(-1, -1)
var players: Array[Actor] = []
var enemies: Array[Actor] = []
var boss: Actor = null
var boss_hp := 3
var obelisk_regrow := {}     # cell -> seconds
var thorns: Array[Vector2i] = []   # planted by the Thorn Sovereign
var thorn_t := 0.0
var powers := {}             # int -> true
var phase := 0
var radiant := 0.0
var chain := 0
var sparks_left := 0
var sparks_total := 0
var anchors_left := 0
var scarabs_total := 0
var scarabs_got := 0
var rescued := 0
var deaths := 0
var time := 0.0
var mode_t := 0.0
var scatter := true
var shift_t := 0.0
var shift_closed := true
var difficulty := "guardian"
var opts := {}
var won := false
var lost := false
var events: Array[Dictionary] = []

## opts: players (1-4), versus (bool), chase (bool: last player is an Archon),
## no_enemies (bool), speed_scale (float), seed (int)
func setup(p_stage: Stage, p_difficulty := "guardian", p_opts := {}) -> Sim:
	stage = p_stage
	difficulty = p_difficulty
	opts = p_opts
	rng.seed = int(opts.get("seed", 1234))
	w = stage.w
	h = stage.h
	terrain.resize(w * h)
	var start := Vector2i(1, 1)
	var starts: Array[Vector2i] = []
	var spawns: Array = []
	for y in h:
		for x in w:
			var ch := stage.char_at(x, y)
			var c := Vector2i(x, y)
			terrain[y * w + x] = Stage.TERRAIN.get(ch, Stage.T.FLOOR)
			if Stage.ITEMS.has(ch):
				items[c] = Stage.ITEMS[ch]
				match Stage.ITEMS[ch]:
					"spark": sparks_left += 1
					"anchor": anchors_left += 1
					"scarab": scarabs_total += 1
			if Stage.ENEMIES.has(ch):
				spawns.append([Stage.ENEMIES[ch], c])
			match ch:
				"K": starts.append(c)
				"E": exit_cell = c
				"X": blocks.append(c)
				"P": plates.a.append(c)
				"Q": plates.b.append(c)
				"O": teleports.append(c)
				"k", "t":
					boss = Actor.new()
					boss.kind = "scarab_king" if ch == "k" else "thorn_sovereign"
					boss.cell = c
					boss.home = c
					boss.state = "roam"
					boss.timer = 4.0
	sparks_total = sparks_left
	if not starts.is_empty():
		start = starts[0]
	var d: Dictionary = DIFFICULTY[difficulty]
	var count: int = clampi(int(opts.get("players", 1)), 1, 4)
	for i in count:
		var p := Actor.new()
		p.index = i
		p.cell = starts[i % maxi(1, starts.size())] if not starts.is_empty() else start
		p.home = p.cell
		p.speed = 4.3
		p.lives = d.lives
		p.invuln = 1.5
		players.append(p)
	if opts.get("chase", false) and count > 1:
		var hunter := players[count - 1]
		hunter.kind = "hunter"
		hunter.speed = 4.0
		if not spawns.is_empty():
			hunter.cell = spawns[0][1]
			hunter.home = hunter.cell
	if not opts.get("no_enemies", false):
		for i in spawns.size():
			var e := Actor.new()
			e.kind = spawns[i][0]
			e.cell = spawns[i][1]
			e.home = e.cell
			e.index = i
			e.state = "regen"
			e.timer = 1.0 + 2.5 * i
			enemies.append(e)
	_update_gates()
	return self

# ---------------------------------------------------------------- queries

func idx(c: Vector2i) -> int:
	return c.y * w + c.x

func wrap_cell(c: Vector2i) -> Vector2i:
	return Vector2i(posmod(c.x, w), posmod(c.y, h))

func tile(c: Vector2i) -> int:
	return terrain[idx(wrap_cell(c))]

## Terrain only: may an actor stand here? `is_player` actors benefit from powers.
func open_cell(c: Vector2i, is_player: bool) -> bool:
	c = wrap_cell(c)
	match terrain[idx(c)]:
		Stage.T.WALL, Stage.T.OBELISK:
			return false
		Stage.T.ILLUSORY:
			return is_player and powers.has(2)
		Stage.T.THORN:
			return is_player and powers.has(4)
		Stage.T.HAZARD:
			return is_player
		Stage.T.GATE_A:
			return gate_open.a
		Stage.T.GATE_B:
			return gate_open.b
		Stage.T.PHASE_A:
			return phase == 1
		Stage.T.PHASE_B:
			return phase == 0
		Stage.T.SHIFT:
			return not shift_closed
	if items.get(c, "") == "cage":
		return is_player and powers.has(3)
	return true

func block_at(c: Vector2i) -> int:
	return blocks.find(wrap_cell(c))

func can_push(to: Vector2i) -> bool:
	to = wrap_cell(to)
	return open_cell(to, false) and block_at(to) < 0 and not items.has(to) and to != exit_cell

func can_move(a: Actor, d: Vector2i, allow_push: bool) -> bool:
	if d == NONE:
		return false
	var n := wrap_cell(a.cell + d)
	var is_player := a.kind == "khepru"
	# The Sovereign walks freely through the thorns it plants.
	if a.kind == "thorn_sovereign" and tile(n) == Stage.T.THORN:
		return true
	if not open_cell(n, is_player):
		return false
	if block_at(n) >= 0:
		return is_player and allow_push and can_push(n + d)
	return true

func exit_open() -> bool:
	return exit_cell.x >= 0 and sparks_left == 0 and anchors_left == 0

func radiant_time() -> float:
	return DIFFICULTY[difficulty].radiant

# ---------------------------------------------------------------- stepping

func emit(type: String, cell := Vector2i.ZERO, extra := {}) -> void:
	var ev := {"type": type, "cell": cell}
	ev.merge(extra)
	events.append(ev)

func set_input(player: int, d: Vector2i) -> void:
	if player < players.size():
		players[player].held = d

func step(dt: float) -> void:
	if won or lost:
		return
	time += dt
	_timers(dt)
	for p in players:
		if not p.out:
			_move_player(p, dt)
	for e in enemies:
		_move_enemy(e, dt)
	if boss != null and boss.state != "defeated":
		_move_boss(dt)
	_collide()
	_check_end()

func _timers(dt: float) -> void:
	if radiant > 0.0:
		radiant = maxf(0.0, radiant - dt)
		if radiant == 0.0:
			chain = 0
			for e in enemies:
				if e.state == "frightened":
					e.state = "pursue"
			emit("radiance_end")
	else:
		mode_t += dt
		var limit: float = DIFFICULTY[difficulty].scatter if scatter else 20.0
		if mode_t >= limit:
			mode_t = 0.0
			scatter = not scatter
	for p in players:
		p.invuln = maxf(0.0, p.invuln - dt)
	for c in obelisk_regrow.keys():
		obelisk_regrow[c] -= dt
		if obelisk_regrow[c] <= 0.0 and not _occupied(c):
			terrain[idx(c)] = Stage.T.OBELISK
			obelisk_regrow.erase(c)
			emit("obelisk_regrow", c)
	if not enemies.is_empty() and enemies.any(func(e): return e.kind == "watcher"):
		shift_t += dt
		if shift_t >= 5.0 and (shift_closed or not _any_on_tile(Stage.T.SHIFT)):
			shift_t = 0.0
			shift_closed = not shift_closed
			emit("shift")

func _occupied(c: Vector2i) -> bool:
	var actors: Array = players + enemies
	if boss != null:
		actors.append(boss)
	for a in actors:
		if a.cell == c or wrap_cell(a.cell + a.dir) == c:
			return true
	return block_at(c) >= 0

func _any_on_tile(t: int) -> bool:
	for a in players + enemies:
		if tile(a.cell) == t or (a.dir != NONE and tile(a.cell + a.dir) == t):
			return true
	return false

## Moves `a` along the grid. `decide` picks a direction whenever it sits on a node.
func _advance(a: Actor, dt: float, speed: float, decide: Callable) -> void:
	var budget := speed * dt
	var guard := 0
	while budget > 0.0 and guard < 4:
		guard += 1
		if a.t == 0.0:
			decide.call(a)
			if a.dir == NONE:
				return
		var step_len := minf(budget, 1.0 - a.t)
		a.t += step_len
		budget -= step_len
		if a.t >= 1.0 - 0.00001:
			a.cell = wrap_cell(a.cell + a.dir)
			a.t = 0.0
			_arrive(a)
			if a.out or a.state == "respawn":
				return

func _move_player(p: Actor, dt: float) -> void:
	if p.held != NONE:
		p.want = p.held
	# Turning back is allowed at any moment, not just at a node.
	if p.t > 0.0 and p.want == -p.dir and block_at(p.cell + p.dir) < 0:
		p.cell = wrap_cell(p.cell + p.dir)
		p.t = 1.0 - p.t
		p.dir = p.want
		p.facing = p.dir
	var speed := p.speed * float(opts.get("speed_scale", 1.0))
	if p.kind == "hunter" and radiant > 0.0:
		speed *= 0.6
	_advance(p, dt, speed, _decide_player)
	p.state = "walk" if p.dir != NONE else "idle"
	# Collect anything in the cell Khepru is mostly inside.
	if p.t > 0.55:
		_collect(p, wrap_cell(p.cell + p.dir))

func _decide_player(p: Actor) -> void:
	if p.brain.is_valid():
		p.held = p.brain.call(p)
		if p.held != NONE:
			p.want = p.held
	var sliding := tile(p.cell) == Stage.T.ICE and p.dir != NONE and can_move(p, p.dir, false)
	if not sliding:
		if p.want != NONE and can_move(p, p.want, p.held == p.want):
			p.dir = p.want
		elif p.dir != NONE and not can_move(p, p.dir, p.held == p.dir):
			p.dir = NONE
	if p.dir == NONE:
		return
	p.facing = p.dir
	var n := wrap_cell(p.cell + p.dir)
	var b := block_at(n)
	if b >= 0:
		blocks[b] = wrap_cell(n + p.dir)
		emit("push", blocks[b], {"block": b, "from": n})
		_update_gates()

func _arrive(a: Actor) -> void:
	if a.kind == "khepru":
		var c := a.cell
		_collect(a, c)
		if tile(c) == Stage.T.THORN:
			terrain[idx(c)] = Stage.T.FLOOR
			emit("transform", c)
		if tile(c) == Stage.T.HAZARD and not powers.has(5) and a.invuln <= 0.0:
			_hurt(a)
			return
		_update_gates()
		if c == exit_cell and exit_open():
			won = true
			emit("win", c, {"player": a.index})
		if teleports.size() >= 2 and teleports.has(c):
			var dest := teleports[(teleports.find(c) + 1) % teleports.size()]
			a.cell = dest
			emit("teleport", dest, {"player": a.index})
	a.trail.append(a.cell)
	if a.trail.size() > 40:
		a.trail.pop_front()

func _collect(p: Actor, c: Vector2i) -> void:
	if p.kind != "khepru" or not items.has(c):
		return
	var it: String = items[c]
	if it == "anchor" and not powers.has(7):
		return
	if it == "cage" and not powers.has(3):
		return
	items.erase(c)
	var points := 0
	match it:
		"spark":
			sparks_left -= 1
			points = 10
		"ankh":
			points = 50
			_start_radiance()
		"scarab":
			scarabs_got += 1
			points = 1000
		"lotus":
			p.shield = true
			points = 100
		"crystal":
			points = 500
		"fragment":
			points = 750
		"cage":
			rescued += 1
			points = 400
		"anchor":
			anchors_left -= 1
			points = 800
		_:
			var n := int(it.substr(6))
			powers[n] = true
			points = 200
			if n == 1:
				_start_radiance()
			emit("power", c, {"power": n})
	p.score += points
	emit(it if not it.begins_with("shrine") else "shrine", c, {"player": p.index, "points": points})
	if sparks_left == 0 and anchors_left == 0 and exit_cell.x >= 0 and (it == "spark" or it == "anchor"):
		emit("exit_open", exit_cell)

func _start_radiance() -> void:
	radiant = radiant_time()
	chain = 0
	for e in enemies:
		if e.state in ["pursue", "patrol", "intercept", "frightened"]:
			e.state = "frightened"
			_reverse(e)
	emit("radiance")

## Continuity: swap between overlapping maze realities.
func toggle_phase() -> bool:
	if not powers.has(6):
		return false
	var next := 1 - phase
	var solid := Stage.T.PHASE_B if next == 1 else Stage.T.PHASE_A
	for a in players + enemies:
		if tile(a.cell) == solid or (a.dir != NONE and tile(a.cell + a.dir) == solid):
			emit("denied", a.cell)
			return false
	phase = next
	emit("phase")
	return true

func _update_gates() -> void:
	for g in ["a", "b"]:
		if plates[g].is_empty():
			continue
		var all := true
		for c in plates[g]:
			if block_at(c) < 0 and not players.any(func(p): return not p.out and p.cell == c and p.t == 0.0):
				all = false
		if all != gate_open[g]:
			var t: int = Stage.T.GATE_A if g == "a" else Stage.T.GATE_B
			if not all and _any_on_tile(t):
				continue
			gate_open[g] = all
			emit("gate", Vector2i.ZERO, {"group": g, "open": all})

# ---------------------------------------------------------------- enemies

func distance_field(from: Vector2i, is_player := false, through_thorns := false) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(w * h)
	dist.fill(99999)
	from = wrap_cell(from)
	dist[idx(from)] = 0
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d in DIRS:
			var n := wrap_cell(c + d)
			if dist[idx(n)] == 99999 and (open_cell(n, is_player) or (through_thorns and tile(n) == Stage.T.THORN)) and block_at(n) < 0:
				dist[idx(n)] = dist[idx(c)] + 1
				queue.append(n)
	return dist

func _reverse(a: Actor) -> void:
	if a.t > 0.0:
		a.cell = wrap_cell(a.cell + a.dir)
		a.t = 1.0 - a.t
	a.dir = -a.dir

func _target_player(e: Actor) -> Actor:
	var best: Actor = null
	var bd := INF
	for p in players:
		if p.out or p.kind != "khepru":
			continue
		var d := p.pos().distance_squared_to(e.pos())
		if d < bd:
			bd = d
			best = p
	return best

func _corner(i: int) -> Vector2i:
	var corners := [Vector2i(w - 2, 1), Vector2i(1, 1), Vector2i(w - 2, h - 2), Vector2i(1, h - 2)]
	return corners[i % 4]

func _nearest_open(c: Vector2i) -> Vector2i:
	c = Vector2i(clampi(c.x, 0, w - 1), clampi(c.y, 0, h - 1))
	for r in 6:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := Vector2i(c.x + dx, c.y + dy)
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and open_cell(n, false):
					return n
	return c

func _enemy_goal(e: Actor) -> Vector2i:
	var p := _target_player(e)
	if e.state == "retreat":
		return e.home
	if p == null:
		return _corner(e.index)
	var patrol := scatter and e.state != "frightened"
	match e.kind:
		"crimson":
			e.state = "pursue"
			return _corner(e.index) if patrol and time < 45.0 else p.cell
		"azure":
			e.state = "patrol" if patrol else "intercept"
			return _corner(e.index) if patrol else _nearest_open(p.cell + p.facing * 4)
		"violet":
			e.state = "patrol" if patrol else "pursue"
			return _corner(e.index) if patrol else _nearest_open(p.cell - p.facing * 3)
		"amber":
			var near := p.pos().distance_to(e.pos()) < 4.0
			var bold := fmod(time + e.index * 1.7, 9.0) < 5.0
			e.state = "pursue" if bold or not near else "patrol"
			return p.cell if bold or not near else _corner(e.index)
		"guard":
			if _sees(e, p):
				e.state = "pursue"
				return p.cell
			e.state = "patrol"
			return _corner(e.index + int(time / 7.0))
		"sphere", "watcher":
			e.state = "patrol"
			return _corner(e.index + int(time / 6.0))
		"echo":
			e.state = "pursue"
			return p.trail[maxi(0, p.trail.size() - 9)] if p.trail.size() > 0 else p.cell
	return p.cell

func _sees(e: Actor, p: Actor) -> bool:
	if e.cell.x != p.cell.x and e.cell.y != p.cell.y:
		return false
	var d := Vector2i(signi(p.cell.x - e.cell.x), signi(p.cell.y - e.cell.y))
	var c := e.cell
	while c != p.cell:
		c += d
		if not open_cell(c, false) or block_at(c) >= 0:
			return false
	return true

func _decide_enemy(e: Actor) -> void:
	if e.state == "retreat" and e.cell == e.home:
		e.state = "regen"
		e.timer = 3.0
		e.dir = NONE
		return
	var options: Array[Vector2i] = []
	for d in DIRS:
		if can_move(e, d, false):
			options.append(d)
	if options.is_empty():
		e.dir = NONE
		return
	if options.size() > 1:
		options.erase(-e.dir)
	if e.state == "frightened":
		var p := _target_player(e)
		var best := options[0]
		var score := -INF
		for d in options:
			var s := rng.randf() * 3.0
			if p != null:
				s += Vector2(e.cell + d).distance_to(Vector2(p.cell))
			if s > score:
				score = s
				best = d
		e.dir = best
		return
	var goal := _enemy_goal(e)
	var field := distance_field(goal)
	var choice := options[0]
	var cd := 100000
	for d in options:
		var v := field[idx(wrap_cell(e.cell + d))]
		if v < cd:
			cd = v
			choice = d
	if cd >= 99999:
		choice = options[rng.randi() % options.size()]
	e.dir = choice

func _move_enemy(e: Actor, dt: float) -> void:
	if e.state == "regen":
		e.timer -= dt
		if e.timer <= 0.0:
			e.state = "frightened" if radiant > 0.0 else "patrol"
			emit("enemy_wake", e.cell)
		return
	var mult: float = DIFFICULTY[difficulty].enemy * float(opts.get("speed_scale", 1.0))
	var base := 3.6
	match e.kind:
		"sphere": base = 2.8
		"watcher": base = 2.4
		"guard": base = 3.9 if e.state == "pursue" else 2.6
		"echo": base = 3.3
		"amber": base = 3.4
		"violet": base = 3.3
	if e.state == "frightened":
		base = 2.2
	elif e.state == "retreat":
		base = 8.0
	if e.kind == "violet" and e.state != "frightened":
		e.timer += dt
		if e.timer > 7.0:
			e.timer = 0.0
			emit("illusion", e.cell)
	_advance(e, dt, base * mult, _decide_enemy)
	if e.state == "retreat" and e.t == 0.0 and e.cell == e.home:
		e.state = "regen"
		e.timer = 3.0
		e.dir = NONE

# ---------------------------------------------------------------- boss

func _move_boss(dt: float) -> void:
	var b := boss
	var rage := 3 - boss_hp
	b.timer -= dt
	var p := _target_player(b)
	if b.kind == "thorn_sovereign":
		_move_thorn(b, p, dt, rage)
		return
	match b.state:
		"roam":
			_advance(b, dt, (2.0 + rage * 0.35) * DIFFICULTY[difficulty].enemy, _decide_boss)
			if b.t == 0.0 and b.timer <= 0.0 and p != null and _sees(b, p) and b.cell != p.cell:
				b.dir = Vector2i(signi(p.cell.x - b.cell.x), signi(p.cell.y - b.cell.y))
				b.facing = b.dir
				b.state = "telegraph"
				b.timer = 0.8 - rage * 0.12
				emit("boss_telegraph", b.cell)
		"telegraph":
			if b.timer <= 0.0:
				b.state = "charge"
				emit("boss_charge", b.cell)
		"charge":
			_advance(b, dt, 8.0 + rage, _decide_charge)
		"stunned":
			if b.timer <= 0.0:
				b.state = "roam"
				b.timer = 3.0
				emit("boss_recover", b.cell)

## Creeps after Khepru, leaving thorns behind. It has no weak point until every
## black anchor feeding it is broken.
func _move_thorn(b: Actor, p: Actor, dt: float, rage: int) -> void:
	if b.state == "stunned":
		if b.timer <= 0.0:
			b.state = "roam"
			_raise_anchors()
			emit("boss_recover", b.cell)
		return
	if anchors_left == 0:
		b.state = "stunned"
		b.dir = NONE
		b.timer = 9.0 - rage
		emit("boss_exposed", b.cell)
		return
	var was := b.cell
	_advance(b, dt, (1.7 + rage * 0.3) * DIFFICULTY[difficulty].enemy,
		func(a: Actor): _decide_enemy_like(a, p.cell if p != null else a.home))
	thorn_t += dt
	if b.cell != was and thorn_t >= 2.4 - rage * 0.5:
		_plant_thorn(was)

func _plant_thorn(c: Vector2i) -> void:
	if tile(c) != Stage.T.FLOOR or items.get(c, "spark") != "spark" or block_at(c) >= 0 \
			or players.any(func(q): return q.cell == c or wrap_cell(q.cell + q.dir) == c):
		return
	thorn_t = 0.0
	terrain[idx(c)] = Stage.T.THORN
	thorns.append(c)
	emit("thorn_grow", c)
	while thorns.size() > 10:
		var old: Vector2i = thorns.pop_front()
		if tile(old) == Stage.T.THORN:
			terrain[idx(old)] = Stage.T.FLOOR
			emit("thorn_wither", old)

## The anchors for the current phase: the stage's own, then "boss_anchors".
func _raise_anchors() -> void:
	var cells: Array[Vector2i] = []
	var phase_index := 3 - boss_hp
	if phase_index == 0:
		for y in h:
			for x in w:
				if stage.char_at(x, y) == "N":
					cells.append(Vector2i(x, y))
	else:
		var sets: Array = stage.data.get("boss_anchors", [])
		if not sets.is_empty():
			for a in sets[mini(phase_index - 1, sets.size() - 1)]:
				cells.append(Vector2i(int(a[0]), int(a[1])))
	for c in cells:
		if items.has(c) and items[c] == "anchor":
			continue
		if tile(c) == Stage.T.THORN:
			terrain[idx(c)] = Stage.T.FLOOR
			thorns.erase(c)
			emit("thorn_wither", c)
		items[c] = "anchor"
		anchors_left += 1
		emit("item_spawn", c, {"item": "anchor"})

func _decide_boss(b: Actor) -> void:
	var p := _target_player(b)
	if p != null and b.timer <= 0.0 and _sees(b, p):
		b.dir = NONE
		return
	_decide_enemy_like(b, p.cell if p != null else b.home)

func _decide_enemy_like(b: Actor, goal: Vector2i) -> void:
	var field := distance_field(goal, false, b.kind == "thorn_sovereign")
	var choice := NONE
	var cd := 1000000
	for d in DIRS:
		if can_move(b, d, false):
			var v := field[idx(wrap_cell(b.cell + d))] + (3 if d == -b.dir else 0)
			if v < cd:
				cd = v
				choice = d
	b.dir = choice
	if choice != NONE:
		b.facing = choice

func _decide_charge(b: Actor) -> void:
	if can_move(b, b.dir, false):
		return
	var n := wrap_cell(b.cell + b.dir)
	if tile(n) == Stage.T.OBELISK:
		terrain[idx(n)] = Stage.T.FLOOR
		obelisk_regrow[n] = 14.0
		b.state = "stunned"
		b.timer = 6.0 - (3 - boss_hp)
		emit("boss_stunned", b.cell, {"obelisk": n})
	else:
		b.state = "roam"
		b.timer = 3.5
		emit("boss_thud", b.cell)
	b.dir = NONE

func _boss_struck(p: Actor) -> void:
	boss_hp -= 1
	p.score += 2000
	emit("boss_hit", boss.cell, {"hp": boss_hp})
	if boss_hp <= 0:
		boss.state = "defeated"
		boss.dir = NONE
		boss.t = 0.0
		enemies.clear()
		won = true
		emit("win", boss.cell, {"player": p.index})
		return
	# He burrows back to his throne, giving room to breathe.
	boss.cell = boss.home
	boss.t = 0.0
	boss.dir = NONE
	boss.state = "roam"
	boss.timer = 5.0
	p.invuln = maxf(p.invuln, 2.0)
	# Each wound releases a shadow from his shell; ankhs return to deal with it.
	var e := Actor.new()
	e.kind = "crimson" if boss_hp == 2 else "amber"
	e.cell = boss.home
	e.home = boss.home
	e.index = enemies.size()
	e.state = "regen"
	e.timer = 3.0
	enemies.append(e)
	var row: Array = stage.data.get("boss_ankhs", [])
	for a in row:
		var c := Vector2i(int(a[0]), int(a[1]))
		if not items.has(c):
			items[c] = "ankh"
			emit("item_spawn", c, {"item": "ankh"})
	if boss.kind == "thorn_sovereign":
		_raise_anchors()

# ---------------------------------------------------------------- outcomes

func _collide() -> void:
	for p in players:
		if p.out or p.kind != "khepru":
			continue
		var pp := p.pos()
		for e in enemies:
			if e.state in ["retreat", "regen"] or pp.distance_to(e.pos()) > 0.62:
				continue
			if e.state == "frightened":
				chain = mini(chain + 1, 4)
				var pts := 200 * int(pow(2, chain - 1))
				p.score += pts
				e.state = "retreat"
				emit("eat", e.cell, {"points": pts, "player": p.index})
			elif p.invuln <= 0.0:
				_hurt(p)
				break
		if boss != null and boss.state != "defeated" and pp.distance_to(boss.pos()) < 0.85:
			if boss.state == "stunned":
				_boss_struck(p)
			elif p.invuln <= 0.0:
				_hurt(p)
		for q in players:
			if q.kind == "hunter" and pp.distance_to(q.pos()) < 0.62:
				if radiant > 0.0:
					p.score += 500
					emit("eat", q.cell, {"points": 500, "player": p.index})
					q.cell = q.home
					q.t = 0.0
					q.dir = NONE
				elif p.invuln <= 0.0:
					q.score += 500
					_hurt(p)

func _hurt(p: Actor) -> void:
	if p.shield:
		p.shield = false
		p.invuln = 2.0
		emit("shield_break", p.cell, {"player": p.index})
		return
	p.lives -= 1
	deaths += 1
	emit("death", p.cell, {"player": p.index, "lives": p.lives})
	p.cell = p.home
	p.t = 0.0
	p.dir = NONE
	p.want = NONE
	p.invuln = 2.5
	p.trail.clear()
	if p.lives <= 0:
		p.out = true
	radiant = 0.0
	for e in enemies:
		e.cell = e.home
		e.t = 0.0
		e.dir = NONE
		e.state = "regen"
		e.timer = 1.5 + 1.5 * e.index
	for c in thorns:
		if tile(c) == Stage.T.THORN:
			terrain[idx(c)] = Stage.T.FLOOR
			emit("thorn_wither", c)
	thorns.clear()
	if boss != null:
		boss.cell = boss.home
		boss.t = 0.0
		boss.dir = NONE
		boss.state = "roam"
		boss.timer = 5.0

func _check_end() -> void:
	var alive := players.any(func(p): return p.kind == "khepru" and not p.out)
	if not alive:
		lost = true
		emit("lose")
	# Arenas with no exit end when every spark is taken.
	if not won and exit_cell.x < 0 and boss == null and sparks_left == 0:
		won = true
		emit("win", Vector2i.ZERO, {"player": 0})
