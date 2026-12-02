extends Control

signal selected(choice: int)
signal dismissed

var speaker: Label
var words: Label
var patience: ProgressBar
var buttons: Array[Button] = []

func build():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 42
	var band := ColorRect.new()
	add_child(band)
	band.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	band.offset_bottom = 23
	band.color = Color("#0b161f")
	var row := CenterContainer.new()
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_bottom = -12.0
	row.offset_top = -233.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 744
	row.add_child(panel)
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("#142634fa")
	skin.border_color = Color("#68818b")
	skin.set_border_width_all(2)
	skin.set_corner_radius_all(14)
	skin.set_content_margin_all(13)
	panel.add_theme_stylebox_override("panel",skin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",6)
	panel.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	speaker = Label.new()
	speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker.add_theme_font_size_override("font_size",22)
	speaker.add_theme_color_override("font_color",Color("#ffdf9d"))
	header.add_child(speaker)
	var leave := Button.new()
	leave.text = "×"
	leave.tooltip_text = "Leave conversation"
	leave.custom_minimum_size = Vector2(50,38)
	leave.add_theme_font_size_override("font_size",26)
	header.add_child(leave)
	leave.pressed.connect(func(): dismissed.emit())
	words = Label.new()
	words.custom_minimum_size = Vector2(700,49)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override("font_size",20)
	content.add_child(words)
	patience = ProgressBar.new()
	patience.max_value = 1.0
	patience.show_percentage = false
	patience.custom_minimum_size.y = 6
	content.add_child(patience)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",5)
	content.add_child(grid)
	for i in range(4):
		var response := Button.new()
		response.custom_minimum_size = Vector2(260,44)
		response.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		response.add_theme_font_size_override("font_size",17)
		response.pressed.connect(func(): selected.emit(i))
		grid.add_child(response)
		buttons.append(response)
	hide()

func present(display_name: String, line: String, choices: Array, timed: bool = false):
	speaker.text = display_name
	words.text = line
	patience.visible = timed
	patience.value = 1.0
	for i in range(buttons.size()):
		buttons[i].visible = i<choices.size()
		if buttons[i].visible: buttons[i].text = choices[i]
	show()
	get_viewport().gui_release_focus()
