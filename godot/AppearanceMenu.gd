extends "res://MenuCard.gd"

signal color_selected(category: int, index: int)
signal preset_selected(index: int)
signal hat_selected(style: int)

const Cast := preload("res://GobkitCast.gd")
const PRESETS := ["Traveler", "Schoolboy", "Office", "Bookkeeper", "Ponytail", "Cardigan", "Schoolgirl", "Reception", "Farmhand", "Techie"]
const PRESET_COLORS := [
	[2,1,1,2,0], [0,0,0,0,2], [1,2,1,0,0],
	[3,3,0,1,3], [0,2,0,3,0], [1,2,2,0,0],
	[5,0,1,0,0], [6,2,3,1,4], [2,1,5,2,5], [4,4,6,7,0],
]

const CATEGORIES := ["Outfit","Hair","Skin","Eyes","Shoes"]
const NAMES := [
	["Blue","Rust","Moss","Tan","Plum","Rose","Ocean","Mustard"],
	["Brown","Auburn","Black","Silver","Chestnut","Golden","Copper","Berry"],
	["Light","Warm","Deep","Peach","Porcelain","Honey","Umber","Bronze"],
	["Dark brown","Blue","Hazel","Green","Amber","Gray","Violet","Teal"],
	["Charcoal","Red","Teal","Cream","Indigo","Brown","Pink","Olive"],
]
const COLORS := [
	[Color("#536c91"),Color("#a35b4c"),Color("#63836b"),Color("#c4a36b"),Color("#7e5d91"),Color("#bf7185"),Color("#397e8c"),Color("#bf8e3d")],
	[Color("#46332e"),Color("#b47b42"),Color("#282b30"),Color("#9b9690"),Color("#774633"),Color("#c79c60"),Color("#b75d3e"),Color("#6b3e55")],
	[Color("#f0c8a3"),Color("#b87d58"),Color("#875137"),Color("#dfab89"),Color("#f4d7bb"),Color("#ce9b6d"),Color("#673f30"),Color("#a36c48")],
	[Color("#50352d"),Color("#569cdd"),Color("#9e793b"),Color("#55976b"),Color("#bd8d36"),Color("#7f8a94"),Color("#8467a4"),Color("#3b8f8b")],
	[Color("#373137"),Color("#bc5152"),Color("#318e8a"),Color("#e1d3af"),Color("#485788"),Color("#936549"),Color("#bf7994"),Color("#718454")],
]

var choices: Array[ButtonGroup] = []
var preset_choices := ButtonGroup.new()
var preview: SubViewport
var preview_actor: Node3D
var preview_model: Cast.Character
var shown_preset := -1
var pages: Array[Control] = []
var color_pages: Array[Control] = []
var tabs := ButtonGroup.new()
var flip_colors: Button
var hat_buttons: Array[Button] = []
var hats_panel: GridContainer
var hat_message: Label
var hat_preview: Node3D
var hat_style := -1
var hat_builder: Callable
var look_angle := .13

func build():
	var body := build_card("Skin Morpher",Vector2(820,0))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",16)
	body.add_child(columns)
	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override("separation",6)
	columns.add_child(controls)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation",6)
	controls.add_child(nav)
	for i in range(3):
		var selector := button(nav,["Presets","Colors","Hats"][i])
		selector.custom_minimum_size.y = 42
		selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		selector.toggle_mode = true
		selector.button_group = tabs
		selector.pressed.connect(show_page.bind(i))
	controls.add_child(HSeparator.new())
	var models := GridContainer.new()
	models.columns = 2
	models.add_theme_constant_override("h_separation",6)
	models.add_theme_constant_override("v_separation",6)
	controls.add_child(models)
	pages.append(models)
	for i in range(PRESETS.size()):
		var option := button(models,PRESETS[i])
		option.custom_minimum_size.y = 43
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option.toggle_mode = true
		option.button_group = preset_choices
		option.pressed.connect(func(): preset_selected.emit(i))

	var colors_page := VBoxContainer.new()
	controls.add_child(colors_page)
	pages.append(colors_page)
	for category in CATEGORIES: choices.append(ButtonGroup.new())
	for page in range(2):
		var palette := VBoxContainer.new()
		palette.add_theme_constant_override("separation",6)
		colors_page.add_child(palette)
		color_pages.append(palette)
		for category in range(CATEGORIES.size()):
			add_color_row(palette,category,page*4)
	flip_colors = button(colors_page,"More colors")
	flip_colors.custom_minimum_size.y = 40
	flip_colors.pressed.connect(func(): show_color_page(1 if color_pages[0].visible else 0))
	show_color_page(0)

	var hats := VBoxContainer.new()
	hats.custom_minimum_size.y = 239
	controls.add_child(hats)
	pages.append(hats)
	hat_message = Label.new()
	hat_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hats.add_child(hat_message)
	hats_panel = GridContainer.new()
	hats_panel.columns = 2
	hats_panel.add_theme_constant_override("h_separation",6)
	hats_panel.add_theme_constant_override("v_separation",6)
	hats.add_child(hats_panel)

	build_preview(columns)
	show_page(0)
	visibility_changed.connect(refresh_preview_activity)
	closed.connect(hide)
	hide()

func add_color_row(palette: VBoxContainer, category: int, first: int):
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	palette.add_child(row)
	var title := Label.new()
	title.text = CATEGORIES[category]
	title.custom_minimum_size.x = 62
	row.add_child(title)
	for index in range(first,first+4):
		var control := button(row,"   "+NAMES[category][index])
		control.custom_minimum_size.y = 42
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		control.add_theme_font_size_override("font_size",15)
		control.toggle_mode = true
		control.button_group = choices[category]
		control.set_meta("color_index",index)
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

func show_page(page: int):
	select_button(tabs,page)
	for i in range(pages.size()): pages[i].visible = i==page

func show_color_page(page: int):
	for i in range(color_pages.size()): color_pages[i].visible = i==page
	flip_colors.text = "More colors" if page==0 else "Classic colors"

func show_hat_options(names: Array, owned: Array[int], current: int, make_hat: Callable):
	hat_builder = make_hat
	for old in hat_buttons:
		hats_panel.remove_child(old)
		old.queue_free()
	hat_buttons.clear()
	hat_message.text = "Pick a hat. The hat cart in town sells more styles." if owned.is_empty() else "Choose a hat from your wardrobe."
	var group := ButtonGroup.new()
	for i in range(-1,names.size()):
		if i>=0 and not owned.has(i): continue
		var hat := button(hats_panel,"No hat" if i<0 else names[i])
		hat.custom_minimum_size.y = 44
		hat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hat.toggle_mode = true
		hat.button_group = group
		hat.set_meta("style",i)
		hat.pressed.connect(func(): hat_selected.emit(i))
		hat_buttons.append(hat)
	update_hat(current)

func update_hat(current: int):
	hat_style = current
	for hat in hat_buttons: hat.set_pressed_no_signal(hat.get_meta("style")==current)
	rebuild_preview_hat()

func rebuild_preview_hat():
	if is_instance_valid(hat_preview):
		hat_preview.hide()
		hat_preview.queue_free()
		hat_preview = null
	if not preview_model or hat_style<0 or not hat_builder.is_valid(): return
	hat_preview = Node3D.new()
	preview_model.hat_mount.add_child(hat_preview)
	hat_builder.call(hat_preview,hat_style)

func build_preview(columns: HBoxContainer):
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation",5)
	columns.add_child(right)
	var frame := SubViewportContainer.new()
	frame.custom_minimum_size = Vector2(226,244)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(frame)
	var turn := button(right,"Turn preview")
	turn.custom_minimum_size.y = 40
	turn.pressed.connect(func():
		look_angle = fposmod(look_angle+PI*.5,TAU)
		if is_instance_valid(preview_actor): preview_actor.rotation.y = look_angle)
	preview = SubViewport.new()
	preview.name = "DisguisePreview"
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
		for swatch in choices[category].get_buttons():
			swatch.set_pressed_no_signal(swatch.get_meta("color_index")==values[category])
		colors.append(COLORS[category][values[category]])
	if shown_preset != preset:
		if is_instance_valid(preview_actor):
			preview_actor.hide()
			preview_actor.queue_free()
		preview_actor = Node3D.new()
		preview.add_child(preview_actor)
		preview_actor.rotation.y = look_angle
		preview_model = cast.dress(preview_actor,"player",preset)
		shown_preset = preset
		refresh_preview_activity()
		rebuild_preview_hat()
	if preview_model:
		preview_model.set_wardrobe(colors)

func open(cast: Cast, preset: int, values: Array):
	show_look(cast,preset,values)
	show()
	get_viewport().gui_release_focus()
