extends "res://MenuCard.gd"

signal joystick_size_changed(index: int)
signal autosave_changed(enabled: bool)
signal volume_changed(index: int, value: float)
signal station_changed(index: int)

const Radio := preload("res://TownRadio.gd")

const SIZES := ["Small","Medium","Large"]
const VOLUME_NAMES := ["Master","Music","Ambience","Sound effects"]

var sizes: Array[Button] = []
var autosave: CheckButton
var sliders: Array[HSlider] = []
var values: Array[Label] = []
var settings_page: VBoxContainer
var audio_page: VBoxContainer
var credits_page: VBoxContainer
var radio_page: VBoxContainer
var radio_hint: Label
var station_buttons: Array[Button] = []

func build():
	var body := build_card("Options",Vector2(540,370))
	var tabs := HBoxContainer.new()
	body.add_child(tabs)
	for tab in ["Game", "Radio", "Audio", "Audio credits"]:
		var choice := button(tabs, tab)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.pressed.connect(show_page.bind(tab))
	settings_page = VBoxContainer.new()
	settings_page.add_theme_constant_override("separation",14)
	body.add_child(settings_page)
	var size_label := Label.new()
	size_label.text = "Joystick size"
	settings_page.add_child(size_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	settings_page.add_child(row)
	var group := ButtonGroup.new()
	for i in range(SIZES.size()):
		var choice := button(row,SIZES[i])
		choice.toggle_mode = true
		choice.button_group = group
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.pressed.connect(func(): joystick_size_changed.emit(i))
		sizes.append(choice)
	autosave = CheckButton.new()
	autosave.text = "Autosave on sleep"
	autosave.custom_minimum_size.y = 52
	autosave.toggled.connect(func(enabled: bool): autosave_changed.emit(enabled))
	settings_page.add_child(autosave)

	audio_page = VBoxContainer.new()
	body.add_child(audio_page)
	for i in range(VOLUME_NAMES.size()):
		add_volume_row(i)

	radio_page = VBoxContainer.new()
	radio_page.add_theme_constant_override("separation",8)
	body.add_child(radio_page)
	var stations := GridContainer.new()
	stations.columns = 2
	stations.add_theme_constant_override("h_separation",8)
	stations.add_theme_constant_override("v_separation",8)
	radio_page.add_child(stations)
	var group_stations := ButtonGroup.new()
	for i in range(Radio.STATIONS.size()):
		var station_button := button(stations,Radio.STATIONS[i])
		station_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		station_button.toggle_mode = true
		station_button.button_group = group_stations
		station_button.pressed.connect(func(): station_changed.emit(i))
		station_buttons.append(station_button)
	radio_hint = Label.new()
	radio_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	radio_page.add_child(radio_hint)
	var tower_hint := Label.new()
	tower_hint.text = "Broadcast from the tower at Community Plaza."
	radio_page.add_child(tower_hint)

	credits_page = VBoxContainer.new()
	credits_page.add_theme_constant_override("separation", 8)
	body.add_child(credits_page)
	hide()

func add_volume_row(index: int):
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	audio_page.add_child(row)
	var label := Label.new()
	label.text = VOLUME_NAMES[index]
	label.custom_minimum_size.x = 145.0
	row.add_child(label)
	var slider := HSlider.new()
	slider.step = .05
	slider.max_value = 1.0
	slider.custom_minimum_size.y = 50.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.tooltip_text = VOLUME_NAMES[index] + " volume"
	row.add_child(slider)
	sliders.append(slider)
	var value := Label.new()
	value.custom_minimum_size.x = 55.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_color_override("font_color", MUTED)
	row.add_child(value)
	values.append(value)
	slider.value_changed.connect(func(level: float):
		value.text = "%d%%" % roundi(level * 100.0)
		volume_changed.emit(index, level))

func set_audio_credits(catalog: Dictionary):
	if catalog.is_empty(): return
	var credit := Label.new()
	credit.text = "Music by %s\nSound effects by %s\nwww.soundimage.org" % [catalog.artist, catalog.artist]
	credits_page.add_child(credit)
	var license_button := button(credits_page, catalog.license)
	license_button.pressed.connect(func(): OS.shell_open(catalog.license_url))
	var changes := Label.new()
	changes.text = "Audio converted to mono Ogg. Music uses shortened excerpts."
	credits_page.add_child(changes)
	if catalog.has("additional_credit"):
		var other := button(credits_page, catalog.additional_credit)
		other.pressed.connect(func(): OS.shell_open(catalog.ambience.swamp.source))

func show_page(tab: String):
	settings_page.visible = tab == "Game"
	audio_page.visible = tab == "Audio"
	radio_page.visible = tab == "Radio"
	credits_page.visible = tab == "Audio credits"
	heading.text = "Options" if tab == "Game" else tab

func open(size_index: int, enabled: bool, levels: Array[float], tab: String = "Game"):
	sizes[size_index].set_pressed_no_signal(true)
	autosave.set_pressed_no_signal(enabled)
	for i in range(sliders.size()):
		sliders[i].set_value_no_signal(levels[i])
		values[i].text = "%d%%" % roundi(levels[i] * 100.0)
	show_page(tab)
	show()
	get_viewport().gui_release_focus()

func update_radio(station: int, reception: String, track: String):
	station_buttons[station].set_pressed_no_signal(true)
	radio_hint.text = "Radio off" if station == 0 else reception
	if not track.is_empty():
		radio_hint.text += " • " + track
