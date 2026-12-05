extends RefCounted

const Menu := preload("res://MenuCard.gd")
const HOLE := Vector3(-2,0,-14)
const OPENING := Vector2(1.23,.94)
const EXIT := HOLE+Vector3(0,0,2.23)
const ORIGIN := Vector3(-110,0,325)
const HOME_HATCH := Vector3(0,0,0)
const HATCH := Vector3(0,0,2.26)
const WORKSTATION := Vector3(0,0,-1.34)
const LOCKBOX := Vector3(2.16,0,.62)
const ALCOVE_TERMINAL := Vector3(4.49,0,1.85)
const ALCOVE_DOOR := 1.52
const CHART_TABLE := Vector3(-5.17,0,-.17)
const CHART_RADIUS := 1.05
const WEST_PASSAGE := 1.03
const RESPAWN_TUBE := Vector3(-2.09,0,-1.61)
const TELEPORT_TUBE := Vector3(2.09,0,-1.61)
const WORKBENCH_FOOTPRINT := Rect2(-.97,-2.48,1.94,.84)
const LOCKBOX_FOOTPRINT := Rect2(1.53,.215,1.26,.81)
const WALK_CLEARANCE := .29
const TUBE_RADIUS := .69
const METAL := Color("#53796e")
const DARK := Color("#273a3b")
const LIGHT := Color("#99f6d5")
const VIOLET := Color("#b0a1ff")
const IMPACT := 2.3
const SETTLED := 3.8
const STORAGE_NAMES := ["Cardboard","Scrap metal","Fishing bait","Peanut butter bait"]

var world: Node3D
var room: Node3D
var alcove: Node3D
var side_rail: MeshInstance3D
var room_light := Environment.new()
var crater: Node3D
var hull: Node3D
var exhaust: Node3D
var impact_ring: MeshInstance3D
var dust: Array[MeshInstance3D] = []
var flash: ColorRect
var skip: Button
var door: Button
var station: Button
var storage: Menu
var stock_rows: VBoxContainer
var stored_items := [0,0,0,0]
var inside := false
var crash_time := -1.0
var hatch_armed := false
var arrival_tube := Vector3.INF

func setup(game: Node3D, root: Control):
	world = game
	build_crater()
	build_room()
	build_hatch(world.interior_room,HOME_HATCH,.222)
	build_crash_props()
	door = make_button(root,Control.PRESET_BOTTOM_RIGHT,Vector2(-244,-110))
	door.pressed.connect(use_door)
	station = make_button(root,Control.PRESET_CENTER_BOTTOM,Vector2(-123,-78))
	station.pressed.connect(use_station)
	skip = make_button(root,Control.PRESET_BOTTOM_RIGHT,Vector2(-244,-110))
	skip.text = "Skip crash scene"
	skip.pressed.connect(finish_crash)
	flash = ColorRect.new()
	root.add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.z_index = 40
	flash.hide()
	storage = Menu.new()
	root.add_child(storage)
	var body := storage.build_card("Pod lockbox",Vector2(490,0))
	var instructions := Label.new()
	instructions.text = "Move items between your bag and the pod."
	body.add_child(instructions)
	stock_rows = VBoxContainer.new()
	body.add_child(stock_rows)
	storage.closed.connect(close_storage)
	storage.hide()

func make_button(root: Control, preset: int, offset: Vector2) -> Button:
	var button := Button.new()
	root.add_child(button)
	button.set_anchors_and_offsets_preset(preset)
	button.position += offset
	button.size = Vector2(244,56)
	button.add_theme_font_size_override("font_size",17)
	button.hide()
	return button

func build_crater():
	crater = Node3D.new()
	world.add_child(crater)
	crater.position = HOLE
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(40):
		var angle := float(i)*TAU/40.0
		var next := float(i+1)*TAU/40.0
		var a := Vector3(cos(angle)*OPENING.x,-.04,sin(angle)*OPENING.y)
		var b := Vector3(cos(next)*OPENING.x,-.04,sin(next)*OPENING.y)
		for p in [a,b,Vector3(0,-.98,0)]:
			shape.set_normal(Vector3.UP)
			shape.add_vertex(p)
	var earth: MeshInstance3D = world.mesh_at(shape.commit(),Vector3.ZERO,Color("#342d25"),crater)
	earth.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	earth.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(17):
		var angle := float(i)*TAU/17.0
		var p := Vector3(cos(angle)*(OPENING.x+.15),.014,sin(angle)*(OPENING.y+.12))
		world.ball(p,Vector3(.47+.13*sin(i),.19,.34),Color("#716046").darkened(float(i%4)*.09),crater)
	world.register_world_solid(Rect2(Vector2(HOLE.x,HOLE.z)-OPENING*.72,OPENING*1.44),false)

func sync_surface():
	crater.visible = not world.starter_home

func build_hatch(parent: Node3D, center: Vector3, rim_height: float):
	world.room_piece(parent,center+Vector3(0,rim_height,0),Vector3(1.25,.10,1.04),DARK)
	world.room_piece(parent,center+Vector3(0,rim_height+.06,0),Vector3(1.07,.06,.89),METAL)
	for x in [-.40,-.20,0.0,.20,.40]:
		world.room_piece(parent,center+Vector3(x,rim_height+.097,0),Vector3(.07,.026,.65),Color("#a8c5ba"))
	world.room_piece(parent,center+Vector3(0,rim_height+.118,.40),Vector3(.31,.05,.065),LIGHT)

func glow(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh: MeshInstance3D = world.room_piece(parent,at,size,tint)
	mesh.material_override.emission_enabled = true
	mesh.material_override.emission = tint
	return mesh

func build_tube(at: Vector3, tint: Color, words: String):
	var shell := CylinderMesh.new()
	shell.top_radius = .59
	shell.bottom_radius = .59
	shell.height = 2.04
	shell.radial_segments = 16
	var glass: MeshInstance3D = world.mesh_at(shell,at+Vector3(0,1.16,0),Color(tint,.24),room)
	glass.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := CylinderMesh.new()
	rim.top_radius = TUBE_RADIUS
	rim.bottom_radius = TUBE_RADIUS
	rim.height = .13
	rim.radial_segments = 16
	for h in [.12,2.18]:
		world.mesh_at(rim,at+Vector3(0,h,0),DARK,room)
	glow(room,at+Vector3(0,.18,.58),Vector3(.55,.105,.12),tint)
	for x in [-.50,.50]:
		world.room_piece(room,at+Vector3(x,1.14,-.25),Vector3(.075,2,.10),METAL)
	var badge := Label3D.new()
	room.add_child(badge)
	badge.text = words
	badge.modulate = tint
	badge.font_size = 48
	badge.pixel_size = .007
	badge.outline_size = 1
	badge.position = at+Vector3(0,2.39,.38)
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for j in range(3):
		glow(room,at+Vector3(-.18+j*.18,2.22,.50),Vector3(.10,.072,.105),tint)

func build_room():
	room = Node3D.new()
	world.add_child(room)
	room.position = ORIGIN
	room_light.background_mode = Environment.BG_COLOR
	room_light.background_color = Color("#25313b")
	room_light.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	room_light.ambient_light_color = Color("#c9ddd9")
	room_light.ambient_light_energy = .49
	var framing := Color("#56676d")
	var work_deck := Color("#414e55")
	var hull_tint := Color("#30464f")
	world.room_piece(room,Vector3(0,-.22,0),Vector3(6.70,.43,5.63),hull_tint)
	world.room_piece(room,Vector3(0,-.09,0),Vector3(6.78,.14,5.70),framing)
	world.room_piece(room,Vector3(0,.004,0),Vector3(6.10,.07,5.15),work_deck)
	world.room_piece(room,Vector3(0,1.22,-2.61),Vector3(6.15,2.44,.22),hull_tint)
	world.room_piece(room,Vector3(-3.08,.81,-.94),Vector3(.24,1.62,3.37),hull_tint.darkened(.14))
	build_chart_room()
	side_rail = world.room_piece(room,Vector3(3.11,.28,2.03),Vector3(.18,.52,1.16),framing)
	world.room_piece(room,Vector3(3.11,.28,-.60),Vector3(.18,.52,4.10),framing)
	build_alcove()
	world.room_piece(room,Vector3(0,2.49,-2.56),Vector3(6.41,.16,.37),framing)
	for x in [-2.82,-1.29,1.29,2.82]:
		var brace: MeshInstance3D = world.room_piece(room,Vector3(x,1.21,-2.43),Vector3(.19,2.43,.27),framing)
		brace.rotation.z = -.085*signf(x)
	for x in [-2.03,0.0,2.03]:
		world.room_piece(room,Vector3(x,1.29,-2.45),Vector3(1.48,2.16,.086),hull_tint.lightened(.09))
		world.room_piece(room,Vector3(x,.63,-2.395),Vector3(1.11,.80,.061),hull_tint.darkened(.18))
		glow(room,Vector3(x,2.38,-2.36),Vector3(1.12,.036,.035),Color("#7ab5b1"))
	for side in [-1.0,1.0]:
		var edge: float = side*2.56
		glow(room,Vector3(edge,.049,.98),Vector3(.045,.016,2.75),Color("#70a8a1"))
		for row in range(5):
			world.room_piece(room,Vector3(side*1.26,.042,-1.66+row*.87),Vector3(2.39,.019,.78),work_deck.lightened(.07+.028*(row%2)))
		for row in range(4):
			world.room_piece(room,Vector3(side*.57,.062,1.55-row*.28),Vector3(.17,.016,.076),Color("#c3ac78"))
	for x in [-.20,0.0,.20]:
		glow(room,Vector3(x,.057,1.68),Vector3(.072,.021,.29),LIGHT)
	build_tube(RESPAWN_TUBE,LIGHT,"RECOVERY")
	build_tube(TELEPORT_TUBE,VIOLET,"RELAY")
	world.room_piece(room,Vector3(0,.50,-2.11),Vector3(1.79,1,.74),DARK)
	world.room_piece(room,Vector3(0,1.02,-2.06),Vector3(1.94,.12,.84),METAL)
	world.room_piece(room,Vector3(0,1.37,-2.26),Vector3(1.42,.60,.16),DARK)
	glow(room,Vector3(0,1.39,-2.16),Vector3(1.14,.34,.045),Color("#58aeb9"))
	world.technology.attach_workbench(room,Vector3(0,1.10,-1.88))
	for row in range(3):
		glow(room,Vector3(-.31,1.32+row*.075,-2.125),Vector3(.31+row*.055,.028,.027),Color("#a7eef2"))
	var workstation_label := Label3D.new()
	room.add_child(workstation_label)
	workstation_label.text = "WORKSTATION"
	workstation_label.font_size = 44
	workstation_label.pixel_size = .0068
	workstation_label.outline_size = 1
	workstation_label.modulate = Color("#b7dce0")
	workstation_label.position = Vector3(0,1.81,-1.95)
	world.room_piece(room,LOCKBOX+Vector3(0,.35,0),Vector3(1.25,.65,.79),DARK)
	world.room_piece(room,LOCKBOX+Vector3(0,.70,0),Vector3(1.26,.12,.81),METAL)
	glow(room,LOCKBOX+Vector3(0,.52,.405),Vector3(.25,.12,.037),LIGHT)
	for side in [-1.0,1.0]:
		world.room_piece(room,LOCKBOX+Vector3(side*.47,.46,.41),Vector3(.13,.50,.071),framing)
	build_hatch(room,HATCH,.11)
	var lamp := OmniLight3D.new()
	room.add_child(lamp)
	lamp.position = Vector3(1.0,3.0,.5)
	lamp.light_color = Color("#c8e7d9")
	lamp.light_energy = .86
	lamp.omni_range = 9
	room.hide()

func build_chart_room():
	var deck := Color("#3d5356")
	world.room_piece(room,Vector3(-5.27,-.12,0),Vector3(4.63,.25,5.16),deck)
	world.room_piece(room,Vector3(-5.27,1.04,-2.62),Vector3(4.64,2.10,.24),DARK)
	world.room_piece(room,Vector3(-7.62,.90,-.10),Vector3(.22,1.80,5.18),DARK)
	world.room_piece(room,Vector3(-5.27,.24,2.57),Vector3(4.60,.47,.15),METAL)
	for x in [-7.15,-6.24,-5.33,-4.42,-3.51]:
		glow(room,Vector3(x,.025,1.89),Vector3(.57,.023,.042),Color("#779f9c"))
	world.room_piece(room,Vector3(-6.48,.35,-2.37),Vector3(1.35,.68,.31),METAL)
	world.room_piece(room,Vector3(-4.30,.35,-2.37),Vector3(1.28,.68,.31),METAL)
	for x in [-6.95,-4.77,-3.60]:
		glow(room,Vector3(x,1.43,-2.46),Vector3(.65,.065,.035),VIOLET)
	for piece in [[.49,.65,.35,DARK],[CHART_RADIUS,.16,.79,METAL],[.94,.036,.89,Color("#163938")]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = piece[0]
		mesh.bottom_radius = piece[0]
		mesh.height = piece[1]
		mesh.radial_segments = 32
		world.mesh_at(mesh,CHART_TABLE+Vector3.UP*float(piece[2]),piece[3],room)
	# The screen on the table echoes the river and crossroads on the full map.
	for i in range(-3,4):
		var x := i*.22
		var length := sqrt(.79-x*x)*2.0
		glow(room,CHART_TABLE+Vector3(x,.913,0),Vector3(.014,.013,length),Color("#558a83"))
	for i in range(-5,6):
		var x := i*.145
		glow(room,CHART_TABLE+Vector3(x,.919,sin(x*4.0)*.22),Vector3(.15,.021,.07),LIGHT)
	var title := Label3D.new()
	room.add_child(title)
	title.position = CHART_TABLE+Vector3(0,1.28,-.8)
	title.text = "QUEST TABLE"
	title.font_size = 42
	title.pixel_size = .010
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.modulate = LIGHT
	var lamp := OmniLight3D.new()
	room.add_child(lamp)
	lamp.position = CHART_TABLE+Vector3(0,2.75,.25)
	lamp.light_color = LIGHT
	lamp.light_energy = .62
	lamp.omni_range = 5.4

func build_alcove():
	alcove = Node3D.new()
	room.add_child(alcove)
	world.room_piece(alcove,Vector3(4.10,-.12,1.67),Vector3(2.70,.23,2.02),METAL)
	world.room_piece(alcove,Vector3(4.10,.72,.68),Vector3(2.70,1.44,.13),DARK)
	world.room_piece(alcove,Vector3(5.44,.56,1.68),Vector3(.16,1.12,2.0),DARK)
	world.room_piece(alcove,Vector3(4.49,.40,1.10),Vector3(1.12,.78,.56),METAL)
	glow(alcove,Vector3(4.49,.92,1.12),Vector3(.68,.24,.14),VIOLET)
	glow(alcove,Vector3(3.48,.012,2.17),Vector3(.95,.029,.10),LIGHT)
	alcove.hide()

func sync_alcove():
	var installed: bool = world.neith.has_gear(world.neith.RELAY_ALCOVE)
	alcove.visible = installed
	side_rail.visible = not installed

func build_crash_props():
	hull = Node3D.new()
	world.add_child(hull)
	world.ball(Vector3.ZERO,Vector3(1.95,2.86,1.68),Color("#8daaa0"),hull)
	world.ball(Vector3(0,.31,.62),Vector3(1.46,1.27,.58),DARK,hull)
	world.ball(Vector3(0,.49,.92),Vector3(1.02,.28,.07),LIGHT,hull)
	for x in [-.94,.94]:
		world.room_piece(hull,Vector3(x,-.46,0),Vector3(.33,1.38,.91),DARK)
		glow(hull,Vector3(x,-.99,0),Vector3(.25,.20,.62),VIOLET)
	exhaust = Node3D.new()
	hull.add_child(exhaust)
	for i in range(7):
		var scale := 1.0-i*.11
		var flame: MeshInstance3D = world.ball(Vector3(0,-1.25-i*.54,-.03*i),Vector3(.72,1.38,.53)*scale,Color("#6ccfff").lerp(Color("#edbd75"),i/6.0),exhaust)
		flame.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring := TorusMesh.new()
	ring.inner_radius = .78
	ring.outer_radius = .92
	ring.rings = 20
	ring.ring_segments = 8
	impact_ring = world.mesh_at(ring,HOLE+Vector3.UP*.11,Color("#d6bd8f"))
	impact_ring.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	impact_ring.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(15):
		var cloud: MeshInstance3D = world.ball(HOLE,Vector3(.9,.60,.84),Color("#c6ad84").darkened(i%4*.08))
		cloud.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dust.append(cloud)
	hull.hide()
	impact_ring.hide()
	for cloud in dust: cloud.hide()

func start_crash():
	world.house_co_owner.prepare_crash()
	crash_time = 0.0
	world.stop_player_input()
	world.alien.hide()
	world.stick_base.hide()
	world.settings_panel.hide()
	hide_actions()
	hull.show()
	exhaust.show()
	skip.show()
	flash.show()
	advance_crash(0.0)
	world.alien_status.text = "Day 1 • Crash landing"

func advance_crash(delta: float):
	crash_time += delta
	var t := clampf(crash_time/IMPACT,0,1)
	var after := maxf(0,crash_time-IMPACT)
	var flight := HOLE+Vector3(-35,31,-14)*(1-t)+Vector3(0,16*sin(t*PI),-5*sin(t*PI))
	hull.position = flight+Vector3.UP*lerpf(1.3,-2.4,smoothstep(0.0,.58,after))
	hull.rotation = Vector3(.35*sin(t*PI),t*TAU*.69,-.97+.86*t)
	exhaust.scale.y = 1.0+.16*sin(crash_time*27.0)
	hull.visible = crash_time<IMPACT+.58
	exhaust.visible = crash_time<IMPACT
	var effect := clampf(after/1.45,0,1)
	impact_ring.visible = after>0 and effect<1.0
	impact_ring.scale = Vector3(1.0+effect*5.0,.24,1.0+effect*5.0)
	impact_ring.material_override.albedo_color.a = (1.0-effect)*.62
	for i in range(dust.size()):
		var angle := i*TAU/dust.size()
		var spread := .67+effect*(2.1+float(i%4)*.53)
		dust[i].visible = after>0 and effect<1.0
		dust[i].position = HOLE+Vector3(cos(angle)*spread,.20+sin(effect*PI*.80)*(.7+float(i%5)*.23),sin(angle)*spread)
		dust[i].scale = Vector3.ONE*(.68+effect*1.70)
		dust[i].material_override.albedo_color.a = .7*(1.0-effect*effect)
	flash.color = Color("#fff1cf") if after>0 else Color.BLACK
	flash.color.a = .61*(1-smoothstep(0.0,.25,after)) if after>0 else .54*(1-smoothstep(0.0,.48,crash_time))
	var look := flight.lerp(HOLE,smoothstep(.34,.98,t))
	var pullback := 26.0-10.5*smoothstep(.12,1.0,t)
	var shake := .56*(1-smoothstep(0.0,.55,after)) if after>0 else 0.0
	if crash_time>=SETTLED:
		if world.house_co_owner.run_to_crater(delta):
			finish_crash()
			return
		look = HOLE.lerp(world.house_co_owner.person.position,.42)
	world.camera_focus = look
	world.view_camera.size = pullback
	world.view_camera.position = look+Vector3(32,71,105)+Vector3(sin(after*71.0),cos(after*59.0),0)*shake
	world.view_camera.look_at(look)

func finish_crash():
	if crash_time<0.0: return
	crash_time = -1.0
	stop_crash_visuals()
	world.house_co_owner.wait_at_crater()
	enter(RESPAWN_TUBE)
	world.recycle_notice = "The hatch leads to the surface. Someone is calling from above."
	world.recycle_notice_time = 10.0

func stop_crash_visuals():
	hull.hide()
	skip.hide()
	flash.hide()
	impact_ring.hide()
	for cloud in dust: cloud.hide()

func enter(spawn: Vector3 = HATCH):
	inside = true
	hatch_armed = false
	arrival_tube = spawn if spawn in [RESPAWN_TUBE,TELEPORT_TUBE] else Vector3.INF
	hide_actions()
	world.cancel_bus_trip()
	world.close_fishing()
	world.settings_panel.hide()
	for control in [world.inside_button,world.pickup_button,world.recycle_button,world.hat_buy]:
		control.hide()
	room.show()
	world.alien.show()
	world.alien.rotation = Vector3.ZERO
	var platform_height := .19 if arrival_tube!=Vector3.INF else 0.0
	world.teleport_player(ORIGIN+spawn+Vector3.UP*platform_height)
	world.stick_base.show()
	world.recall_button.hide()
	update_view()

func use_door():
	if crash_time>=0 or world.sleeping_transition or world.technology.panel.visible or storage.visible: return
	if world.water.in_recovery() or world.cliff_fall_elapsed>=0: return
	if world.wall_map_open or world.options_menu.visible or world.load_menu.visible or world.house_co_owner.panel.visible: return
	if inside:
		close()
		if world.starter_home:
			world.open_interior()
			world.teleport_player(world.interior_origin+HOME_HATCH+Vector3(0,0,.63))
		else:
			world.teleport_player(EXIT)
			world.view_camera.size = 17.0
			world.follow_player(0.0)
			world.house_co_owner.greet_at_crater()
	elif world.technology.outdoor_safe() and not world.starter_home and world.alien.position.distance_to(EXIT)<1.6:
		enter()

func tap_hatch(screen: Vector2) -> bool:
	if not world.technology.field_safe() or storage.visible or crash_time>=0.0: return false
	var target := HOLE
	if inside:
		target = ORIGIN+HATCH
		if world.alien.position.distance_to(target)>1.45: return false
	elif world.inside_mode:
		if not near_home_hatch(): return false
		target = world.interior_origin+HOME_HATCH
	elif not world.technology.outdoor_safe() or world.starter_home or world.alien.position.distance_to(EXIT)>=1.6:
		return false
	if world.view_camera.unproject_position(target).distance_to(screen)>42.0: return false
	if world.inside_mode: use_home_hatch()
	else: use_door()
	return true

func use_home_hatch():
	if not world.inside_mode or not world.technology.field_safe() or world.technology.panel.visible: return
	if not near_home_hatch(): return
	world.close_interior()
	world.at_home_mode = false
	world.apply_home_actions(["","",""])
	enter()

func near_home_hatch() -> bool:
	return world.alien.position.distance_to(world.interior_origin+HOME_HATCH)<.81

func use_station():
	if not inside or world.technology.panel.visible or storage.visible: return
	var p: Vector3 = world.alien.position-ORIGIN
	if near_chart(p):
		world.technology.chart.open()
	elif near_workstation(p):
		world.technology.use_pod_workstation()
	elif near_alcove(p):
		world.neith.show_alcove()
	elif near_lockbox(p):
		open_storage()

func hide_actions():
	door.hide()
	station.hide()

func close():
	if inside: world.recall_button.show()
	if world.view_camera.environment==room_light: world.view_camera.environment = null
	inside = false
	arrival_tube = Vector3.INF
	room.hide()
	hide_actions()
	world.recall_button.text = "Return to Escape Pod"

func reset():
	close()
	close_storage()
	crash_time = -1.0
	stop_crash_visuals()

func update_view():
	world.view_camera.environment = room_light
	world.recall_button.hide()
	door.text = "Climb upstairs" if world.starter_home else "Climb to the lot"
	if not storage.visible and not world.technology.panel.visible: door.show()
	var local_x: float = world.alien.position.x-ORIGIN.x
	var focus := ORIGIN+Vector3(clampf(local_x*.52,-3.25,.72 if alcove.visible else 0.0),.4,0)
	world.view_camera.size = 11.2 if local_x< -2.0 or alcove.visible else 9.5
	world.view_camera.position = focus+Vector3(4,8.6,12)
	world.view_camera.look_at(focus)
	world.alien_status.text = "Escape pod"
	world.refresh_recycling_hud()

func update_room(delta: float):
	var motion: Vector2 = (world.stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var right: Vector3 = world.view_camera.global_transform.basis.x
	var forward: Vector3 = -world.view_camera.global_transform.basis.z
	right.y = 0
	forward.y = 0
	var direction := right.normalized()*motion.x-forward.normalized()*motion.y
	var local := walk_in_room(world.alien.position-ORIGIN,direction*delta*world.walking_pace(2.2))
	world.alien.position = ORIGIN+local
	if motion.length()>.08: world.alien.rotation.y = atan2(direction.x,direction.z)
	world.alien_stride += delta*9.0*motion.length()
	world.alien.get_node("LeftLeg").rotation.x = sin(world.alien_stride)*.55*motion.length()
	world.alien.get_node("RightLeg").rotation.x = -sin(world.alien_stride)*.55*motion.length()
	world.sync_cozy_arms(world.alien)
	if local.z<1.78: hatch_armed = true
	if hatch_armed and local.z>2.12 and absf(local.x)<.68 and direction.z>.12:
		use_door()
		return
	var near_work := near_workstation(local)
	station.visible = near_work or near_alcove(local) or near_lockbox(local) or near_chart(local)
	if near_chart(local): station.text = "Open quest table"
	else: station.text = "Read convoy archive" if near_alcove(local) else ("Use alien workstation" if near_work else "Open lockbox")
	update_view()

func near_workstation(local: Vector3) -> bool:
	return local.z>WORKBENCH_FOOTPRINT.end.y and local.distance_to(WORKSTATION)<1.02

func near_lockbox(local: Vector3) -> bool:
	return local.distance_to(LOCKBOX)<1.27

func near_alcove(local: Vector3) -> bool:
	return alcove.visible and local.x>3.13 and local.distance_to(ALCOVE_TERMINAL)<.95

func near_chart(local: Vector3) -> bool:
	return local.x< -3.67 and local.distance_to(CHART_TABLE)<1.85

func walk_in_room(local: Vector3, step: Vector3) -> Vector3:
	var sections := maxi(1,ceili(step.length()/.18))
	var stride := step/float(sections)
	for i in range(sections):
		var next := Vector3(clampf(local.x+stride.x,-7.24,5.13 if alcove.visible else 2.68),local.y,local.z)
		if room_floor_open(next): local = next
		next = Vector3(local.x,local.y,clampf(local.z+stride.z,-2.14,2.39))
		if room_floor_open(next): local = next
		if arrival_tube!=Vector3.INF and Vector2(local.x-arrival_tube.x,local.z-arrival_tube.z).length()>=TUBE_RADIUS+WALK_CLEARANCE:
			arrival_tube = Vector3.INF
			local.y = 0.0
	return local

func room_floor_open(local: Vector3) -> bool:
	var floor_point := Vector2(local.x,local.z)
	if local.x< -2.68 and local.x> -3.46 and local.z<WEST_PASSAGE: return false
	if floor_point.distance_to(Vector2(CHART_TABLE.x,CHART_TABLE.z))<CHART_RADIUS+WALK_CLEARANCE: return false
	if local.x>2.68 and (not alcove.visible or local.z<ALCOVE_DOOR): return false
	if WORKBENCH_FOOTPRINT.grow(WALK_CLEARANCE).has_point(floor_point): return false
	if LOCKBOX_FOOTPRINT.grow(WALK_CLEARANCE).has_point(floor_point): return false
	for tube in [RESPAWN_TUBE,TELEPORT_TUBE]:
		if tube!=arrival_tube and floor_point.distance_to(Vector2(tube.x,tube.z))<TUBE_RADIUS+WALK_CLEARANCE: return false
	return true

func update_outside():
	door.visible = not world.starter_home and world.alien.position.distance_to(EXIT)<1.55 and world.technology.outdoor_safe()
	door.text = "Climb into the pod"

func open_storage():
	hide_actions()
	world.stop_player_input()
	world.stick_base.hide()
	world.settings_panel.hide()
	build_storage_rows()
	storage.show()

func close_storage():
	if not storage.visible: return
	storage.hide()
	world.stick_base.show()
	world.stop_player_input()

func build_storage_rows():
	for child in stock_rows.get_children():
		stock_rows.remove_child(child)
		child.queue_free()
	for i in range(STORAGE_NAMES.size()):
		var on_hand := carry_count(i)
		var row := HBoxContainer.new()
		stock_rows.add_child(row)
		var description := Label.new()
		description.text = "%s\nBag %d   •   Lockbox %d" % [STORAGE_NAMES[i],on_hand,stored_items[i]]
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(description)
		var store_one := storage.button(row,"Store 1")
		store_one.disabled = on_hand==0
		store_one.pressed.connect(move_item.bind(i,true))
		var retrieve := storage.button(row,"Take 1")
		retrieve.disabled = stored_items[i]==0 or (i<2 and world.litter_count()>=30)
		retrieve.pressed.connect(move_item.bind(i,false))
	if world.adventure.has_uninstalled_regulator():
		var stowed: bool = world.adventure.quarry.regulator_stowed
		var regulator := storage.button(stock_rows,"Take fuel regulator" if stowed else "Hide fuel regulator")
		regulator.pressed.connect(move_regulator.bind(not stowed))

func move_regulator(deposit: bool):
	if not inside or not storage.visible or not near_lockbox(world.alien.position-ORIGIN): return
	if not world.adventure.has_uninstalled_regulator() or world.adventure.quarry.regulator_stowed==deposit: return
	world.adventure.quarry.stash(deposit)
	build_storage_rows()

func carry_count(i: int) -> int:
	match i:
		0,1: return world.collected_litter[i+2]
		2: return world.fishing_bait
		3: return world.peanut_butter_bait
	return 0

func move_item(i: int, deposit: bool):
	if not inside or not storage.visible or i not in range(STORAGE_NAMES.size()): return
	var source := carry_count(i) if deposit else int(stored_items[i])
	if source<=0 or (not deposit and i<2 and world.litter_count()>=30): return
	var movement := 1 if deposit else -1
	match i:
		0,1: world.collected_litter[i+2] -= movement
		2: world.fishing_bait -= movement
		3: world.peanut_butter_bait -= movement
	stored_items[i] += movement
	world.refresh_recycling_hud()
	build_storage_rows()

func valid_storage(data: Variant) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	var items: Variant = data.get("supplies",data.get("items"))
	if not items is Array or items.size()!=STORAGE_NAMES.size(): return false
	for value in items:
		if not value is int or value<0: return false
	return true

func snapshot() -> Dictionary:
	return {"supplies":stored_items.duplicate()}

func restore(data: Dictionary):
	if data.has("supplies"):
		stored_items = data.supplies.duplicate()
	else:
		var old_items: Array = data.get("items",[0,0,0,0])
		stored_items = [0,0,old_items[3],0]
	sync_surface()
