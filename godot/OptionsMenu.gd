extends "res://MenuCard.gd"

signal joystick_size_changed(index: int)
signal autosave_changed(enabled: bool)
signal volume_changed(value: float)

const SIZES := ["Small","Medium","Large"]

var sizes: Array[Button] = []
var autosave: CheckButton
var volume: HSlider
var volume_value: Label

func build():
	var body := build_card("Options",Vector2(540,370))
	body.add_theme_constant_override("separation",14)
	var size_label := Label.new()
	size_label.text = "Joystick size"
	body.add_child(size_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	body.add_child(row)
	var group := ButtonGroup.new()
	for i in range(SIZES.size()):
		var choice := button(row,SIZES[i])
		choice.toggle_mode = true
		choice.button_group = group
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.pressed.connect(func(): joystick_size_changed.emit(i))
		sizes.append(choice)
	var volume_row := HBoxContainer.new()
	body.add_child(volume_row)
	var volume_label := Label.new()
	volume_label.text = "Master volume"
	volume_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_row.add_child(volume_label)
	volume_value = Label.new()
	volume_value.add_theme_color_override("font_color",MUTED)
	volume_row.add_child(volume_value)
	volume = HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = .05
	volume.custom_minimum_size.y = 36
	volume.value_changed.connect(func(value: float):
		volume_value.text = "%d%%" % roundi(value*100.0)
		volume_changed.emit(value))
	body.add_child(volume)
	autosave = CheckButton.new()
	autosave.text = "Autosave on sleep"
	autosave.custom_minimum_size.y = 52
	autosave.toggled.connect(func(enabled: bool): autosave_changed.emit(enabled))
	body.add_child(autosave)
	hide()

func open(size_index: int, enabled: bool, level: float):
	sizes[size_index].set_pressed_no_signal(true)
	autosave.set_pressed_no_signal(enabled)
	volume.set_value_no_signal(level)
	volume_value.text = "%d%%" % roundi(level*100.0)
	show()
	get_viewport().gui_release_focus()
