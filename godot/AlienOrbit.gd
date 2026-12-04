extends Control

signal orbit_reached
signal returned

const ASCENT := 5.5
const FONT_CREAM := Color("#e8fff4")
const Atmosphere := preload("res://OrbitPlanet.gdshader")

var elapsed := 0.0
var planet: ColorRect
var text: Label
var button: Button
var stars := PackedVector2Array()
var star_sizes := PackedFloat32Array()

func build():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 110
	var rng := RandomNumberGenerator.new()
	rng.seed = 13559
	for i in range(188):
		stars.append(Vector2(rng.randf(),rng.randf()))
		star_sizes.append(rng.randf_range(.4,1.4) if i%5!=0 else rng.randf_range(1.1,2.0))
	planet = ColorRect.new()
	add_child(planet)
	planet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := ShaderMaterial.new()
	surface.shader = Atmosphere
	planet.material = surface
	text = Label.new()
	add_child(text)
	text.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	text.offset_left = -330
	text.offset_top = 28
	text.offset_right = 330
	text.offset_bottom = 93
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size",26)
	text.add_theme_color_override("font_color",FONT_CREAM)
	text.add_theme_color_override("font_shadow_color",Color("#071217"))
	text.add_theme_constant_override("shadow_offset_y",2)
	button = Button.new()
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	button.offset_left = -145
	button.offset_right = 145
	button.offset_top = -85
	button.offset_bottom = -32
	button.text = "Return to town"
	button.pressed.connect(func(): returned.emit())
	hide()

func begin():
	elapsed = 0.0
	show()
	refresh_view()

func advance(delta: float):
	if not visible: return
	var before := elapsed
	elapsed = minf(ASCENT,elapsed+delta)
	refresh_view()
	if before<ASCENT and elapsed>=ASCENT: orbit_reached.emit()

func refresh_view():
	var climb := smoothstep(0.7,ASCENT,elapsed)
	var diameter := lerpf(size.y*1.65,size.y*.64,climb)
	planet.size = Vector2.ONE*diameter
	planet.position = Vector2(size.x*.5-diameter*.5,size.y*lerpf(.98,.51,climb)-diameter*.5)
	var surface := planet.material as ShaderMaterial
	surface.set_shader_parameter("turn",climb*.28)
	text.text = "Liftoff" if elapsed<2.35 else ("Clearing the atmosphere" if elapsed<ASCENT else "Orbit achieved\nFlight computer online")
	button.visible = elapsed>=ASCENT
	queue_redraw()

func _draw():
	var climb := smoothstep(0.0,ASCENT,elapsed)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#243d51").lerp(Color("#060e1d"),climb))
	for i in range(stars.size()):
		var at := Vector2(stars[i].x,fposmod(stars[i].y-climb*.2,1.0))*size
		draw_circle(at,star_sizes[i],Color(.68,.91,1.0,clampf(climb*1.5-float(i%11)*.045,0.0,.95)),true,-1.0,true)
