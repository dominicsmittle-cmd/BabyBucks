extends "res://MenuCard.gd"

signal color_selected(category: int, index: int)

const CATEGORIES := ["Outfit","Hair","Skin","Eyes","Shoes"]
const NAMES := [
	["Blue","Rust","Moss","Tan"],
	["Brown","Auburn","Black","Silver"],
	["Light","Warm","Deep","Peach"],
	["Dark brown","Blue","Hazel","Green"],
	["Low-tops","High-tops","Runners","Slip-ons"],
]
const COLORS := [
	[Color("#536c91"),Color("#a35b4c"),Color("#63836b"),Color("#c4a36b")],
	[Color("#46332e"),Color("#b47b42"),Color("#282b30"),Color("#9b9690")],
	[Color("#f0c8a3"),Color("#b87d58"),Color("#875137"),Color("#dfab89")],
	[Color("#50352d"),Color("#569cdd"),Color("#9e793b"),Color("#55976b")],
	[Color("#373137"),Color("#bc5152"),Color("#318e8a"),Color("#e1d3af")],
]

var choices: Array[ButtonGroup] = []

func build():
	var body := build_card("Appearance",Vector2(650,0))
	body.add_theme_constant_override("separation",8)
	for category in range(CATEGORIES.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",6)
		body.add_child(row)
		var title := Label.new()
		title.text = CATEGORIES[category]
		title.custom_minimum_size.x = 65.0
		row.add_child(title)
		var group := ButtonGroup.new()
		choices.append(group)
		for index in range(NAMES[category].size()):
			var label: String = NAMES[category][index]
			var control := button(row,"   "+label)
			control.custom_minimum_size.y = 49.0
			control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			control.add_theme_font_size_override("font_size",17)
			control.toggle_mode = true
			control.button_group = group
			control.pressed.connect(func(): color_selected.emit(category,index))
			var chip := Panel.new()
			control.add_child(chip)
			chip.position = Vector2(7,17)
			chip.size = Vector2(13,15)
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var style := surface(COLORS[category][index],4)
			style.set_border_width_all(1)
			style.border_color = Color("#ffffff83")
			chip.add_theme_stylebox_override("panel",style)
	closed.connect(hide)
	hide()

func open(values: Array):
	for category in range(choices.size()):
		choices[category].get_buttons()[values[category]].set_pressed_no_signal(true)
	show()
	get_viewport().gui_release_focus()
