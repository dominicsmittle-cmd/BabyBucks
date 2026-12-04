extends "res://MenuCard.gd"

signal destination_selected(index: int)

var origin: Label
var stops: Array[Button] = []

func build(destinations: Array):
	var body := build_card("Town Bus",Vector2(752,0))
	var panel_header := HBoxContainer.new()
	body.add_child(panel_header)
	origin = Label.new()
	origin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	origin.add_theme_color_override("font_color",ACCENT)
	panel_header.add_child(origin)
	var hint := Label.new()
	hint.text = "Choose a destination"
	hint.add_theme_color_override("font_color",MUTED)
	panel_header.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",7)
	body.add_child(grid)
	var current := surface(Color("#e0d5bc"),9)
	current.border_color = Color("#9b835f")
	current.set_border_width_all(1)
	for i in range(destinations.size()):
		var stop: Dictionary = destinations[i]
		var tile := button(grid,stop.name)
		tile.custom_minimum_size = Vector2(171,49)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("disabled",current)
		tile.add_theme_color_override("font_disabled_color",ACCENT)
		tile.pressed.connect(func(): destination_selected.emit(i))
		stops.append(tile)
	closed.connect(hide)
	hide()

func open(from: int, title: String, discovered: int):
	origin.text = "From "+title
	for i in range(stops.size()):
		stops[i].visible = (discovered&(1<<i))!=0
		stops[i].disabled = i==from
	show()
	get_viewport().gui_release_focus()
