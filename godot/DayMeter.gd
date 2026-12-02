extends Control

const WIDTH := 246.0
const HEIGHT := 16.0
const PERIODS := [
	[.09,Color("#e7aa64")],
	[.54,Color("#93b9d4")],
	[.625,Color("#e79b67")],
	[.75,Color("#4b5487")],
	[1.0,Color("#252d50")],
]

var progress := 0.0
var last_redrawn_progress := 0.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDTH,41)
	for item in [["6 AM",0.0],["Noon",.25],["6 PM",.50],["12 AM",.75],["6 AM",1.0]]:
		var marker := Label.new()
		marker.text = item[0]
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_theme_font_size_override("font_size",12)
		marker.add_theme_color_override("font_color",Color("#fff0dd"))
		marker.add_theme_color_override("font_outline_color",Color("#22282b"))
		marker.add_theme_constant_override("outline_size",4)
		add_child(marker)
		marker.position = Vector2(clampf(float(item[1])*WIDTH-16,0.0,WIDTH-31.0),HEIGHT+6)

func set_time(day_fraction: float):
	progress = clampf(day_fraction,0.0,1.0)
	if absf(progress-last_redrawn_progress)<.001: return
	last_redrawn_progress = progress
	queue_redraw()

func _draw():
	draw_rect(Rect2(-2,-2,WIDTH+4,HEIGHT+4),Color("#222a34"))
	var start := 0.0
	for period in PERIODS:
		var end: float = period[0]*WIDTH
		draw_rect(Rect2(start,0,end-start,HEIGHT),period[1])
		start = end
	for tick in [0.25,0.50,0.75]:
		draw_line(Vector2(WIDTH*tick,0),Vector2(WIDTH*tick,HEIGHT),Color("#22283bbf"),1.5)
	var x := clampf(progress*WIDTH,3.0,WIDTH-3.0)
	draw_rect(Rect2(x-3,-3,6,HEIGHT+6),Color("#17212b"))
	draw_rect(Rect2(x-1,-2,2,HEIGHT+4),Color("#fff0d8"))
