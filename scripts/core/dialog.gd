class_name Dialog
extends Control
## Typewritten speech box. Action advances, Back skips the whole exchange.

signal finished
signal speaker(who: String)

var lines: Array
var i := -1
var shown := 0.0
var name_label: Label
var text_label: Label

func _init(p_lines: Array) -> void:
	lines = p_lines
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.anchor_left = 0.04
	p.anchor_right = 0.96
	p.anchor_top = 0.72
	p.anchor_bottom = 0.97
	add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	name_label = UI.label("", 17, UI.GOLD)
	v.add_child(name_label)
	text_label = UI.paragraph("", 540, 14)
	v.add_child(text_label)
	var hint := UI.label("Action: next     Back: skip", 10, Color(0.6, 0.7, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	v.add_child(hint)

func _ready() -> void:
	_next()

func _next() -> void:
	i += 1
	if i >= lines.size():
		finished.emit()
		queue_free()
		return
	name_label.text = lines[i].who
	text_label.text = lines[i].text
	text_label.visible_characters = 0
	shown = 0.0
	speaker.emit(lines[i].who)
	Sound.sfx("voice_khepru" if lines[i].who == "Khepru" else "voice_goddess", 1.0 if lines[i].who != "Scarab King" else 0.5)

func _process(dt: float) -> void:
	shown += dt * 55.0
	text_label.visible_characters = int(shown)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept") or e.is_action_pressed("action") or (e is InputEventMouseButton and e.pressed):
		get_viewport().set_input_as_handled()
		if text_label.visible_characters < text_label.text.length():
			shown = 1e4
		else:
			_next()
	elif e.is_action_pressed("back") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		i = lines.size()
		_next()
