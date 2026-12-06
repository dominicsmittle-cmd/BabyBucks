extends RefCounted

const HOLE := Vector3(-2,0,-14)
const OPENING := Vector2(1.23,.94)
const EXIT := HOLE+Vector3(0,0,2.23)
const ORIGIN := Vector3(-110,0,325)
const HOME_HATCH := Vector3(0,0,0)
const HATCH := Vector3(0,0,3.53)
const DECK_BOUNDS := Rect2(-7.45,-2.20,10.63,6.14)
const CAMERA_FOCUS := Vector3(-1.38,.46,.76)
const CAMERA_OFFSET := Vector3(3.85,11.0,13.1)
const CAMERA_SCALE := 12.25
const WORKSTATION := Vector3(0,0,-1.34)
const RADIO := Vector3(2.73,0,.80)
const ALCOVE_TERMINAL := Vector3(4.49,0,2.69)
const ALCOVE_DOOR := 1.77
const CHART_TABLE := Vector3(-5.17,0,-.17)
const CHART_RADIUS := 1.05
const RESPAWN_TUBE := Vector3(-2.09,0,-1.61)
const TELEPORT_TUBE := Vector3(2.09,0,-1.61)
const WORKBENCH_FOOTPRINT := Rect2(-.97,-2.48,1.94,.84)
const RADIO_FOOTPRINT := Rect2(2.15,.43,1.17,.74)
const WALK_CLEARANCE := .25
const TUBE_RADIUS := .69
const METAL := Color("#53796e")
const DARK := Color("#273a3b")
const LIGHT := Color("#99f6d5")
const VIOLET := Color("#b0a1ff")
const IMPACT := 2.3
const SETTLED := 3.8
const LEGACY_SUPPLY_COUNT := 4

var world: Node3D
var room: Node3D
var alcove: Node3D
var side_rail: MeshInstance3D
var room_light := Environment.new()
var surface_offset := Vector3.ZERO
var crater: Node3D
var crater_art: Node3D
var hull: Node3D
var exhaust: Node3D
var impact_ring: MeshInstance3D
var dust: Array[MeshInstance3D] = []
var flash: ColorRect
var skip: Button
var door: Button
var station: Button
var inside := false
var visiting_partner := false
var link_armed := false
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
	rebuild_crater()

func rebuild_crater():
	if is_instance_valid(crater_art):
		crater_art.hide()
		crater_art.queue_free()
	crater_art = Node3D.new()
	crater.add_child(crater_art)
	make_crater(crater_art,surface_offset!=Vector3.ZERO)

func make_crater(parent: Node3D, over_ground: bool = false):
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(40):
		var angle := float(i)*TAU/40.0
		var next := float(i+1)*TAU/40.0
		var rim := .023 if over_ground else -.04
		var a := Vector3(cos(angle)*OPENING.x,rim,sin(angle)*OPENING.y)
		var b := Vector3(cos(next)*OPENING.x,rim,sin(next)*OPENING.y)
		for p in [a,b,Vector3(0,.004 if over_ground else -.98,0)]:
			shape.set_normal(Vector3.UP)
			shape.set_color(Color("#49372a") if p.y==rim else Color("#1e1b1a"))
			shape.add_vertex(p)
	var earth: MeshInstance3D = world.mesh_at(shape.commit(),Vector3.ZERO,Color.WHITE,parent)
	earth.material_override.vertex_color_use_as_albedo = true
	earth.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	earth.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(17):
		var angle := float(i)*TAU/17.0
		var p := Vector3(cos(angle)*(OPENING.x+.15),.014,sin(angle)*(OPENING.y+.12))
		world.ball(p,Vector3(.47+.13*sin(i),.19,.34),Color("#716046").darkened(float(i%4)*.09),parent)

func move_surface(offset: Vector3):
	if offset==surface_offset: return
	surface_offset = offset
	crater.position = hole()
	rebuild_crater()
	impact_ring.position = hole()+Vector3.UP*.11

func hole() -> Vector3:
	return HOLE+surface_offset

func surface_exit() -> Vector3:
	return EXIT+surface_offset

func blocks_surface(point: Vector2, previous: Vector2) -> bool:
	if world.starter_home: return false
	var center := hole()
	var bounds := Rect2(Vector2(center.x,center.z)-OPENING*.72,OPENING*1.44).grow(.23)
	return bounds.has_point(point) and not bounds.has_point(previous)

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
	var steel := Color("#56747c")
	var edge := Color("#2b4553")
	world.room_piece(room,Vector3(-2.15,-.26,.85),Vector3(11.50,.48,6.98),edge)
	world.room_piece(room,Vector3(-2.15,-.067,.85),Vector3(11.42,.14,6.91),steel)
	for column in range(11):
		var x := -7.16+column*1.004
		var tint := Color("#456062") if column<5 else Color("#465862")
		for row in range(6):
			var z := -1.97+row*1.00
			world.room_piece(room,Vector3(x,.016,z),Vector3(.956,.042,.954),tint.lightened(.04*(row%2)))
	world.room_piece(room,Vector3(-2.15,1.07,-2.53),Vector3(11.5,2.14,.24),edge)
	world.room_piece(room,Vector3(-2.15,2.15,-2.47),Vector3(11.56,.15,.42),steel)
	world.room_piece(room,Vector3(-7.82,.66,.85),Vector3(.20,1.32,6.72),edge)
	world.room_piece(room,Vector3(3.51,.32,-.60),Vector3(.20,.64,4.13),steel)
	side_rail = world.room_piece(room,Vector3(3.51,.24,2.85),Vector3(.20,.48,2.78),steel)
	for x in [-7.64,-6.68,-4.36,-2.94,-1.26,1.26,3.35]:
		world.room_piece(room,Vector3(x,1.07,-2.34),Vector3(.17,2.14,.16),steel)
	for x in [-5.55,-3.75,-2.04,0.0,2.03]:
		glow(room,Vector3(x,1.91,-2.36),Vector3(1.14,.037,.033),LIGHT)
	for span in [Vector3(-4.41,.061,3.72),Vector3(1.88,.061,3.72)]:
		glow(room,span,Vector3(2.55,.020,.040),Color("#7eaeb7"))
	for x in [-.42,.42]:
		for row in range(3):
			glow(room,Vector3(x,.045,2.11+row*.27),Vector3(.142,.015,.077),Color("#dfbd7a"))
	build_chart_room()
	build_alcove()
	build_tube(RESPAWN_TUBE,LIGHT,"RECOVERY")
	build_tube(TELEPORT_TUBE,VIOLET,"RELAY")
	build_repair_console()
	build_convoy_radio()
	build_hatch(room,HATCH,.08)
	var lamp := OmniLight3D.new()
	room.add_child(lamp)
	lamp.position = Vector3(1.0,3.2,1.0)
	lamp.light_color = Color("#c8e7d9")
	lamp.light_energy = .88
	lamp.omni_range = 9
	room.hide()

func build_repair_console():
	var casing := Color("#2b454f")
	var rail := Color("#7899aa")
	var amber := Color("#f1ba71")
	world.room_piece(room,Vector3(0,.46,-2.12),Vector3(1.37,.92,.57),casing)
	world.room_piece(room,Vector3(0,.96,-2.08),Vector3(1.90,.16,.74),rail)
	world.room_piece(room,Vector3(0,1.48,-2.30),Vector3(1.88,1.00,.18),casing)
	for x in [-.84,.84]:
		world.room_piece(room,Vector3(x,.55,-2.09),Vector3(.14,1.1,.61),rail)
		glow(room,Vector3(x,.53,-1.777),Vector3(.055,.43,.018),amber)
		glow(room,Vector3(x,1.52,-2.192),Vector3(.053,.63,.024),LIGHT)
	for x in [-.55,-.34,.34,.55]:
		glow(room,Vector3(x,.37,-1.822),Vector3(.10,.048,.017),Color("#527b8e"))
	world.technology.attach_workbench(room,Vector3(0,1.20,-2.174))
	var label := Label3D.new()
	room.add_child(label)
	label.text = "SHIP REPAIR"
	label.modulate = LIGHT
	label.position = Vector3(0,2.05,-2.21)
	label.pixel_size = .0075
	label.font_size = 44
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func build_convoy_radio():
	var body := Color("#41465b")
	world.room_piece(room,RADIO+Vector3(0,.31,0),Vector3(1.06,.62,.66),body)
	world.room_piece(room,RADIO+Vector3(0,.65,0),Vector3(1.13,.10,.73),Color("#777590"))
	world.room_piece(room,RADIO+Vector3(-.10,.85,-.05),Vector3(.75,.31,.30),body)
	glow(room,RADIO+Vector3(-.13,.88,.11),Vector3(.54,.115,.022),VIOLET)
	for x in [-.32,-.22,-.12,-.02,.08]:
		glow(room,RADIO+Vector3(x,.88,.13),Vector3(.027,.052+.033*cos(x*27.0),.016),LIGHT)
	var aerial: MeshInstance3D = world.room_piece(room,RADIO+Vector3(.35,.97,-.16),Vector3(.046,.58,.048),METAL)
	aerial.rotation.z = -.34
	world.ball(RADIO+Vector3(.44,1.26,-.16),Vector3(.11,.11,.11),VIOLET,room)
	var label := Label3D.new()
	room.add_child(label)
	label.text = "NEITH RADIO"
	label.modulate = VIOLET
	label.position = RADIO+Vector3(0,1.43,-.16)
	label.pixel_size = .006
	label.font_size = 37
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func build_chart_room():
	for x in [-7.02,-3.35]:
		glow(room,Vector3(x,.047,.35),Vector3(.045,.028,3.29),LIGHT)
	for x in [-6.58,-5.18,-3.78]:
		world.room_piece(room,Vector3(x,.35,-2.39),Vector3(1.13,.61,.27),METAL)
		glow(room,Vector3(x,.60,-2.24),Vector3(.42,.046,.018),VIOLET)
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
	world.room_piece(alcove,Vector3(4.48,-.12,2.84),Vector3(1.94,.24,2.85),METAL)
	world.room_piece(alcove,Vector3(4.49,.62,1.43),Vector3(1.93,1.24,.14),DARK)
	world.room_piece(alcove,Vector3(5.49,.42,2.84),Vector3(.15,.84,2.8),DARK)
	world.room_piece(alcove,Vector3(4.49,.35,1.78),Vector3(1.09,.68,.48),METAL)
	glow(alcove,Vector3(4.49,.73,1.83),Vector3(.68,.20,.13),VIOLET)
	glow(alcove,Vector3(3.55,.025,2.82),Vector3(.056,.029,1.21),LIGHT)
	alcove.hide()

func sync_alcove():
	var installed: bool = not visiting_partner and world.neith.has_gear(world.neith.RELAY_ALCOVE)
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
	close()
	world.recall_button.hide()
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
	world.alien_status.text = "Crash landing • Player 2" if surface_offset!=Vector3.ZERO else "Day 1 • Crash landing"

func advance_crash(delta: float):
	crash_time += delta
	var t := clampf(crash_time/IMPACT,0,1)
	var after := maxf(0,crash_time-IMPACT)
	var flight := hole()+Vector3(-35,31,-14)*(1-t)+Vector3(0,16*sin(t*PI),-5*sin(t*PI))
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
		dust[i].position = hole()+Vector3(cos(angle)*spread,.20+sin(effect*PI*.80)*(.7+float(i%5)*.23),sin(angle)*spread)
		dust[i].scale = Vector3.ONE*(.68+effect*1.70)
		dust[i].material_override.albedo_color.a = .7*(1.0-effect*effect)
	flash.color = Color("#fff1cf") if after>0 else Color.BLACK
	flash.color.a = .61*(1-smoothstep(0.0,.25,after)) if after>0 else .54*(1-smoothstep(0.0,.48,crash_time))
	var look := flight.lerp(hole(),smoothstep(.34,.98,t))
	var pullback := 26.0-10.5*smoothstep(.12,1.0,t)
	var shake := .56*(1-smoothstep(0.0,.55,after)) if after>0 else 0.0
	if crash_time>=SETTLED:
		if world.house_co_owner.run_to_crater(delta):
			finish_crash()
			return
		look = hole().lerp(world.house_co_owner.person.position,.42)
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
	exhaust.hide()
	skip.hide()
	flash.hide()
	impact_ring.hide()
	for cloud in dust: cloud.hide()

func enter(spawn: Vector3 = HATCH, visiting: bool = false):
	inside = true
	visiting_partner = visiting
	link_armed = spawn!=TELEPORT_TUBE
	sync_alcove()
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
	if crash_time>=0 or world.sleeping_transition or world.technology.panel.visible: return
	if world.water.in_recovery() or world.cliff_fall_elapsed>=0: return
	if world.wall_map_open or world.options_menu.visible or world.load_menu.visible or world.house_co_owner.panel.visible: return
	if inside:
		var partner_exit: Vector3 = world.pod_link.partner_access() if visiting_partner else Vector3.INF
		close()
		if partner_exit.is_finite():
			world.teleport_player(partner_exit)
			world.view_camera.size = 17.0
			world.follow_player(0.0)
		elif world.starter_home:
			world.open_interior()
			world.teleport_player(world.interior_origin+HOME_HATCH+Vector3(0,0,.63))
		else:
			world.teleport_player(surface_exit())
			world.view_camera.size = 17.0
			world.follow_player(0.0)
			world.house_co_owner.greet_at_crater()
	elif near_partner_hatch():
		enter(HATCH,true)
	elif world.technology.outdoor_safe() and not world.starter_home and world.alien.position.distance_to(surface_exit())<1.6:
		enter()

func tap_hatch(screen: Vector2) -> bool:
	if not world.technology.field_safe() or crash_time>=0.0: return false
	var target := hole()
	if inside:
		target = ORIGIN+HATCH
		if world.alien.position.distance_to(target)>1.45: return false
	elif world.inside_mode:
		if not near_home_hatch(): return false
		target = world.interior_origin+HOME_HATCH
	elif near_partner_hatch():
		target = world.pod_link.partner_access()
	elif not world.technology.outdoor_safe() or world.starter_home or world.alien.position.distance_to(surface_exit())>=1.6:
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
	if not inside or world.technology.panel.visible: return
	var p: Vector3 = world.alien.position-ORIGIN
	if ready_to_link(p) and world.technology.field_safe():
		enter(TELEPORT_TUBE,not visiting_partner)
	elif visiting_partner:
		return
	elif near_chart(p):
		world.technology.chart.open()
	elif near_workstation(p):
		world.technology.use_pod_workstation()
	elif near_alcove(p):
		world.neith.show_alcove()
	elif near_radio(p):
		world.neith.show_board()

func hide_actions():
	door.hide()
	station.hide()

func close():
	if inside: world.recall_button.show()
	if world.view_camera.environment==room_light: world.view_camera.environment = null
	inside = false
	visiting_partner = false
	link_armed = false
	arrival_tube = Vector3.INF
	room.hide()
	hide_actions()
	world.recall_button.text = "Return to Escape Pod"

func reset():
	close()
	crash_time = -1.0
	stop_crash_visuals()

func update_view():
	world.view_camera.environment = room_light
	world.recall_button.hide()
	door.text = "Climb to their lot" if visiting_partner else ("Climb upstairs" if world.starter_home else "Climb to the lot")
	if not world.technology.panel.visible: door.show()
	var focus := ORIGIN+CAMERA_FOCUS
	world.view_camera.size = CAMERA_SCALE
	world.view_camera.position = focus+CAMERA_OFFSET
	world.view_camera.look_at(focus)
	world.alien_status.text = partner_pod_name() if visiting_partner else "Escape pod"
	world.refresh_recycling_hud()

func update_room(delta: float):
	var motion: Vector2 = (world.stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var right: Vector3 = world.view_camera.global_transform.basis.x
	var forward: Vector3 = -world.view_camera.global_transform.basis.z
	right.y = 0
	forward.y = 0
	var direction := right.normalized()*motion.x-forward.normalized()*motion.y
	var local := walk_in_room(world.alien.position-ORIGIN,direction*delta*world.walking_pace(2.2))
	if tube_distance(local,TELEPORT_TUBE)>=TUBE_RADIUS+WALK_CLEARANCE: link_armed = true
	world.alien.position = ORIGIN+local
	if motion.length()>.08: world.alien.rotation.y = atan2(direction.x,direction.z)
	world.alien_stride += delta*9.0*motion.length()
	world.alien.get_node("LeftLeg").rotation.x = sin(world.alien_stride)*.55*motion.length()
	world.alien.get_node("RightLeg").rotation.x = -sin(world.alien_stride)*.55*motion.length()
	world.sync_cozy_arms(world.alien)
	if local.z<HATCH.z-.54: hatch_armed = true
	if hatch_armed and local.z>HATCH.z-.12 and absf(local.x)<.68 and direction.z>.12:
		use_door()
		return
	update_station_prompt(local)
	update_view()

func update_station_prompt(local: Vector3):
	if ready_to_link(local):
		station.text = "Travel to your pod" if visiting_partner else "Travel to "+partner_pod_name()
		station.show()
		return
	var near_work := near_workstation(local)
	station.visible = not visiting_partner and (near_work or near_alcove(local) or near_radio(local) or near_chart(local))
	if near_chart(local): station.text = "Open quest table"
	else: station.text = "Read convoy archive" if near_alcove(local) else ("Open ship repair" if near_work else "Tune Neith radio")

func partner_pod_name() -> String:
	return "Player 1’s pod" if world.lan_coop.is_guest() else "Player 2’s pod"

func tube_distance(local: Vector3, tube: Vector3) -> float:
	return Vector2(local.x-tube.x,local.z-tube.z).length()

func ready_to_link(local: Vector3) -> bool:
	return link_armed and tube_distance(local,TELEPORT_TUBE)<TUBE_RADIUS and world.pod_link.linked() \
		and world.pod_link.partner_access().is_finite()

func near_partner_hatch() -> bool:
	return world.pod_link.linked() and world.technology.outdoor_safe() \
		and world.alien.position.distance_to(world.pod_link.partner_access())<1.55

func near_workstation(local: Vector3) -> bool:
	return not visiting_partner and local.z>WORKBENCH_FOOTPRINT.end.y and local.distance_to(WORKSTATION)<1.02

func near_radio(local: Vector3) -> bool:
	return not visiting_partner and local.distance_to(RADIO)<1.23

func near_alcove(local: Vector3) -> bool:
	return alcove.visible and local.x>3.13 and local.distance_to(ALCOVE_TERMINAL)<.95

func near_chart(local: Vector3) -> bool:
	return not visiting_partner and local.distance_to(CHART_TABLE)<1.91

func walk_in_room(local: Vector3, step: Vector3) -> Vector3:
	var sections := maxi(1,ceili(step.length()/.18))
	var stride := step/float(sections)
	for i in range(sections):
		var next := Vector3(clampf(local.x+stride.x,DECK_BOUNDS.position.x,5.19 if alcove.visible else DECK_BOUNDS.end.x),local.y,local.z)
		if room_floor_open(next): local = next
		next = Vector3(local.x,local.y,clampf(local.z+stride.z,DECK_BOUNDS.position.y,DECK_BOUNDS.end.y))
		if room_floor_open(next): local = next
		if arrival_tube!=Vector3.INF and Vector2(local.x-arrival_tube.x,local.z-arrival_tube.z).length()>=TUBE_RADIUS+WALK_CLEARANCE:
			arrival_tube = Vector3.INF
			local.y = 0.0
	if arrival_tube==Vector3.INF and world.pod_link.linked():
		local.y = .19 if tube_distance(local,TELEPORT_TUBE)<TUBE_RADIUS else 0.0
	return local

func room_floor_open(local: Vector3) -> bool:
	var floor_point := Vector2(local.x,local.z)
	if floor_point.distance_to(Vector2(CHART_TABLE.x,CHART_TABLE.z))<CHART_RADIUS+WALK_CLEARANCE: return false
	if local.x>DECK_BOUNDS.end.x and (not alcove.visible or local.z<ALCOVE_DOOR): return false
	if alcove.visible and Rect2(3.93,1.47,1.12,.56).grow(WALK_CLEARANCE).has_point(floor_point): return false
	if WORKBENCH_FOOTPRINT.grow(WALK_CLEARANCE).has_point(floor_point): return false
	if RADIO_FOOTPRINT.grow(WALK_CLEARANCE).has_point(floor_point): return false
	for tube in [RESPAWN_TUBE,TELEPORT_TUBE]:
		if tube==TELEPORT_TUBE and world.pod_link.linked(): continue
		if tube!=arrival_tube and floor_point.distance_to(Vector2(tube.x,tube.z))<TUBE_RADIUS+WALK_CLEARANCE: return false
	return true

func update_outside():
	var partner := near_partner_hatch()
	door.visible = partner or (not world.starter_home and world.alien.position.distance_to(surface_exit())<1.55 and world.technology.outdoor_safe())
	door.text = "Climb into "+partner_pod_name() if partner else "Climb into the pod"

func valid_legacy_storage(data: Variant) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	var items: Variant = data.get("supplies",data.get("items"))
	if not items is Array or items.size()!=LEGACY_SUPPLY_COUNT: return false
	for value in items:
		if not value is int or value<0: return false
	return true

func return_legacy_supplies(data: Dictionary):
	if data.has("supplies"):
		var supplies: Array = data.supplies
		world.collected_litter[2] += supplies[0]
		world.collected_litter[3] += supplies[1]
		world.fishing_bait += supplies[2]
		world.peanut_butter_bait += supplies[3]
	elif data.has("items"):
		# The earliest storage format mapped only its last entry to active inventory.
		world.fishing_bait += int(data.items[3])
