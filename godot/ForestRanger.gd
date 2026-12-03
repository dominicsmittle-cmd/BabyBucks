extends RefCounted

const Areas := preload("res://OuterAreas.gd")
const GRID_STEP := 2.0
const RESCUE_REGION := Rect2i(44,30,85,69)

enum Rescue { NONE, SEARCHING, FIRST_AID, CARRYING }

var world: Node3D
var ranger: Node3D
var bears: Array[Node3D] = []
var rescue_phase := Rescue.NONE
var rescue_route := PackedVector3Array()
var rescue_index := 0
var aid_left := 0.0
var rescue_grid: AStarGrid2D

func setup(game: Node3D):
	world = game
	ranger = Node3D.new()
	world.add_child(ranger)
	ranger.position = Areas.FOREST_DESK
	world.build_cozy_person(ranger,Color("#56816a"),null,"ranger")
	world.ball(Vector3(0,1.64,.035),Vector3(.96,.095,.84),Color("#a7814b"),ranger)
	world.ball(Vector3(0,1.78,-.03),Vector3(.67,.29,.58),Color("#b69461"),ranger)
	var label := marker("Ranger Rowan",Color("#e8ead2"),30,.010)
	ranger.add_child(label)
	label.position.y = 2.06
	for p in Areas.FOREST_SIGN_SPOTS:
		world.box(p+Vector3(0,.51,0),Vector3(.16,1.02,.19),Color("#956c4b"))
		world.box(p+Vector3(0,1.02,0),Vector3(.49,.33,.18),Color("#deb670"))
	for i in range(Areas.BEAR_DENS.size()):
		var bear := Node3D.new()
		world.add_child(bear)
		bear.position = Areas.BEAR_DENS[i]
		var extent := 1.68+float(i%3)*.16
		if not world.safe_static_model("wild-extra-bear",extent,bear):
			build_bear(bear)
		bears.append(bear)

func marker(words: String, tint: Color, font: int, scale: float) -> Label3D:
	var sign := Label3D.new()
	sign.text = words
	sign.modulate = tint
	sign.font_size = font
	sign.outline_size = 8
	sign.pixel_size = scale
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return sign

func build_bear(bear: Node3D):
	var fur := Color("#634639")
	world.ball(Vector3(0,.64,-.12),Vector3(.94,.93,1.62),fur,bear)
	world.ball(Vector3(0,.87,.61),Vector3(.65,.64,.66),fur,bear)
	world.ball(Vector3(0,.7,.89),Vector3(.43,.34,.29),Color("#a47b5e"),bear)
	for side in [-1.0,1.0]:
		world.ball(Vector3(side*.22,1.17,.63),Vector3(.28,.28,.21),fur,bear)
		for z in [-.54,.43]:
			world.ball(Vector3(side*.30,.28,z),Vector3(.29,.55,.39),Color("#51392e"),bear)

func can_interact() -> bool:
	return not world.at_home_mode and not world.emergency_active and not world.jailed and not world.police_escort and world.active_business<0

func updates(delta: float):
	for i in range(bears.size()):
		var bear := bears[i]
		var den: Vector3 = Areas.BEAR_DENS[i]
		var player: Vector3 = world.alien.position
		if absf(player.x-den.x)>44.0 or absf(player.z-den.z)>44.0: continue
		var angle: float = world.clock*.36+i*1.13
		var idle := den+Vector3(cos(angle)*2.6,0,sin(angle)*2.4)
		var pursuing: bool = can_interact() and world.recovery_time<=0.0 and player.distance_to(den)<10.0
		var target := player if pursuing else idle
		target.y = 0
		var motion := target-bear.position
		if motion.length()>.08:
			bear.position = bear.position.move_toward(target,delta*(4.05 if pursuing else 1.28))
			bear.rotation.y = lerp_angle(bear.rotation.y,atan2(motion.x,motion.z),minf(1.0,delta*7.0))
			bear.rotation.z = sin(world.clock*(9.0 if pursuing else 4.0))*.04
		if not pursuing: continue
		var gap := bear.position.distance_to(player)
		if gap<4.6 and world.danger_cooldown<=0.0:
			world.danger_cooldown = 2.7
			notice("Bear nearby • Head back to the trail")
		if gap<1.10:
			world.begin_emergency()
			break
func notice(words: String):
	world.recycle_notice = words
	world.recycle_notice_time = 6.0

func start_rescue():
	var patient: Vector3 = world.alien.position
	patient.y = 0.0
	rescue_phase = Rescue.SEARCHING
	set_route(ranger.position,patient)
	notice("Pinewatch ranger is coming to find you")

func step_rescue(delta: float):
	if rescue_phase==Rescue.FIRST_AID:
		aid_left -= delta
		ranger.get_node("RightArm").rotation.x = -1.4
		if aid_left>0.0: return
		rescue_phase = Rescue.CARRYING
		set_route(ranger.position,Areas.FOREST_RECOVERY)
		notice("Ranger Rowan is carrying you back")
	var carrying := rescue_phase==Rescue.CARRYING
	var arrived := move_responder(delta,4.3 if not carrying else 3.25)
	if carrying:
		world.alien.position = ranger.position+Vector3(0,1.08,0)
		world.alien.rotation.y = ranger.rotation.y
		if arrived:
			world.emergency_active = false
			world.ranger_recovered = true
			world.recovery_time = 18.0
			world.collision_cooldown = 20.0
			world.alien.rotation = Vector3.ZERO
			world.teleport_player(Areas.FOREST_RECOVERY)
			reset()
			notice("Recovered at the Pinewatch ranger station")
	elif arrived:
		rescue_phase = Rescue.FIRST_AID
		aid_left = .95

func move_responder(delta: float, pace: float) -> bool:
	if rescue_index>=rescue_route.size(): return true
	var target := rescue_route[rescue_index]
	var difference := target-ranger.position
	if difference.length()>.02:
		ranger.rotation.y = lerp_angle(ranger.rotation.y,atan2(difference.x,difference.z),minf(delta*9,1.0))
		ranger.position = ranger.position.move_toward(target,pace*delta)
	if ranger.position.distance_to(target)<.105: rescue_index += 1
	var stride := sin(world.clock*13.5)*.61
	ranger.get_node("LeftLeg").rotation.x = stride
	ranger.get_node("RightLeg").rotation.x = -stride
	world.sync_cozy_arms(ranger)
	return rescue_index>=rescue_route.size()

func set_route(from: Vector3, to: Vector3):
	if rescue_grid==null: build_rescue_grid()
	var cells := rescue_grid.get_point_path(closest_cell(from),closest_cell(to))
	rescue_route = PackedVector3Array()
	for p in cells: rescue_route.append(Vector3(p.x,0,p.y))
	rescue_route.append(to)
	rescue_index = 0

func build_rescue_grid():
	rescue_grid = AStarGrid2D.new()
	rescue_grid.region = RESCUE_REGION
	rescue_grid.cell_size = Vector2.ONE*GRID_STEP
	rescue_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	rescue_grid.update()
	for x in range(RESCUE_REGION.position.x,RESCUE_REGION.end.x):
		for z in range(RESCUE_REGION.position.y,RESCUE_REGION.end.y):
			if world.world_blocked(Vector3(x*GRID_STEP,0,z*GRID_STEP),Vector3.INF):
				rescue_grid.set_point_solid(Vector2i(x,z))
	var forest_bounds := Rect2(Vector2(RESCUE_REGION.position)*GRID_STEP,Vector2(RESCUE_REGION.size)*GRID_STEP).grow(1.0)
	for rect in world.world_solids:
		if not forest_bounds.intersects(rect): continue
		var padded: Rect2 = rect.grow(.76)
		var first := Vector2i(ceili(padded.position.x/GRID_STEP),ceili(padded.position.y/GRID_STEP))
		var last := Vector2i(floori(padded.end.x/GRID_STEP),floori(padded.end.y/GRID_STEP))
		for x in range(first.x,last.x+1):
			for z in range(first.y,last.y+1):
				var cell := Vector2i(x,z)
				if rescue_grid.region.has_point(cell): rescue_grid.set_point_solid(cell)

func closest_cell(pos: Vector3) -> Vector2i:
	var cell := Vector2i(roundi(pos.x/GRID_STEP),roundi(pos.z/GRID_STEP)).clamp(RESCUE_REGION.position,RESCUE_REGION.end-Vector2i.ONE)
	if not rescue_grid.is_point_solid(cell): return cell
	var best := INF
	var nearest := cell
	for dx in range(-3,4):
		for dz in range(-3,4):
			var check := cell+Vector2i(dx,dz)
			if not rescue_grid.region.has_point(check) or rescue_grid.is_point_solid(check): continue
			var gap := Vector2(dx,dz).length_squared()
			if gap<best:
				best = gap
				nearest = check
	return nearest

func reset():
	rescue_phase = Rescue.NONE
	rescue_route.clear()
	rescue_index = 0
	ranger.position = Areas.FOREST_DESK
	ranger.rotation = Vector3.ZERO
	ranger.get_node("LeftLeg").rotation.x = 0
	ranger.get_node("RightLeg").rotation.x = 0
	world.sync_cozy_arms(ranger)
