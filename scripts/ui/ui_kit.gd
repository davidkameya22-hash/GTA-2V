extends RefCounted
## One visual identity for every screen: night-blue panels with a sunset accent.

const ACCENT = Color("ff9a1f")
const INK = Color("101522")
const TEXT = Color("fff6e6")
const MONEY = Color("63d471")


static func theme() -> Theme:
	var t = Theme.new()
	t.default_font_size = 22
	for state in [["normal", Color("1c2438"), Color("34405c")], ["hover", Color("28324c"), ACCENT],
			["pressed", ACCENT.darkened(0.35), ACCENT], ["focus", Color(0, 0, 0, 0), ACCENT]]:
		t.set_stylebox(state[0], "Button", box(state[1], state[2], 2))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", box(Color(INK, 0.93), Color("34405c"), 2))
	return t


static func box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(12)
	return s


static func label(parent: Node, text: String, size: int = 22, color: Color = TEXT) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", int(size / 5.0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


static func button(parent: Node, text: String, action: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 52)
	b.pressed.connect(func(): Sfx.play("click"))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## A centred panel containing a vertical list. Returns the list.
static func dialog(parent: Control, title: String) -> VBoxContainer:
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var panel = PanelContainer.new()
	center.add_child(panel)
	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	panel.add_child(list)
	label(list, title, 32, ACCENT)
	return list
