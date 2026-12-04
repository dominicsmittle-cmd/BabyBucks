extends RefCounted

const HATCH := Vector3(-78.35,0,-107.8)
const VENT_EXIT := Vector3(-76.5,0,-111.6)
const CELL := Vector3(-2.75,0,-1.85)
const VENT := Vector3(-3.82,0,-2.85)
const CONSOLE := Vector3(2.78,0,-1.65)
const CELL_FRONT := -.75
const DIVERSION_SECONDS := 40.0
const BUZZER := Vector3(-1.35,0,-1.26)
const GUARD_POST := Vector3(-2.85,0,-.28)
const SERVICE_DESK := Vector3(2.38,0,.34)
const GUARD_ROUTE := [GUARD_POST, Vector3(-.25,0,-.22), SERVICE_DESK, Vector3(-.25,0,1.22)]
const TaskForce := preload("res://TaskForce.gd")

var world: Node3D
var hatch_button: Button
var task_force := TaskForce.new()
var guard: Node3D
var technician: Node3D
var analyst: Node3D
var guard_stop := 0
var guard_pause := 0.0
var technician_call := 0.0
var intrusion := 0.0
var detained := false
var lock_time := 0.0
var diversion_day := 0

func setup(game: Node3D, root: Control):
	world = game
	var utility := Node3D.new()
	world.add_child(utility)
	utility.position = HATCH
	world.room_piece(utility,Vector3(0,.75,-1.1),Vector3(2.6,1.50,1.7),Color("#70817a"))
	world.room_piece(utility,Vector3(0,1.54,-1.1),Vector3(2.77,.16,1.85),Color("#505e58"))
	world.room_piece(utility,Vector3(0,.69,-.22),Vector3(1.52,1.32,.14),Color("#374741"))
	world.room_piece(utility,Vector3(0,.11,.34),Vector3(1.72,.18,.86),Color("#a9a99e"))
	world.room_piece(utility,Vector3(.51,.83,-.13),Vector3(.18,.25,.065),Color("#a5bfab"))
	for i in range(4):
		world.room_piece(utility,Vector3(-.18,.94+i*.11,-.13),Vector3(.62,.037,.061),Color("#263c36"))
	world.register_world_solid(Rect2(HATCH.x-1.3,HATCH.z-1.95,2.6,1.73),true)
	hatch_button = Button.new()
	root.add_child(hatch_button)
	hatch_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hatch_button.position += Vector2(-251,-184)
	hatch_button.size = Vector2(221,56)
	hatch_button.text = "Inspect utility hatch"
	hatch_button.pressed.connect(enter_hatch)
	hatch_button.hide()
	task_force.setup(world,HATCH)
	var room: Node3D = world.business_rooms[world.AREA_51]
	guard = task_force.make_actor(room,GUARD_POST,Color("#2d3543"),3,5,"agent")
	technician = task_force.make_actor(room,Vector3(3.76,0,-1.55),Color("#829ca2"),7,8,"worker")
	analyst = task_force.make_actor(room,Vector3(3.4,0,1.91),Color("#566968"),4,19,"investigator")
	analyst.rotation.y = -PI*.5
	for member in [[guard,"Guard Vale"],[technician,"Technician Lin"],[analyst,"Analyst Reyes"]]:
		task_force.make_marker(member[0],member[1],Color("#e9e7cb")).show()

static func build_room(game: Node3D, room: Node3D):
	var wall := Color("#3d5155")
	var metal := Color("#647d7d")
	var floor_tint := Color("#829792")
	var amber := Color("#dda85f")
	game.room_piece(room,Vector3(0,-.10,0),Vector3(10,.2,8),floor_tint)
	game.room_piece(room,Vector3(0,1.3,-3.95),Vector3(10,2.6,.16),wall)
	game.room_piece(room,Vector3(-4.95,1.3,0),Vector3(.16,2.6,8),wall)
	for x in [-2.4,0.0,2.4]:
		game.room_piece(room,Vector3(x,.015,1.88),Vector3(2.0,.018,.13),amber)
	for z in [-2.65,-1.25,.15,1.55,2.95]:
		game.room_piece(room,Vector3(0,.011,z),Vector3(9.8,.018,.035),metal)
	var sign := Label3D.new()
	room.add_child(sign)
	sign.position = Vector3(0,2.32,-3.83)
	sign.text = "AREA 51  /  FIELD OFFICE"
	sign.font_size = 32
	sign.pixel_size = .014
	sign.modulate = Color("#c0e6d2")
	var light := OmniLight3D.new()
	room.add_child(light)
	light.position = Vector3(0,2.9,.3)
	light.light_color = Color("#bde9df")
	light.light_energy = .82
	light.omni_range = 8.5
	game.room_piece(room,Vector3(-2.65,.025,-2.3),Vector3(3.85,.05,3.1),Color("#627d80"))
	for x in [-4.45,-3.95,-3.45,-2.95,-2.45,-1.95,-1.45,-.95]:
		game.room_piece(room,Vector3(x,.94,CELL_FRONT),Vector3(.08,1.88,.08),metal)
	game.room_piece(room,Vector3(-2.7,1.83,CELL_FRONT),Vector3(3.66,.13,.13),metal)
	for z in [-3.55,-3.0,-2.45,-1.9,-1.35,-.8]:
		game.room_piece(room,Vector3(-.82,.94,z),Vector3(.09,1.88,.08),metal)
	game.room_piece(room,Vector3(VENT.x,.32,-3.7),Vector3(1.24,.62,.21),Color("#253640"))
	for i in range(4):
		game.room_piece(room,Vector3(VENT.x,.15+i*.12,-3.56),Vector3(.97,.038,.075),metal)
	game.room_piece(room,Vector3(2.7,.45,-2.58),Vector3(3.4,.9,.75),wall)
	for x in [1.65,2.74,3.82]:
		game.room_piece(room,Vector3(x,1.20,-2.68),Vector3(.89,.52,.11),Color("#183435"))
		game.room_piece(room,Vector3(x,1.22,-2.60),Vector3(.67,.32,.07),Color("#7bcaa9"))
		game.room_piece(room,Vector3(x,.92,-2.28),Vector3(.62,.046,.24),metal)
	game.room_piece(room,Vector3(4.2,.85,-3.4),Vector3(.62,1.7,.66),wall)
	game.room_piece(room,Vector3(4.2,1.47,-3.03),Vector3(.18,.16,.032),amber)
	game.room_piece(room,Vector3(BUZZER.x,.76,-.83),Vector3(.30,.25,.10),wall)
	game.room_piece(room,Vector3(BUZZER.x,.76,-.895),Vector3(.13,.13,.043),amber)
	game.room_piece(room,Vector3(-3.08,.87,-3.81),Vector3(.20,.14,.10),amber)
	game.room_piece(room,Vector3(3.83,.43,2.09),Vector3(1.13,.86,1.44),wall)
	game.room_piece(room,Vector3(3.83,.9,2.09),Vector3(1.22,.08,1.56),metal)
	game.room_piece(room,Vector3(3.77,.95,2.08),Vector3(.72,.043,.8),Color("#a8bbad"))
	game.room_piece(room,Vector3(0,.03,3.63),Vector3(2.16,.06,.65),Color("#aaba9d"))

func can_enter() -> bool:
	return world.disguise.outdoors() and world.disguise.playable() and world.can_control_after_recall() and not world.disguise.charging() and world.door_delay<=0.0 and world.alien.position.distance_to(HATCH)<1.8

func enter_hatch():
	if not can_enter(): return
	hatch_button.hide()
	world.enter_business_room(world.AREA_51)
	world.disguise.note("Area 51 • You found a concealed ladder under the hatch")

func local_position() -> Vector3:
	return world.alien.position-world.business_rooms[world.AREA_51].position

func room_step(from: Vector3, to: Vector3) -> Vector3:
	if detained:
		to.x = clampf(to.x,-4.48,-1.14)
		to.z = clampf(to.z,-3.42,CELL_FRONT-.22)
		return to
	if Rect2(-4.9,-4.0,4.31,3.49).has_point(Vector2(to.x,to.z)): return from
	if Rect2(.83,-3.91,3.61,1.87).has_point(Vector2(to.x,to.z)): return from
	if Rect2(3.07,1.14,1.5,1.89).has_point(Vector2(to.x,to.z)): return from
	return to

func enter_room():
	guard_stop = 0
	guard_pause = 2.4
	guard.position = GUARD_POST
	guard.rotation.y = PI
	technician.position = Vector3(3.76,0,-1.55)
	technician.rotation.y = PI
	technician_call = 0.0
	intrusion = 0.0

func room_actions(delta: float) -> Array:
	update_staff(delta)
	var local := local_position()
	if detained:
		lock_time = maxf(0.0,lock_time-delta)
		var watched := guard_watches(VENT)
		var at_vent := local.distance_to(VENT)<1.38
		var at_buzzer := local.distance_to(BUZZER)<1.24
		if lock_time>0.0:
			world.alien_status.text = "Containment • Vent cycling"
		elif watched:
			world.alien_status.text = "Containment • Guard watching"
		else:
			world.alien_status.text = "Containment • Vent clear"
		var buzzer_action := "Call the technician" if at_buzzer and technician_call<=0.0 else ""
		var vent_action := "Slip out the vent" if at_vent and lock_time<=0.0 and not watched else ""
		return [buzzer_action,"",vent_action]
	if guard_watches(local):
		intrusion += delta
		if intrusion>=1.6:
			capture()
			return ["","",""]
	else:
		intrusion = maxf(0.0,intrusion-delta*2.0)
	world.alien_status.text = "Guard spotted you • Step out of sight" if intrusion>.28 else "Area 51 • Field office"
	var at_console := local.distance_to(CONSOLE)<1.4
	return ["Read case file" if at_console else "",
		"Send false lead" if at_console and diversion_day!=world.day else "",
		"Climb to the surface"]

func guard_watches(at: Vector3) -> bool:
	var offset := at-guard.position
	if offset.length_squared()>12.25: return false
	var facing := Vector3(sin(guard.rotation.y),0,cos(guard.rotation.y))
	return offset.length_squared()<.30 or facing.dot(offset.normalized())>.42

func update_staff(delta: float):
	technician_call = maxf(0.0,technician_call-delta)
	var on_call := technician_call>0.0
	if on_call:
		step_staff(guard,SERVICE_DESK,2.5,delta)
		if guard.position.distance_to(SERVICE_DESK)<.1: guard.rotation.y = 1.4
		step_staff(technician,Vector3(2.93,0,.50),1.5,delta)
		if technician.position.z>.40: technician.rotation.y = -1.5
		return
	step_staff(technician,Vector3(3.76,0,-1.55),1.5,delta)
	guard_pause = maxf(0.0,guard_pause-delta)
	if guard_pause>0.0: return
	var post: Vector3 = GUARD_ROUTE[guard_stop]
	step_staff(guard,post,1.38,delta)
	if guard.position.distance_to(post)<.07:
		guard.rotation.y = [PI,PI*.55,PI*.5,0.0][guard_stop]
		guard_stop = (guard_stop+1)%GUARD_ROUTE.size()
		guard_pause = 2.7

func step_staff(actor: Node3D, destination: Vector3, speed: float, delta: float):
	var offset := destination-actor.position
	actor.position = actor.position.move_toward(destination,speed*delta)
	var moving := offset.length_squared()>.002
	if moving: actor.rotation.y = atan2(offset.x,offset.z)
	world.animate_walking_pose(actor,sin(world.clock*8.0)*.46 if moving else 0.0)

func room_action(index: int):
	var local := local_position()
	if detained:
		if index==0 and local.distance_to(BUZZER)<1.24 and technician_call<=0.0:
			technician_call = 9.0
			guard_pause = 0.0
			world.disguise.note("Technician Lin called Vale over. Try the vent while they're at the desk.")
		elif index==2 and local.distance_to(VENT)<1.38 and lock_time<=0.0 and not guard_watches(VENT):
			world.leave_business_room(true)
			world.disguise.note("You slipped out through the service vent • The task force is regrouping")
		return
	if index==2:
		world.leave_business_room()
		return
	if local.distance_to(CONSOLE)>=1.4: return
	if index==0:
		var attention: int = world.adventure.attention
		var assigned: Array[String] = ["No active assignment","Witness investigator","Investigator and field agent","Investigator, field agent, and signal specialist"]
		world.technology.open_panel("Area 51 case file","Analyst Reyes • Internal use",
			"Suspicion %d/3\nAssigned team: %s\n\nField orders: confirmed sightings go to the whole team. Search the last report when visual contact breaks.\n\nA false lead will redirect the team for a short while." %
			[attention,assigned[attention]])
		world.technology.add_choice("Close case file",world.technology.close_panel)
	elif index==1 and diversion_day!=world.day:
		diversion_day = world.day
		task_force.back_off(DIVERSION_SECONDS)
		world.disguise.note("False lead filed • Agents are checking a different district")

func surface_exit(vent: bool) -> Vector3:
	detained = false
	lock_time = 0.0
	technician_call = 0.0
	if vent: task_force.back_off(28.0)
	world.recall_button.show()
	return VENT_EXIT if vent else HATCH+Vector3(0,0,1.05)

func report(at: Vector3):
	task_force.report(at)

func pursuing() -> bool:
	return task_force.pursuing()

func reset():
	task_force.reset()
	detained = false
	lock_time = 0.0
	diversion_day = 0
	enter_room()
	hatch_button.hide()
	world.town_hud.show_containment("")

func capture():
	world.disguise.interrupt("Task force seized your recall signal",false)
	task_force.reset()
	world.adventure.attention = maxi(0,world.adventure.attention-1)
	world.westwood.reset_controls()
	world.stop_player_input()
	if world.active_business!=world.AREA_51: world.enter_business_room(world.AREA_51)
	else: enter_room()
	detained = true
	lock_time = 5.5+float(world.adventure.attention)
	world.teleport_player(world.business_rooms[world.AREA_51].position+CELL)
	world.stick_base.show()
	world.recall_button.hide()
	world.disguise.note("Captured • Watch the guard's patrol. You can call the technician from the cell.",8.0)

func tick(delta: float):
	hatch_button.visible = can_enter()
	if task_force.update(delta): capture()
	world.town_hud.show_containment(task_force.status)
