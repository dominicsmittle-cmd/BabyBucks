extends Control

const Design := preload("res://CozyTheme.gd")
const DISTRICTS := [
	{"title":"Main Street","at":Vector3(0,0,0),"zoom":95.0,"color":Color("#aa6147"),"tip":"Home, Tom’s Fuel, Neon Laundry and the flea market"},
	{"title":"North River Road","at":Vector3(7,0,-53),"zoom":94.0,"color":Color("#46677e"),"tip":"Hospital, station, recycler and the north bridges"},
	{"title":"Westwood","at":Vector3(-188,0,-123),"zoom":113.0,"color":Color("#6f804e"),"tip":"Westwood Market, House Co and the estates"},
	{"title":"Eastbank","at":Vector3(166,0,-125),"zoom":115.0,"color":Color("#4f7774"),"tip":"Forgotten Town, tackle shop and boardwalks"},
	{"title":"Southside","at":Vector3(-169,0,115),"zoom":113.0,"color":Color("#905c6b"),"tip":"Warehouses, night work and the swap meet"},
	{"title":"Maple Lake","at":Vector3(42,0,107),"zoom":102.0,"color":Color("#467b83"),"tip":"Lakeside park, fishing piers and the Pinewatch trail"},
	{"title":"Pinewatch","at":Vector3(198,0,125),"zoom":119.0,"color":Color("#54704b"),"tip":"Ranger station, forest trails and the glade"},
	{"title":"Northside Cliffs","at":Vector3(0,0,-165),"zoom":98.0,"color":Color("#7b695a"),"tip":"Footpath from the hospital and the overlook"}
]

var world: Node3D
var open_button: Button
var panel: PanelContainer
var guide: Label
var pin_layer: Control
var town_pins: Array[Button] = []
var bus_pins: Array[Label] = []
var location_pin: Label
var home_pin: Label
var detail: Button
var routes_visible := false

func build(game: Node3D, hud: Control):
	world = game
	hud.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 15
	open_button = Button.new()
	hud.add_child(open_button)
	open_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	open_button.position += Vector2(-375,16)
	open_button.size = Vector2(82,48)
	open_button.text = "Map"
	open_button.pressed.connect(world.open_wall_map)
	open_button.hide()

	pin_layer = Control.new()
	add_child(pin_layer)
	pin_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pin_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(DISTRICTS.size()):
		var entry: Dictionary = DISTRICTS[i]
		var pin := Button.new()
		pin.text = entry.title
		pin.add_theme_font_size_override("font_size",16)
		pin.add_theme_stylebox_override("normal",Design.surface(entry.color,entry.color.darkened(.20),12,7))
		pin.add_theme_color_override("font_color",Color("#fff4dc"))
		pin_layer.add_child(pin)
		pin.pressed.connect(focus_district.bind(i))
		town_pins.append(pin)
	location_pin = marker("You are here",Color("#923d32"))
	home_pin = marker("Starter lot",Color("#4e654e"))
	for stop in world.BUS_STOPS:
		bus_pins.append(marker("Bus · "+stop.name,Color("#326f80")))

	panel = PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 18
	panel.offset_right = -18
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -12
	panel.add_theme_stylebox_override("panel",Design.surface(Color("#203638"),Color("#6a8176"),17,9))
	var content := VBoxContainer.new()
	panel.add_child(content)
	content.add_theme_constant_override("separation",5)
	var controls := HBoxContainer.new()
	content.add_child(controls)
	controls.add_theme_constant_override("separation",6)
	for label in ["Overview","My location","Bus stops","Close map"]:
		var item := Button.new()
		controls.add_child(item)
		item.text = label
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.custom_minimum_size = Vector2(0,37)
		match label:
			"Overview": item.pressed.connect(overview)
			"My location": item.pressed.connect(focus_player)
			"Bus stops":
				detail = item
				detail.toggle_mode = true
				detail.toggled.connect(func(show_stops: bool): routes_visible = show_stops)
			"Close map": item.pressed.connect(world.close_wall_map)
	guide = Label.new()
	content.add_child(guide)
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.add_theme_color_override("font_color",Color("#f6e6c9"))
	guide.add_theme_font_size_override("font_size",14)
	var districts := GridContainer.new()
	content.add_child(districts)
	districts.columns = 4
	districts.add_theme_constant_override("h_separation",6)
	districts.add_theme_constant_override("v_separation",4)
	for i in range(DISTRICTS.size()):
		var item := Button.new()
		districts.add_child(item)
		item.text = DISTRICTS[i].title
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.custom_minimum_size.y = 31
		item.add_theme_font_size_override("font_size",15)
		item.pressed.connect(focus_district.bind(i))
	hide()

func marker(title: String, tint: Color) -> Label:
	var badge := Label.new()
	pin_layer.add_child(badge)
	badge.text = title
	badge.add_theme_font_size_override("font_size",14)
	badge.add_theme_color_override("font_color",Color("#fff4dc"))
	badge.add_theme_stylebox_override("normal",Design.surface(tint,tint.darkened(.26),11,6))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return badge

func show_map():
	routes_visible = false
	detail.set_pressed_no_signal(false)
	show()
	overview()
	refresh_pins()

func overview():
	world.fit_town_map()
	guide.text = "Tap a district to zoom in · North is up"

func focus_player():
	world.focus_map_point(player_point(),65.0)
	guide.text = "Your location"

func focus_district(index: int):
	var district: Dictionary = DISTRICTS[index]
	world.focus_map_point(district.at,district.zoom)
	guide.text = district.tip

func player_point() -> Vector3:
	if world.inside_mode or world.escape_pod.inside: return world.alien_home
	return world.alien.position

func refresh_pins():
	var camera: Camera3D = world.view_camera
	var safe := Rect2(Vector2(9,0),size-Vector2(18,panel.size.y+18))
	var placed: Array[Rect2] = []
	place_marker(location_pin,camera,player_point(),safe,placed)
	var near := camera.size<120.0
	home_pin.visible = false
	if near: place_marker(home_pin,camera,world.alien_home+Vector3(0,0,4),safe,placed)
	for i in range(town_pins.size()):
		place_marker(town_pins[i],camera,DISTRICTS[i].at,safe,placed)
	for i in range(bus_pins.size()):
		bus_pins[i].hide()
		if routes_visible:
			place_marker(bus_pins[i],camera,world.BUS_STOPS[i].shelter,safe,placed)

func place_marker(badge: Control, camera: Camera3D, at: Vector3, safe: Rect2, used: Array[Rect2]):
	var point := camera.unproject_position(at)
	var extent := badge.get_combined_minimum_size()
	badge.position = point-Vector2(extent.x*.5,extent.y*.5)
	badge.size = extent
	var bounds := Rect2(badge.position,extent).grow(3.0)
	badge.visible = safe.encloses(bounds) and not used.any(func(other: Rect2): return other.intersects(bounds))
	if badge.visible: used.append(bounds)

func update_controls():
	open_button.visible = not world.wall_map_open and world.active_business<0 and not world.escape_pod.inside and world.escape_pod.crash_time<0.0 and world.technology.outdoor_safe() and not world.house_co_owner.panel.visible and not world.shop_life.panel.visible and not world.technology.panel.visible and not world.settings_panel.visible
	if world.wall_map_open: refresh_pins()
