extends RefCounted

const WORK_ORDER := Vector3(-116.9,0,-119.72)
const HATCH := Vector3(-122.0,0,-122.25)
const LADDER_EXIT := Vector3(-121.12,0,-122.05)
const VENT_EXIT := Vector3(-128.4,0,-124.1)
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
var vent_checked := false
var diversion_day := 0

func setup(game: Node3D, root: Control):
	world = game
	build_service_garden()
	hatch_button = Button.new()
	root.add_child(hatch_button)
	hatch_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hatch_button.position += Vector2(-251,-184)
	hatch_button.size = Vector2(221,56)
	hatch_button.text = "Read maintenance slip"
	hatch_button.pressed.connect(use_surface_access)
	hatch_button.hide()
	task_force.setup(world,HATCH)
	cutscene.setup(world,root)
	var room: Node3D = world.business_rooms[world.AREA_51]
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

func build_service_garden():
	var ground := Color("#8a806c")
	var mulch := Color("#716a59")
	var hedge := Color("#526745")
	world.box(Vector3(-119.5,.014,-121.24),Vector3(12.0,.064,3.9),ground)
	world.box(Vector3(-122.33,.06,-122.25),Vector3(3.85,.07,2.4),mulch)
	for bed in [Rect2(-125.0,-123.74,6.60,.73),Rect2(-124.95,-121.25,4.2,.76),Rect2(-125.6,-123.65,.78,2.7)]:
		var middle: Vector2 = bed.get_center()
		world.box(Vector3(middle.x,.19,middle.y),Vector3(bed.size.x,.35,bed.size.y),Color("#817967"))
		world.box(Vector3(middle.x,.67,middle.y),Vector3(maxf(.24,bed.size.x-.10),.88,maxf(.24,bed.size.y-.12)),hedge)
		world.register_world_solid(bed,true)
		for i in range(ceili(maxf(bed.size.x,bed.size.y))):
			var along := (float(i)+.5)/ceilf(maxf(bed.size.x,bed.size.y))
			var x: float = lerpf(bed.position.x,bed.end.x,along) if bed.size.x>bed.size.y else middle.x
			var z: float = lerpf(bed.position.y,bed.end.y,along) if bed.size.y>bed.size.x else middle.y
			world.ball(Vector3(x,.87+.11*sin(float(i)),z),Vector3(.87,.66,.74),hedge.lightened(.09*float(i%3)))
	world.box(HATCH+Vector3(0,.103,0),Vector3(.88,.054,.72),Color("#5a5c53"))
	for x in [-.29,-.15,0.0,.15,.29]:
		world.box(HATCH+Vector3(x,.135,0),Vector3(.041,.017,.57),Color("#717065"))
	world.box(WORK_ORDER+Vector3(0,.42,-.46),Vector3(.57,.84,.45),Color("#72766f"))
	world.box(WORK_ORDER+Vector3(0,.76,-.213),Vector3(.34,.22,.03),Color("#d2cba6"))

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
	if not world.disguise.outdoors() or not world.disguise.playable() or not world.can_control_after_recall() or world.disguise.charging() or world.door_delay>0.0: return ""
	if not hatch_discovered and world.alien.position.distance_to(WORK_ORDER)<1.24: return "Read maintenance slip"
	if hatch_discovered and world.alien.position.distance_to(HATCH)<.93: return "Lift drain cover"
	return ""

func use_surface_access():
	var action := surface_action()
	if action.is_empty(): return
	hatch_button.hide()
	if action=="Read maintenance slip":
		hatch_discovered = true
		world.disguise.note("The slip says to lift the drain cover in the gap at the west end of this hedge.",9.0)
	else:
		world.enter_business_room(world.AREA_51)
		world.disguise.note("Area 51 • Unauthorized access. Stay out of sight.")

func local_position() -> Vector3:
	return world.alien.position-world.business_rooms[world.AREA_51].position

func room_step(from: Vector3, to: Vector3) -> Vector3:
	if detained:
		to.x = clampf(to.x,-4.48,-1.14)
		to.z = clampf(to.z,-3.42,CELL_FRONT-.22)
		return to
	return clear_room_step(from,to)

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
		update_staff(delta)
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
		world.disguise.note("Area 51 reported the break-in • Agents are checking behind the mall")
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
	clear_custody()
	diversion_day = 0
	hatch_discovered = false
	enter_room()
	hatch_button.hide()
	world.town_hud.show_containment("")

func capture(agent: Node3D):
	if cutscene.active() or detained: return
	world.disguise.interrupt("Task force seized your recall signal",false)
	world.westwood.reset_controls()
	world.lock_player_controls()
	world.apply_home_actions(["","",""])
	world.recall_button.hide()
	hatch_button.hide()
	cutscene.begin(agent)

func begin_detention():
	task_force.reset()
	place_in_cell(world.day,false,false)
	world.disguise.note("Area 51 logged your arrival. Go to the intercom for intake.",8.0)
	world.stick_base.hide()

func place_in_cell(day_of_capture: int, logged: bool, inspected: bool):
	if world.active_business!=world.AREA_51: world.enter_business_room(world.AREA_51)
	else: enter_room()
	detained = true
	captured_day = day_of_capture
	intake_done = logged
	vent_checked = inspected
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
	vent_checked = false

func custody_snapshot() -> Dictionary:
	return {"day":captured_day,"intake":intake_done,"vent":vent_checked} if detained else {}

func valid_custody(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	var start: Variant = data.get("day")
	var logged: Variant = data.get("intake")
	var inspected: Variant = data.get("vent")
	return start is int and start>=1 and start<=day and logged is bool and inspected is bool \
		and (not inspected or (logged and day>start))

func restore_custody(data: Dictionary):
	if data.is_empty(): return
	place_in_cell(data.day,data.intake,data.vent)

func custody_actions() -> Array:
	var local := local_position()
	var nights: int = clampi(world.day-captured_day,0,HOLD_DAYS)
	var at_buzzer := local.distance_to(BUZZER)<1.0
	var at_vent := local.distance_to(VENT)<1.10
	var at_bunk := local.distance_to(BUNK)<.78
	if not intake_done:
		world.alien_status.text = "Containment • Report to the intercom"
		return ["Complete intake" if at_buzzer else "","",""]
	if nights==0:
		world.alien_status.text = "Containment • First night"
		return ["","Rest until morning" if at_bunk else "",""]
	var watched := guard_watches(VENT)
	var call_action := "Call the technician" if at_buzzer and technician_call<=0.0 else ""
	if not vent_checked:
		world.alien_status.text = "Containment • Wait for Vale to turn" if watched else "Containment • Inspect the vent"
		return [call_action,"","Inspect vent" if at_vent and not watched else ""]
	if nights<HOLD_DAYS:
		world.alien_status.text = "Containment • Second night"
		return ["","Rest until maintenance" if at_bunk else "",""]
	world.alien_status.text = "Containment • Guard watching" if watched else "Containment • Vent clear"
	return [call_action,"","Slip out the vent" if at_vent and not watched else ""]

func update_custody_actions():
	world.apply_home_actions(custody_actions())

func use_custody_action(index: int):
	var action: String = custody_actions()[index]
	match action:
		"Complete intake":
			intake_done = true
			world.disguise.note("Reyes logged your cover story. Rest on the bunk. Lin checks the vent in the morning.",8.0)
		"Rest until morning","Rest until maintenance":
			world.rest_in_containment()
			return
		"Inspect vent":
			vent_checked = true
			world.disguise.note("The grille will be loose during tomorrow's maintenance. Rest, then wait for Vale to look away.",9.0)
		"Call the technician":
			technician_call = 9.0
			guard_pause = 0.0
			world.disguise.note("Technician Lin called Vale over. Try the vent while they're at the desk.")
		"Slip out the vent":
			world.leave_business_room(true)
			world.disguise.note("You slipped out through the service vent • The task force is regrouping")
			return
	update_custody_actions()

func tick(delta: float):
	if cutscene.active(): return
	var action := surface_action()
	hatch_button.visible = not action.is_empty()
	if hatch_button.visible: hatch_button.text = action
	var agent := task_force.update(delta)
	if is_instance_valid(agent): capture(agent)
	world.town_hud.show_containment(task_force.status)
