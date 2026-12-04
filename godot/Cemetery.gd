extends RefCounted

const District := preload("res://WestDistricts.gd")
const KEEPER_WARNING := 1.5
const KEEPER_CHASE := 3.8
const GHOST_WAIT := 12.0
const POSSESSION_TIME := 5.0
const LANTERN_REPRIEVE := 7.0
const GRID_STEP := 1.2

var world: Node3D
var keeper: Node3D
var ghost: Node3D
var veil: ColorRect
var exposure := 0.0
var last_night := false
var warned := false
var haunted := false
var possession := -1.0
var blackout := -1.0
var cause := ""
var grid: AStarGrid2D
var keeper_path := PackedVector2Array()
var keeper_repath := 0.0

func setup(game: Node3D, root: Control):
	world = game
	keeper = Node3D.new()
	world.add_child(keeper)
	keeper.position = District.KEEPER_POST
	world.build_cozy_person(keeper,Color("#7e8d63"))
	var hat := Node3D.new()
	keeper.add_child(hat)
	hat.position = Vector3(0,1.64,-.02)
	world.ball(Vector3.ZERO,Vector3(.69,.11,.63),Color("#6d5c4b"),hat)
	world.ball(Vector3(0,.103,0),Vector3(.48,.30,.44),Color("#7a6955"),hat)
	var tag := Label3D.new()
	keeper.add_child(tag)
	tag.text = "Groundskeeper"
	tag.position.y = 2.14
	tag.font_size = 42
	tag.pixel_size = .007
	tag.outline_size = 8
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ghost = Node3D.new()
	world.add_child(ghost)
	ghost.set_meta("no_character_shadow",true)
	make_ghost()
	veil = ColorRect.new()
	root.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.z_index = 25
	veil.hide()

func make_ghost():
	var pallor := StandardMaterial3D.new()
	pallor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pallor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pallor.albedo_color = Color("#c8c3fff0")
	var folds: Array[Vector3] = [Vector3(0,1.0,0),Vector3(0,1.73,.05),Vector3(-.36,.60,.06),Vector3(.34,.48,.02)]
	var sizes: Array[Vector3] = [Vector3(.95,1.49,.69),Vector3(.74,.75,.64),Vector3(.41,.73,.55),Vector3(.42,.81,.54)]
	for i in range(folds.size()):
		var piece: MeshInstance3D = world.ball(folds[i],sizes[i],Color.WHITE,ghost)
		piece.material_override = pallor
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.0,1.0]:
		world.ball(Vector3(side*.132,1.77,.353),Vector3(.12,.20,.076),Color("#49426c"),ghost)
		var arm: MeshInstance3D = world.ball(Vector3(side*.52,1.11,.17),Vector3(.45,.26,.35),Color.WHITE,ghost)
		arm.material_override = pallor
	ghost.hide()

func player_locked() -> bool:
	return possession>=0.0 or blackout>=0.0

func reset():
	exposure = 0.0
	last_night = false
	warned = false
	haunted = false
	possession = -1.0
	blackout = -1.0
	keeper_repath = 0.0
	keeper_path.clear()
	keeper.position = District.KEEPER_POST
	keeper.show()
	ghost.hide()
	veil.hide()

func inside(at: Vector3) -> bool:
	return District.CEMETERY.has_point(Vector2(at.x,at.z))

func tick(delta: float):
	var night: bool = world.day_time>=world.CIVILIAN_EVENING
	keeper.visible = not night
	if night!=last_night:
		last_night = night
		exposure = 0.0
		warned = false
	if not world.alien.visible or world.emergency_active or world.police_escort or world.at_home_mode or not inside(world.alien.position):
		if exposure>0.0:
			exposure = 0.0
			warned = false
			keeper_path.clear()
			keeper_repath = 0.0
		haunted = false
		ghost.hide()
		if not night and keeper.position.distance_squared_to(world.alien.position)<3600.0:
			walk_keeper(delta,District.KEEPER_POST,2.0)
		return
	exposure += delta
	if night:
		step_ghost(delta)
	else:
		ghost.hide()
		haunted = false
		step_keeper(delta)

func step_keeper(delta: float):
	if exposure<KEEPER_WARNING: return
	if not warned:
		warned = true
		notice("Groundskeeper: Out of my cemetery! Use the gate!")
	var chase := exposure>=KEEPER_CHASE
	walk_keeper(delta,world.alien.position,5.15 if chase else 2.45)
	if chase and keeper.position.distance_to(world.alien.position)<1.06:
		start_blackout("The groundskeeper knocked you out.")

func build_grid():
	grid = AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO,Vector2i(ceili(District.CEMETERY.size.x/GRID_STEP),ceili(District.CEMETERY.size.y/GRID_STEP)))
	grid.cell_size = Vector2.ONE*GRID_STEP
	grid.offset = District.CEMETERY.position+grid.cell_size*.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for z in range(grid.region.size.y):
		for x in range(grid.region.size.x):
			var cell := Vector2i(x,z)
			var at := grid.get_point_position(cell)
			if world.world_blocked(Vector3(at.x,0,at.y),Vector3.INF):
				grid.set_point_solid(cell)

func nearest_cell(at: Vector3) -> Vector2i:
	var target := Vector2i(Vector2(at.x,at.z)-District.CEMETERY.position)
	var center := Vector2i(floori(float(target.x)/GRID_STEP),floori(float(target.y)/GRID_STEP))
	var best := Vector2i(-1,-1)
	var distance := INF
	for z in range(-2,3):
		for x in range(-2,3):
			var cell := center+Vector2i(x,z)
			if not grid.region.has_point(cell) or grid.is_point_solid(cell): continue
			var point := grid.get_point_position(cell)
			var gap := point.distance_squared_to(Vector2(at.x,at.z))
			if gap<distance:
				distance = gap
				best = cell
	return best

func walk_keeper(delta: float, target: Vector3, pace: float):
	if keeper.position.distance_to(target)<.30:
		world.animate_walking_pose(keeper,0.0)
		return
	if grid==null: build_grid()
	var before := keeper.position
	var move := target-before
	move.y = 0.0
	if not world.police_has_sight(before,target) or not can_step_direct(before,move):
		keeper_repath -= delta
		if keeper_repath<=0.0:
			keeper_repath = .40
			var start := nearest_cell(before)
			var finish := nearest_cell(target)
			keeper_path = grid.get_point_path(start,finish) if start.x>=0 and finish.x>=0 else PackedVector2Array()
		if not keeper_path.is_empty():
			var next := Vector3(keeper_path[0].x,0,keeper_path[0].y)
			if before.distance_to(next)<.18:
				keeper_path.remove_at(0)
				if not keeper_path.is_empty(): next = Vector3(keeper_path[0].x,0,keeper_path[0].y)
				else: next = target
			move = next-before
			move.y = 0.0
	keeper.position = world.solid_walk(before,move.limit_length(pace*delta))
	keeper.position.y = world.ground_height(keeper.position)
	var taken := keeper.position-before
	if taken.length_squared()>.0001:
		keeper.rotation.y = atan2(taken.x,taken.z)
		world.animate_walking_pose(keeper,sin(world.clock*pace*4.0)*.58)
	else:
		world.animate_walking_pose(keeper,0.0)

func can_step_direct(from: Vector3, move: Vector3) -> bool:
	var offset := move.limit_length(1.3)
	var to := from+offset
	var reached: Vector3 = world.solid_walk(from,offset)
	return reached.distance_squared_to(to)<.06

func banish_ghost():
	haunted = false
	ghost.hide()
	exposure = GHOST_WAIT-LANTERN_REPRIEVE

func step_ghost(delta: float):
	if exposure<GHOST_WAIT: return
	if not haunted:
		haunted = true
		ghost.position = District.GHOST_MONUMENT-Vector3(0,0,2.1)
		ghost.show()
		notice("The grave lights flicker. Something is coming.")
	var target: Vector3 = world.alien.position
	var flat := Vector3(ghost.position.x,0,ghost.position.z).move_toward(Vector3(target.x,0,target.z),delta*4.9)
	ghost.position = flat+Vector3(0,.26+.19*sin(world.clock*4.2),0)
	var bearing := target-ghost.position
	ghost.rotation.y = atan2(bearing.x,bearing.z)
	if Vector2(bearing.x,bearing.z).length()<.95:
		possession = 0.0
		ghost.hide()
		world.lock_player_controls()
		veil.color = Color("#6d51b52a")
		veil.show()
		notice("Possessed • Your legs are moving on their own")

func step_player(delta: float):
	var player: Node3D = world.alien
	if possession>=0.0:
		possession += delta
		var direction := District.GHOST_MONUMENT-Vector3(1.7,0,3.5)-player.position
		direction.y = 0.0
		direction = direction.normalized().rotated(Vector3.UP,sin(possession*3.1)*.62)
		player.position = world.solid_walk(player.position,direction*delta*2.55)
		player.position.y = world.ground_height(player.position)
		if direction.length_squared()>.01:
			player.rotation.y = lerp_angle(player.rotation.y,atan2(direction.x,direction.z),minf(delta*8.0,1.0))
		player.rotation.z = sin(possession*6.3)*.13
		world.animate_walking_pose(player,sin(possession*12.0)*.58)
		veil.color.a = .10+.055*absf(sin(possession*4.0))
		if possession>=POSSESSION_TIME:
			start_blackout("You passed out after the ghost possessed you.")
	elif blackout>=0.0:
		blackout += delta
		player.rotation.z = lerpf(player.rotation.z,1.52,minf(delta*8.0,1.0))
		veil.color = Color(0.09,0.06,0.12,smoothstep(0.0,.63,blackout))
		if blackout>=.85:
			var message := cause
			reset()
			world.wake_in_respawn_tube(message)
			return
	world.follow_player(delta)

func start_blackout(message: String):
	possession = -1.0
	blackout = 0.0
	cause = message
	world.lock_player_controls()
	ghost.hide()
	veil.color = Color(0.09,0.06,0.12,0.0)
	veil.show()
	notice(message)

func notice(words: String):
	world.recycle_notice = words
	world.recycle_notice_time = 5.0
	world.refresh_recycling_hud()
