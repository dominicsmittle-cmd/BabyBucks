extends RefCounted

const PROPERTY := Rect2(-184,-131,91,45)
const FRONT_GATE := Vector3(-119,0,-86)
const SIDE_GAP := Vector3(-184,0,-108.5)
const CACHE_MASK := 15
const WALK_RANGE := 9.5
const SNEAK_RANGE := 4.8
const CONE_HALF_ANGLE := .73
const CACHES := [
	{"position":Vector3(-174,0,-109),"title":"Watch case","item":1,"count":2},
	{"position":Vector3(-158,0,-105),"title":"Sealed DVD set","item":0,"count":4},
	{"position":Vector3(-132,0,-97),"title":"Designer collectibles","item":2,"count":2},
	{"position":Vector3(-102,0,-110),"title":"Estate gift box","item":2,"count":2},
]
const PATROLS := [
	[Vector3(-169,0,-95),Vector3(-148,0,-95),Vector3(-148,0,-98.8),Vector3(-165,0,-98.8)],
	[Vector3(-128,0,-94),Vector3(-108,0,-94),Vector3(-106,0,-103.5),Vector3(-127,0,-103.5)],
	[Vector3(-150,0,-113),Vector3(-132,0,-113),Vector3(-115,0,-112),Vector3(-135,0,-109)],
]

var world: Node3D
var guards: Array[Dictionary] = []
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
	var lane := PackedVector3Array([Vector3(-119,0,-83),Vector3(-119,0,-88),Vector3(-121,0,-92),Vector3(-130,0,-94),Vector3(-150,0,-94.7),Vector3(-176,0,-94)])
	game.town_strip(lane,3.22,.055,Color("#b8b19c"))
	game.town_strip(lane,2.26,.093,Color("#777982"))
	game.box(Vector3(-164,.04,-89.3),Vector3(34,.10,3.1),Color("#aba588"))
	game.box(Vector3(-185.8,.04,-96.1),Vector3(1.5,.09,24.7),Color("#a49d7e"))
	game.box(Vector3(-180.4,.054,-108.5),Vector3(8,.11,1.75),Color("#a4aa82"))
	game.destination_sign("WESTWOOD",FRONT_GATE+Vector3(0,3.0,1.5),55)
	game.destination_sign("PRIVATE ESTATE",FRONT_GATE+Vector3(0,1.22,1.1),30)
	for pos in [
		Vector3(-119,0,-102),Vector3(-163,0,-111),Vector3(-107,0,-105),
	]:
		game.box(pos+Vector3(0,.033,0),Vector3(14,.10,4.6),Color("#b8bc9e"))
	build_fence(game)
	for i in range(4):
		var x: float = [-169.0,-147.0,-124.0,-103.5][i]
		build_mansion(game,Vector3(x,0,-122.3),i)
		game.box(Vector3(x,.058,-112.3),Vector3(3.1,.10,10),Color("#d9d1b8"))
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

static func build_fence(game: Node3D):
	var iron := Color("#3e4a48")
	fence_line(game,Vector2(-184,-131),Vector2(-93,-131),iron)
	fence_line(game,Vector2(-93,-131),Vector2(-93,-86),iron)
	fence_line(game,Vector2(-184,-86),Vector2(-123.3,-86),iron)
	fence_line(game,Vector2(-114.7,-86),Vector2(-93,-86),iron)
	fence_line(game,Vector2(-123.3,-86),Vector2(-114.7,-86),Color("#46504f"))
	fence_line(game,Vector2(-184,-131),Vector2(-184,-110.05),iron)
	fence_line(game,Vector2(-184,-106.95),Vector2(-184,-86),iron)
	for x in [-123.3,-114.7]:
		game.box(Vector3(x,1.17,-86),Vector3(.69,2.34,.71),Color("#b7b3a1"))
		game.ball(Vector3(x,2.49,-86),Vector3(.35,.31,.35),Color("#e4c792"))
	for z in [-111.9,-105.1]:
		game.box(Vector3(-185.6,.94,z),Vector3(1.26,1.9,3.05),Color("#4d7153"))
	for i in range(5):
		game.box(Vector3(-187.25+i*1.11,.074,-108.5),Vector3(.71,.08,1.16),Color("#b6b29a"))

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

static func build_mansion(game: Node3D, site: Vector3, index: int):
	var stone: Color = [Color("#e2d6bd"),Color("#eae6d6"),Color("#c0c7b8"),Color("#deded2")][index]
	var slate: Color = [Color("#556766"),Color("#73706a"),Color("#4c636e"),Color("#766c65")][index]
	game.box(site+Vector3(0,2.12,0),Vector3(12.4,4.24,8.2),stone)
	var roof: MeshInstance3D = game.mesh_at(PrismMesh.new(),site+Vector3(0,4.6,0),slate)
	roof.scale = Vector3(13.1,1.29,8.9)
	game.box(site+Vector3(0,.20,4.85),Vector3(6.9,.4,2.26),Color("#d0c2a6"))
	game.box(site+Vector3(0,1.25,4.17),Vector3(1.75,2.49,.13),Color("#556365"))
	for dx in [-3.9,-2.35,2.35,3.9]:
		for height in [1.53,3.11]:
			game.box(site+Vector3(dx,height,4.16),Vector3(1.06,.92,.10),Color("#819f9e"))
			game.box(site+Vector3(dx,height-.43,4.24),Vector3(1.27,.10,.22),Color("#e8e1d1"))
	for side in [-1.0,1.0]:
		game.box(site+Vector3(side*2.7,1.62,5.26),Vector3(.24,2.8,.26),Color("#d8d0bc"))
	game.box(site+Vector3(0,3.04,5.13),Vector3(6.6,.3,2.5),slate)

func setup(game: Node3D, root: Control):
	world = game
	detection_mesh = make_cone()
	for route in PATROLS:
		var guard := Node3D.new()
		world.add_child(guard)
		world.build_cozy_person(guard,Color("#435757"))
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
	if world.westwood_cache_day!=world.day: refresh_cache()
	for i in range(guards.size()):
		var patrol := guards[i]
		var guard: Node3D = patrol.person
		var target: Vector3 = patrol.waypoints[patrol.target]
		if world.walk_crate_customer(guard,target,delta,2.22):
			patrol.target = (int(patrol.target)+1)%patrol.waypoints.size()
		var reach := SNEAK_RANGE if sneaking else WALK_RANGE
		cones[i].scale = Vector3(reach,1.0,reach)
		cones[i].visible = true
		if inside(p) and guard_sees(guard,p,reach):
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
	world.westwood_cache_mask |= 1<<nearby_cache
	world.add_crate_stock(cache.item,cache.count,0.0)
	world.recycle_notice = "%s • %d added to resale stock" % [cache.title,cache.count]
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
