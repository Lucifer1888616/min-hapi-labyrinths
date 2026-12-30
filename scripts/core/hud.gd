class_name Hud
extends Control

var sim: Sim
var title := ""
var message := ""
var message_t := 0.0
var clock := 0.0

func _init(p_sim: Sim, p_title: String) -> void:
	sim = p_sim
	title = p_title
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func flash(text: String, secs := 2.0) -> void:
	message = text
	message_t = secs

func _process(dt: float) -> void:
	clock += dt
	message_t -= dt
	queue_redraw()

func _text(pos: Vector2, s: String, size := 16, color := UI.IVORY, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string_outline(UI.font, pos, s, align, width, size, 5, Color(0.03, 0.02, 0.08))
	draw_string(UI.font, pos, s, align, width, size, color)

func _draw() -> void:
	var w := size.x
	draw_rect(Rect2(0, 0, w, 38), Color(0.04, 0.07, 0.17, 0.72))
	draw_line(Vector2(0, 38), Vector2(w, 38), UI.GOLD, 2)
	var multi := sim.players.size() > 1
	if multi:
		for i in sim.players.size():
			var p := sim.players[i]
			var tag := "Archon" if p.kind == "hunter" else "P%d" % (i + 1)
			_text(Vector2(10 + i * (w - 130) / 4.0, 16), "%s  %d" % [tag, p.score], 13, Khepru.SKINS[i % 4].body.lightened(0.4))
			if p.kind != "hunter":
				_text(Vector2(10 + i * (w - 130) / 4.0, 32), "lives %d" % p.lives, 11)
	else:
		var p := sim.players[0]
		_text(Vector2(10, 16), "SCORE", 10, UI.GOLD)
		_text(Vector2(10, 33), "%07d" % p.score, 17)
		_text(Vector2(132, 16), "LIVES", 10, UI.GOLD)
		for i in p.lives:
			var c := Vector2(140 + i * 18, 27)
			draw_circle(c, 7, Khepru.SKINS[Save.data.skin].body)
			draw_circle(c + Vector2(-2.5, -1), 1.8, UI.GOLD)
			draw_circle(c + Vector2(2.5, -1), 1.8, UI.GOLD)
		if p.shield:
			draw_arc(Vector2(140, 27), 10, 0, TAU, 16, Color(0.4, 1.0, 0.7), 2)
	_text(Vector2(w - 122, 16), "SPARKS", 10, UI.GOLD)
	_text(Vector2(w - 122, 33), "%d / %d" % [sim.sparks_total - sim.sparks_left, sim.sparks_total], 16)
	_text(Vector2(w - 44, 33), "%d:%02d" % [int(sim.time) / 60, int(sim.time) % 60], 12)
	# The seven hands: lit as each power is taken up.
	for n in 7:
		if multi and sim.powers.is_empty():
			break
		var c := Vector2(w / 2.0 - 75 + n * 25, 52 if multi else 19)
		var has: bool = sim.powers.has(n + 1)
		draw_circle(c, 9, MazeView.POWER_COLORS[n + 1] if has else Color(0.2, 0.22, 0.34))
		draw_arc(c, 9, 0, TAU, 20, UI.GOLD if has else Color(0.4, 0.4, 0.5), 1.5)
		if not multi:
			_text(c + Vector2(-9, 5), str(n + 1), 11, Color.WHITE if has else Color(0.6, 0.6, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 18)
	if sim.radiant > 0.0:
		var frac := sim.radiant / sim.radiant_time()
		draw_rect(Rect2(w / 2 - 90, 44, 180, 8), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(w / 2 - 90, 44, 180 * frac, 8), UI.GOLD)
		_text(Vector2(w / 2 - 90, 66), "RADIANCE", 11, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 180)
	if sim.boss != null:
		for i in 3:
			draw_rect(Rect2(w / 2 - 66 + i * 46, 456, 40, 10), Color(0.7, 0.2, 0.9) if i < sim.boss_hp else Color(0.15, 0.1, 0.2))
		_text(Vector2(w / 2 - 120, 452), String(EnemyModel.NAMES[sim.boss.kind]).to_upper(), 11, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 240)
	else:
		_text(Vector2(10, 472), title, 11, Color(0.85, 0.88, 0.95))
	if sim.powers.has(6):
		_text(Vector2(w - 190, 472), "Action: shift reality", 11, Color(0.4, 1.0, 0.95))
	if message_t > 0.0:
		var a := clampf(message_t * 2.0, 0.0, 1.0)
		_text(Vector2(20, 100), message, 20, Color(UI.GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, w - 40)
