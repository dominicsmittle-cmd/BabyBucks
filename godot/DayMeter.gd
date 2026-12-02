extends Control

const TRACK_HEIGHT := 20.0
const LABEL_COLOR := Color("#d3dfd9")
var progress := 0.0
var drawn_progress := -1.0
var palette := Gradient.new()

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 44
	palette.offsets = PackedFloat32Array([0.0,.08,.22,.53,.62,.73,1.0])
	palette.colors = PackedColorArray([
		Color("#eab779"),Color("#ffdc8b"),Color("#a3cce2"),
		Color("#84adce"),Color("#ef9870"),Color("#515882"),Color("#2e365e"),
	])
	resized.connect(queue_redraw)

func set_time(day_fraction: float):
	progress = clampf(day_fraction,0.0,1.0)
	if absf(progress-drawn_progress)<.001: return
	drawn_progress = progress
	queue_redraw()

func _draw():
	var left := 14.0
	var right := size.x-14.0
	if right<=left: return
	var center_y := 15.0
	var radius := TRACK_HEIGHT*.5
	draw_circle(Vector2(left,center_y),radius+2,Color("#122027"),true,-1,true)
	draw_circle(Vector2(right,center_y),radius+2,Color("#122027"),true,-1,true)
	draw_rect(Rect2(left,center_y-radius-2,right-left,TRACK_HEIGHT+4),Color("#122027"))
	draw_circle(Vector2(left,center_y),radius,palette.sample(0),true,-1,true)
	draw_circle(Vector2(right,center_y),radius,palette.sample(1),true,-1,true)
	var segment := (right-left)/96.0
	for i in range(96):
		draw_rect(Rect2(left+i*segment,center_y-radius,segment+.4,TRACK_HEIGHT),palette.sample((i+.5)/96.0))
	var marker := Vector2(lerpf(left,right,progress),center_y)
	draw_circle(marker,9.0,Color("#13222c"),true,-1,true)
	draw_circle(marker,6.1,Color("#fff7df"),true,-1,true)
	var font := get_theme_default_font()
	for caption in [["Dawn",.0],["Daylight",.32],["Dusk",.62],["Night",1.0]]:
		var title: String = caption[0]
		var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
		var x := clampf(lerpf(left,right,caption[1])-width/2.0,2.0,size.x-width-2.0)
		draw_string(font,Vector2(x,42),title,HORIZONTAL_ALIGNMENT_LEFT,-1,13,LABEL_COLOR)
