extends RefCounted

const ORIGIN := Vector3(0,0,-275)
const BUNK := Vector3(-2.64,0,1.65)
const BUNK_PILLOW := Vector3(-3.74,.51,.92)
const BUNK_SPACING := 3.23
const NOTICE_BOARD := Vector3(-2.10,0,-2.79)
const NOTICES := ["Kitchen notice • Tuesday's soup is now Friday's stew.",
	"Lost property • One left shoe and a very suspicious watch.",
	"Dex's note • The cups are identical. Watch the path, not the paint."]
const ShellGame := preload("res://JailShellGame.gd")
const ENTRY := Vector3(0,0,2.25)
const TABLE_SEAT := Vector3(1.9,0,-.7)
const REAR_GATE := Vector3(3.35,0,-3.8)
const GUIDE_ROUTE := [Vector3(3.35,0,-.7),Vector3(3.35,0,-2.9)]
const BOUNDS := Rect2(-4.55,-3.48,9.1,7.15)
const FURNITURE := [Rect2(-4.6,-2.94,1.7,2.8),Rect2(-4.6,.28,1.7,2.8),
	Rect2(-4.68,2.96,1.84,.68),Rect2(-.95,-1.4,2.0,1.65)]
const CELL_NAMES := ["Milo","Rudy","Dex","Ollie"]
const OUTFITS := [Color("#b97546"),Color("#aa8651"),Color("#779283"),Color("#8a779a")]
const MAX_LOSSES := 2

var world: Node3D
var room: Node3D
var cellmate: Node3D
var nameplate: Label3D
var gate: Node3D
var exit_sign: Label3D
var action: Button
var wait_button: Button
var read_button: Button
var shell_game: ShellGame
var room_environment := Environment.new()
var guide_step := 0
var notice_index := 0

func setup(game: Node3D, root: Control):
	world = game
	build_cell()
	room_environment.background_mode = Environment.BG_COLOR
	room_environment.background_color = Color("#29373e")
	room_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	room_environment.ambient_light_color = Color("#e2e7e3")
	room_environment.ambient_light_energy = .65
	action = action_button(root,"Play cup and ball")
	action.pressed.connect(open_challenge)
	wait_button = action_button(root,"Sleep until 6 AM")
	wait_button.pressed.connect(func():
		if world.jailed and wait_button.visible: world.rest_in_jail())
	read_button = action_button(root,"Read jail notice")
	read_button.pressed.connect(read_notice)
	shell_game = ShellGame.new()
	root.add_child(shell_game)
	shell_game.build()
	shell_game.closed.connect(close_challenge)
	shell_game.finished.connect(challenge_finished)
	hide_room()

func build_cell():
	room = Node3D.new()
	world.add_child(room)
	room.position = ORIGIN
	var concrete := Color("#637581")
	var iron := Color("#293a48")
	var trim := Color("#a1afb4")
	world.room_piece(room,Vector3(0,-.26,0),Vector3(10.3,.52,8.3),iron)
	for x in range(-2,3):
		for z in range(-2,2):
			var tile_tint := Color("#aeb7bc") if (x+z)%2==0 else Color("#a1abb0")
			world.room_piece(room,Vector3(x*2.0,.015,z*2.0+1.0),Vector3(1.98,.03,1.98),tile_tint)
	world.room_piece(room,Vector3(-1.35,1.1,-3.95),Vector3(7.3,2.2,.2),concrete)
	world.room_piece(room,Vector3(4.65,1.1,-3.95),Vector3(.7,2.2,.2),concrete)
	world.room_piece(room,Vector3(-4.9,1.1,0),Vector3(.22,2.2,8.0),concrete)
	world.room_piece(room,Vector3(4.9,.24,0),Vector3(.22,.48,8.0),concrete)
	world.room_piece(room,Vector3(0,.24,3.95),Vector3(10.0,.48,.22),concrete)
	world.room_piece(room,Vector3(-1.34,.55,-3.82),Vector3(7.2,.13,.03),trim)
	world.room_piece(room,Vector3(-1.35,1.58,-3.83),Vector3(2.2,.68,.08),iron)
	for x in [-2.2,-1.77,-1.34,-.91,-.48]:
		world.room_piece(room,Vector3(x,1.58,-3.76),Vector3(.055,.64,.05),trim)
	for offset in [0.0,-BUNK_SPACING]:
		var z := BUNK_PILLOW.z+.76+float(offset)
		world.room_piece(room,Vector3(-3.74,.19,z),Vector3(1.36,.38,2.38),iron)
		world.room_piece(room,Vector3(-3.74,.41,z),Vector3(1.30,.13,2.30),Color("#d2d7d4"))
		world.room_piece(room,BUNK_PILLOW+Vector3(0,0,offset),Vector3(.95,.12,.49),Color("#e8e3da"))
		world.room_piece(room,Vector3(-3.74,.51,z+.24),Vector3(1.31,.10,1.38),Color("#637e94"))
	world.room_piece(room,Vector3(0,.36,-.58),Vector3(1.65,.72,1.28),iron)
	world.room_piece(room,Vector3(0,.76,-.58),Vector3(1.86,.14,1.42),Color("#746855"))
	world.room_piece(room,Vector3(0,.84,-.58),Vector3(.73,.025,.73),Color("#d6c39e"))
	for x in [-.23,0.0,.23]:
		var cup := CylinderMesh.new()
		cup.top_radius = .073
		cup.bottom_radius = .108
		cup.height = .19
		cup.radial_segments = 12
		world.mesh_at(cup,Vector3(x,.95,-.58),Color("#a75142"),room)
	world.room_piece(room,Vector3(-2.1,1.23,-3.80),Vector3(1.35,.88,.08),Color("#9a7250"))
	for x in [-2.48,-2.12,-1.77]:
		world.room_piece(room,Vector3(x,1.28,-3.74),Vector3(.23,.38,.026),Color("#fff0d5"))
	for x in [-4.55,-3.05]:
		world.room_piece(room,Vector3(x,.19,3.3),Vector3(.18,.38,.6),iron)
	world.room_piece(room,Vector3(-3.80,.41,3.3),Vector3(1.75,.12,.66),Color("#98755a"))
	world.room_piece(room,Vector3(5.55,-.09,-.88),Vector3(1.2,.18,4.70),Color("#829297"))
	for z in [-3.12,-2.65,-2.18,-1.71,-1.24,-.77,-.30,.17,.64,1.11]:
		world.room_piece(room,Vector3(4.91,1.12,z),Vector3(.075,2.24,.075),iron)
	world.room_piece(room,Vector3(4.91,1.97,-1.0),Vector3(.11,.10,4.43),iron)
	var guard: Node3D = world.make_patrol_officer(ORIGIN+Vector3(5.58,0,-1.81))
	guard.reparent(room)
	guard.rotation.y = -1.16
	label_3d(guard,Vector3(0,2.1,0),.009).text = "Guard"
	for x in [2.35,4.37]:
		world.room_piece(room,Vector3(x,1.12,-3.9),Vector3(.13,2.24,.21),iron)
	world.room_piece(room,Vector3(3.36,2.23,-3.9),Vector3(2.15,.15,.21),iron)
	gate = Node3D.new()
	room.add_child(gate)
	gate.position = Vector3(4.29,0,-3.88)
	for x in [-1.8,-1.5,-1.2,-.9,-.6,-.3,0.0]:
		world.room_piece(gate,Vector3(x,1.03,0),Vector3(.065,2.06,.09),iron)
	for y in [.18,1.86]:
		world.room_piece(gate,Vector3(-.9,y,0),Vector3(1.88,.09,.13),iron)
	exit_sign = label_3d(room,Vector3(3.35,2.46,-3.9),.012)
	exit_sign.text = "REAR EXIT"
	var bulb := OmniLight3D.new()
	room.add_child(bulb)
	bulb.position = Vector3(0,3.25,.5)
	bulb.omni_range = 12
	bulb.light_energy = 2.5
	bulb.light_color = Color("#fff4de")

func label_3d(parent: Node3D, at: Vector3, pixel_size: float) -> Label3D:
	var label := Label3D.new()
	parent.add_child(label)
	label.position = at
	label.pixel_size = pixel_size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return label

func action_button(root: Control, caption: String) -> Button:
	var button := Button.new()
	root.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position += Vector2(-236,-98)
	button.size = Vector2(214,64)
	button.text = caption
	button.add_theme_font_size_override("font_size",19)
	return button

func show_room():
	if is_instance_valid(cellmate):
		cellmate.hide()
		cellmate.queue_free()
	cellmate = Node3D.new()
	room.add_child(cellmate)
	cellmate.position = TABLE_SEAT
	cellmate.rotation.y = -.9
	var inmate: int = world.jail_cellmate
	world.build_cozy_person(cellmate,OUTFITS[inmate],null,"inmate",inmate)
	nameplate = label_3d(cellmate,Vector3(0,1.95,0),.010)
	nameplate.text = CELL_NAMES[inmate]
	guide_step = 0
	gate.rotation.y = 0.0
	exit_sign.modulate = Color("#b7bfc4")
	notice_index = 0
	shell_game.reset_game(CELL_NAMES[inmate],world.jail_losses>=MAX_LOSSES)
	shell_game.hide()
	room.show()
	frame_camera()
	refresh_actions()

func hide_room():
	room.hide()
	action.hide()
	wait_button.hide()
	read_button.hide()
	shell_game.hide()
	if world.view_camera.environment==room_environment:
		world.view_camera.environment = null

func frame_camera():
	world.view_camera.environment = room_environment
	world.view_camera.size = 10.8
	world.view_camera.position = ORIGIN+Vector3(4.3,17,18)
	world.view_camera.look_at(ORIGIN+Vector3(.35,.35,0))

func update(delta: float):
	if shell_game.visible:
		shell_game.step(delta)
		return
	var player: Node3D = world.alien
	var p := player.position-ORIGIN
	var camera_basis: Basis = world.view_camera.global_basis
	var right := Vector3(camera_basis.x.x,0,camera_basis.x.z).normalized()
	var back := Vector3(camera_basis.z.x,0,camera_basis.z.z).normalized()
	var motion: Vector2 = (world.stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var direction := right*motion.x+back*motion.y
	var next := cell_walk(p,direction*delta*2.7)
	var stride := 0.0
	if next.distance_squared_to(p)>.000001:
		player.rotation.y = atan2(direction.x,direction.z)
		world.alien_stride += delta*9.0
		stride = sin(world.alien_stride)*.65
	player.position = ORIGIN+next
	player.get_node("LeftLeg").rotation.x = stride
	player.get_node("RightLeg").rotation.x = -stride
	world.sync_cozy_arms(player)
	if world.jail_escape_ready:
		lead_to_gate(delta)
		if guide_step==GUIDE_ROUTE.size() and next.z<REAR_GATE.z and absf(next.x-REAR_GATE.x)<.78:
			world.escape_jail()
			return
	refresh_actions()

func cell_walk(p: Vector3, step: Vector3) -> Vector3:
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		var candidate: Vector3 = p+step*axis
		var point := Vector2(candidate.x,candidate.z)
		var at_open_gate: bool = world.jail_escape_ready and guide_step==GUIDE_ROUTE.size() and absf(candidate.x-REAR_GATE.x)<.78 and candidate.z>=-4.25 and candidate.z<=BOUNDS.position.y
		if (BOUNDS.has_point(point) or at_open_gate) and not FURNITURE.any(func(fixture): return fixture.has_point(point)):
			p = candidate
	return p

func lead_to_gate(delta: float):
	if guide_step>=GUIDE_ROUTE.size(): return
	if world.walk_crate_customer(cellmate,GUIDE_ROUTE[guide_step],delta,2.6):
		guide_step += 1
		if guide_step==GUIDE_ROUTE.size():
			gate.rotation.y = -PI/2.0
			exit_sign.modulate = Color("#a9ebbd")

func refresh_actions():
	var serving: bool = world.jail_losses>=MAX_LOSSES
	var at_table: bool = world.alien.position.distance_to(ORIGIN+TABLE_SEAT)<1.84
	var at_bunk: bool = world.alien.position.distance_to(ORIGIN+BUNK)<1.30
	var at_board: bool = world.alien.position.distance_to(ORIGIN+NOTICE_BOARD)<1.35
	action.text = "Practice cup and ball" if serving else "Play cup and ball"
	action.visible = not shell_game.visible and not world.jail_escape_ready and at_table
	wait_button.visible = serving and not shell_game.visible and at_bunk
	read_button.visible = serving and not shell_game.visible and at_board
	if world.jail_escape_ready:
		world.alien_status.text = "Jail • Follow %s to the rear exit" % CELL_NAMES[world.jail_cellmate]
	elif serving:
		world.alien_status.text = "Jail • Practice, read notices, or rest at the bunk"
	else:
		world.alien_status.text = "Jail • Challenge %s (%d tries left)" % [CELL_NAMES[world.jail_cellmate],MAX_LOSSES-world.jail_losses]

func open_challenge():
	if not world.jailed or not action.visible: return
	var serving: bool = world.jail_losses>=MAX_LOSSES
	if shell_game.practice!=serving:
		shell_game.reset_game(CELL_NAMES[world.jail_cellmate],serving)
	shell_game.show()
	world.settings_panel.hide()
	world.stop_player_input()
	world.stick_base.hide()
	refresh_actions()

func close_challenge():
	shell_game.hide()
	world.stick_base.show()
	refresh_actions()

func challenge_finished(won: bool):
	if shell_game.practice:
		pass_time("You passed time at the cup table.",3.125)
		shell_game.show_result("Three correct picks!" if won else "A good warm-up. Give it another go.","Play again")
	elif won:
		world.jail_escape_ready = true
		shell_game.show_result("Three correct picks. Follow %s." % CELL_NAMES[world.jail_cellmate])
	else:
		world.jail_losses += 1
		if world.jail_losses>=MAX_LOSSES:
			shell_game.show_result("Two misses. You are staying until morning.")
		else:
			shell_game.show_result("Wrong cup. One try left.","Try again")

func read_notice():
	if not read_button.visible: return
	pass_time(NOTICES[notice_index],3.125)
	notice_index = (notice_index+1)%NOTICES.size()

func pass_time(words: String, time: float):
	world.day_time = minf(149.95,world.day_time+time)
	world.recycle_notice = words
	world.recycle_notice_time = 8.0
