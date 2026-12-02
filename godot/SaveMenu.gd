extends ColorRect

signal closed
signal load_requested(progress: Dictionary)
signal new_game_requested

const INK := Color("#17252e")
const PANEL := Color("#243741")
const ACCENT := Color("#f3cb89")
const MUTED := Color("#b7c8d0")

var heading: Label
var entries: VBoxContainer
var list_view: Control
var confirm_view: VBoxContainer

func build():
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
	card.custom_minimum_size = Vector2(570,420)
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
	heading.text = "Load game"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size",29)
	header.add_child(heading)
	var close := button(header,"×")
	close.custom_minimum_size = Vector2(58,52)
	close.add_theme_font_size_override("font_size",33)
	close.tooltip_text = "Close load menu"
	close.pressed.connect(func(): closed.emit())

	list_view = VBoxContainer.new()
	list_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_view.add_theme_constant_override("separation",10)
	body.add_child(list_view)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0,320)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_view.add_child(scroll)
	entries = VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("separation",6)
	scroll.add_child(entries)
	var new_game := button(list_view,"New game")
	new_game.add_theme_color_override("font_color",ACCENT)
	new_game.pressed.connect(show_confirmation)

	confirm_view = VBoxContainer.new()
	confirm_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	confirm_view.add_theme_constant_override("separation",15)
	body.add_child(confirm_view)
	var message := Label.new()
	message.text = "Start over at the tent on Day 1? Your saved games will still be available. Any unsaved progress in this session will be lost."
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	confirm_view.add_child(message)
	var confirm_buttons := HBoxContainer.new()
	confirm_buttons.add_theme_constant_override("separation",10)
	confirm_view.add_child(confirm_buttons)
	var back := button(confirm_buttons,"Back to saves")
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(show_list)
	var start := button(confirm_buttons,"Start new game")
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.add_theme_color_override("font_color",ACCENT)
	start.pressed.connect(func(): new_game_requested.emit())
	confirm_view.hide()
	hide()

func show_history(history: Array[Dictionary]):
	for child in entries.get_children():
		entries.remove_child(child)
		child.queue_free()
	if history.is_empty():
		var empty := Label.new()
		empty.text = "No saved games yet."
		empty.custom_minimum_size.y = 100
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color",MUTED)
		entries.add_child(empty)
	for entry in history:
		var row := Button.new()
		row.custom_minimum_size.y = 59
		row.pressed.connect(func(): load_requested.emit(entry.progress))
		entries.add_child(row)
		var inset := MarginContainer.new()
		row.add_child(inset)
		inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inset.add_theme_constant_override("margin_left",14)
		inset.add_theme_constant_override("margin_right",14)
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lines := VBoxContainer.new()
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inset.add_child(lines)
		var title := Label.new()
		title.text = "Day %d, %s" % [entry.progress.day,game_clock(float(entry.progress.get("day_time",0.0)))]
		lines.add_child(title)
		var detail := Label.new()
		var timestamp: String = str(entry.get("saved_at","")).replace("T"," ")
		detail.text = str(entry.get("kind","Saved game"))
		if not timestamp.is_empty(): detail.text += "  •  "+timestamp
		detail.add_theme_font_size_override("font_size",15)
		detail.add_theme_color_override("font_color",MUTED)
		lines.add_child(detail)
		row.tooltip_text = title.text+" • "+detail.text
	show_list()
	show()
	get_viewport().gui_release_focus()

func show_list():
	heading.text = "Load game"
	confirm_view.hide()
	list_view.show()

func show_confirmation():
	heading.text = "New game"
	list_view.hide()
	confirm_view.show()

func game_clock(value: float) -> String:
	var minutes := posmod(360+int(value/150.0*1440.0),1440)
	var hour := minutes/60
	return "%d:%02d %s" % [12 if hour%12==0 else hour%12,minutes%60,"AM" if hour<12 else "PM"]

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
