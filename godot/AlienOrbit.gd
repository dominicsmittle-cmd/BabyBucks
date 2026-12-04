extends Control

signal orbit_reached
signal returned
signal aborted

enum Phase { LIFTOFF, CLOUDS, SIGNAL, ORBIT }

const LIFTOFF_TIME := 2.2
const GATES := [Vector2(-.51,.23),Vector2(.45,-.23),Vector2(-.24,-.39)]
const BEACON := Vector2(.48,-.30)
const GATE_TIME := 4.3
const LOCK_RADIUS := .18
const FONT_CREAM := Color("#e8fff4")
const Atmosphere := preload("res://OrbitPlanet.gdshader")
const Design := preload("res://CozyTheme.gd")

var phase := Phase.LIFTOFF
var elapsed := 0.0
var stage_time := 0.0
var gate := 0
var alignment := 0.0
var aim := Vector2.ZERO
var commanded_aim := Vector2.ZERO
var touch_id := -1
var mouse_steering := false
var planet: ColorRect
var overlay: Control
var heading: Label
var instruction: Label
var button: Button
var abort_button: Button
var stars := PackedVector2Array()
var cloud_seeds := PackedVector2Array()
var cloud_texture: GradientTexture2D

func build():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 110
	theme = Design.make()
	var rng := RandomNumberGenerator.new()
	rng.seed = 13559
	for i in range(134): stars.append(Vector2(rng.randf(),rng.randf()))
	for i in range(24): cloud_seeds.append(Vector2(rng.randf(),rng.randf()))
	var profile := Gradient.new()
	profile.offsets = PackedFloat32Array([0.0,.31,.68,1.0])
	profile.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.84),Color(1,1,1,.30),Color(1,1,1,0)])
	cloud_texture = GradientTexture2D.new()
	cloud_texture.gradient = profile
	cloud_texture.width = 96
	cloud_texture.height = 96
	cloud_texture.fill = GradientTexture2D.FILL_RADIAL
	cloud_texture.fill_from = Vector2(.5,.5)
	cloud_texture.fill_to = Vector2(1,.5)

	planet = ColorRect.new()
	add_child(planet)
	planet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := ShaderMaterial.new()
	surface.shader = Atmosphere
	planet.material = surface
	overlay = Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(draw_instruments)

	heading = label_at_top(24,23,63)
	instruction = label_at_top(16,62,96)
	abort_button = Button.new()
	add_child(abort_button)
	abort_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	abort_button.offset_left = -151
	abort_button.offset_right = -14
	abort_button.offset_top = 17
	abort_button.offset_bottom = 59
	abort_button.text = "Abort flight"
	abort_button.pressed.connect(func(): aborted.emit())
	button = Button.new()
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	button.offset_left = -130
	button.offset_right = 130
	button.offset_top = -74
	button.offset_bottom = -22
	button.text = "Return to town"
	button.pressed.connect(func(): returned.emit())
	hide()

func label_at_top(font_size: int, top: float, bottom: float) -> Label:
	var line := Label.new()
	add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	line.offset_left = 154
	line.offset_right = -154
	line.offset_top = top
	line.offset_bottom = bottom
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size",font_size)
	line.add_theme_color_override("font_color",FONT_CREAM)
	line.add_theme_color_override("font_shadow_color",Color("#071217"))
	line.add_theme_constant_override("shadow_offset_y",2)
	return line

func begin():
	phase = Phase.LIFTOFF
	elapsed = 0.0
	stage_time = 0.0
	gate = 0
	alignment = 0.0
	aim = Vector2.ZERO
	commanded_aim = Vector2.ZERO
	touch_id = -1
	mouse_steering = false
	show()
	refresh_view()

func target() -> Vector2:
	if phase==Phase.CLOUDS: return GATES[gate]
	return BEACON + Vector2(sin(stage_time*.8)*.09,cos(stage_time*.68)*.08)

func steer_to(point: Vector2):
	commanded_aim = ((point-sight_center())/sight_scale()).clamp(Vector2(-.97,-.97),Vector2(.97,.97))

func _gui_input(event: InputEvent):
	if phase in [Phase.LIFTOFF,Phase.ORBIT]: return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id<0:
			touch_id = event.index
			steer_to(event.position)
			accept_event()
		elif not event.pressed and touch_id==event.index:
			touch_id = -1
			accept_event()
	elif event is InputEventScreenDrag and touch_id==event.index:
		steer_to(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and touch_id<0:
		mouse_steering = event.pressed
		if mouse_steering: steer_to(event.position)
		accept_event()
	elif event is InputEventMouseMotion and mouse_steering and touch_id<0:
		steer_to(event.position)
		accept_event()

func advance(delta: float):
	if not visible or phase==Phase.ORBIT: return
	elapsed += delta
	stage_time += delta
	if phase==Phase.LIFTOFF:
		if stage_time>=LIFTOFF_TIME:
			stage_time = 0.0
			phase = Phase.CLOUDS
	else:
		var keyboard := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		commanded_aim = (commanded_aim+keyboard*1.16*delta).clamp(Vector2(-.97,-.97),Vector2(.97,.97))
		aim = aim.move_toward(commanded_aim,3.6*delta)
		var on_course := aim.distance_to(target())<=LOCK_RADIUS
		var old_alignment := alignment
		alignment = clampf(alignment+(delta if on_course else -delta*1.65),0.0,1.4)
		if phase==Phase.CLOUDS and stage_time>=GATE_TIME and alignment>=.8:
			gate += 1
			alignment = 0.0
			stage_time = 0.0
			if gate==GATES.size(): phase = Phase.SIGNAL
		elif phase==Phase.SIGNAL and old_alignment<1.4 and alignment>=1.4:
			phase = Phase.ORBIT
			orbit_reached.emit()
	refresh_view()

func sight_center() -> Vector2:
	return size * Vector2(.5,.51)

func sight_scale() -> Vector2:
	return Vector2(maxf(1.0,size.x*.38),maxf(1.0,size.y*.32))

func screen_point(at: Vector2) -> Vector2:
	return sight_center()+at*sight_scale()

func refresh_view():
	match phase:
		Phase.LIFTOFF:
			heading.text = "Liftoff"
			instruction.text = "Clearing the pod"
		Phase.CLOUDS:
			heading.text = "Cloud corridor  %d/%d" % [gate+1,GATES.size()]
			instruction.text = "Touch or drag to guide the crosshair into the ring"
			if stage_time>GATE_TIME+1.3 and alignment<.8:
				instruction.text = "Line up with the guide ring and hold steady"
		Phase.SIGNAL:
			heading.text = "Unknown signal"
			instruction.text = "Follow the beacon and hold the crosshair on it"
		Phase.ORBIT:
			heading.text = "Relay Nine • Contact established"
			instruction.text = "“Pilot Seven, I see you. Keep this frequency.”"
	button.visible = phase==Phase.ORBIT
	abort_button.visible = phase!=Phase.ORBIT
	planet.visible = phase in [Phase.SIGNAL,Phase.ORBIT]
	if planet.visible:
		var diameter := size.y*(.67 if phase==Phase.ORBIT else .92)
		planet.size = Vector2.ONE*diameter
		var center := sight_center() if phase==Phase.ORBIT else size*Vector2(.27,.77)-aim*14.0
		planet.position = center-planet.size*.5
		var surface := planet.material as ShaderMaterial
		surface.set_shader_parameter("turn",elapsed*.032)
	queue_redraw()
	overlay.queue_redraw()

func _draw():
	var high := phase in [Phase.SIGNAL,Phase.ORBIT]
	var climb := clampf(elapsed/(LIFTOFF_TIME+GATE_TIME*GATES.size()),0.0,1.0)
	var sky := Color("#3e727d").lerp(Color("#152b45"),climb)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#060f20") if high else sky)
	for i in range(stars.size()):
		var at := stars[i]*size-aim*7.0
		draw_circle(at,1.0+float(i%4)*.30,Color(.68,.91,1.0,.75 if high else climb*.38),true,-1.0,true)
	if high: return
	for i in range(cloud_seeds.size()):
		var seed := cloud_seeds[i]
		var drift := fposmod(elapsed*.21+seed.y,1.0)
		var lane := (seed.x-.5)*2.0
		var x := size.x*.5+lane*size.x*(.25+drift*.43)-aim.x*35
		var y := size.y*(.37+drift*.66)-aim.y*25
		var extent := Vector2(2.8,1.25)*lerpf(17.0,size.y*.27,drift)
		var color := Color("#96bdc6").lerp(Color("#d4e5df"),drift)
		color.a = (.71-climb*.26)*sin(drift*PI)
		draw_texture_rect(cloud_texture,Rect2(Vector2(x,y)-extent*.5,extent),false,color)
		var lobe := extent*Vector2(.63,.72)
		draw_texture_rect(cloud_texture,Rect2(Vector2(x,y)+extent*Vector2(.02,-.58),lobe),false,color)

func draw_instruments():
	if phase==Phase.ORBIT: return
	var center := sight_center()
	var hud := Color("#162b37")
	var footer := size.y*.88
	var edge := PackedVector2Array([Vector2(0,footer),Vector2(size.x*.31,footer+16),
		Vector2(size.x*.69,footer+16),Vector2(size.x,footer),size,Vector2(0,size.y)])
	overlay.draw_colored_polygon(edge,hud)
	overlay.draw_line(Vector2(0,footer),Vector2(size.x*.31,footer+16),Color("#58908e"),2.0,true)
	overlay.draw_line(Vector2(size.x*.69,footer+16),Vector2(size.x,footer),Color("#58908e"),2.0,true)
	if phase==Phase.LIFTOFF: return

	var marker := screen_point(target())
	var aligned := aim.distance_to(target())<=LOCK_RADIUS
	var tint := Color("#b5ffb9") if aligned else Color("#ffdb9c")
	var radius := LOCK_RADIUS*sight_scale()
	var ring := PackedVector2Array()
	for i in range(49):
		var angle := float(i)*TAU/48.0
		ring.append(marker+Vector2(cos(angle),sin(angle))*radius)
	overlay.draw_polyline(ring,Color("#102333"),7.0,true)
	overlay.draw_polyline(ring,tint,3.0,true)
	overlay.draw_circle(marker,3.0,tint,true,-1.0,true)
	var reticle := screen_point(aim)
	overlay.draw_circle(reticle,12.0,Color("#102333"),false,5.0,true)
	overlay.draw_circle(reticle,12.0,FONT_CREAM,false,2.0,true)
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		for side in [-1.0,1.0]:
			overlay.draw_line(reticle+axis*side*5,reticle+axis*side*21,FONT_CREAM,2.0,true)
	overlay.draw_line(center+Vector2(-55,footer-center.y+35),center+Vector2(55,footer-center.y+35),Color("#446672"),4.0,true)
	var fill := alignment/1.4 if phase==Phase.SIGNAL else minf(alignment/.8,stage_time/GATE_TIME)
	overlay.draw_line(Vector2(center.x-55,footer+35),Vector2(center.x-55+minf(fill,1.0)*110,footer+35),tint,4.0,true)
