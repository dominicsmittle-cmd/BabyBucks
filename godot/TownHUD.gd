extends PanelContainer

const DayMeter := preload("res://DayMeter.gd")

var day_heading: Label
var status: Label
var cash: Label
var trash: Label
var notice: Label
var alert: Label
var containment: Label
var waypoint: Label
var meter: DayMeter

func _ready():
	custom_minimum_size.x = 320
	position = Vector2(14,14)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#fff0d7f5")
	surface.border_color = Color("#b48a60")
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(18)
	surface.shadow_color = Color("#39292145")
	surface.shadow_size = 6
	surface.shadow_offset = Vector2(0,3)
	surface.content_margin_left = 15
	surface.content_margin_right = 15
	surface.content_margin_top = 11
	surface.content_margin_bottom = 12
	add_theme_stylebox_override("panel",surface)

	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation",5)
	add_child(content)
	day_heading = make_label(content,14,Color("#895536"))
	status = make_label(content,21,Color("#412f27"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var stats := HBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(stats)
	cash = make_label(stats,17,Color("#285b46"))
	cash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trash = make_label(stats,16,Color("#5d5245"))
	meter = DayMeter.new()
	content.add_child(meter)
	alert = make_label(content,15,Color("#8c332c"))
	containment = make_label(content,15,Color("#8c332c"))
	notice = make_label(content,15,Color("#39675a"))
	waypoint = make_label(content,15,Color("#6f5232"))
	for line in [alert,containment,notice,waypoint]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.hide()

func make_label(parent: Control, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label

func show_day(day: int, phase: String, fraction: float):
	day_heading.text = "DAY %d  •  %s" % [day,phase.to_upper()]
	meter.set_time(fraction)

func show_resources(amount: float, collected: int, message: String):
	cash.text = "Cash  $%.2f" % amount
	trash.text = "Trash  %d/30" % collected
	notice.text = message
	notice.visible = not message.is_empty()


func show_containment(message: String):
	containment.text = message
	containment.visible = not message.is_empty()


func show_waypoint(message: String):
	waypoint.text = message
	waypoint.visible = not message.is_empty()
