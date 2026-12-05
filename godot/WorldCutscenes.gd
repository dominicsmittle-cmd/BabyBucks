extends RefCounted

const Motion := preload("res://ResidentMotion.gd")
const SHOT_SIZE := 5.8
const BLEND_TIME := .46

enum Scene { REUNION, HANDOFF, RECOVERY, EVENT }
enum Prop { COFFEE, COMPASS, REGULATOR, COMPUTER, ANTENNA, RADIATOR, STABILIZER, COUPLER }

var world: Node3D
var layer: CanvasLayer
var caption: Label
var skip: Button
var fade: ColorRect
var bars: Array[ColorRect] = []
var kind: Scene
var elapsed := -1.0
var duration := 0.0
var camera_start: Transform3D
var camera_size: float
var actor: Node3D
var actor_rotation: float
var actor_pose: int
var player_rotation: float
var prop: Node3D
var pickup_at: Vector3
var handoff_spot: Vector3
var reaction: String
var on_finish: Callable
var barked := false
var event_focus: Vector3
var event_animate: Callable
var event_close: Callable

func setup(game: Node3D, theme: Theme):
	world = game
	layer = CanvasLayer.new()
	layer.layer = 16
	world.add_child(layer)
	var overlay := Control.new()
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.theme = theme
	fade = ColorRect.new()
	overlay.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color.BLACK
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.hide()
	for top in [true,false]:
		var bar := ColorRect.new()
		overlay.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = 0.0 if top else -72.0
		bar.offset_bottom = 46.0 if top else 0.0
		bar.color = Color("#17212beb")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars.append(bar)
	caption = Label.new()
	bars[1].add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.offset_left = 22.0
	caption.offset_right = -22.0
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size",21)
	caption.add_theme_color_override("font_color",Color("#fff1d8"))
	skip = Button.new()
	overlay.add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -114.0
	skip.offset_right = -14.0
	skip.offset_top = 8.0
	skip.offset_bottom = 53.0
	skip.text = "Skip"
	skip.pressed.connect(finish)
	layer.hide()

func active() -> bool:
	return elapsed>=0.0

func reunion(nora: Node3D, finished: Callable):
	begin(Scene.REUNION,nora,3.45,"Nora: Biscuit! Come here, boy.",finished)
	reaction = "Nora: Thank you. He’s been barking at that drain all week."

func handoff(item: Prop, recipient: Node3D, line: String, approach: Vector3 = Vector3.INF):
	begin(Scene.HANDOFF,recipient,3.25 if approach.is_finite() else 2.9,"",Callable())
	handoff_spot = approach
	reaction = line
	prop = make_prop(item)
	prop.position = hand_position(world.alien,recipient.global_position)

func recovery(item: Prop, site: Vector3, part_name: String, finished: Callable):
	begin(Scene.RECOVERY,null,2.95,"",finished)
	var from: Vector3 = world.alien.global_position
	var direction := site-from
	direction.y = 0.0
	pickup_at = from+direction.limit_length(1.22)+Vector3.UP*.33
	if direction.length_squared()<.04:
		pickup_at += world.alien.global_basis.z*.62
	reaction = part_name+" recovered"
	prop = make_prop(item)
	prop.position = pickup_at

func town_event(at: Vector3, title: String, line: String, time: float, animate_stage: Callable, cleanup_stage: Callable, finished: Callable):
	begin(Scene.EVENT,null,4.1,title,finished)
	event_focus = at
	event_animate = animate_stage
	event_close = cleanup_stage
	reaction = line
	world.update_daylight(time)
	fade.modulate.a = 0.0
	fade.show()

func begin(scene: Scene, partner: Node3D, seconds: float, opening: String, finished: Callable):
	kind = scene
	actor = partner
	if actor:
		actor_rotation = actor.rotation.y
		actor_pose = actor.get_meta("resident_pose",Motion.Pose.IDLE)
	player_rotation = world.alien.rotation.y
	camera_start = world.view_camera.transform
	camera_size = world.view_camera.size
	duration = seconds
	elapsed = 0.0
	on_finish = finished
	barked = false
	caption.text = opening
	world.technology.close_panel()
	world.town_activities.hide_prompt()
	world.alien_hud.hide()
	for bar in bars: bar.modulate.a = 0.0
	layer.show()

func advance(delta: float):
	elapsed = minf(elapsed+delta,duration)
	if kind==Scene.EVENT:
		advance_event()
		return
	var player: Node3D = world.alien
	var focus: Vector3
	if kind==Scene.REUNION:
		focus = stage_reunion(delta)
	elif kind==Scene.HANDOFF:
		focus = stage_handoff(delta)
	else:
		var raised := smoothstep(.28,1.38,elapsed)
		face(player,pickup_at)
		var lifted := hand_position(player,pickup_at)+Vector3.UP*.31
		prop.position = pickup_at.lerp(lifted,raised)+Vector3.UP*sin(raised*PI)*.25
		prop.rotation.y = elapsed*2.3
		pose(player,Motion.Pose.REPAIR if elapsed<1.05 else Motion.Pose.HUDDLE)
		if elapsed>=1.2: caption.text = reaction
		focus = player.global_position.lerp(pickup_at,.52)+Vector3.UP*.87
	var blend := smoothstep(0.0,BLEND_TIME,elapsed)*(1.0-smoothstep(duration-BLEND_TIME,duration,elapsed))
	var camera: Camera3D = world.view_camera
	# Keep the gameplay camera's side of the scene so indoor walls stay out of frame.
	var view_side := camera_start.basis.z
	var shot := Transform3D(Basis.IDENTITY,focus+view_side*24.0).looking_at(focus)
	camera.transform = camera_start.interpolate_with(shot,blend)
	camera.size = lerpf(camera_size,SHOT_SIZE,blend)
	for bar in bars: bar.modulate.a = blend
	if elapsed>=duration: finish()

func advance_event():
	event_animate.call(elapsed)
	if elapsed>=1.12: caption.text = reaction
	var edge := minf(elapsed,duration-elapsed)
	var camera: Camera3D = world.view_camera
	var cut := .22
	var transfer := smoothstep(0.0,cut,edge)*(1.0-smoothstep(cut,.52,edge))
	fade.modulate.a = transfer
	for bar in bars: bar.modulate.a = smoothstep(.18,.48,edge)
	if edge>=cut:
		var side := Vector3(.33,.64,.69).normalized()
		var drift := Vector3(-.38,0,.14)*smoothstep(.45,3.6,elapsed)
		camera.transform = Transform3D(Basis.IDENTITY,event_focus+side*25.0+drift).looking_at(event_focus)
		camera.size = lerpf(7.0,5.6,smoothstep(.35,3.65,elapsed))
	else:
		camera.transform = camera_start
		camera.size = camera_size
	if elapsed>=duration: finish()

func stage_handoff(delta: float) -> Vector3:
	var player: Node3D = world.alien
	var walking := handoff_spot.is_finite() and elapsed<.9 and actor.position.distance_to(handoff_spot)>.12
	if walking:
		Motion.set_pose(actor,Motion.Pose.IDLE)
		world.walk_npc(actor,handoff_spot,delta,3.4)
	var pass_at := .9 if handoff_spot.is_finite() else .4
	var offered := smoothstep(pass_at,pass_at+.72,elapsed)
	var from := hand_position(player,actor.global_position)
	var to := hand_position(actor,player.global_position)
	prop.position = from.lerp(to,offered)+Vector3.UP*sin(offered*PI)*.12
	prop.rotation.y = actor.rotation.y
	face(player,actor.global_position)
	pose(player,Motion.Pose.WORK if elapsed<pass_at+.72 else Motion.Pose.LISTEN)
	if not walking:
		face(actor,player.global_position)
		pose(actor,Motion.Pose.WORK if elapsed<pass_at+.72 else Motion.Pose.TALK)
	if elapsed>=pass_at+.64: caption.text = reaction
	return player.global_position.lerp(actor.global_position,.5)+Vector3.UP*.98

func stage_reunion(delta: float) -> Vector3:
	var activities = world.town_activities
	var dog: Node3D = activities.dog
	var model: Node3D = activities.dog_model
	dog.show()
	var toward := actor.global_position-dog.global_position
	toward.y = 0.0
	if toward.length()>.65:
		dog.global_position = world.solid_walk(dog.global_position,toward.normalized()*minf(delta*4.3,toward.length()-.65))
		dog.position.y = world.ground_height(dog.position)
		face(dog,actor.global_position)
		model.position.y = absf(sin(elapsed*20.0))*.1
		model.rotation.z = sin(elapsed*20.0)*.09
	else:
		model.position.y = sin(smoothstep(.75,1.35,elapsed)*PI)*.29
		model.rotation.z = 0.0
	if elapsed>=.72 and not barked:
		barked = true
		activities.play_bark()
	face(actor,dog.global_position)
	face(world.alien,actor.global_position)
	pose(actor,Motion.Pose.WAVE if elapsed<.78 else Motion.Pose.TEND)
	pose(world.alien,Motion.Pose.AGREE)
	if elapsed>=1.3: caption.text = reaction
	var focus: Vector3 = actor.global_position.lerp(dog.global_position,.42).lerp(world.alien.global_position,.2)
	return focus+Vector3.UP*.86

func face(subject: Node3D, target: Vector3):
	var offset := target-subject.global_position
	if Vector2(offset.x,offset.z).length_squared()>.001:
		subject.rotation.y = atan2(offset.x,offset.z)

func pose(subject: Node3D, gesture: int):
	Motion.set_pose(subject,gesture)
	world.animate_walking_pose(subject,0.0)
	Motion.animate_mesh(subject,elapsed,1.0)

func hand_position(subject: Node3D, target: Vector3) -> Vector3:
	var offset := target-subject.global_position
	offset.y = 0.0
	return subject.global_position+offset.normalized()*.44+Vector3.UP*1.17

func make_prop(item: Prop) -> Node3D:
	var model := Node3D.new()
	world.add_child(model)
	match item:
		Prop.COFFEE:
			var cup := CylinderMesh.new()
			cup.top_radius = .135
			cup.bottom_radius = .10
			cup.height = .27
			world.mesh_at(cup,Vector3.ZERO,Color("#e8bc84"),model)
			world.room_piece(model,Vector3(0,0,0),Vector3(.216,.115,.216),Color("#9e5541"))
			cup = CylinderMesh.new()
			cup.top_radius = .143
			cup.bottom_radius = .143
			cup.height = .041
			world.mesh_at(cup,Vector3.UP*.14,Color("#fff5d8"),model)
		Prop.COMPASS:
			var case_mesh := CylinderMesh.new()
			case_mesh.top_radius = .19
			case_mesh.bottom_radius = .19
			case_mesh.height = .08
			world.mesh_at(case_mesh,Vector3.ZERO,Color("#b67b38"),model)
			var dial := CylinderMesh.new()
			dial.top_radius = .151
			dial.bottom_radius = .151
			dial.height = .022
			world.mesh_at(dial,Vector3.UP*.045,Color("#ffedb2"),model)
			world.room_piece(model,Vector3(.035,.063,0),Vector3(.18,.02,.037),Color("#bc4446"))
		Prop.REGULATOR:
			world.room_piece(model,Vector3.ZERO,Vector3(.52,.40,.34),Color("#ba744d"))
			for x in [-.27,.27]:
				world.room_piece(model,Vector3(x,.035,0),Vector3(.14,.18,.24),Color("#e4b782"))
			world.room_piece(model,Vector3(0,.075,.18),Vector3(.16,.09,.03),Color("#fdf197"))
		Prop.COMPUTER:
			world.room_piece(model,Vector3.ZERO,Vector3(.56,.37,.24),Color("#394959"))
			world.room_piece(model,Vector3(0,.02,.13),Vector3(.43,.24,.034),Color("#81e9e1"))
			for x in [-.19,.19]:
				world.room_piece(model,Vector3(x,-.15,.14),Vector3(.055,.043,.036),Color("#ffcd6c"))
		Prop.ANTENNA:
			world.room_piece(model,Vector3.ZERO,Vector3(.075,.61,.08),Color("#adc7d0"))
			for y in [-.17,0.0,.17]:
				world.room_piece(model,Vector3(0,y,0),Vector3(.46+y*.5,.053,.067),Color("#dce8ed"))
			world.ball(Vector3.UP*.32,Vector3.ONE*.10,Color("#8cf2cc"),model)
		Prop.RADIATOR:
			world.room_piece(model,Vector3.ZERO,Vector3(.68,.24,.34),Color("#456b7d"))
			for x in [-.27,-.16,-.05,.06,.17,.28]:
				world.room_piece(model,Vector3(x,0,0),Vector3(.046,.32,.42),Color("#abd1d5"))
		Prop.STABILIZER:
			var ring := TorusMesh.new()
			ring.inner_radius = .17
			ring.outer_radius = .29
			world.mesh_at(ring,Vector3.ZERO,Color("#d5a85b"),model).rotation.x = PI*.5
			world.ball(Vector3.ZERO,Vector3(.27,.27,.27),Color("#c7e6d9"),model)
		Prop.COUPLER:
			world.room_piece(model,Vector3.ZERO,Vector3(.52,.27,.28),Color("#46877e"))
			for x in [-.15,0,.15]:
				world.room_piece(model,Vector3(x,0,.19),Vector3(.075,.16,.17),Color("#c5d7af"))
	return model

func finish():
	var finished := on_finish
	reset()
	if finished.is_valid(): finished.call()

func reset():
	if not active(): return
	elapsed = -1.0
	on_finish = Callable()
	if is_instance_valid(prop):
		prop.hide()
		prop.queue_free()
	prop = null
	world.alien.rotation.y = player_rotation
	pose(world.alien,Motion.Pose.IDLE)
	if is_instance_valid(actor):
		actor.rotation.y = actor_rotation
		pose(actor,actor_pose)
	actor = null
	if kind==Scene.REUNION:
		var activities = world.town_activities
		activities.dog.hide()
		activities.dog_model.position.y = 0.0
		activities.dog_model.rotation.z = 0.0
	elif kind==Scene.EVENT:
		event_close.call()
		event_close = Callable()
		event_animate = Callable()
		fade.hide()
		world.update_daylight()
	world.view_camera.transform = camera_start
	world.view_camera.size = camera_size
	layer.hide()
	world.alien_hud.show()
	world.stop_player_input()
