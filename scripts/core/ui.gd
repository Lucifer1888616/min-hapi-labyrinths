class_name UI
extends RefCounted
## Shared look: Cinzel, gold on deep lapis, emerald focus, Kemetic borders.

const GOLD := Color(1.0, 0.80, 0.30)
const IVORY := Color(0.97, 0.94, 0.84)
const EMERALD := Color(0.10, 0.62, 0.42)
const NIGHT := Color(0.04, 0.07, 0.17, 0.90)

static var _theme: Theme
static var font: Font

static func theme() -> Theme:
	if _theme != null:
		return _theme
	font = load("res://assets/fonts/Cinzel.ttf")
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_opentype = {"wght": 700}
	font = bold
	_theme = Theme.new()
	_theme.default_font = bold
	_theme.default_font_size = 16
	_theme.set_color("font_color", "Label", IVORY)
	_theme.set_color("font_outline_color", "Label", Color(0.03, 0.02, 0.08))
	_theme.set_constant("outline_size", "Label", 4)
	var normal := _box(Color(0.06, 0.10, 0.24, 0.88), Color(0.60, 0.46, 0.18), 1)
	var focus := _box(Color(0.06, 0.36, 0.27, 0.96), GOLD, 2)
	for s in ["normal", "disabled", "pressed", "hover"]:
		_theme.set_stylebox(s, "Button", focus if s == "pressed" else normal)
	_theme.set_stylebox("focus", "Button", focus)
	_theme.set_color("font_color", "Button", IVORY)
	_theme.set_color("font_focus_color", "Button", GOLD)
	_theme.set_color("font_hover_color", "Button", GOLD)
	_theme.set_color("font_disabled_color", "Button", Color(0.55, 0.55, 0.62))
	_theme.set_stylebox("panel", "PanelContainer", _box(NIGHT, GOLD, 2, 10))
	return _theme

static func _box(bg: Color, border: Color, width: int, pad := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(pad)
	s.content_margin_left = pad + 8
	s.content_margin_right = pad + 8
	return s

static func label(text: String, size := 16, color := IVORY, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l

static func paragraph(text: String, width: int, size := 14) -> Label:
	var l := label(text, size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l

static func button(text: String, action: Callable, width := 250) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 28)
	b.pressed.connect(func():
		Sound.sfx("select")
		action.call())
	b.focus_entered.connect(func(): Sound.sfx("move"))
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.grab_focus())
	return b

## Full-screen root that follows the 4:3 / 16:9 setting.
static func root() -> Control:
	var c := Control.new()
	c.theme = theme()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## A titled, centred panel holding a vertical list. Long lists scroll.
static func panel(parent: Control, title: String, items: Array, height := 0, at_right := false) -> VBoxContainer:
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if at_right:
		holder.anchor_left = 0.42
	parent.add_child(holder)
	var p := PanelContainer.new()
	holder.add_child(p)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 5)
	p.add_child(outer)
	if title != "":
		outer.add_child(label(title, 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var band := Band.new()
		band.custom_minimum_size = Vector2(220, 8)
		outer.add_child(band)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	if height > 0:
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(0, height)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.follow_focus = true
		outer.add_child(sc)
		sc.add_child(list)
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		outer.add_child(list)
	for it in items:
		list.add_child(it)
	focus_first.call_deferred(list)
	return list

static func focus_first(list: Node) -> void:
	if not is_instance_valid(list):
		return
	for c in list.get_children():
		if c is Button and not c.disabled:
			c.grab_focus()
			return

## A lotus-and-step border strip.
class Band:
	extends Control
	func _draw() -> void:
		var n := int(size.x / 12)
		for i in n:
			var x := i * 12.0 + (size.x - n * 12.0) / 2.0
			var c := UI.GOLD if i % 2 == 0 else UI.EMERALD
			draw_colored_polygon(PackedVector2Array([Vector2(x, size.y), Vector2(x + 5, 0), Vector2(x + 10, size.y)]), c)
