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
var hint: Label
var objective: Label
var map_button: Button
var gear_button: Button
var expanded := false
var hint_time := 0.0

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
	card.offset_left = -148
	card.offset_right = 208
	card.offset_top = 70
	card.offset_bottom = 70
	card.add_theme_stylebox_override("panel",ThemeArt.surface(Color("#f8eed7"),Color("#75b6a7"),13,9))
	card.theme = ThemeArt.make()
	var stack := VBoxContainer.new()
	card.add_child(stack)
	hint = Label.new()
	hint.custom_minimum_size.x = 330
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size",15)
	stack.add_child(hint)
	var row := HBoxContainer.new()
	stack.add_child(row)
	objective = Label.new()
	objective.custom_minimum_size.x = 164
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	objective.add_theme_font_size_override("font_size",16)
	row.add_child(objective)
	map_button = Button.new()
	row.add_child(map_button)
	map_button.text = "Map"
	map_button.custom_minimum_size = Vector2(70,44)
	map_button.pressed.connect(map_next)
	gear_button = Button.new()
	row.add_child(gear_button)
	gear_button.text = "Gear"
	gear_button.custom_minimum_size = Vector2(70,44)
	gear_button.pressed.connect(func(): world.technology.show_supplies())
	toggle_button.hide()
	card.hide()

func toggle():
	expanded = not expanded
	sync_view()

func remind(text: String):
	hint.text = text
	hint_time = 8.0
	sync_view()
	card.reset_size()

func clear():
	expanded = false
	hint_time = 0.0
	card.hide()

func tick(delta: float):
	hint_time = maxf(0.0,hint_time-delta)
	sync_view()

func sync_view():
	var ui = world.technology
	var safe: bool = world.alien.visible and world.escape_pod.crash_time<0.0 and ui.field_safe() \
		and not ui.panel.visible and not world.shop_life.panel.visible and not world.escape_pod.storage.visible \
		and not world.house_co_owner.panel.visible
	toggle_button.visible = safe
	card.visible = safe and (expanded or hint_time>0.0)
	if not card.visible: return
	var goals = ui.goals
	var step: Dictionary = goals.objective_details(goals.current_objective())
	objective.text = step.label
	hint.visible = hint_time>0.0
	map_button.visible = step.has("at") and world.active_business<0
	gear_button.visible = world.neith.has_gear(world.neith.HOLO_VEIL) and ui.outdoor_safe()

func map_next():
	var goals = world.technology.goals
	goals.map_objective(goals.current_objective())
	clear()
