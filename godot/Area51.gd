extends RefCounted

const Compound := preload("res://Area51Compound.gd")
const Wing := preload("res://ContainmentWing.gd")
const WORK_ORDER := Compound.WORK_ORDER
const HATCH := Compound.HATCH
const LADDER_EXIT := Compound.LADDER_EXIT
const VENT_EXIT := Compound.VENT_EXIT
const FOG_REPORT := Vector3(130.16,0,-138.74)
const FOG_ACCOUNT := "The Men in Black made the fog to hide crash debris. It spread through the sewer into Eastbank."
const CELL := Vector3(-2.45,0,-2.12)
const BUNK := Vector3(-2.72,0,-1.86)
const BUNK_PILLOW := Vector3(-3.73,.42,-2.64)
const HOLD_DAYS := 2
const VENT := Vector3(-3.82,0,-2.85)
const CONSOLE := Vector3(2.78,0,-1.65)
const CELL_FRONT := -.75
const DIVERSION_SECONDS := 40.0
const BUZZER := Vector3(-1.35,0,-1.26)
const GUARD_POST := Vector3(-2.85,0,-.28)
const SERVICE_DESK := Vector3(2.38,0,.34)
const LOCKERS := Rect2(-2.39,.82,.78,1.77)
const ROOM_SOLIDS := [Rect2(-4.9,-4.0,4.31,3.49),Rect2(.83,-3.91,3.61,1.87),Rect2(3.07,1.14,1.5,1.89),LOCKERS]
const GUARD_ROUTE := [GUARD_POST, Vector3(-.25,0,-.22), SERVICE_DESK, Vector3(-.25,0,1.22)]
const TaskForce := preload("res://TaskForce.gd")
const CaptureCutscene := preload("res://CaptureCutscene.gd")

var world: Node3D
var hatch_button: Button
var compound := Compound.new()
var wing := Wing.new()
var fog_known := false
var emergence := 0.0
var task_force := TaskForce.new()
var cutscene := CaptureCutscene.new()
var guard: Node3D
var technician: Node3D
var analyst: Node3D
var guard_stop := 0
var guard_pause := 0.0
var technician_call := 0.0
var intrusion := 0.0
var hold_time := 0.0
var alarm_left := 0.0
var last_seen := Vector3.ZERO
var incident := false
var alarm_light: OmniLight3D
var hatch_discovered := false
var detained := false
var captured_day := 0
var intake_done := false
var diversion_day := 0

func setup(game: Node3D, root: Control):
	world = game
	hatch_button = Button.new()
	root.add_child(hatch_button)
	hatch_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hatch_button.position += Vector2(-251,-184)
	hatch_button.size = Vector2(221,56)
	hatch_button.text = "Read maintenance slip"
	hatch_button.pressed.connect(use_surface_access)
	hatch_button.hide()
	task_force.setup(world,Compound.GATE)
	compound.setup(world)
	build_fog_report()
	cutscene.setup(world,root)

func build_interior(room: Node3D):
	build_room(world,room)
	wing.setup(world,room)
	guard = task_force.make_actor(room,GUARD_POST,Color("#2d3543"),3,5,"agent")
	technician = task_force.make_actor(room,Vector3(3.76,0,-1.55),Color("#829ca2"),7,8,"worker")
	analyst = task_force.make_actor(room,Vector3(2.78,0,1.88),Color("#566968"),4,19,"investigator")
	analyst.rotation.y = -PI*.5
	alarm_light = OmniLight3D.new()
	room.add_child(alarm_light)
	alarm_light.position = Vector3(0,2.1,-3.4)
	alarm_light.light_color = Color("#ff6046")
	alarm_light.light_energy = 1.14
	alarm_light.omni_range = 7.0
	alarm_light.hide()
	for member in [[guard,"Guard Vale"],[technician,"Technician Lin"],[analyst,"Analyst Reyes"]]:
		task_force.make_marker(member[0],member[1],Color("#e9e7cb")).show()

func build_fog_report():
	world.box(FOG_REPORT+Vector3(0,.39,-.36),Vector3(.60,.78,.28),Color("#566367"))
	world.box(FOG_REPORT+Vector3(0,.72,-.20),Vector3(.40,.26,.06),Color("#b1a98b"))
	for y in [.64,.71,.78]:
		world.box(FOG_REPORT+Vector3(0,y,-.165),Vector3(.25,.024,.022),Color("#465551"))

func read_fog_account():
	fog_known = true
	var ui = world.technology
	var cases = world.adventure.casebook
	var stage: int = cases.next_station(cases.graywater_case)
	var words := FOG_ACCOUNT
	var subtitle := "Stop the fog pump"
	var porch_open: bool = world.bog_town.porch_open()
	if stage>=0:
		words += "\n\n"+cases.next_step_text(cases.graywater_case)
	elif world.bog_town.hollis_heard:
		subtitle = "Quest complete"
	elif porch_open:
		subtitle = "Talk to Hollis"
		words = "Visit the porch by the sewer during the day."
	else:
		subtitle = "Visit Hollis tomorrow"
		words = "The fog is clearing. Visit the house by the sewer in the morning."
	ui.open_panel("Operation Graywater",subtitle,words)
	if stage>=0:
		cases.add_next_step(cases.graywater_case)
		if cases.state(cases.graywater_case).evidence!=0:
			ui.add_choice("Clues found",cases.show_clues.bind(cases.graywater_case))
	elif porch_open and world.active_business<0 and not world.bog_town.hollis_heard:
		ui.add_choice("Map Hollis’s porch",world.bog_town.map_porch)
	if world.bog_town.hollis_heard:
		ui.add_choice("Read Hollis’s story",world.bog_town.show_hollis_account)
	var row = ui.add_row()
	if not world.bog_town.hollis_heard:
		ui.add_choice("Track quest",ui.goals.follow_quest.bind(ui.goals.GRAYWATER),false,row)
	ui.add_choice("Back to quests",ui.show_quests,false,row)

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
	for x in [-4.45,-3.95,-3.45,-1.55,-1.22,-.95]:
		game.room_piece(room,Vector3(x,.94,CELL_FRONT),Vector3(.08,1.88,.08),metal)
	game.room_piece(room,Vector3(-2.7,1.83,CELL_FRONT),Vector3(3.66,.13,.13),metal)
	var cell_door := Node3D.new()
	cell_door.name = "CellGate"
	room.add_child(cell_door)
	cell_door.position.z = CELL_FRONT
	for x in [-3.18,-2.90,-2.62,-2.34,-1.98]:
		game.room_piece(cell_door,Vector3(x,.94,0),Vector3(.066,1.88,.08),metal)
	for y in [.36,1.52]:
		game.room_piece(cell_door,Vector3(-2.58,y,0),Vector3(1.22,.075,.093),metal)
	Wing.build(game,room)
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
	game.room_piece(room,Vector3(-3.73,.14,-1.91),Vector3(.91,.27,1.77),metal)
	game.room_piece(room,Vector3(-3.73,.32,-1.91),Vector3(.83,.15,1.69),Color("#788e86"))
	game.room_piece(room,BUNK_PILLOW,Vector3(.76,.09,.42),Color("#d0c4a9"))
	game.room_piece(room,Vector3(3.83,.43,2.09),Vector3(1.13,.86,1.44),wall)
	game.room_piece(room,Vector3(3.83,.9,2.09),Vector3(1.22,.08,1.56),metal)
	game.room_piece(room,Vector3(3.77,.95,2.08),Vector3(.72,.043,.8),Color("#a8bbad"))
	game.room_piece(room,Vector3(0,.03,3.63),Vector3(2.16,.06,.65),Color("#aaba9d"))
	var lockers := LOCKERS.get_center()
	game.room_piece(room,Vector3(lockers.x,.93,lockers.y),Vector3(LOCKERS.size.x,1.86,LOCKERS.size.y),wall)
	for z in [1.11,1.68,2.25]:
		game.room_piece(room,Vector3(-1.986,.91,z),Vector3(.034,1.47,.51),metal)
		game.room_piece(room,Vector3(-1.955,1.02,z-.12),Vector3(.045,.17,.057),Color("#b3c5bc"))
	game.room_piece(room,Vector3(0,2.22,-3.62),Vector3(.33,.13,.14),Color("#b46a55"))

func surface_action() -> String:
	if not world.disguise.outdoors() or not world.disguise.playable() or not world.can_control_after_recall() or world.disguise.charging(): return ""
	if world.alien.position.distance_to(FOG_REPORT)<1.26:
		if fog_known: return "Read storm-line log"
		if world.adventure.chapters.can_start_graywater(): return "Inspect storm-line log"
	var porch: String = world.bog_town.porch_action()
	if not porch.is_empty(): return porch
	if world.alien.position.distance_to(WORK_ORDER)<1.24: return "Read maintenance slip"
	if hatch_discovered and world.door_delay<=0.0 and world.alien.position.distance_to(HATCH)<.93: return "Lift drain cover"
	return ""

func use_surface_access():
	var action := surface_action()
	if action.is_empty(): return
	hatch_button.hide()
	if action=="Inspect storm-line log":
		var ui = world.technology
		ui.open_panel("Storm-line log","Eastbank",
			"The log points to a storm gate that’s still powered. Opening it will send fog through the whole town until you shut off the pump.")
		ui.add_choice("Start the Graywater investigation",world.adventure.chapters.start_graywater)
		ui.add_choice("Come back later",ui.close_panel)
	elif action=="Read storm-line log":
		var ui = world.technology
		var cases = world.adventure.casebook
		ui.goals.discover(ui.goals.GRAYWATER,true)
		ui.goals.sewer_log_read = true
		if not cases.done(cases.graywater_case):
			ui.robot.remind("The fog comes from a pump. Find the tag on the west boardwalk." if cases.state(cases.graywater_case).evidence==0 else FOG_ACCOUNT)
		else:
			read_fog_account()
	elif action=="Talk to Hollis":
		world.bog_town.talk_to_hollis()
	elif action=="Read maintenance slip":
		hatch_discovered = true
		world.disguise.note("The slip marks a service hatch along the outside of the west fence, past the brush.",9.0)
	else:
		world.enter_business_room(world.AREA_51)
		world.disguise.note("Area 51 • Unauthorized access. Stay out of sight.")

func at_case_console() -> bool:
	return world.active_business==world.AREA_51 and not detained and alarm_left<=0.0 and local_position().distance_to(CONSOLE)<1.4

func local_position() -> Vector3:
	return world.alien.position-world.business_rooms[world.AREA_51].position

func room_step(from: Vector3, to: Vector3) -> Vector3:
	return wing.move(from,to) if detained else clear_room_step(from,to)

func frame_player(delta: float):
	var origin: Vector3 = world.business_rooms[world.AREA_51].position
	var local := local_position()
	var center := Vector3(clampf(local.x,0.0,20.0),0,clampf(local.z*.38,-1.0,1.1)) if detained else Vector3.ZERO
	var focus := origin+center
	world.view_camera.position = focus+Vector3(6,15,22)
	world.view_camera.look_at(focus)
	var size := 11.8 if detained and local.x>2.5 else 10.0
	world.view_camera.size = lerpf(world.view_camera.size,size,clampf(delta*8.0,0.0,1.0))

func clear_room_step(from: Vector3, to: Vector3) -> Vector3:
	for barrier: Rect2 in ROOM_SOLIDS:
		if barrier.has_point(Vector2(to.x,to.z)): return from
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
	hold_time = 0.0
	alarm_left = 0.0
	incident = false
	analyst.rotation.y = -PI*.5
	alarm_light.hide()

func room_actions(delta: float) -> Array:
	var local := local_position()
	if cutscene.active(): return ["","",""]
	if detained:
		wing.advance(delta)
		return custody_actions()
	if react_to_intruder(local,delta): return ["","",""]
	var at_console := local.distance_to(CONSOLE)<1.4 and alarm_left<=0.0
	return ["Read case file" if at_console else "",
		"Send false lead" if at_console and diversion_day!=world.day else "",
		"Climb to the surface" if local.z>2.3 and absf(local.x)<1.25 else ""]

func react_to_intruder(local: Vector3, delta: float) -> bool:
	var saw_guard := staff_sees(guard,local,4.65)
	var saw_analyst := staff_sees(analyst,local,4.35)
	var seen := saw_guard or saw_analyst
	if alarm_left<=0.0:
		update_staff(delta)
		intrusion = intrusion+delta if seen else maxf(0.0,intrusion-delta*1.7)
		world.alien_status.text = "Staff checking the entrance • Find cover" if intrusion>.29 else "Area 51 • Field office"
		if intrusion<1.35: return false
		if not incident: task_force.record_incident(2)
		incident = true
		alarm_left = 5.0
		world.disguise.interrupt("The bunker alarm interrupted recall")
		world.disguise.note("Staff spotted you • Vale is coming. Hide or get back to the ladder.",6.0)
	if seen:
		last_seen = local
		alarm_left = 5.0
	else:
		alarm_left = maxf(0.0,alarm_left-delta)
		if alarm_left<=0.0:
			intrusion = 0.0
			hold_time = 0.0
			guard_pause = 0.0
			alarm_light.hide()
			world.disguise.note("Vale lost sight of you",4.0)
			return false
	alarm_light.show()
	world.alien_status.text = "Area 51 • Intruder alarm"
	if saw_analyst:
		var facing := local-analyst.position
		analyst.rotation.y = atan2(facing.x,facing.z)
	step_staff(technician,Vector3(3.83,0,-1.91),1.6,delta)
	chase_intruder(last_seen,delta)
	var close_enough := guard.position.distance_to(local)<1.06 and not behind_lockers(guard.position,local)
	hold_time = hold_time+delta if close_enough and seen else maxf(0.0,hold_time-delta*2.0)
	if hold_time<.53: return false
	capture(guard)
	return true

func behind_lockers(from: Vector3, to: Vector3) -> bool:
	var a := Vector2(from.x,from.z)
	var b := Vector2(to.x,to.z)
	var corners := [LOCKERS.position,Vector2(LOCKERS.end.x,LOCKERS.position.y),LOCKERS.end,Vector2(LOCKERS.position.x,LOCKERS.end.y)]
	for i in range(corners.size()):
		if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%corners.size()])!=null: return true
	return false

func staff_sees(actor: Node3D, at: Vector3, radius: float) -> bool:
	var offset := at-actor.position
	if offset.length_squared()>radius*radius or behind_lockers(actor.position,at): return false
	var facing := Vector3(sin(actor.rotation.y),0,cos(actor.rotation.y))
	return offset.length_squared()<.4 or facing.dot(offset.normalized())>.38

func chase_intruder(destination: Vector3, delta: float):
	var old := guard.position
	var offset := destination-old
	var step := offset.limit_length(3.25*delta)
	var next := clear_room_step(old,old+Vector3(step.x,0,0))
	next = clear_room_step(next,next+Vector3(0,0,step.z))
	if next.distance_squared_to(old)<step.length_squared()*.09 and step.length_squared()>.00001:
		for side in [Vector3(-step.z,0,step.x),Vector3(step.z,0,-step.x)]:
			next = clear_room_step(old,old+side)
			if next!=old: break
	step_staff(guard,next,3.25,delta)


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
	if cutscene.active() or world.sleeping_transition: return
	if detained:
		use_custody_action(index)
		return
	if index==2:
		if local.z>2.3 and absf(local.x)<1.25: world.leave_business_room()
		return
	if local.distance_to(CONSOLE)>=1.4 or alarm_left>0.0: return
	if index==0:
		var attention: int = world.adventure.attention
		var assigned: Array[String] = ["No active assignment","Witness investigator","Investigator and field agent","Investigator, field agent, and signal specialist"]
		var team_size := task_force.deployment()
		var assignment: String = assigned[mini(team_size,3)]
		if team_size>3: assignment += " with backup agents"
		world.technology.open_panel("Area 51 case file","Analyst Reyes • Internal use",
			"Suspicion %d/3\nAssigned team: %s\n\nField orders: confirmed sightings go to the whole team. Search the last report when visual contact breaks.\n\nA false lead will redirect the team for a short while." %
			[attention,assignment])
		if fog_known: world.technology.add_choice("Graywater file",read_fog_account)
		var chapters = world.adventure.chapters
		if chapters.current()==chapters.Chapter.CONSPIRACY and not chapters.file_copied():
			world.technology.add_choice("Copy experiment file",chapters.copy_file)
		world.technology.add_choice("Close case file",world.technology.close_panel)
	elif index==1 and diversion_day!=world.day:
		diversion_day = world.day
		task_force.back_off(DIVERSION_SECONDS)
		world.disguise.note("False lead filed • Agents are checking a different district")

func surface_exit(vent: bool) -> Vector3:
	clear_custody()
	technician_call = 0.0
	if vent:
		task_force.back_off(28.0)
	elif incident:
		world.adventure.attention = maxi(2,world.adventure.attention)
		task_force.report(LADDER_EXIT)
		world.disguise.note("Area 51 reported the break-in • Agents are checking the compound perimeter")
	alarm_left = 0.0
	incident = false
	alarm_light.hide()
	world.recall_button.show()
	return VENT_EXIT if vent else LADDER_EXIT

func record_sighting(at: Vector3, weight: int):
	task_force.record_incident(weight)
	var origin := at
	if world.active_business>=0:
		origin = world.business_doors[world.active_business]
	task_force.report(origin)

func pursuing() -> bool:
	return task_force.pursuing()

func reset():
	cutscene.reset()
	task_force.reset()
	task_force.restore_case({})
	compound.reset()
	clear_custody()
	diversion_day = 0
	hatch_discovered = false
	fog_known = false
	emergence = 0.0
	if is_instance_valid(guard): enter_room()
	hatch_button.hide()
	world.technology.robot.containment = ""

func capture(agent: Node3D):
	if cutscene.active() or detained or emergence>0.0: return
	world.disguise.interrupt("Task force seized your recall signal",false)
	world.westwood.reset_controls()
	world.lock_player_controls()
	world.apply_home_actions(["","",""])
	world.recall_button.hide()
	hatch_button.hide()
	cutscene.begin(agent)

func begin_detention():
	task_force.reset()
	compound.reset()
	place_in_cell(world.day,false,0,0)
	world.disguise.note("Area 51 logged your arrival. Go to the intercom for intake.",8.0)
	world.stick_base.hide()

func place_in_cell(day_of_capture: int, logged: bool, lab_progress: int, yard_progress: int):
	if world.active_business!=world.AREA_51: world.enter_business_room(world.AREA_51)
	else: enter_room()
	detained = true
	captured_day = day_of_capture
	intake_done = logged
	wing.restore_progress(lab_progress,yard_progress)
	world.teleport_player(world.business_rooms[world.AREA_51].position+CELL)
	world.alien.rotation = Vector3.ZERO
	world.animate_walking_pose(world.alien,0.0)
	world.stick_base.show()
	world.recall_button.hide()
	world.view_camera.size = 10.0
	world.update_business_room(0.0)

func clear_custody():
	detained = false
	captured_day = 0
	intake_done = false
	if is_instance_valid(guard): wing.reset()

func custody_snapshot() -> Dictionary:
	return {"day":captured_day,"intake":intake_done,"vent":wing.yard_step==Wing.YARD_STATIONS.size(),
		"lab":wing.lab_step,"yard":wing.yard_step} if detained else {}

func valid_custody(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	var start: Variant = data.get("day")
	var logged: Variant = data.get("intake")
	var inspected: Variant = data.get("vent")
	var lab: Variant = data.get("lab",0)
	var yard: Variant = data.get("yard",0)
	return start is int and start>=1 and start<=day and logged is bool and inspected is bool \
		and lab is int and lab in range(Wing.LAB_STATIONS.size()+1) \
		and yard is int and yard in range(Wing.YARD_STATIONS.size()+1) \
		and (lab==0 or logged) and (yard==0 or (lab==Wing.LAB_STATIONS.size() and day>start)) \
		and (not inspected or (logged and day>start))

func restore_custody(data: Dictionary):
	if data.is_empty(): return
	var lab: int = data.get("lab",Wing.LAB_STATIONS.size() if world.day>data.day else 0)
	var yard: int = data.get("yard",Wing.YARD_STATIONS.size() if data.vent else 0)
	place_in_cell(data.day,data.intake,lab,yard)

func custody_actions() -> Array:
	var local := local_position()
	var nights: int = clampi(world.day-captured_day,0,HOLD_DAYS)
	var at_buzzer := local.distance_to(BUZZER)<1.0
	var at_vent := local.distance_to(VENT)<1.10
	var at_bunk := local.distance_to(BUNK)<.78
	if not intake_done:
		world.alien_status.text = "Containment • Report to the intercom"
		return ["Complete intake" if at_buzzer else "","",""]
	if wing.wanted_shift()!=Wing.Shift.CLOSED and not wing.returned:
		world.alien_status.text = wing.shift_status()
		return ["","",wing.action(local)]
	if nights<HOLD_DAYS:
		world.alien_status.text = "Containment • First night" if nights==0 else "Containment • Second night"
		return ["","Rest until morning" if at_bunk else "",""]
	var watched := guard_watches(VENT)
	var call_action := "Call the technician" if at_buzzer and technician_call<=0.0 else ""
	world.alien_status.text = "Containment • Guard watching" if watched else "Containment • Hatch clear"
	return [call_action,"","Drop through service hatch" if at_vent and not watched else ""]

func update_custody_actions():
	world.apply_home_actions(custody_actions())

func use_custody_action(index: int):
	var action: String = custody_actions()[index]
	match action:
		"Complete intake":
			intake_done = true
			world.disguise.note("Intake logged. Vale is coming to escort you to signal testing.",7.0)
		"Rest until morning":
			world.rest_in_containment()
			return
		"Call the technician":
			technician_call = 9.0
			guard_pause = 0.0
			world.disguise.note("Technician Lin called Vale over. Try the vent while they're at the desk.")
		"Drop through service hatch":
			world.leave_business_room(true)
			start_emergence()
			return
		_:
			if not action.is_empty():
				wing.interact(action,local_position())
	update_custody_actions()

func start_emergence():
	emergence = 1.22
	world.lock_player_controls()
	world.recall_button.hide()
	world.teleport_player(Compound.PIPE_MOUTH+Vector3(0,.50,.23))
	world.disguise.note("Eastbank Bog • Check the storm-line log beside the pipe.",7.0)

func step_emergence(delta: float):
	emergence = maxf(0.0,emergence-delta)
	var progress := 1.0-emergence/1.22
	world.alien.position = (Compound.PIPE_MOUTH+Vector3(0,.50,.23)).lerp(VENT_EXIT,smoothstep(0.0,1.0,progress))
	world.alien.rotation = Vector3(-.84*sin(progress*PI),0,0)
	world.camera_focus = world.alien.position
	world.follow_player(0.0)
	if emergence<=0.0:
		world.teleport_player(VENT_EXIT)
		world.stick_base.show()
		world.recall_button.show()

func clear_identity():
	task_force.reset()
	task_force.restore_case({})
	compound.reset()
	world.adventure.attention = 0
	world.adventure.quarry.added_attention = 0
	world.disguise.report_alert = 0.0
	world.disguise.report_cooldown = 0.0
	world.technology.robot.containment = ""

func tick(delta: float):
	if cutscene.active(): return
	var action := surface_action()
	hatch_button.visible = not action.is_empty()
	if hatch_button.visible: hatch_button.text = action
	var sentry := compound.step(delta)
	if is_instance_valid(sentry):
		capture(sentry)
		return
	var agent := task_force.update(delta)
	if is_instance_valid(agent): capture(agent)
	world.technology.robot.containment = task_force.status
