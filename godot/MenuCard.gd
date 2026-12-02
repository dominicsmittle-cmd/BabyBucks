extends ColorRect

signal closed

const Design := preload("res://CozyTheme.gd")
const INK := Color("#fff0d1")
const ACCENT := Color("#69432c")
const MUTED := Color("#675744")

var heading: Label

func build_card(title: String, minimum: Vector2) -> VBoxContainer:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#222a2188")
	z_index = 26
	theme = Design.make()

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := PanelContainer.new()
	card.custom_minimum_size = minimum
	var border := surface(INK,16)
	border.border_color = Color("#b27b4f")
	border.set_border_width_all(2)
	border.set_content_margin_all(17)
	card.add_theme_stylebox_override("panel",border)
	center.add_child(card)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",12)
	card.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	heading = Label.new()
	heading.text = title
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size",29)
	header.add_child(heading)
	var close := button(header,"×")
	close.custom_minimum_size = Vector2(58,52)
	close.add_theme_font_size_override("font_size",33)
	close.tooltip_text = "Close "+title.to_lower()
	close.pressed.connect(func(): closed.emit())

	return body

func surface(tint: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(radius)
	return style

func button(parent: Control, label: String) -> Button:
	var control := Button.new()
	control.text = label
	control.custom_minimum_size.y = 52
	parent.add_child(control)
	return control
