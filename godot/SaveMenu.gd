extends "res://MenuCard.gd"

signal load_requested(progress: Dictionary)
signal save_requested(slot: int)
signal new_game_requested

const Slots := preload("res://SaveSlots.gd")
const ARCHIVE_PAGE_SIZE := 5

var entries: VBoxContainer
var list_view: Control
var confirm_view: VBoxContainer
var message: Label
var confirm_action: Button
var archive_button: Button
var previous_button: Button
var next_button: Button
var new_button: Button
var feedback: Label
var data: Dictionary
var writing := false
var archived := false
var archive_page := 0
var pending_slot := -1

func build():
	var body := build_card("Load game",Vector2(570,0))
	list_view = VBoxContainer.new()
	list_view.add_theme_constant_override("separation",8)
	body.add_child(list_view)
	feedback = Label.new()
	feedback.add_theme_color_override("font_color",MUTED)
	feedback.hide()
	list_view.add_child(feedback)
	entries = VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("separation",5)
	list_view.add_child(entries)
	var actions := HBoxContainer.new()
	list_view.add_child(actions)
	new_button = button(actions,"New game")
	new_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_button.pressed.connect(show_new_game)
	archive_button = button(actions,"Older saves")
	archive_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	archive_button.pressed.connect(func():
		archived = not archived
		show_archive_page(0))
	previous_button = button(actions,"Previous")
	previous_button.pressed.connect(func(): show_archive_page(archive_page-1))
	next_button = button(actions,"Next")
	next_button.pressed.connect(func(): show_archive_page(archive_page+1))

	confirm_view = VBoxContainer.new()
	confirm_view.add_theme_constant_override("separation",15)
	body.add_child(confirm_view)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.y = 85
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	confirm_view.add_child(message)
	var confirm_buttons := HBoxContainer.new()
	confirm_buttons.add_theme_constant_override("separation",10)
	confirm_view.add_child(confirm_buttons)
	var back := button(confirm_buttons,"Back to saves")
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(show_list)
	confirm_action = button(confirm_buttons,"Confirm")
	confirm_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_action.pressed.connect(confirm)
	confirm_view.hide()
	hide()

func open_saves(saved: Dictionary, save_mode: bool):
	data = saved
	writing = save_mode
	archived = false
	archive_page = 0
	feedback.hide()
	populate()
	show_list()
	show()
	get_viewport().gui_release_focus()

func populate():
	for child in entries.get_children():
		entries.remove_child(child)
		child.queue_free()
	var list: Array = data.archive if archived else data.slots
	var start := archive_page*ARCHIVE_PAGE_SIZE if archived else 0
	var finish := mini(start+ARCHIVE_PAGE_SIZE,list.size()) if archived else list.size()
	for index in range(start,finish):
		var entry: Dictionary = list[index]
		var row := Button.new()
		row.custom_minimum_size.y = 55
		row.disabled = (not writing and entry.is_empty()) or (writing and index==Slots.AUTOSAVE)
		row.pressed.connect(select.bind(index,entry))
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
		title.text = title_for_slot(index) if not archived else str(entry.get("kind","Previous save"))
		lines.add_child(title)
		var detail := Label.new()
		detail.text = describe(entry)
		detail.add_theme_font_size_override("font_size",15)
		detail.add_theme_color_override("font_color",MUTED)
		lines.add_child(detail)
		row.tooltip_text = title.text+" • "+detail.text

func title_for_slot(index: int) -> String:
	return "1 • Autosave" if index==Slots.AUTOSAVE else "%d • Manual save" % (index+1)

func describe(entry: Dictionary) -> String:
	if entry.is_empty(): return "Empty"
	var result := "Day %d, %s" % [entry.progress.day,game_clock(float(entry.progress.get("day_time",0.0)))]
	var timestamp := str(entry.get("saved_at","")).replace("T"," ")
	return result if timestamp.is_empty() else result+"  •  "+timestamp

func select(index: int, entry: Dictionary):
	if not writing:
		if not entry.is_empty(): load_requested.emit(entry.progress)
		return
	if index==Slots.AUTOSAVE: return
	if entry.is_empty():
		save_requested.emit(index)
		return
	pending_slot = index
	message.text = "Replace the manual save in slot %d?\n%s" % [index+1,describe(entry)]
	confirm_action.text = "Replace save"
	show_confirmation("Replace save")

func show_list():
	heading.text = "Save game" if writing else ("Older saves" if archived else "Load game")
	confirm_view.hide()
	list_view.show()
	new_button.visible = not writing and not archived
	archive_button.visible = not writing and not data.archive.is_empty()
	archive_button.text = "Back to slots" if archived else "Older saves"
	previous_button.visible = archived and archive_page>0
	next_button.visible = archived and (archive_page+1)*ARCHIVE_PAGE_SIZE<data.archive.size()

func show_archive_page(page: int):
	archive_page = page
	populate()
	show_list()

func show_new_game():
	pending_slot = -1
	message.text = "Start over on Day 1? Your saved games will still be available. Any unsaved progress in this session will be lost."
	confirm_action.text = "Start new game"
	show_confirmation("New game")

func show_confirmation(title: String):
	heading.text = title
	list_view.hide()
	confirm_view.show()

func confirm():
	if pending_slot<0: new_game_requested.emit()
	else: save_requested.emit(pending_slot)

func save_failed():
	show_list()
	feedback.text = "Couldn’t write that save. Try again."
	feedback.show()

func game_clock(value: float) -> String:
	var minutes := posmod(360+int(value/150.0*1440.0),1440)
	var hour := minutes/60
	return "%d:%02d %s" % [12 if hour%12==0 else hour%12,minutes%60,"AM" if hour<12 else "PM"]
