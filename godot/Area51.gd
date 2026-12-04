extends RefCounted

const HATCH := Vector3(-78.35,0,-107.8)
const VENT_EXIT := Vector3(-76.5,0,-111.6)
const CELL := Vector3(-2.75,0,-1.85)
const VENT := Vector3(-3.82,0,-2.85)
const CONSOLE := Vector3(2.78,0,-1.65)
const CELL_FRONT := -.75

var world: Node3D
var hatch_button: Button
var agents: Array[Node3D] = []
var last_report := Vector3.INF
var dispatch_delay := 0.0
var grace := 0.0
var detained := false
var lock_time := 0.0
var console_read := false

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
	game.room_piece(room,Vector3(-3.08,.87,-3.81),Vector3(.20,.14,.10),amber)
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
	return to

func room_actions(delta: float) -> Array:
	var local := local_position()
	if detained:
		lock_time = maxf(0.0,lock_time-delta)
		world.alien_status.text = "Area 51 • Containment" if lock_time>0.0 else "Area 51 • Service vent unlocked"
		return ["","","Slip out the vent" if lock_time<=0.0 and local.distance_to(VENT)<1.48 else ""]
	world.alien_status.text = "Area 51 • Field office"
	return ["Read pursuit terminal" if local.distance_to(CONSOLE)<1.45 else "","","Climb to the surface"]

func room_action(index: int):
	if detained:
		if index!=2 or lock_time>0.0 or local_position().distance_to(VENT)>=1.48: return
		world.leave_business_room(true)
		world.disguise.note("You escaped through the service vent. The agents are regrouping.")
	elif index==0 and local_position().distance_to(CONSOLE)<1.45:
		var attention: int = world.adventure.attention
		world.disguise.note("Task force file • Suspicion %d/3. %d agents assigned to your case." % [attention,attention],7.0)
		if not console_read:
			console_read = true
			grace = maxf(grace,12.0)
	elif index==2:
		world.leave_business_room()

func surface_exit(vent: bool) -> Vector3:
	detained = false
	lock_time = 0.0
	if vent: grace = maxf(grace,28.0)
	world.recall_button.show()
	return VENT_EXIT if vent else HATCH+Vector3(0,0,1.05)

func report(at: Vector3):
	last_report = at
	dispatch_delay = minf(dispatch_delay,2.1) if dispatch_delay>0.0 else 2.1

func pursuing() -> bool:
	for agent in agents:
		if float(agent.get_meta("pursuit",0.0))>0.0: return true
	return false

func remove_agents():
	for agent in agents: agent.queue_free()
	agents.clear()

func reset():
	remove_agents()
	last_report = Vector3.INF
	dispatch_delay = 0.0
	grace = 0.0
	detained = false
	lock_time = 0.0
	console_read = false
	hatch_button.hide()

func spawn_near(target: Vector3):
	var here: Vector3 = world.alien.position
	var at := Vector3.INF
	for i in range(12):
		var angle := (float(i)+agents.size()*.6)*TAU/12.0
		var candidate := target+Vector3(cos(angle),0,sin(angle))*(15.5+float(i%3)*2.0)
		candidate.y = world.ground_height(candidate)
		if absf(candidate.y-here.y)>4.0 or candidate.distance_to(here)<13.0: continue
		if not world.item_ground_is_clear(candidate): continue
		at = candidate
		break
	if at==Vector3.INF: return
	var agent := Node3D.new()
	world.add_child(agent)
	agent.position = at
	world.character_art.build(agent,Color("#22282f"),2+agents.size()*4,12,"agent")
	var label := Label3D.new()
	agent.add_child(label)
	label.position.y = 2.16
	label.text = "Task force"
	label.font_size = 30
	label.pixel_size = .009
	label.modulate = Color("#ffeac4")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.hide()
	agent.set_meta("indicator",label)
	agent.set_meta("target",target)
	agent.set_meta("origin",at)
	agents.append(agent)

func capture():
	world.disguise.interrupt("Task force seized your recall signal",false)
	remove_agents()
	last_report = Vector3.INF
	world.adventure.attention = maxi(0,world.adventure.attention-1)
	world.westwood.reset_controls()
	world.stop_player_input()
	world.enter_business_room(world.AREA_51)
	detained = true
	lock_time = 8.0
	world.teleport_player(world.business_rooms[world.AREA_51].position+CELL)
	world.stick_base.show()
	world.recall_button.hide()
	world.disguise.note("Captured by the task force • Look for the service vent",8.0)

func tick(delta: float):
	hatch_button.visible = can_enter()
	if not world.disguise.playable(): return
	if not world.disguise.outdoors() or not world.can_control_after_recall():
		remove_agents()
		return
	grace = maxf(0.0,grace-delta)
	dispatch_delay = maxf(0.0,dispatch_delay-delta)
	var count: int = world.adventure.attention
	while agents.size()>count:
		agents.pop_back().queue_free()
	if count==0 or grace>0.0: return
	var here: Vector3 = world.alien.position
	var target := last_report
	if target==Vector3.INF and here.distance_to(HATCH)<48.0: target = HATCH
	if agents.size()<count and dispatch_delay<=0.0 and target!=Vector3.INF and here.distance_to(target)<45.0:
		spawn_near(target)
		dispatch_delay = 2.8
	for i in range(agents.size()-1,-1,-1):
		var agent := agents[i]
		var distance := agent.position.distance_to(here)
		if distance>65.0:
			agent.queue_free()
			agents.remove_at(i)
			continue
		var pursuit: float = agent.get_meta("pursuit",0.0)
		var visible: bool = distance<10.5+count*2.6 and absf(agent.position.y-here.y)<2.15 and world.police_has_sight(agent.position,here)
		var alarm: bool = world.disguise.charging() or world.disguise.at_night() or count>=2 or distance<5.0
		if visible and (alarm or pursuit>0.0):
			if not agent.get_meta("announced",false):
				agent.set_meta("announced",true)
				if not pursuing(): world.disguise.note("Task force spotted you • Break line of sight")
			pursuit = 5.0
			agent.set_meta("target",here)
			if world.disguise.charging():
				world.disguise.interrupt("Task force stopped your recall")
			if distance<1.1:
				capture()
				return
		else:
			pursuit = maxf(0.0,pursuit-delta)
		agent.set_meta("pursuit",pursuit)
		var label: Label3D = agent.get_meta("indicator")
		label.visible = pursuit>0.0
		var destination: Vector3 = agent.get_meta("target")
		var previous := agent.position
		var heading := destination-previous
		heading.y = 0.0
		var speed := 3.65+count*.32 if pursuit>0.0 else 1.7
		var step := heading.limit_length(speed*delta)
		agent.position = world.solid_walk(previous,step)
		if pursuit>0.0 and step.length_squared()>.00001 and agent.position.distance_to(previous)<step.length()*.35:
			var side := step.rotated(Vector3.UP,PI*.48 if i%2==0 else -PI*.48)
			agent.position = world.solid_walk(previous,side)
			if agent.position.distance_to(previous)<step.length()*.35:
				agent.position = world.solid_walk(previous,-side)
		agent.position.y = world.ground_height(agent.position)
		if heading.length_squared()>.01: agent.rotation.y = atan2(heading.x,heading.z)
		var moved := agent.position.distance_to(previous)>.001
		world.animate_walking_pose(agent,sin(world.clock*(12.0 if pursuit>0.0 else 7.0))* .62 if moved else 0.0)
		var dwell: float = agent.get_meta("dwell",0.0)
		dwell = 0.0 if moved else dwell+delta
		if dwell>1.5 and pursuit<=0.0:
			agent.set_meta("announced",false)
			agent.set_meta("target",agent.get_meta("origin") if destination!=agent.get_meta("origin") else destination+Vector3(4.0+i,0,3.5))
			dwell = 0.0
		agent.set_meta("dwell",dwell)
