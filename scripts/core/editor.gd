class_name Editor
extends Control
## Tile painter for user stages. Saved to user://stages as the same JSON the
## campaign uses. Mouse or cursor keys; Q/E (shoulders) change tile.

const PALETTE := [["#", "Wall"], [".", "Spark"], [" ", "Floor"], ["K", "Start"], ["E", "Exit"], ["A", "Ankh"],
	["L", "Lotus"], ["S", "Scarab"], ["C", "Crystal"], ["F", "Cube fragment"], ["X", "Block"], ["P", "Plate A"], ["G", "Gate A"],
	["Q", "Plate B"], ["H", "Gate B"], ["O", "Teleport"], ["W", "Illusory wall"], ["T", "Thorns"], ["~", "Sacred fire"],
	["_", "Ice"], ["V", "Shifting wall"], ["a", "Reality A wall"], ["b", "Reality B wall"], ["Z", "Cage"], ["N", "Anchor"],
	["Y", "Sun obelisk"], ["k", "Scarab King"], ["t", "Thorn Sovereign"], ["c", "Crimson Archon"], ["z", "Azure Sentinel"], ["v", "Violet Deceiver"],
	["m", "Amber Stalker"], ["g", "Martian Guard"], ["s", "Saturn Sphere"], ["e", "Hollow Echo"], ["w", "Mantid Watcher"],
	["1", "Hand: Radiance"], ["2", "Hand: Discernment"], ["3", "Hand: Compassion"], ["4", "Hand: Transformation"],
	["5", "Hand: Equilibrium"], ["6", "Hand: Continuity"], ["7", "Hand: Liberation"]]
const COLORS := {"#": Color(0.62, 0.45, 0.24), ".": Color(0.16, 0.16, 0.24), " ": Color(0.16, 0.16, 0.24),
	"K": Color(0.1, 0.7, 0.4), "E": Color(0.2, 0.8, 0.8), "X": Color(0.55, 0.65, 0.75), "G": Color(0.8, 0.6, 0.15),
	"H": Color(0.2, 0.6, 0.75), "W": Color(0.4, 0.55, 0.8), "T": Color(0.45, 0.25, 0.5), "~": Color(0.85, 0.35, 0.05),
	"_": Color(0.6, 0.85, 0.95), "Y": Color(0.95, 0.75, 0.3), "c": Color(0.8, 0.1, 0.15), "z": Color(0.15, 0.4, 0.9),
	"v": Color(0.55, 0.2, 0.85), "m": Color(0.95, 0.55, 0.1), "g": Color(0.35, 0.55, 0.15), "s": Color(0.35, 0.35, 0.45),
	"e": Color(0.25, 0.1, 0.35), "w": Color(0.45, 0.5, 0.2), "k": Color(0.3, 0.1, 0.45), "t": Color(0.2, 0.45, 0.2)}
const W := 19
const H := 15
const CELL := 24
const SLOT := "user://stages/custom.json"

var main: Node
var grid: Array = []
var cursor := Vector2i(1, 1)
var brush := 1
var theme_i := 0
var note := "Ctrl+S save   Enter paint   Q/E tile   T theme   F5 test   Esc leave"
var origin := Vector2.ZERO

func _init(p_main: Node) -> void:
	main = p_main
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var st := Stage.load_file(SLOT)
	if st != null and st.w == W and st.h == H:
		for y in H:
			grid.append(Array(String(st.data.rows[y]).split("")))
		theme_i = maxi(0, MazeGen.THEME_LIST.find(st.data.get("theme", "nile")))
	else:
		for y in H:
			var row := []
			for x in W:
				row.append("#" if x == 0 or y == 0 or x == W - 1 or y == H - 1 else ".")
			grid.append(row)
		grid[H - 2][1] = "K"
		grid[1][W - 2] = "E"

func stage() -> Stage:
	var rows := []
	for row in grid:
		rows.append("".join(PackedStringArray(row)))
	return Stage.from_dict({"id": "custom", "name": "Your Labyrinth", "theme": MazeGen.THEME_LIST[theme_i],
		"music": "sanctuary", "par": 120, "rows": rows})

func paint(c: Vector2i) -> void:
	var ch: String = PALETTE[brush][0]
	if ch in ["K", "E", "k", "t"]:
		for row in grid:
			for x in W:
				if row[x] == ch or (ch in ["k", "t"] and row[x] in ["k", "t"]):
					row[x] = " "
	grid[c.y][c.x] = ch

func save() -> void:
	DirAccess.make_dir_recursive_absolute("user://stages")
	note = "Saved." if stage().save_file(SLOT) == OK else "Could not save."

func check() -> bool:
	var v := Validator.validate(stage())
	note = "Valid. Every objective can be reached." if v.ok else "; ".join(PackedStringArray(v.errors.slice(0, 2)))
	Sound.sfx("select" if v.ok else "denied")
	return v.ok

func test_play() -> void:
	save()
	if check():
		main.play(stage(), {"mode": "editor"})

func _unhandled_input(e: InputEvent) -> void:
	var move := Vector2i.ZERO
	if e.is_action_pressed("ui_left", true): move.x = -1
	elif e.is_action_pressed("ui_right", true): move.x = 1
	elif e.is_action_pressed("ui_up", true): move.y = -1
	elif e.is_action_pressed("ui_down", true): move.y = 1
	if move != Vector2i.ZERO:
		cursor = Vector2i(posmod(cursor.x + move.x, W), posmod(cursor.y + move.y, H))
	elif e is InputEventKey and e.pressed and e.ctrl_pressed and e.physical_keycode == KEY_S:
		save()
	elif e is InputEventKey and e.pressed and e.physical_keycode == KEY_T:
		theme_i = (theme_i + 1) % MazeGen.THEME_LIST.size()
		note = "Theme: " + MazeGen.THEME_LIST[theme_i]
	elif (e is InputEventKey and e.pressed and e.physical_keycode == KEY_F5) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START):
		get_viewport().set_input_as_handled()
		test_play()
		return
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_Y:
		save()
		check()
	elif e.is_action_pressed("cam_left"): brush = posmod(brush - 1, PALETTE.size())
	elif e.is_action_pressed("cam_right"): brush = (brush + 1) % PALETTE.size()
	elif e.is_action_pressed("ui_accept"): paint(cursor)
	elif e.is_action_pressed("ui_cancel"):
		save()
		main.show_screen("menu")
	get_viewport().set_input_as_handled()
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		var c := Vector2i(((e.position - origin) / CELL).floor())
		if c.x >= 0 and c.y >= 0 and c.x < W and c.y < H:
			cursor = c
			if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
				paint(c)
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: brush = posmod(brush - 1, PALETTE.size())
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: brush = (brush + 1) % PALETTE.size()
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.12))
	origin = Vector2((size.x - W * CELL) / 2.0, 58)
	var font := UI.font
	draw_string(font, Vector2(0, 26), "LABYRINTH MAKER", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, UI.GOLD)
	draw_string(font, Vector2(0, 46), "< %s >" % PALETTE[brush][1], HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, UI.IVORY)
	for y in H:
		for x in W:
			var ch: String = grid[y][x]
			var r := Rect2(origin + Vector2(x, y) * CELL, Vector2(CELL - 1, CELL - 1))
			draw_rect(r, COLORS.get(ch, Color(0.16, 0.16, 0.24)))
			if ch == ".":
				draw_circle(r.get_center(), 2.5, UI.GOLD)
			elif ch not in ["#", " "]:
				draw_string(font, r.position + Vector2(0, 17), ch, HORIZONTAL_ALIGNMENT_CENTER, CELL - 1, 14, Color.WHITE)
	draw_rect(Rect2(origin + Vector2(cursor) * CELL, Vector2(CELL, CELL)), Color.WHITE, false, 2)
	draw_string(font, Vector2(10, 440), note, HORIZONTAL_ALIGNMENT_CENTER, size.x - 20, 11, UI.IVORY)
	draw_string(font, Vector2(10, 462), "Gamepad: A paint, shoulders tile, Y check, Start test, B leave", HORIZONTAL_ALIGNMENT_CENTER, size.x - 20, 10, Color(0.6, 0.7, 0.85))
