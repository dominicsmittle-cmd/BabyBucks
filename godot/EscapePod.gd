extends RefCounted

const HOLE := Vector3(-8.7,0,-16.8)
const OPENING := Vector2(1.23,.94)
const EXIT := HOLE+Vector3(.15,0,2.04)
const ORIGIN := Vector3(-110,0,325)
const CONSOLE := Vector3(0,0,-1.45)
const BED := Vector3(-1.85,0,.65)
const METAL := Color("#567264")
const DARK := Color("#273a3b")
const LIGHT := Color("#95dfc0")

var world: Node3D
var room: Node3D
var hull: Node3D
var onlooker: Node3D
var onlooker_text: Label3D
var door: Button
var station: Button
var map_button: Button
var inside := false
var crash_time := -1.0
var witness_time := -1.0

func setup(game: Node3D, root: Control):
	world = game
	build_crater()
	build_room()
	hull = Node3D.new()
	world.add_child(hull)
	world.ball(Vector3.ZERO,Vector3(2.15,2.64,1.73),METAL,hull)
	world.ball(Vector3(0,.06,.67),Vector3(1.50,1.15,.55),DARK,hull)
	world.ball(Vector3(0,.22,.93),Vector3(.91,.21,.09),LIGHT,hull)
	for x in [-1.03,1.03]:
		world.room_piece(hull,Vector3(x,-.36,0),Vector3(.28,1.20,.85),DARK)
	hull.hide()
	onlooker = Node3D.new()
	world.add_child(onlooker)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41580
	world.build_cozy_person(onlooker,Color("#8a684d"),rng)
	onlooker_text = Label3D.new()
	onlooker.add_child(onlooker_text)
	onlooker_text.text = "What made that hole?"
	onlooker_text.font_size = 35
	onlooker_text.pixel_size = .011
	onlooker_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	onlooker_text.position = Vector3(0,2.05,0)
	onlooker.hide()
	door = make_button(root,Control.PRESET_BOTTOM_RIGHT,Vector2(-234,-110))
	door.pressed.connect(use_door)
	station = make_button(root,Control.PRESET_CENTER_BOTTOM,Vector2(-126,-73))
	station.pressed.connect(use_station)
	map_button = make_button(root,Control.PRESET_BOTTOM_RIGHT,Vector2(-234,-175))
	map_button.text = "Explore town map"
	map_button.pressed.connect(world.open_wall_map)

func make_button(root: Control, preset: int, offset: Vector2) -> Button:
	var button := Button.new()
	root.add_child(button)
	button.set_anchors_and_offsets_preset(preset)
	button.position += offset
	button.size = Vector2(234,54)
	button.hide()
	return button

func build_crater():
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(40):
		var angle := float(i)*TAU/40.0
		var next := float(i+1)*TAU/40.0
		var a := Vector3(cos(angle)*OPENING.x,-.05,sin(angle)*OPENING.y)
		var b := Vector3(cos(next)*OPENING.x,-.05,sin(next)*OPENING.y)
		for p in [a,b,Vector3(0,-.98,0)]:
			shape.set_normal(Vector3.UP)
			shape.add_vertex(p)
	var earth: MeshInstance3D = world.mesh_at(shape.commit(),HOLE,Color("#342d25"))
	earth.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	earth.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(15):
		var angle := float(i)*TAU/15.0
		var p := HOLE+Vector3(cos(angle)*(OPENING.x+.07),.014,sin(angle)*(OPENING.y+.06))
		world.ball(p,Vector3(.48+.1*sin(i),.12,.29),Color("#716046").darkened(float(i%4)*.09))
	world.register_world_solid(Rect2(Vector2(HOLE.x,HOLE.z)-OPENING*.72,OPENING*1.44),false)

func build_room():
	room = Node3D.new()
	world.add_child(room)
	room.position = ORIGIN
	var backdrop: MeshInstance3D = world.room_piece(room,Vector3(0,-.41,0),Vector3(54,.17,53),Color("#424137"))
	backdrop.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	world.room_piece(room,Vector3(0,-.16,0),Vector3(6.45,.30,5.5),DARK)
	world.room_piece(room,Vector3(0,.005,0),Vector3(5.98,.09,5.05),Color("#9bada4"))
	world.room_piece(room,Vector3(0,1.1,-2.50),Vector3(6.02,2.20,.18),METAL)
	world.room_piece(room,Vector3(-3,1.05,0),Vector3(.20,2.10,5.15),METAL.darkened(.14))
	for x in [-2.72,-1.5,1.5,2.72]:
		world.room_piece(room,Vector3(x,1.05,-2.37),Vector3(.14,2.1,.14),DARK)
	for z in [-2.15,-1.33,-.51,.31,1.13,1.95]:
		world.room_piece(room,Vector3(0,.057,z),Vector3(5.70,.015,.026),Color("#7d9b8a"))
	world.room_piece(room,Vector3(0,.58,-2.12),Vector3(2.08,1.15,.63),DARK)
	world.room_piece(room,Vector3(0,1.38,-2.19),Vector3(1.45,.52,.12),Color("#224b49"))
	for x in [-.45,-.15,.15,.45]:
		var window: MeshInstance3D = world.room_piece(room,Vector3(x,1.38,-2.104),Vector3(.16,.12+.20*absf(sin(x*4)),.03),LIGHT)
		window.material_override.emission_enabled = true
		window.material_override.emission = LIGHT
	world.room_piece(room,BED+Vector3(0,.19,0),Vector3(.96,.34,1.90),DARK)
	world.room_piece(room,BED+Vector3(0,.40,0),Vector3(.88,.18,1.78),Color("#96aaa4"))
	world.room_piece(room,BED+Vector3(0,.49,-.62),Vector3(.70,.18,.43),Color("#d6dfc9"))
	world.room_piece(room,Vector3(.1,.065,2.0),Vector3(1.57,.06,.88),METAL)
	for x in [-.53,-.27,0.0,.27,.53]:
		world.room_piece(room,Vector3(x,.104,2.0),Vector3(.11,.02,.68),Color("#a8bbab"))
	world.fishing_shop_sign(room,"EMERGENCY EXIT",Vector3(.1,.42,2.42))
	var lamp := OmniLight3D.new()
	room.add_child(lamp)
	lamp.position = Vector3(1.0,3.0,.5)
	lamp.light_color = LIGHT
	lamp.light_energy = .75
	lamp.omni_range = 9
	room.hide()

func start_crash():
	crash_time = 0.0
	world.stop_player_input()
	world.alien.hide()
	world.stick_base.hide()
	world.camera_focus = HOLE
	world.view_camera.position = HOLE+Vector3(36,90,132)
	world.view_camera.look_at(HOLE)
	hull.position = HOLE+Vector3(-4,14,-3)
	hull.rotation.z = -.5
	hull.show()
	world.alien_status.text = "Day 1 • Crash landing"

func advance_crash(delta: float):
	crash_time += delta
	var t := clampf(crash_time/1.25,0,1)
	hull.position = HOLE+Vector3(-4.0,14,-3)*(1.0-t*t)-Vector3(0,.9*clampf((crash_time-1.25)/.38,0,1),0)
	hull.rotation.z = lerpf(-.5,0,t)
	if crash_time>=1.62: hull.hide()
	if crash_time<2.2: return
	crash_time = -1.0
	witness_time = 0.0
	onlooker_text.show()
	enter()
	world.recycle_notice = "Pick up your tent and computer at House Co in Westwood Market."
	world.recycle_notice_time = 11.0

func enter():
	inside = true
	hide_actions()
	world.cancel_bus_trip()
	world.social.hide_actions()
	world.close_fishing()
	for control in [world.inside_button,world.bus_control,world.pickup_button,world.recycle_button,world.yard_buy,world.hat_buy,world.flea_button]:
		control.hide()
	room.show()
	world.alien.show()
	world.alien.rotation = Vector3.ZERO
	world.teleport_player(ORIGIN+Vector3(.25,0,.7))
	world.stick_base.show()
	update_view()

func use_door():
	if not door.visible or crash_time>=0 or world.sleeping_transition or world.technology.panel.visible: return
	if inside:
		close()
		world.teleport_player(EXIT)
		world.view_camera.size = 17.0
		world.follow_player(0.0)
	else:
		enter()

func use_station():
	if not inside or not station.visible or world.sleeping_transition: return
	if world.alien.position.distance_to(ORIGIN+CONSOLE)<1.3:
		world.technology.read_crash_recorder()
	elif world.alien.position.distance_to(ORIGIN+BED)<1.10:
		world.rest_at_home()

func hide_actions():
	door.hide()
	station.hide()
	map_button.hide()

func close():
	inside = false
	room.hide()
	hide_actions()

func reset():
	close()
	crash_time = -1.0
	witness_time = -1.0
	hull.hide()
	onlooker.hide()

func update_view():
	world.view_camera.size = 8.8
	world.view_camera.position = ORIGIN+Vector3(4,9,12)
	world.view_camera.look_at(ORIGIN+Vector3(0,.4,0))
	world.alien_status.text = "Escape pod • Buried beneath the lot"
	world.refresh_recycling_hud()

func update_room(delta: float):
	var motion: Vector2 = (world.stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var right: Vector3 = world.view_camera.global_transform.basis.x
	var forward: Vector3 = -world.view_camera.global_transform.basis.z
	right.y = 0
	forward.y = 0
	var direction := right.normalized()*motion.x-forward.normalized()*motion.y
	var local: Vector3 = world.alien.position-ORIGIN+direction*delta*world.walking_pace(2.2)
	local.x = clampf(local.x,-2.68,2.68)
	local.z = clampf(local.z,-2.14,2.26)
	world.alien.position = ORIGIN+local
	if motion.length()>.08: world.alien.rotation.y = atan2(direction.x,direction.z)
	world.alien_stride += delta*9.0*motion.length()
	world.alien.get_node("LeftLeg").rotation.x = sin(world.alien_stride)*.55*motion.length()
	world.alien.get_node("RightLeg").rotation.x = -sin(world.alien_stride)*.55*motion.length()
	world.sync_cozy_arms(world.alien)
	map_button.show()
	door.text = "Exit to the lot"
	door.show()
	var near_console := local.distance_to(CONSOLE)<1.3
	station.visible = near_console or local.distance_to(BED)<1.1
	station.text = "Read crash recorder" if near_console else "Rest until morning"
	update_view()

func update_outside(delta: float):
	var distance: float = world.alien.position.distance_to(EXIT)
	door.visible = distance<1.55 and world.technology.outdoor_safe() and not world.technology.panel.visible
	door.text = "Enter escape pod"
	if witness_time>=0.0 and world.alien.position.distance_to(HOLE)<17.0:
		if not onlooker.visible:
			onlooker.position = HOLE+Vector3(2.7,0,1.75)
			onlooker.rotation.y = -1.96
			onlooker.show()
		witness_time += delta
		if witness_time>=5.0:
			onlooker_text.hide()
			if world.walk_crate_customer(onlooker,HOLE+Vector3(3,0,14.0),delta,2.3):
				onlooker.hide()
				witness_time = -1.0
