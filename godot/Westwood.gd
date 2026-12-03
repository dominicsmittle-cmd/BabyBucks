extends RefCounted

const PREVIOUS_OFFSET := Vector3(-35,0,-47)
const OFFSET := Vector3(-63,0,-61)
const OLD_PROPERTY := Rect2(-184,-131,91,45)
const PROPERTY := Rect2(OLD_PROPERTY.position+Vector2(OFFSET.x,OFFSET.z),OLD_PROPERTY.size)
const PREVIOUS_PROPERTY := Rect2(OLD_PROPERTY.position+Vector2(PREVIOUS_OFFSET.x,PREVIOUS_OFFSET.z),OLD_PROPERTY.size)
const NORTH_GAP := Vector3(-149.4,0,-131)+OFFSET
const FRONT_GATE := Vector3(-119,0,-86)+OFFSET
const SIDE_GAP := Vector3(-184,0,-108.5)+OFFSET
const GATE_HALF_WIDTH := 2.2
const HOST_ROUTE := [FRONT_GATE+Vector3(4.6,0,2.5),FRONT_GATE+Vector3(7.6,0,2.5)]
const CACHE_MASK := 15
const WALK_RANGE := 9.5
const SNEAK_RANGE := 4.8
const CONE_HALF_ANGLE := .73
const CACHES := [
	{"position":Vector3(-174,0,-109)+OFFSET,"title":"Watch case","item":1,"count":2},
	{"position":Vector3(-158,0,-105)+OFFSET,"title":"Sealed DVD set","item":0,"count":4},
	{"position":Vector3(-132,0,-97)+OFFSET,"title":"Designer collectibles","item":2,"count":2},
	{"position":Vector3(-102,0,-110)+OFFSET,"title":"Estate gift box","item":2,"count":2},
]
const PATROLS := [
	[Vector3(-169,0,-95)+OFFSET,Vector3(-148,0,-95)+OFFSET,Vector3(-148,0,-98.8)+OFFSET,Vector3(-165,0,-98.8)+OFFSET],
	[Vector3(-128,0,-94)+OFFSET,Vector3(-108,0,-94)+OFFSET,Vector3(-106,0,-103.5)+OFFSET,Vector3(-127,0,-103.5)+OFFSET],
	[Vector3(-150,0,-113)+OFFSET,Vector3(-132,0,-113)+OFFSET,Vector3(-115,0,-112)+OFFSET,Vector3(-135,0,-109)+OFFSET],
]

var world: Node3D
var guards: Array[Dictionary] = []
var gates: Array[Node3D] = []
var host: Node3D
var host_stop := 1
var host_pause := 3.5
var finds: Array[Node3D] = []
var cones: Array[MeshInstance3D] = []
var sneak_button: Button
var loot_button: Button
var sneaking := false
var nearby_cache := -1
var detection_mesh: Mesh

static func inside(p: Vector3) -> bool:
	return PROPERTY.has_point(Vector2(p.x,p.z))

static func nearby(p: Vector3) -> bool:
	return PROPERTY.grow(6.0).has_point(Vector2(p.x,p.z))

static func build_estate(game: Node3D):
	var first := game.get_child_count()
	var lane := PackedVector3Array([Vector3(-119,0,-86),Vector3(-119,0,-88),Vector3(-121,0,-92),Vector3(-130,0,-94),Vector3(-150,0,-94.7),Vector3(-176,0,-94)])
	game.town_strip(lane,3.22,.055,Color("#b8b19c"))
	game.town_strip(lane,2.26,.093,Color("#777982"))
	game.box(Vector3(-164,.04,-89.3),Vector3(34,.10,3.1),Color("#aba588"))
	game.box(Vector3(-185.8,.04,-96.1),Vector3(1.5,.09,24.7),Color("#a49d7e"))
	game.box(Vector3(-180.4,.054,-108.5),Vector3(8,.11,1.75),Color("#a4aa82"))
	game.destination_sign("WESTWOOD",FRONT_GATE-OFFSET+Vector3(0,3.0,1.5),55)
	game.destination_sign("PRIVATE ESTATE",FRONT_GATE-OFFSET+Vector3(0,1.22,1.1),30)
	for pos in [
		Vector3(-119,0,-102),Vector3(-163,0,-111),Vector3(-107,0,-105),
	]:
		game.box(pos+Vector3(0,.033,0),Vector3(14,.10,4.6),Color("#b8bc9e"))
	build_fence(game)
	for i in range(4):
		var x: float = [-169.0,-147.0,-124.0,-103.5][i]
		build_mansion(game,Vector3(x,0,-122.3),i)
		town_garden(game,x,i)
	for x in [-179.0,-159.0,-135.0,-112.0,-96.0]:
		game.box(Vector3(x,.92,-101),Vector3(5.0,1.84,2.0),Color("#4e7352"))
		game.box(Vector3(x,1.85,-101),Vector3(4.8,.12,1.95),Color("#668957"))
	var fountain := CylinderMesh.new()
	fountain.top_radius = 3.25
	fountain.bottom_radius = 3.35
	fountain.height = .34
	game.mesh_at(fountain,Vector3(-137,.15,-104),Color("#c5c3ad"))
	var basin := CylinderMesh.new()
	basin.top_radius = 2.9
	basin.bottom_radius = 2.9
	basin.height = .05
	game.mesh_at(basin,Vector3(-137,.34,-104),Color("#6da8b3"))
	game.ball(Vector3(-137,.87,-104),Vector3(.36,1.05,.36),Color("#c5e2dd"))
	for x in [-173.0,-154.0,-125.0,-100.0]:
		game.box(Vector3(x,.78,-91),Vector3(.13,1.56,.13),Color("#474b49"))
		game.ball(Vector3(x,1.65,-91),Vector3(.25,.32,.25),Color("#e9cfa0"))
	for i in range(14):
		var x := -193.0+i*8.65
		var z := -138.0-absf(sin(i*1.47))*7.8
		game.imported_prop("tree-oak-dark",Vector3(x,0,z),3.0+float(i%3)*.65,game)
	for site in [Vector3(-198,0,-106),Vector3(-194,0,-82),Vector3(-85,0,-117),Vector3(-81,0,-97),Vector3(-181,0,-77),Vector3(-143,0,-80)]:
		game.imported_prop("tree-oak",site,3.2,game)
	for x in [-171.0,-146.0,-105.0]:
		for i in range(3):
			game.ball(Vector3(x+float(i)*1.2,.32,-129.5),Vector3(1.35,.72,1.04),Color("#597a56"))

	var estate := Node3D.new()
	game.group_since(estate,first)
	estate.name = "Westwood Estates"
	estate.position = OFFSET

static func build_fence(game: Node3D):
	hedge(game,Vector2(-184,-131),Vector2(-151.25,-131))
	hedge(game,Vector2(-147.55,-131),Vector2(-93,-131))
	hedge(game,Vector2(-93,-131),Vector2(-93,-86))
	hedge(game,Vector2(-184,-86),Vector2(-123.3,-86))
	hedge(game,Vector2(-114.7,-86),Vector2(-93,-86))
	fence_line(game,Vector2(-123.3,-86),Vector2(-119-GATE_HALF_WIDTH,-86),Color("#46504f"))
	fence_line(game,Vector2(-119+GATE_HALF_WIDTH,-86),Vector2(-114.7,-86),Color("#46504f"))
	hedge(game,Vector2(-184,-131),Vector2(-184,-110.35))
	hedge(game,Vector2(-184,-106.65),Vector2(-184,-86))
	for j in range(5):
		game.box(Vector3(-149.4,.070,-133.3+j*.84),Vector3(1.21,.07,.60),Color("#b7ab8a"))
	for x in [-123.3,-114.7]:
		game.box(Vector3(x,1.17,-86),Vector3(.69,2.34,.71),Color("#b7b3a1"))
		game.ball(Vector3(x,2.49,-86),Vector3(.35,.31,.35),Color("#e4c792"))
	for z in [-111.9,-105.1]:
		game.box(Vector3(-185.6,.94,z),Vector3(1.26,1.9,3.05),Color("#4d7153"))
	for i in range(5):
		game.box(Vector3(-187.25+i*1.11,.074,-108.5),Vector3(.71,.08,1.16),Color("#b6b29a"))

static func hedge(game: Node3D, start: Vector2, end: Vector2):
	var middle := (start+end)*.5
	var length := start.distance_to(end)
	var horizontal := absf(start.y-end.y)<.01
	game.box(Vector3(middle.x,1.1,middle.y),Vector3(length,2.2,1.4) if horizontal else Vector3(1.4,2.2,length),Color("#385c43"))
	# A continuous core blocks movement and sight even between individual crowns.
	var collision: MeshInstance3D = game.box(Vector3(middle.x,1.15,middle.y),Vector3(length,2.3,.17) if horizontal else Vector3(.17,2.3,length),Color("#385c43"))
	collision.hide()
	var crowns := PackedVector3Array()
	var count := ceili(length/1.46)
	for j in range(count):
		var point := start.lerp(end,(j+.5)/count)
		crowns.append(Vector3(point.x,2.04+sin(j*2.1)*.12,point.y))
	game.repeated_road_boxes(crowns,Vector3(1.45,.7,1.43),Color("#4c7750"))

static func fence_line(game: Node3D, start: Vector2, end: Vector2, tint: Color):
	var center := (start+end)*.5
	var horizontal := is_equal_approx(start.y,end.y)
	var length := start.distance_to(end)
	# Keep a continuous collider even where the decorative pickets are spaced apart.
	var barrier: MeshInstance3D = game.box(Vector3(center.x,1.09,center.y),Vector3(length,2.18,.15) if horizontal else Vector3(.15,2.18,length),tint)
	barrier.visible = false
	for height in [.47,1.73]:
		game.box(Vector3(center.x,height,center.y),Vector3(length,.092,.14) if horizontal else Vector3(.14,.092,length),tint)
	var pickets := PackedVector3Array()
	for i in range(1,ceili(length/.48)):
		var site := start.lerp(end,float(i)/ceili(length/.48))
		pickets.append(Vector3(site.x,1.11,site.y))
	game.repeated_road_boxes(pickets,Vector3(.083,2.2,.083),tint)

static func town_garden(game: Node3D, x: float, index: int):
	var tint := Color("#a99c86").lerp(Color("#c1a388"),float(index)/3.0)
	game.landscape.walk(game,PackedVector3Array([Vector3(x,0,-117),Vector3(x,0,-104),Vector3(x-1.6,0,-99),Vector3(x-1.6,0,-94.5)]),1.18,.107)
	for side in [-1.0,1.0]:
		var bed := Vector3(x+side*(5.3+index*.2),0,-113.1)
		game.box(bed+Vector3.UP*.06,Vector3(3.75,.135,5.7),tint).material_override = game.district_art.surface("brick",tint)
		for z in [-1.72,-.26,1.32]:
			game.ball(bed+Vector3(side*.31,.46,z),Vector3(1.38,.80,1.0),Color("#637953").lightened(.07*index))
		if index==1 or index==3:
			game.community_lamp(Vector3(x+side*2.35,0,-107.4))

static func build_mansion(game: Node3D, site: Vector3, index: int):
	var home := Node3D.new()
	game.add_child(home)
	home.position = site
	var art: RefCounted = game.district_art
	var stone: Color = [Color("#b78165"),Color("#a3a795"),Color("#657b76"),Color("#b8a58b")][index]
	var slate: Color = [Color("#4c5b63"),Color("#756158"),Color("#435864"),Color("#6b624f")][index]
	var trim := Color("#d6c6ad")
	var height: float = [5.42,5.9,4.38,5.54][index]
	var texture := "siding" if index==2 else "brick"
	art.piece(game,home,Vector3(0,height*.5,0),Vector3(12.5,height,8.4),stone,texture)
	art.piece(game,home,Vector3(0,.2,0),Vector3(12.8,.4,8.65),trim.darkened(.27),"brick")
	art.piece(game,home,Vector3(0,2.88,4.24),Vector3(12.47,.17,.21),trim.darkened(.12))
	match index:
		0:
			art.gable(game,home,Vector3(0,height+.37,0),Vector3(13.4,1.71,9.22),slate)
			art.gable(game,home,Vector3(0,height+.56,3.35),Vector3(5.53,1.81,4.71),slate).rotation.y = PI*.5
			art.piece(game,home,Vector3(4.43,6.58,-1.18),Vector3(.93,1.68,.99),stone.darkened(.17),"brick")
		1:
			art.gable(game,home,Vector3(0,height+.15,0),Vector3(13.32,2.17,9.15),slate)
			art.piece(game,home,Vector3(-3.99,6.10,3.09),Vector3(2.12,.99,2.05),stone,"brick")
			art.gable(game,home,Vector3(-3.99,6.75,3.06),Vector3(2.31,.71,2.18),slate)
			art.piece(game,home,Vector3(0,3.19,5.13),Vector3(7.93,.28,1.73),trim)
			for x in [-3.35,-1.78,1.78,3.35]:
				art.piece(game,home,Vector3(x,1.56,5.65),Vector3(.30,3.03,.31),trim)
		2:
			art.piece(game,home,Vector3(0,height+.20,0),Vector3(13.12,.44,9.26),slate,"roof")
			art.piece(game,home,Vector3(-2.75,height+.80,-.47),Vector3(5.85,1.15,6.5),stone.lightened(.12),"siding")
			art.piece(game,home,Vector3(-2.75,height+1.43,-.47),Vector3(6.36,.23,7.03),slate,"roof")
			for x in [-4.2,-2.3]:
				art.window(game,home,Vector3(x,5.25,2.85),Vector2(1.2,.63),trim)
			art.piece(game,home,Vector3(2.55,2.92,4.86),Vector3(7.88,.27,1.57),slate)
		3:
			art.gable(game,home,Vector3(-1.7,height+.24,0),Vector3(9.7,1.62,9.1),slate)
			art.piece(game,home,Vector3(4.32,3.41,.91),Vector3(3.88,6.82,6.38),stone.darkened(.14),"brick")
			art.gable(game,home,Vector3(4.32,6.95,.91),Vector3(4.39,1.75,7.10),slate).rotation.y = PI*.5
			art.window(game,home,Vector3(4.32,5.80,4.20),Vector2(.83,1.05),trim)
	for x in [-4.6,-2.35,2.35,4.6]:
		art.window(game,home,Vector3(x,1.73,4.27),Vector2(1.32,1.34 if index<2 else 1.12),trim)
		art.window(game,home,Vector3(x,3.79,4.26),Vector2(1.18,.95),trim)
	art.door(game,home,Vector3(0,1.08,4.3),slate.darkened(.24))
	for step in range(3):
		art.piece(game,home,Vector3(0,.063+step*.06,5.18-step*.28),Vector3(3.18-step*.22,.126+step*.12,1.23),trim.darkened(.12))

func setup(game: Node3D, root: Control):
	world = game
	build_guest_gate()
	host = Node3D.new()
	world.add_child(host)
	world.build_cozy_person(host,Color("#914c5c"),null,"estate_host")
	host.position = HOST_ROUTE[0]
	var nameplate := Label3D.new()
	nameplate.text = "Vivian Ashford"
	nameplate.position.y = 2.02
	nameplate.font_size = 32
	nameplate.pixel_size = .009
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	host.add_child(nameplate)
	detection_mesh = make_cone()
	for route in PATROLS:
		var guard := Node3D.new()
		world.add_child(guard)
		world.build_cozy_person(guard,Color("#435757"),null,"guard")
		world.room_piece(guard,Vector3(.19,1.04,.25),Vector3(.13,.14,.035),Color("#d3b570"))
		guard.position = route[0]
		var heading: Vector3 = route[1]-route[0]
		guard.rotation.y = atan2(heading.x,heading.z)
		guards.append({"person":guard,"waypoints":route,"target":1})
		var marker := MeshInstance3D.new()
		marker.mesh = detection_mesh
		marker.position.y = .205
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		guard.add_child(marker)
		marker.hide()
		cones.append(marker)
	for i in range(CACHES.size()):
		var cache := Node3D.new()
		world.add_child(cache)
		cache.position = CACHES[i].position
		world.room_piece(cache,Vector3(0,.29,0),Vector3(.79,.57,.54),Color("#776953"))
		world.room_piece(cache,Vector3(0,.59,0),Vector3(.84,.13,.58),Color("#bd9f64"))
		var sparkle := Label3D.new()
		cache.add_child(sparkle)
		sparkle.text = "◆"
		sparkle.modulate = Color("#f6d18a")
		sparkle.position.y = 1.15
		sparkle.font_size = 40
		sparkle.pixel_size = .013
		sparkle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		finds.append(cache)
	sneak_button = action_button(root,-192.0)
	sneak_button.pressed.connect(toggle_sneak)
	loot_button = action_button(root,-254.0)
	loot_button.pressed.connect(collect_cache)
	refresh_cache()

func build_guest_gate():
	for direction in [1.0,-1.0]:
		var gate := Node3D.new()
		world.add_child(gate)
		gate.position = FRONT_GATE+Vector3(-direction*GATE_HALF_WIDTH,0,0)
		var tint := Color("#46504f")
		for height in [.48,1.61]:
			world.room_piece(gate,Vector3(direction*1.06,height,0),Vector3(2.12,.11,.17),tint)
		for step in range(6):
			world.room_piece(gate,Vector3(direction*(.14+step*.36),1.1,0),Vector3(.095,2.10,.12),tint)
		gates.append(gate)

func guest_access() -> bool:
	return is_instance_valid(world) and world.social.relationships.guest_day==world.day

func gate_blocks(from: Vector3, to: Vector3) -> bool:
	if (from.z<FRONT_GATE.z)==(to.z<FRONT_GATE.z): return false
	var crossing := lerpf(from.x,to.x,(FRONT_GATE.z-from.z)/(to.z-from.z))
	return absf(crossing-FRONT_GATE.x)<=GATE_HALF_WIDTH+.25 and not guest_access()

func update_host(delta: float):
	host.visible = world.day_time<93.75
	if not host.visible or world.social.pose_held(host): return
	host_pause = maxf(0,host_pause-delta)
	if host_pause>0.0: return
	if world.walk_crate_customer(host,HOST_ROUTE[host_stop],delta,1.75):
		host_stop = 1-host_stop
		host_pause = 5.0

func action_button(root: Control, offset: float) -> Button:
	var button := Button.new()
	root.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position += Vector2(-298,offset)
	button.size = Vector2(278,56)
	button.add_theme_font_size_override("font_size",18)
	button.hide()
	return button

func make_cone() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(18):
		var start := lerpf(-CONE_HALF_ANGLE,CONE_HALF_ANGLE,float(i)/18.0)
		var end := lerpf(-CONE_HALF_ANGLE,CONE_HALF_ANGLE,float(i+1)/18.0)
		surface.add_vertex(Vector3.ZERO)
		surface.add_vertex(Vector3(sin(start),0,cos(start)))
		surface.add_vertex(Vector3(sin(end),0,cos(end)))
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color(.90,.68,.38,.19)
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(tint)
	return surface.commit()

func can_interact() -> bool:
	return not world.at_home_mode and not world.emergency_active and not world.jailed and not world.police_escort and world.active_business<0

func is_sneaking() -> bool:
	return sneaking and can_interact() and nearby(world.alien.position)

func toggle_sneak():
	if can_interact() and nearby(world.alien.position):
		sneaking = not sneaking
		refresh_actions()

func step(delta: float):
	var p: Vector3 = world.alien.position
	if not nearby(p) or not can_interact():
		reset_controls()
		return
	update_host(delta)
	var invited := guest_access()
	for i in range(gates.size()):
		var target := (1.52 if i==0 else -1.52) if invited else 0.0
		gates[i].rotation.y = move_toward(gates[i].rotation.y,target,delta*3.0)
	if world.westwood_cache_day!=world.day: refresh_cache()
	for i in range(guards.size()):
		var patrol := guards[i]
		var guard: Node3D = patrol.person
		var target: Vector3 = patrol.waypoints[patrol.target]
		if world.walk_crate_customer(guard,target,delta,2.22):
			patrol.target = (int(patrol.target)+1)%patrol.waypoints.size()
		var reach := SNEAK_RANGE if sneaking else WALK_RANGE
		cones[i].scale = Vector3(reach,1.0,reach)
		cones[i].visible = not invited
		if not invited and inside(p) and guard_sees(guard,p,reach):
			world.detain_at_westwood()
			return
	refresh_actions()

func guard_sees(guard: Node3D,target: Vector3, reach: float) -> bool:
	var delta := target-guard.position
	delta.y = 0.0
	if delta.length_squared()>reach*reach: return false
	if delta.length_squared()>1.44 and guard.basis.z.dot(delta.normalized())<cos(CONE_HALF_ANGLE): return false
	return world.police_has_sight(guard.position,target)

func refresh_actions():
	var p: Vector3 = world.alien.position
	sneak_button.visible = nearby(p) and can_interact()
	sneak_button.text = "SNEAKING  •  Tap to walk" if sneaking else "Sneak"
	nearby_cache = -1
	if inside(p) and can_interact():
		for i in range(CACHES.size()):
			if finds[i].visible and p.distance_to(CACHES[i].position)<1.95:
				nearby_cache = i
				loot_button.text = "Take "+CACHES[i].title
				break
	loot_button.visible = nearby_cache>=0

func collect_cache():
	if world.westwood_cache_day!=world.day: refresh_cache()
	refresh_actions()
	if nearby_cache<0: return
	var cache: Dictionary = CACHES[nearby_cache]
	var caught_stealing := guest_access()
	if caught_stealing:
		world.social.relationships.guest_day = 0
		world.social.remember("estate_host","stole",-4)
	world.westwood_cache_mask |= 1<<nearby_cache
	world.add_crate_stock(cache.item,cache.count,0.0)
	world.recycle_notice = "%s • %d added to resale stock" % [cache.title,cache.count]
	if caught_stealing: world.recycle_notice = "Guest pass revoked · "+str(cache.title)+" taken"
	world.recycle_notice_time = 5.0
	refresh_cache()
	refresh_actions()

func refresh_cache():
	if world.westwood_cache_day!=world.day:
		world.westwood_cache_day = world.day
		world.westwood_cache_mask = 0
	for i in range(finds.size()):
		finds[i].visible = (int(world.westwood_cache_mask)&(1<<i))==0

func reset_controls():
	sneaking = false
	nearby_cache = -1
	sneak_button.hide()
	loot_button.hide()
	for cone in cones: cone.hide()
