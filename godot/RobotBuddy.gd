extends RefCounted

const ThemeArt := preload("res://CozyTheme.gd")
const QUEST_WIDTH := 352.0
const NOTIFICATION_MAX_WIDTH := 322.0
const HUD_MARGIN := 18.0
const HUD_GAP := 12.0
const CARD_TOP := 72.0
const WAYPOINT_GAP := 6.0

class Face extends Control:
	var on_dark := false

	func _draw():
		var pos := size*.5-Vector2(12,11)
		var tint := Color("#d8eee1") if on_dark else Color("#47483f")
		var eyes := Color("#24745f") if on_dark else Color("#a8e4bf")
		draw_rect(Rect2(pos+Vector2(0,4),Vector2(24,16)),tint)
		draw_line(pos+Vector2(12,4),pos+Vector2(12,0),tint,2)
		draw_circle(pos+Vector2(12,0),2.1,Color("#5b9587"))
		draw_circle(pos+Vector2(7,11),2.2,eyes)
		draw_circle(pos+Vector2(17,11),2.2,eyes)

var world: Node3D
var toggle_button: Button
var notifications: VBoxContainer
var speech_card: PanelContainer
var card: PanelContainer
var route_card: PanelContainer
var heading: Label
var hint: Label
var quest_title: Label
var objective: Label
var route_text: Label
var map_button: Button
var waypoint_button: Button
var quests_button: Button
var firmware_button: Button
var photo_button: Button
var expanded := false
var police := ""
var containment := ""
var route := ""
var spoken := ""
var speaker := ""
var speech_time := 0.0
var recent_event := ""
var event_time := 0.0
var observed_notice := ""
var observed_time := 0.0
var last_message := ""
var last_speaker := ""

func setup(game: Node3D, root: Control):
	world = game
	toggle_button = Button.new()
	root.add_child(toggle_button)
	toggle_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toggle_button.offset_left = -30
	toggle_button.offset_right = 30
	toggle_button.offset_top = 16
	toggle_button.offset_bottom = 64
	toggle_button.tooltip_text = "Ask your robot"
	toggle_button.theme = ThemeArt.make()
	toggle_button.pressed.connect(toggle)
	var icon := Face.new()
	toggle_button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE

	notifications = add_card_column(root,Control.PRESET_TOP_RIGHT)
	notifications.offset_right = -HUD_MARGIN
	root.resized.connect(layout_notifications)
	layout_notifications()

	speech_card = make_card(notifications,Color("#fff5df"),Color("#7bb9a7"))
	var speech := make_stack(speech_card)
	heading = add_line(speech,14,Color("#315d51"))
	hint = add_line(speech,18,Color("#293d36"))

	var quest_column := add_card_column(root,Control.PRESET_CENTER_TOP)
	quest_column.custom_minimum_size.x = QUEST_WIDTH
	quest_column.offset_left = -QUEST_WIDTH*.5
	quest_column.offset_right = QUEST_WIDTH*.5
	card = make_card(quest_column,Color("#f8eed7"),Color("#75b6a7"))
	var quest := make_stack(card)
	quest_title = add_line(quest,15,Color("#386356"))
	objective = add_line(quest,19,Color("#263b32"))
	var controls := HBoxContainer.new()
	quest.add_child(controls)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_button = add_button(controls,"Map",map_next)
	waypoint_button = add_button(controls,"Waypoint",restore_waypoint)
	photo_button = add_button(controls,"Photo",func(): world.town_activities.show_hunt())
	quests_button = add_button(controls,"Quests",func(): world.technology.show_quest_routes())
	firmware_button = add_button(controls,"Firmware",func(): world.technology.show_firmware())
	var neighborhood := HBoxContainer.new()
	quest.add_child(neighborhood)
	add_button(neighborhood,"Town reputation",show_reputation)
	add_button(neighborhood,"Chapter",func(): world.adventure.chapters.show())


	var route_column := add_card_column(root,Control.PRESET_TOP_LEFT)
	var hud: Control = world.town_hud
	var layout_route := func():
		route_column.position = Vector2(hud.position.x,hud.position.y+hud.size.y+WAYPOINT_GAP)
		route_column.size.x = hud.size.x
	hud.item_rect_changed.connect(layout_route)
	layout_route.call()
	route_card = make_card(route_column,Color("#e4f1df"),Color("#7bb9a7"))
	route_text = add_line(route_card,16,Color("#31594b"))
	toggle_button.hide()
	hide_cards()

func add_card_column(root: Control, preset: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	root.add_child(column)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.theme = ThemeArt.make()
	column.set_anchors_and_offsets_preset(preset)
	column.offset_top = CARD_TOP
	column.offset_bottom = CARD_TOP
	column.add_theme_constant_override("separation",6)
	return column

func layout_notifications():
	var right_space := (notifications.get_parent_area_size().x-QUEST_WIDTH)*.5-HUD_MARGIN-HUD_GAP
	var width := clampf(right_space,192.0,NOTIFICATION_MAX_WIDTH)
	notifications.custom_minimum_size.x = width
	notifications.offset_left = -HUD_MARGIN-width

func make_card(column: VBoxContainer, fill: Color, border: Color) -> PanelContainer:
	var message := PanelContainer.new()
	column.add_child(message)
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.add_theme_stylebox_override("panel",ThemeArt.surface(fill,border,13,10))
	return message

func make_stack(parent: PanelContainer) -> VBoxContainer:
	var stack := VBoxContainer.new()
	parent.add_child(stack)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation",4)
	return stack

func add_line(parent: Control, font_size: int, tint: Color) -> Label:
	var line := Label.new()
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("font_size",font_size)
	line.add_theme_color_override("font_color",tint)
	parent.add_child(line)
	return line

func add_button(controls: HBoxContainer, words: String, callback: Callable) -> Button:
	var button := Button.new()
	controls.add_child(button)
	button.text = words
	button.custom_minimum_size.y = 42
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	return button

func toggle():
	expanded = not expanded
	sync_view()

func remind(words: String, source: String = "Robot"):
	spoken = words
	speaker = source
	last_message = words
	last_speaker = source
	var reading_time := clampf(3.0+words.length()*.058,5.0,14.0)
	speech_time = reading_time*message_duration_scale()
	sync_view()

func set_route(words: String):
	if route==words: return
	route = words
	route_text.text = words
	sync_view()

func message_duration_scale() -> float:
	return 1.5 if world.neith.firmware>=world.neith.SIGNAL_BUFFER else 1.0

func hide_cards():
	speech_card.hide()
	card.hide()
	route_card.hide()
	route_text.hide()

func clear():
	expanded = false
	speech_time = 0.0
	hide_cards()

func replay():
	if last_message.is_empty() or world.neith.firmware<world.neith.SIGNAL_BUFFER: return
	if not world.technology.field_safe(): return
	world.technology.close_panel()
	remind(last_message,last_speaker)

func reset():
	clear()
	route = ""
	route_text.text = ""
	last_message = ""
	last_speaker = ""
	police = ""
	containment = ""
	recent_event = ""
	event_time = 0.0
	observed_notice = ""
	observed_time = 0.0

func tick(delta: float):
	speech_time = maxf(0.0,speech_time-delta)
	event_time = maxf(0.0,event_time-delta)
	var remaining: float = world.recycle_notice_time
	var message: String = world.recycle_notice
	if remaining>0.0 and (message!=observed_notice or remaining>observed_time+.08):
		recent_event = message
		event_time = clampf(remaining,2.4,8.0)*message_duration_scale()
		if speech_time<=0.0:
			last_message = message
			last_speaker = "Robot"
	observed_notice = message
	observed_time = remaining
	sync_view()

func sync_view():
	var ui = world.technology
	if not is_instance_valid(ui.panel): return
	var gameplay: bool = (
		world.escape_pod.crash_time<0.0 and world.town_hud.visible
		and not ui.panel.visible and not world.shop_life.panel.visible and not world.house_co_owner.panel.visible
		and not world.wall_map_open and not world.sleeping_transition and not world.home_computer_open
		and not world.load_menu.visible and not world.options_menu.visible and not world.appearance_menu.visible
		and not world.settings_panel.visible and not world.area51.cutscene.active()
	)
	var safe: bool = gameplay and world.alien.visible and ui.field_safe()
	var danger := police if not police.is_empty() else containment
	var words := ""
	var source := "Robot"
	if not danger.is_empty():
		words = danger
	elif speech_time>0.0:
		words = spoken
		source = speaker
	elif event_time>0.0:
		words = recent_event

	speech_card.visible = gameplay and not words.is_empty()
	if speech_card.visible:
		heading.text = source
		hint.text = words
	toggle_button.visible = safe or speech_card.visible
	toggle_button.disabled = not safe

	card.visible = expanded and safe
	if card.visible:
		var current: int = ui.goals.current_objective()
		var step: Dictionary = ui.goals.objective_details(current)
		quest_title.text = ui.goals.quest_name(current) if current>=0 else "Current quest"
		objective.text = step.get("label","")
		var needs_waypoint: bool = step.has("at") and world.adventure.casebook.waypoint_target!=step.at
		photo_button.visible = current==ui.goals.PHOTO_HUNT
		waypoint_button.visible = needs_waypoint
		map_button.visible = step.has("at") and not needs_waypoint and world.active_business<0
		quests_button.visible = current>=0

	route_card.visible = safe and danger.is_empty() and not route.is_empty()
	route_text.visible = route_card.visible

func restore_waypoint():
	if not world.technology.field_safe(): return
	var goals = world.technology.goals
	if goals.track_quest(goals.current_objective()):
		remind("Waypoint restored.")

func map_next():
	var goals = world.technology.goals
	goals.map_objective(goals.current_objective())
	clear()

func show_reputation():
	var ui = world.technology
	var life = world.resident_life
	var area: int = life.Reputation.area_at(world.alien.position)
	var title: String = life.Reputation.area_name(area)
	var score: int = life.reputation()
	var pending: int = life.neighborhood_reputation.awaiting(area)
	var standing := "Trusted neighbor" if score>=6 else ("Familiar face" if score>=2 else "New here")
	var words := "Wave to say hello. When a neighbor stops, tap Talk. Try helping Ellis or recycling once a day. Word spreads overnight."
	if pending>0: words += "\nWord about your help is spreading (+%d tomorrow)." % pending
	ui.open_panel("Neighborhood reputation","%s • %s • %d / %d" % [title,standing,score,life.MAX_REPUTATION],words,true)
	ui.add_choice("Close",ui.close_panel)
