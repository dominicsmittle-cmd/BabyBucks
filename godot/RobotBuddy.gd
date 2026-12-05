extends RefCounted

const ThemeArt := preload("res://CozyTheme.gd")

class Face extends Control:
	func _draw():
		var pos := size*.5-Vector2(12,11)
		var tint := Color("#47483f")
		draw_rect(Rect2(pos+Vector2(0,4),Vector2(24,16)),tint)
		draw_line(pos+Vector2(12,4),pos+Vector2(12,0),tint,2)
		draw_circle(pos+Vector2(12,0),2.1,Color("#5b9587"))
		draw_circle(pos+Vector2(7,11),2.2,Color("#a8e4bf"))
		draw_circle(pos+Vector2(17,11),2.2,Color("#a8e4bf"))

var world: Node3D
var toggle_button: Button
var card: PanelContainer
var heading: Label
var hint: Label
var objective: Label
var route_text: Label
var controls: HBoxContainer
var map_button: Button
var gear_button: Button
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

	card = PanelContainer.new()
	root.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	card.offset_left = -164
	card.offset_right = 164
	card.offset_top = 73
	card.offset_bottom = 73
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel",ThemeArt.surface(Color("#f8eed7"),Color("#75b6a7"),13,10))
	card.theme = ThemeArt.make()
	var stack := VBoxContainer.new()
	card.add_child(stack)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation",5)
	heading = add_line(stack,15,Color("#386356"))
	hint = add_line(stack,19,Color("#293d36"))
	objective = add_line(stack,19,Color("#293d36"))
	route_text = add_line(stack,18,Color("#386356"))
	controls = HBoxContainer.new()
	stack.add_child(controls)
	map_button = add_button("Map",map_next)
	gear_button = add_button("Gear",func(): world.technology.show_supplies())
	toggle_button.hide()
	card.hide()

func add_line(parent: Control, font_size: int, tint: Color) -> Label:
	var line := Label.new()
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("font_size",font_size)
	line.add_theme_color_override("font_color",tint)
	parent.add_child(line)
	return line

func add_button(words: String, callback: Callable) -> Button:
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
	speech_time = clampf(3.0+words.length()*.058,5.0,14.0)
	sync_view()

func set_route(words: String):
	if route==words: return
	route = words
	sync_view()

func clear():
	expanded = false
	speech_time = 0.0
	card.hide()

func reset():
	clear()
	route = ""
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
		event_time = clampf(remaining,2.4,8.0)
	observed_notice = message
	observed_time = remaining
	sync_view()

func sync_view():
	var ui = world.technology
	if not is_instance_valid(ui.panel): return
	var gameplay: bool = world.escape_pod.crash_time<0.0 and world.town_hud.visible 		and not ui.panel.visible and not world.shop_life.panel.visible and not world.house_co_owner.panel.visible 		and not world.wall_map_open and not world.sleeping_transition and not world.home_computer_open 		and not world.load_menu.visible and not world.options_menu.visible and not world.appearance_menu.visible 		and not world.settings_panel.visible and not world.area51.cutscene.active()
	var safe: bool = gameplay and world.alien.visible and ui.field_safe()
	var danger := police if not police.is_empty() else containment
	var words := ""
	var source := ""
	if not danger.is_empty():
		words = danger
		source = "Nearby"
	elif speech_time>0.0:
		words = spoken
		source = speaker
	elif event_time>0.0:
		words = recent_event
		source = "Update"
	toggle_button.visible = safe
	card.visible = gameplay and (not words.is_empty() or (safe and (expanded or not route.is_empty())))
	if not card.visible: return
	var step: Dictionary = ui.goals.objective_details(ui.goals.current_objective()) if expanded and safe else {}
	var note_changed := hint.text!=words or route_text.text!=route or controls.visible!=(expanded and safe)
	heading.text = source
	heading.visible = not source.is_empty()
	hint.text = words
	hint.visible = not words.is_empty()
	objective.text = step.get("label","")
	objective.visible = not step.is_empty() and route.is_empty() and words.is_empty()
	route_text.text = route
	route_text.visible = safe and danger.is_empty() and not route.is_empty()
	controls.visible = expanded and safe
	map_button.visible = step.has("at") and world.active_business<0
	if note_changed: card.reset_size()

func map_next():
	var goals = world.technology.goals
	goals.map_objective(goals.current_objective())
	clear()
