class_name CameraRig
extends Camera3D
## Elevated three-quarter follow camera. Turns in quarter steps; a stage may
## define zones ("cameras": [{rect:[x,y,w,h], pitch, dist}]) with fixed framing.

var sim: Sim
var view: MazeView
var quarter := 0
var yaw := 0.0
var pitch := 0.98
var dist := 15.0
var look := Vector3.ZERO
var intro := 0.0

func _init(p_sim: Sim, p_view: MazeView) -> void:
	sim = p_sim
	view = p_view
	fov = 42.0
	look = Vector3(sim.w / 2.0, 0, sim.h / 2.0)

func turn(step: int) -> void:
	quarter = posmod(quarter + step, 4)

## Screen direction -> grid direction for the current rotation.
func to_grid(d: Vector2i) -> Vector2i:
	for i in quarter:
		d = Vector2i(d.y, -d.x)
	return d

func _target() -> Array:
	var sum := Vector2.ZERO
	var n := 0
	var lo := Vector2(1e6, 1e6)
	var hi := Vector2(-1e6, -1e6)
	for p in sim.players:
		if not p.out:
			var q := p.pos()
			sum += q
			n += 1
			lo = lo.min(q)
			hi = hi.max(q)
	var focus := sum / maxi(1, n) if n > 0 else Vector2(sim.w, sim.h) / 2.0
	var d := 15.0
	var want_pitch := 0.98
	if n > 1:
		d = clampf(14.5 + (hi - lo).length() * 0.5, 15.0, 23.0)
	if sim.boss != null:
		focus = focus.lerp(sim.boss.pos(), 0.3)
		d = 17.5
		want_pitch = 1.08
	for z in sim.stage.data.get("cameras", []):
		var r: Array = z.rect
		if Rect2(r[0], r[1], r[2], r[3]).has_point(focus):
			focus = Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0)
			want_pitch = z.get("pitch", want_pitch)
			d = z.get("dist", d)
	# Keep the maze filling the frame: do not chase into the corners.
	var mx := minf(sim.w / 2.0, 6.8 if quarter % 2 == 0 else 4.6)
	var my := minf(sim.h / 2.0, 4.4 if quarter % 2 == 0 else 6.6)
	focus.x = clampf(focus.x + 0.5, mx, sim.w - mx)
	focus.y = clampf(focus.y + 0.5, my, sim.h - my)
	return [Vector3(focus.x, 0.0, focus.y), d, want_pitch]

func _process(dt: float) -> void:
	var t := _target()
	var k := 1.0 - exp(-dt * 6.0)
	look = look.lerp(t[0], k)
	dist = lerpf(dist, t[1], k)
	pitch = lerpf(pitch, t[2], k)
	yaw = lerp_angle(yaw, quarter * PI / 2.0, k)
	var y := yaw
	var d := dist
	var p := pitch
	if intro > 0.0:
		intro = maxf(0.0, intro - dt)
		var e := intro * intro / 6.0
		y += e * 1.4
		d += e * 8.0
		p -= e * 0.35
	var off := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * d
	look_at_from_position(look + off, look + Vector3(0, 0, 0), Vector3.UP)
	view.cull_deco(y)
