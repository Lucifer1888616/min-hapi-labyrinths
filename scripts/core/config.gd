extends Node
## User settings and input map. Stored in user://settings.json.

const PATH := "user://settings.json"
const ACTIONS := {
	"up": [KEY_UP, KEY_W, JOY_BUTTON_DPAD_UP],
	"down": [KEY_DOWN, KEY_S, JOY_BUTTON_DPAD_DOWN],
	"left": [KEY_LEFT, KEY_A, JOY_BUTTON_DPAD_LEFT],
	"right": [KEY_RIGHT, KEY_D, JOY_BUTTON_DPAD_RIGHT],
	"action": [KEY_SPACE, KEY_ENTER, JOY_BUTTON_A],
	"back": [KEY_BACKSPACE, KEY_ESCAPE, JOY_BUTTON_B],
	"pause": [KEY_ESCAPE, KEY_P, JOY_BUTTON_START],
	"cam_left": [KEY_Q, 0, JOY_BUTTON_LEFT_SHOULDER],
	"cam_right": [KEY_E, 0, JOY_BUTTON_RIGHT_SHOULDER],
}
## Local multiplayer: each keyboard half, then one gamepad per player.
const P_KEYS := [
	[KEY_W, KEY_A, KEY_S, KEY_D], [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT],
	[KEY_I, KEY_J, KEY_K, KEY_L], [KEY_KP_8, KEY_KP_4, KEY_KP_5, KEY_KP_6],
]

var values := {
	"music": 0.7, "sfx": 0.8, "widescreen": false, "sharp": false,
	"fullscreen": false, "cam_rotate": true, "bindings": {},
}

func _ready() -> void:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f != null:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in values:
				if d.has(k) and typeof(d[k]) == typeof(values[k]):
					values[k] = d[k]
	build_input_map()
	apply_video()

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(values, "\t"))

func build_input_map() -> void:
	for a in ACTIONS:
		if InputMap.has_action(a):
			InputMap.erase_action(a)
		InputMap.add_action(a, 0.45)
		var spec: Array = ACTIONS[a]
		var custom: Dictionary = values.bindings.get(a, {})
		for i in 2:
			var code := int(custom.get("key", spec[0]) if i == 0 else spec[1])
			if code != 0:
				var k := InputEventKey.new()
				k.physical_keycode = code as Key
				InputMap.action_add_event(a, k)
		var b := InputEventJoypadButton.new()
		b.device = -1
		b.button_index = int(custom.get("pad", spec[2])) as JoyButton
		InputMap.action_add_event(a, b)
	var sticks := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
		"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0]}
	for a in sticks:
		var m := InputEventJoypadMotion.new()
		m.device = -1
		m.axis = sticks[a][0]
		m.axis_value = sticks[a][1]
		InputMap.action_add_event(a, m)

func rebind(action: String, kind: String, code: int) -> void:
	var b: Dictionary = values.bindings.get(action, {})
	b[kind] = code
	values.bindings[action] = b
	build_input_map()
	save()

func apply_video() -> void:
	var win := get_window()
	win.content_scale_size = Vector2i(854 if values.widescreen else 640, 480)
	# "Sharp" renders 3D at the window's resolution instead of 640x480.
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if values.sharp \
		else Window.CONTENT_SCALE_MODE_VIEWPORT
	if DisplayServer.get_name() != "headless":
		win.mode = Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
