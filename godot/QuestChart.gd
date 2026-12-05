extends RefCounted

const ThemeArt := preload("res://CozyTheme.gd")

var world: Node3D
var view: Control
var markers: Control
var header: HBoxContainer
var quest_button: Button
var clue_button: Button
var message: Label
var selection: PanelContainer
var caption: Label
var detail: Label
var track_button: Button
var entry_buttons: Array[Button] = []
var selected: Dictionary = {}
var active := false
var showing_clues := false

func setup(game: Node3D, root: Control):
	world = game
	view = Control.new()
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.theme = ThemeArt.make()
	view.z_index = 17

	markers = Control.new()
	view.add_child(markers)
	markers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	markers.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bar := PanelContainer.new()
	view.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -220
	bar.offset_right = 220
	bar.offset_top = 14
	bar.add_theme_stylebox_override("panel",ThemeArt.surface(Color("#f4ead4"),Color("#75b6a7"),13,7))
	header = HBoxContainer.new()
	bar.add_child(header)
	quest_button = button(header,"Quests",set_filter.bind(false))
	clue_button = button(header,"Clues",set_filter.bind(true))
	button(header,"Whole town",world.fit_town_map)

	message = Label.new()
	view.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	message.offset_left = -320
	message.offset_right = 320
	message.offset_top = 72
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_color_override("font_color",Color("#fff2cd"))
	message.add_theme_color_override("font_outline_color",Color("#263c3d"))
	message.add_theme_constant_override("outline_size",8)
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE

	selection = PanelContainer.new()
	view.add_child(selection)
	selection.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	selection.offset_left = -215
	selection.offset_right = 215
	selection.offset_top = -194
	selection.offset_bottom = -12
	selection.add_theme_stylebox_override("panel",ThemeArt.surface(Color("#f4ead4"),Color("#75b6a7"),14,9))
	var stack := VBoxContainer.new()
	selection.add_child(stack)
	caption = Label.new()
	caption.add_theme_font_size_override("font_size",19)
	stack.add_child(caption)
	detail = Label.new()
	detail.custom_minimum_size.x = 398
	detail.add_theme_font_size_override("font_size",16)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(detail)
	var row := HBoxContainer.new()
	stack.add_child(row)
	track_button = button(row,"Follow quest",track_selected)
	button(row,"Done",clear_selection)
	view.hide()

func button(parent: Control, label: String, callback: Callable) -> Button:
	var control := Button.new()
	parent.add_child(control)
	control.text = label
	control.custom_minimum_size.y = 42
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.pressed.connect(callback)
	return control

func open():
	if active or not world.escape_pod.inside or not world.technology.field_safe(): return
	if not world.escape_pod.near_chart(world.alien.position-world.EscapePod.ORIGIN): return
	world.open_wall_map()
	if not world.wall_map_open: return
	active = true
	view.show()
	world.alien_status.text = "Quest table • Drag or pinch"
	set_filter(false)

func close():
	active = false
	view.hide()
	clear_selection()

func set_filter(clues: bool):
	showing_clues = clues
	clear_selection()
	refresh_markers()

func refresh_markers():
	for control in entry_buttons:
		markers.remove_child(control)
		control.queue_free()
	entry_buttons.clear()
	var entries := clue_entries() if showing_clues else quest_entries()
	for entry in entries:
		var label := "◆" if showing_clues else ("✓" if entry.done else "●")
		var pin := button(markers,label,select_entry.bind(entry))
		pin.custom_minimum_size = Vector2(42,42)
		pin.size = Vector2(42,42)
		var fill := Color("#e2fae9") if showing_clues else Color("#ffeace")
		pin.add_theme_stylebox_override("normal",ThemeArt.surface(fill,Color("#527d76"),20,3))
		pin.add_theme_font_size_override("font_size",18)
		pin.tooltip_text = entry.label
		pin.set_meta("target",entry.at)
		entry_buttons.append(pin)
	quest_button.disabled = not showing_clues
	clue_button.disabled = showing_clues
	if entries.is_empty():
		message.text = "Clues you read in town will appear here." if showing_clues else "Look around town. Quests show up here after you find them."
	else:
		message.text = "Tap a clue to read it again." if showing_clues else "Tap a marker to see what to do next."
	update_projection()

func quest_entries() -> Array[Dictionary]:
	var goals = world.technology.goals
	var entries: Array[Dictionary] = []
	for id in range(goals.quest_count()):
		if not goals.known(id): continue
		var step: Dictionary = goals.objective_details(id)
		var done: bool = goals.finished(id)
		var at: Vector3 = step.get("at",goals.archive_location(id))
		if at.is_finite():
			entries.append({"id":id,"at":at,"label":goals.quest_name(id),"done":done,
				"text":step.label+("\n"+str(step.bring) if step.has("bring") else "")})
	return entries

func clue_entries() -> Array[Dictionary]:
	var cases = world.adventure.casebook
	var entries: Array[Dictionary] = []
	for index in range(cases.CASES.size()):
		var read: int = cases.state(index).evidence
		for clue in range(cases.CASES[index].evidence.size()):
			if read&(1<<clue)==0: continue
			var info: Dictionary = cases.station_info(index,clue)
			var site: int = cases.station_index(index,clue)
			entries.append({"id":-1,"at":world.adventure.sites[site].global_position,"label":info.name,"text":info.text})
	if world.technology.goals.sewer_log_read:
		entries.append({"id":-1,"at":world.Area51.FOG_REPORT,"label":"Sewer log","text":world.Area51.FOG_ACCOUNT})
	var story = world.adventure
	for site in [story.Site.RANGER_STATION,story.Site.RANGER_POST,story.Site.GRAVE_LEDGER,story.Site.GRAVE_STONE,
		story.Site.RUINS_PUMP,story.Site.RUINS_GARDEN,story.Site.BOG_FIRST_TAG,story.Site.BOG_SECOND_TAG,
		story.Site.CLIFF_SURVEY,story.Site.CLIFF_VALLEY]:
		if not story.saw(site): continue
		entries.append({"id":-1,"at":story.sites[site].global_position,"label":story.site_name(site),"text":story.recorded_clue_text(site)})
	return entries

func update_projection():
	if not active: return
	var camera: Camera3D = world.view_camera
	var screen: Vector2 = view.get_viewport_rect().size
	var bounds := Rect2(8,100,screen.x-16,screen.y-(265 if selection.visible else 170))
	var used: Array[Vector2] = []
	for pin in entry_buttons:
		var target: Vector3 = pin.get_meta("target")+Vector3.UP*2.0
		var projected := camera.unproject_position(target)-pin.size*.5
		pin.visible = not camera.is_position_behind(target) and bounds.has_point(projected+pin.size*.5)
		if not pin.visible: continue
		var position := projected
		for offset in [Vector2.ZERO,Vector2(45,0),Vector2(-45,0),Vector2(0,45),Vector2(0,-45)]:
			position = projected+offset
			if bounds.has_point(position+pin.size*.5) and not used.any(func(point: Vector2): return point.distance_to(position)<40.0): break
		if not bounds.has_point(position+pin.size*.5) or used.any(func(point: Vector2): return point.distance_to(position)<40.0):
			pin.hide()
			continue
		pin.position = position
		used.append(position)

func select_entry(entry: Dictionary):
	selected = entry
	caption.text = entry.label
	detail.text = entry.text
	track_button.visible = entry.id>=0 and not entry.get("done",false)
	var current: int = world.technology.goals.current_objective()
	track_button.text = "Keep following" if entry.id==current else "Follow quest"
	selection.show()

func clear_selection():
	selected = {}
	selection.hide()

func track_selected():
	if not active or selected.get("id",-1)<0: return
	var id: int = selected.id
	var goals = world.technology.goals
	goals.objective = id
	var step: Dictionary = goals.objective_details(id)
	world.close_wall_map()
	if step.has("at"):
		world.adventure.casebook.set_waypoint(step.at,step.label,step.get("site",-1))
	else:
		world.adventure.casebook.clear_waypoint()
	world.technology.robot.remind("I’ll guide you from here.")
