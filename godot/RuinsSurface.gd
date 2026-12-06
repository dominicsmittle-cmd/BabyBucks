extends RefCounted

const AREA := Rect2(-155,-194,89,56)
const ENTRANCE := Vector3(-143,0,-181)
const DRAIN := Vector3(-71,0,-159)
const EXCAVATION := Vector3(-74,0,-185)
const RECOVERY := Vector3(-116,0,-138)
const STONE := Color("#7a7867")
const MOSS := Color("#4a5838")
const TERRACE := Rect2(-119,-192,14,15)
const TERRACE_HEIGHT := 2.6

var game: Node3D
var rng := RandomNumberGenerator.new()
var batches := {}

static func height(at: Vector3) -> float:
	if not TERRACE.has_point(Vector2(at.x,at.z)): return 0.0
	return TERRACE_HEIGHT*clampf((-at.z-177.0)/7.0,0.0,1.0)

func build(world: Node3D):
	game = world
	rng.seed = 934761
	arch(Vector3(-116,0,-142),3.0,3.8)
	arch(Vector3(-143,0,-177),3.7,5.0)
	arch(Vector3(-72,0,-177),2.3,2.8)
	# Stepped sanctuary with an open nave and a collapsed east aisle.
	wall(Vector3(-152,0,-189),Vector3(-152,0,-176),4.5)
	wall(Vector3(-152,0,-190),Vector3(-135,0,-190),5.8)
	wall(Vector3(-135,0,-187),Vector3(-135,0,-181),3.7)
	wall(Vector3(-152,0,-176),Vector3(-147,0,-176),2.5)
	wall(Vector3(-139,0,-176),Vector3(-134,0,-176),2.0)
	for x in [-149.0,-138.0]:
		for z in [-179.4,-184.5,-188.0]:
			column(Vector3(x,0,z),rng.randf_range(2.5,6.0))
	for z in range(-189,-178,2):
		piece(Vector3(-143,.03,z),Vector3(5.8,.12,1.72),STONE.darkened(.19))

	# Fallen aqueduct, pockets of rubble and crumbled rooms off both main routes.
	wall(Vector3(-151,0,-166),Vector3(-143,0,-166),3.4)
	wall(Vector3(-146,0,-154),Vector3(-146,0,-144),2.6)
	wall(Vector3(-145,0,-144),Vector3(-136,0,-144),2.2)
	wall(Vector3(-139,0,-161),Vector3(-132,0,-161),3.5)
	wall(Vector3(-126,0,-186),Vector3(-123,0,-176),3.2)
	wall(Vector3(-124,0,-182),Vector3(-119,0,-182),2.7)
	wall(Vector3(-103,0,-190),Vector3(-89,0,-190),4.2)
	wall(Vector3(-99,0,-181),Vector3(-99,0,-169),4.6)
	wall(Vector3(-89,0,-187),Vector3(-89,0,-178),3.2)
	wall(Vector3(-86,0,-174),Vector3(-77,0,-174),3.1)
	wall(Vector3(-70,0,-153),Vector3(-70,0,-144),3.7)
	wall(Vector3(-97,0,-142),Vector3(-88,0,-142),3.5)
	arch(Vector3(-97,0,-175),2.2,2.9)
	arch(Vector3(-87,0,-185),2.2,3.4)
	for x in range(-117,-105,3):
		column(Vector3(x,TERRACE_HEIGHT,-190.8),rng.randf_range(1.7,4.4))
	for step in range(14):
		var z := -177.25-step*.5
		var y := height(Vector3(-112,0,z))
		piece(Vector3(-112,y*.5-.04,z),Vector3(14,y+.09,.51),STONE)
	piece(Vector3(-112,1.28,-189),Vector3(14,2.64,6),STONE)
	for x in [-118.45,-105.55]:
		piece(Vector3(x,2.93,-188),Vector3(.86,.65,7.8),STONE.darkened(.19))
		block(Vector3(x,0,-188),Vector2(.86,7.8))
	game.destination_sign("FALLEN LOOKOUT",Vector3(-111,3.3,-190),34)
	hatch(ENTRANCE,Color("#b2aa6d"))
	hatch(DRAIN,Color("#648884"))
	hatch(EXCAVATION,Color("#c5885d"))
	for j in range(4):
		piece(EXCAVATION+Vector3(-4+j*1.65,.32,-3.0),Vector3(1.25,.65,1.0),Color("#6e5943"))
	for side in [-1.0,1.0]:
		var post := EXCAVATION+Vector3(side*2.8,0,1.7)
		piece(post+Vector3.UP*.65,Vector3(.15,1.3,.15),Color("#766449"))
	piece(EXCAVATION+Vector3(0,1.07,1.7),Vector3(5.6,.24,.13),Color("#ad7950"))
	game.destination_sign("GRAYWATER SURVEY",EXCAVATION+Vector3(0,1.55,1.84),26)
	for route in [
		[Vector3(-116,0,-138),Vector3(-124,0,-144),Vector3(-134,0,-150),Vector3(-142,0,-157),Vector3(-142,0,-178)],
		[Vector3(-144,0,-177),Vector3(-131,0,-172),Vector3(-120,0,-172),Vector3(-112,0,-176)],
		[Vector3(-116,0,-144),Vector3(-110,0,-152),Vector3(-103,0,-159),Vector3(-91,0,-161),Vector3(-82,0,-159)],
		[Vector3(-82,0,-158),Vector3(-73,0,-166),Vector3(-73,0,-181),EXCAVATION],
	]:
		breadcrumbs(route)
	for i in range(110):
		var at := Vector3(rng.randf_range(-153.9,-67.3),0,rng.randf_range(-192.7,-139.2))
		if height(at)>.01: continue
		var center := Vector2(at.x,at.z)
		if not game.world_blocked(at,Vector3.INF) and i%4==0 and not Rect2(-147,-188,9,17).has_point(center):
			game.imported_prop("tree-oak-dark",at,rng.randf_range(3.6,6.8),game)
		else:
			var size := rng.randf_range(.28,1.3)
			piece(at+Vector3.UP*.13,Vector3(size,.24,size*.68),MOSS if i%3==0 else STONE, rng.randf()*TAU)
	flush_batches()

func hatch(at: Vector3, tint: Color):
	piece(at+Vector3.UP*.08,Vector3(2.35,.16,2.02),STONE.darkened(.25))
	piece(at+Vector3.UP*.18,Vector3(1.58,.08,1.38),tint.darkened(.56))
	for z in [-.47,0.0,.47]:
		piece(at+Vector3(0,.24,z),Vector3(1.64,.07,.11),tint)

func breadcrumbs(route: Array):
	for i in range(1,route.size()):
		var start: Vector3 = route[i-1]
		var finish: Vector3 = route[i]
		var steps := maxi(1,int(start.distance_to(finish)/1.7))
		for j in range(steps):
			if rng.randf()<.29: continue
			var at := start.lerp(finish,float(j)/steps)+Vector3(rng.randf_range(-.82,.82),.018,rng.randf_range(-.52,.52))
			piece(at,Vector3(rng.randf_range(.65,1.51),.09,.68),STONE.darkened(.16),rng.randf()*TAU)

func arch(at: Vector3, half_span: float, spring: float):
	for side in [-1.0,1.0]:
		column(at+Vector3(side*half_span,0,0),spring)
	for i in range(13):
		var angle := PI*float(i)/12.0
		piece(at+Vector3(cos(angle)*half_span,spring+sin(angle)*half_span*.63,0),
			Vector3(half_span*.36,.74,1.19),STONE.lightened(.10),0.0,angle-PI*.5)

func column(at: Vector3, h: float):
	var rows := ceili(h/.66)
	for i in range(rows):
		var tint := STONE.lightened(.08) if i%3==0 else STONE
		piece(at+Vector3(0,(i+.5)*h/rows,0),Vector3(1.12,h/rows-.025,1.12),tint,rng.randf_range(-.08,.08))
	block(at,Vector2(1.16,1.16))

func wall(start: Vector3, finish: Vector3, h: float):
	var heading := finish-start
	var count := ceili(heading.length()/1.65)
	var length := heading.length()/count
	var angle := atan2(-heading.z,heading.x)
	for i in range(count):
		var at := start.lerp(finish,(i+.5)/count)
		var rows := maxi(2,roundi((h-rng.randf_range(0.0,1.65))/.62))
		for row in range(rows):
			var tint := STONE.lightened(.09) if (i+row)%3==0 else STONE
			piece(at+Vector3.UP*(row*.62+.3),Vector3(length-.045,.60,1.10),tint,angle)
		if i%3==0:
			for v in range(rows-1):
				var offset := heading.normalized()*sin(v*.79)*.23
				piece(at+offset+Vector3(.10,v*.58+.52,.63),Vector3(.32,.70,.26),MOSS,.16)
		var width := Vector2(absf(heading.x),absf(heading.z))/count+Vector2(.92,.92)
		block(at,width)

func block(at: Vector3, dimensions: Vector2):
	game.register_world_solid(Rect2(Vector2(at.x,at.z)-dimensions*.5,dimensions),true)

func piece(at: Vector3, size: Vector3, tint: Color, yaw: float = 0.0, tilt: float = 0.0):
	var key := [Vector2i(floori(at.x/23.0),floori(at.z/23.0)),tint]
	if not batches.has(key): batches[key] = []
	var basis := Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,tilt)*Basis.from_scale(size)
	batches[key].append(Transform3D(basis,at))

func flush_batches():
	var mesh := BoxMesh.new()
	for key in batches:
		var transforms: Array = batches[key]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = mesh
		instances.instance_count = transforms.size()
		for i in range(transforms.size()):
			instances.set_instance_transform(i,transforms[i])
		var geometry := MultiMeshInstance3D.new()
		geometry.multimesh = instances
		geometry.material_override = game.district_art.surface("stone",key[1])
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.add_child(geometry)
	batches.clear()
