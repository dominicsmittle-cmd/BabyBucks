extends "res://MenuCard.gd"

signal color_selected(category: int, index: int)
signal preset_selected(index: int)

const Cast := preload("res://GobkitCast.gd")
const PRESETS := ["Traveler", "Schoolboy", "Office", "Bookkeeper", "Ponytail", "Cardigan"]
const PRESET_COLORS := [
	[2,1,1,2,0], [0,0,0,0,2], [1,2,1,0,0],
	[3,3,0,1,3], [0,2,0,3,0], [1,2,2,0,0],
]

const CATEGORIES := ["Outfit","Hair","Skin","Eyes","Shoes"]
const NAMES := [
	["Blue","Rust","Moss","Tan"],
	["Brown","Auburn","Black","Silver"],
	["Light","Warm","Deep","Peach"],
	["Dark brown","Blue","Hazel","Green"],
	["Charcoal","Red","Teal","Cream"],
]
const COLORS := [
	[Color("#536c91"),Color("#a35b4c"),Color("#63836b"),Color("#c4a36b")],
	[Color("#46332e"),Color("#b47b42"),Color("#282b30"),Color("#9b9690")],
	[Color("#f0c8a3"),Color("#b87d58"),Color("#875137"),Color("#dfab89")],
	[Color("#50352d"),Color("#569cdd"),Color("#9e793b"),Color("#55976b")],
	[Color("#373137"),Color("#bc5152"),Color("#318e8a"),Color("#e1d3af")],
]

var choices: Array[ButtonGroup] = []
var preset_choices := ButtonGroup.new()
var preview: SubViewport
var preview_actor: Node3D
var preview_model: Cast.Character
var shown_preset := -1

func build():
	var body := build_card("Appearance",Vector2(820,0))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",16)
	body.add_child(columns)
	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override("separation",6)
	columns.add_child(controls)
	var models := GridContainer.new()
	models.columns = 3
	models.add_theme_constant_override("h_separation",6)
	models.add_theme_constant_override("v_separation",6)
	controls.add_child(models)
	for i in range(PRESETS.size()):
		var option := button(models,PRESETS[i])
		option.custom_minimum_size.y = 43.0
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option.toggle_mode = true
		option.button_group = preset_choices
		option.pressed.connect(func(): preset_selected.emit(i))
	var divider := HSeparator.new()
	controls.add_child(divider)
	for category in range(CATEGORIES.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",6)
		controls.add_child(row)
		var title := Label.new()
		title.text = CATEGORIES[category]
		title.custom_minimum_size.x = 62.0
		row.add_child(title)
		var group := ButtonGroup.new()
		choices.append(group)
		for index in range(NAMES[category].size()):
			var label: String = NAMES[category][index]
			var control := button(row,"   "+label)
			control.custom_minimum_size.y = 42.0
			control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			control.add_theme_font_size_override("font_size",15)
			control.toggle_mode = true
			control.button_group = group
			control.pressed.connect(func(): color_selected.emit(category,index))
			var chip := Panel.new()
			control.add_child(chip)
			chip.position = Vector2(6,13)
			chip.size = Vector2(11,14)
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var style := surface(COLORS[category][index],4)
			style.set_border_width_all(1)
			style.border_color = Color("#ffffff83")
			chip.add_theme_stylebox_override("panel",style)
	build_preview(columns)
	visibility_changed.connect(refresh_preview_activity)
	closed.connect(hide)
	hide()

func build_preview(columns: HBoxContainer):
	var frame := SubViewportContainer.new()
	frame.custom_minimum_size = Vector2(226,0)
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_child(frame)
	preview = SubViewport.new()
	preview.name = "MirrorPreview"
	preview.own_world_3d = true
	preview.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	frame.add_child(preview)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("#bacfc3")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#fff1da")
	environment.environment.ambient_light_energy = .54
	preview.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-43,-29,0)
	light.light_energy = .61
	preview.add_child(light)
	var camera := Camera3D.new()
	preview.add_child(camera)
	camera.position = Vector3(2.0,2.85,5)
	camera.look_at(Vector3(0,.91,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.42
	camera.current = true

func select_button(group: ButtonGroup, selected: int):
	var buttons := group.get_buttons()
	for i in range(buttons.size()):
		buttons[i].set_pressed_no_signal(i==selected)

func refresh_preview_activity():
	if is_instance_valid(preview_actor):
		preview_actor.process_mode = Node.PROCESS_MODE_INHERIT if is_visible_in_tree() else Node.PROCESS_MODE_DISABLED

func show_look(cast: Cast, preset: int, values: Array):
	select_button(preset_choices,preset)
	var colors: Array[Color] = []
	for category in range(choices.size()):
		select_button(choices[category],values[category])
		colors.append(COLORS[category][values[category]])
	if shown_preset != preset:
		if is_instance_valid(preview_actor):
			preview_actor.hide()
			preview_actor.queue_free()
		preview_actor = Node3D.new()
		preview.add_child(preview_actor)
		preview_actor.rotation.y = .13
		preview_model = cast.dress(preview_actor,"player",preset)
		shown_preset = preset
		refresh_preview_activity()
	if preview_model:
		preview_model.set_wardrobe(colors)

func open(cast: Cast, preset: int, values: Array):
	show_look(cast,preset,values)
	show()
	get_viewport().gui_release_focus()
