extends RefCounted

const TRANSFER := 2.25
const END := 3.75

var world: Node3D
var veil: ColorRect
var caption: Label
var elapsed := -1.0
var transferred := false
var captor: Node3D
var escort_direction := Vector3.ZERO
var camera_start := Vector3.ZERO
var starting_size := 17.0

func setup(game: Node3D, root: Control):
	world = game
	veil = ColorRect.new()
	root.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.z_index = 115
	for edge in [Control.PRESET_TOP_WIDE,Control.PRESET_BOTTOM_WIDE]:
		var bar := ColorRect.new()
		veil.add_child(bar)
		bar.set_anchors_and_offsets_preset(edge)
		bar.offset_top = 0.0 if edge==Control.PRESET_TOP_WIDE else -62.0
		bar.offset_bottom = 42.0 if edge==Control.PRESET_TOP_WIDE else 0.0
		bar.color = Color("#10151b")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption = Label.new()
	veil.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -62.0
	caption.offset_bottom = 0.0
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",22)
	caption.add_theme_color_override("font_color",Color("#ffe9cb"))
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.hide()

func active() -> bool:
	return elapsed>=0.0

func begin(agent: Node3D):
	captor = agent
	elapsed = 0.0
	transferred = false
	var away: Vector3 = world.alien.position-captor.global_position
	away.y = 0.0
	escort_direction = away.normalized() if away.length_squared()>.01 else Vector3.FORWARD
	camera_start = world.view_camera.position
	starting_size = world.view_camera.size
	veil.color = Color(0,0,0,0)
	caption.text = "Task force • Stay where you are"
	veil.show()

func advance(delta: float):
	if not active(): return
	var before := elapsed
	elapsed += delta
	if elapsed<TRANSFER:
		var camera_progress := smoothstep(0.0,.8,elapsed)
		var step := escort_direction*maxf(0.0,elapsed-maxf(before,.55))*.94
		var at: Vector3 = world.alien.position
		if world.active_business==world.AREA_51:
			var offset: Vector3 = world.business_rooms[world.AREA_51].position
			at = offset+world.area51.clear_room_step(at-offset,at+step-offset)
		else:
			at = world.solid_walk(at,step)
			at.y = world.ground_height(at)
		world.alien.position = at
		var gap: Vector3 = captor.global_position-at
		world.alien.rotation.y = atan2(gap.x,gap.z) if elapsed<.55 else atan2(escort_direction.x,escort_direction.z)
		world.animate_walking_pose(world.alien,sin(elapsed*14.0)*.44 if elapsed>.55 else 0.0)
		var following := -gap.limit_length(maxf(0.0,delta)*.6)
		following.y = 0.0
		if world.active_business==world.AREA_51:
			captor.position = world.area51.clear_room_step(captor.position,captor.position+following)
		else:
			captor.position = world.solid_walk(captor.position,following)
			captor.position.y = world.ground_height(captor.position)
		captor.rotation.y = atan2(-gap.x,-gap.z)
		world.animate_walking_pose(captor,sin(elapsed*14.0+.6)*.38 if elapsed>.55 else 0.0)
		var focus := (at+captor.global_position)*.5+Vector3.UP*.82
		world.view_camera.position = camera_start.lerp(focus+Vector3(3.0,4.5,7.2),camera_progress)
		world.view_camera.look_at(focus)
		world.view_camera.size = lerpf(starting_size,5.6,camera_progress)
		caption.text = "Task force • Taking you into custody" if elapsed>.76 else "Task force • Stay where you are"
		veil.color.a = smoothstep(1.30,TRANSFER-.10,elapsed)
		return
	if not transferred:
		transferred = true
		world.area51.begin_detention()
		captor = null
	caption.text = "Area 51 • Intake"
	veil.color.a = 1.0-smoothstep(TRANSFER+.24,END-.08,elapsed)
	if elapsed>=END:
		reset()
		world.stick_base.show()
		world.area51.update_custody_actions()

func reset():
	elapsed = -1.0
	transferred = false
	captor = null
	veil.hide()
