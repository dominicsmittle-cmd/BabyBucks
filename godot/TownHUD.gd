extends PanelContainer

const DayMeter := preload("res://DayMeter.gd")

var day_heading: Label
var status: Label
var meter: DayMeter

func _ready():
	custom_minimum_size.x = 284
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
	meter = DayMeter.new()
	content.add_child(meter)

func make_label(parent: Control, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label

func show_day(day: int, phase: String, fraction: float, season: String):
	day_heading.text = "DAY %d  •  %s  •  %s" % [day,season.to_upper(),phase.to_upper()]
	meter.set_time(fraction)

func set_map_view(compact: bool):
	scale = Vector2.ONE*(.56 if compact else 1.0)
	position = Vector2(9,9) if compact else Vector2(14,14)
