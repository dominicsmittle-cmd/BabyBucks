extends ColorRect

signal closed

const INK := Color("#17252e")
const ACCENT := Color("#f3cb89")
const MUTED := Color("#b7c8d0")

var heading: Label

func build_card(title: String, minimum: Vector2) -> VBoxContainer:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#0d1a23be")
	z_index = 26
	var styles := Theme.new()
	styles.default_font_size = 19
	styles.set_stylebox("normal","Button",surface(Color("#304853"),9))
	styles.set_stylebox("hover","Button",surface(Color("#3b5967"),9))
	styles.set_stylebox("pressed","Button",surface(Color("#4b6a78"),9))
	theme = styles

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := PanelContainer.new()
	card.custom_minimum_size = minimum
	var border := surface(INK,16)
	border.border_color = Color("#486373")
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
