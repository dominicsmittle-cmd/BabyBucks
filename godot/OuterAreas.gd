extends RefCounted

const FOREST_DESK := Vector3(141,0,68.5)
const FOREST_RECOVERY := Vector3(143.4,0,70.3)
const FOREST_TRAIL := [
	Vector3(141,0,70),Vector3(134,0,76),Vector3(128,0,83),
	Vector3(121,0,87),Vector3(115,0,95),Vector3(107,0,103),
]
const FOREST_MARKS := [Vector3(134,0,76),Vector3(121,0,87),Vector3(107,0,103)]
const FIELD_KIT := Vector3(159,0,101)
const FOREST_LOOP := [Vector3(107,0,103),Vector3(106,0,125),Vector3(125,0,155),Vector3(153,0,171),Vector3(190,0,168),Vector3(222,0,147),Vector3(216,0,117),Vector3(191,0,99),Vector3(168,0,106)]
const FOREST_GLADE := Vector3(153,0,171)
const BEAR_DENS := [
	Vector3(100,0,95),Vector3(112,0,78),Vector3(121,0,105),
	Vector3(140,0,87),Vector3(199,0,133),Vector3(228,0,161),
]
const Westwood := preload("res://Westwood.gd")
const NorthsideCliffs := preload("res://NorthsideCliffs.gd")
const Southside := preload("res://Southside.gd")
const AREA_NAMES := ["Westwood","Eastbank Forgotten Town","Maple Lake & Park","Pinewatch Forest","Northside Cliffs","Southside"]
const BOG_HOMES := [
	Vector3(105,0,-97),Vector3(123,0,-96),Vector3(150,0,-97),Vector3(173,0,-96),
]
const BOG_POOLS := [Vector4(115,-116,17,11),Vector4(159,-120,21,12),Vector4(180,-108,10,8),Vector4(190,-156,40,24)]
const BOG_BOARDWALKS := [Rect2(108,-114,70,2.7),Rect2(137,-132,2.7,42),Rect2(174,-113,2.5,26),Rect2(174,-155,2.7,44),Rect2(174,-155,42,2.9),Rect2(212,-155,3.0,60)]
const BOG_DOCKS := [Vector3(175.35,0,-150),Vector3(213.5,0,-150)]
const BOG_TACKLE_DOOR := Vector3(215,0,-89.6)
const BOG_BELL := Vector3(168,0,-113)
const LAKE := Vector4(-146,109,29,22)
const LAKE_DOCKS := [Vector3(-156,0,96),Vector3(-132,0,98)]
const PARK_DESK := Vector3(-112,0,81.8)
const PARK_LITTER := [Vector3(-115,0,92),Vector3(-105,0,111),Vector3(-143,0,133),Vector3(-177,0,119)]
const PARK_PHOTOS := [Vector3(-199,0,133),Vector3(-155,0,161),Vector3(-105,0,143)]

static func is_maple_pier(p: Vector3) -> bool:
	for tip in LAKE_DOCKS:
		if absf(p.x-tip.x)<1.43 and p.z>=82.0 and p.z<tip.z+.51: return true
	return false

static func ellipse_contains(p: Vector3, ellipse: Vector4) -> bool:
	return Vector2((p.x-ellipse.x)/ellipse.z,(p.z-ellipse.y)/ellipse.w).length_squared()<.98

static func in_district_water(p: Vector3) -> bool:
	if p.x< -110.0 and p.z>83.0:
		return ellipse_contains(p,LAKE) and not is_maple_pier(p)
	if p.x<94.0 or p.z> -96.0: return false
	var point := Vector2(p.x,p.z)
	for crossing in BOG_BOARDWALKS:
		if crossing.has_point(point): return false
	for pool in BOG_POOLS:
		if ellipse_contains(p,pool): return true
	return false

var map_labels: Array[Label3D] = []
var access_roads: Array[Curve3D] = []
var southside_route: Curve3D

static func area_at(point: Vector3) -> int:
	var p := Vector2(point.x,point.z)
	if NorthsideCliffs.AREA.has_point(p): return 4
	if Southside.AREA.has_point(p): return 5
	if point.z<-60.0:
		if point.x<-87.0: return 0
		if point.x>87.0: return 1
	if point.z>61.0:
		if point.x<-88.0: return 2
		if point.x>89.0: return 3
	return -1

static func is_forest(point: Vector3) -> bool:
	return area_at(point)==3

func build(world: Node3D):
	var routes := [
		[Vector3(-129,0,-57),Vector3(-129,0,-76),Vector3(-119,0,-83),Vector3(-98,0,-83)],
		[Vector3(129,0,-57),Vector3(129,0,-75),Vector3(138,0,-85),Vector3(177,0,-85)],
		[Vector3(-145,0,52),Vector3(-145,0,66),Vector3(-139,0,76),Vector3(-113,0,76)],
		[Vector3(145,0,52),Vector3(145,0,63),Vector3(144,0,67)],
	]
	for points in routes:
		var curve := Curve3D.new()
		for point in points: curve.add_point(point)
		access_roads.append(curve)
		world.town_strip(curve.get_baked_points(),3.35,.084,Color("#c3b49e"))
		world.town_strip(curve.get_baked_points(),2.45,.17,Color("#515462"))
	Westwood.build_estate(world)
	build_forgotten_town(world)
	build_maple_lake(world)
	build_forest(world)
	NorthsideCliffs.build(world)
	southside_route = Southside.build(world)
	var positions := [Vector3(-131,7,-112),Vector3(177,7,-148),Vector3(-157,7,129),Vector3(162,7,145),NorthsideCliffs.LOOKOUT+Vector3(0,16,0),Vector3(30,8,132)]
	for i in range(AREA_NAMES.size()):
		var label := Label3D.new()
		label.text = AREA_NAMES[i].to_upper()
		label.font_size = 48
		label.outline_size = 10
		label.pixel_size = .075
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position = positions[i]
		world.add_child(label)
		label.hide()
		map_labels.append(label)

func show_map_names(enabled: bool):
	for label in map_labels: label.visible = enabled

func ellipse_surface(world: Node3D, shape: Vector4, height: float, tint: Color):
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 1.0
	cylinder.bottom_radius = 1.0
	cylinder.height = .08
	cylinder.radial_segments = 64
	var mesh: MeshInstance3D = world.mesh_at(cylinder,Vector3(shape.x,height-.04,shape.y),tint)
	mesh.scale = Vector3(shape.z,1.0,shape.w)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_forgotten_town(world: Node3D):
	ellipse_surface(world,Vector4(150,-115,64,46),.019,Color("#74816a"))
	ellipse_surface(world,Vector4(190,-155,61,39),.021,Color("#71836d"))
	world.town_strip(PackedVector3Array([Vector3(97,0,-87),Vector3(139,0,-88),Vector3(172,0,-87),Vector3(209,0,-86),Vector3(216,0,-90)]),2.12,.08,Color("#a6a28a"))
	world.town_strip(PackedVector3Array([Vector3(179,0,-87),Vector3(179,0,-99.35),Vector3(175.35,0,-99.35)]),.78,.073,Color("#a8a18b"))
	world.destination_sign("EASTBANK FORGOTTEN TOWN",Vector3(137,2.8,-79),45)
	build_bog_tackle(world)
	for pool in BOG_POOLS:
		ellipse_surface(world,Vector4(pool.x,pool.y,pool.z+2.0,pool.w+1.4),.067,Color("#616d53"))
		ellipse_surface(world,pool,.088,Color("#526865"))
		ellipse_surface(world,Vector4(pool.x-.6,pool.y+.6,pool.z*.73,pool.w*.71),.09,Color("#5d7771"))
	for path in BOG_BOARDWALKS:
		world.box(Vector3(path.get_center().x,.16,path.get_center().y),Vector3(path.size.x,.19,path.size.y),Color("#94836b"))
		var planks := PackedVector3Array()
		var east_west: bool = path.size.x>path.size.y
		var length: float = path.size.x if east_west else path.size.y
		for i in range(int(length/.72)):
			var off := .36+i*.72
			if east_west: planks.append(Vector3(path.position.x+off,.264,path.get_center().y))
			else: planks.append(Vector3(path.get_center().x,.264,path.position.y+off))
		world.repeated_road_boxes(planks,Vector3(.055,.035,2.55) if east_west else Vector3(2.55,.035,.055),Color("#776a55"))
	for i in range(BOG_HOMES.size()):
		bog_house(world,BOG_HOMES[i],i==1)
	for cottage in [Vector3(96,0,-103),Vector3(135,0,-99),Vector3(185,0,-125)]:
		bog_house(world,cottage,true)
	for p in [Vector3(104,0,-86.8),Vector3(138,0,-105),Vector3(175,0,-92),Vector3(139,0,-127)]:
		world.box(p+Vector3(0,1.15,0),Vector3(.12,2.3,.12),Color("#655d51"))
		world.ball(p+Vector3(0,2.28,0),Vector3(.32,.34,.32),Color("#e6c17c"))
	var reeds := PackedVector3Array()
	for i in range(96):
		var pool: Vector4 = BOG_POOLS[i%BOG_POOLS.size()]
		var angle := i*2.39
		var point := Vector3(pool.x+cos(angle)*pool.z,0,pool.y+sin(angle)*pool.w)
		if not BOG_BOARDWALKS.any(func(path): return path.grow(.75).has_point(Vector2(point.x,point.z))):
			reeds.append(point+Vector3(0,.59,0))
	world.repeated_road_boxes(reeds,Vector3(.12,1.18,.13),Color("#9da275"))
	for site in [Vector3(148,0,-140),Vector3(164,0,-177),Vector3(204,0,-185),Vector3(235,0,-168),Vector3(244,0,-136),Vector3(233,0,-90),Vector3(98,0,-138)]:
		world.imported_prop("tree-oak-dark",site,4.0,world)
	for i in range(BOG_DOCKS.size()):
		var p: Vector3 = BOG_DOCKS[i]
		world.box(p+Vector3(0,.16,0),Vector3(2.68,.21,3.1),Color("#917456"))
		world.destination_sign("BOG FISHING %d" % (i+1),p+Vector3(0,1.0,1.8),27)
	var weather := ShaderMaterial.new()
	weather.shader = preload("res://BogMist.gdshader")
	for layer in range(2):
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(155,109)
		var mist: MeshInstance3D = world.mesh_at(sheet,Vector3(169+layer*4,1.8+layer*3.5,-130),Color.WHITE)
		mist.material_override = weather
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_bog_tackle(world: Node3D):
	var p := BOG_TACKLE_DOOR+Vector3(0,0,-3.1)
	world.box(p+Vector3(0,.12,0),Vector3(12,.2,9.8),Color("#91725a"))
	world.box(p+Vector3(0,1.72,0),Vector3(9,3.11,5.0),Color("#637c74"))
	var roof: MeshInstance3D = world.mesh_at(PrismMesh.new(),p+Vector3(0,3.57,0),Color("#775956"))
	roof.scale = Vector3(10,1.07,6.3)
	roof.rotation.z = .10
	world.box(p+Vector3(0,1.25,2.58),Vector3(1.5,2.1,.15),Color("#504d43"))
	for x in [-3.0,3.0]:
		world.box(p+Vector3(x,1.63,2.57),Vector3(1.65,.94,.11),Color("#e1af6e"))
		world.box(p+Vector3(x,.36,3.55),Vector3(.86,.50,.68),Color("#aa8153"))
	world.destination_sign("CROOKED HOOK TACKLE",p+Vector3(0,2.85,2.64),44)
	world.destination_sign("PEANUT BUTTER BALLS",p+Vector3(-3.9,1.15,4.91),26)

func bog_house(world: Node3D, p: Vector3, closed: bool):
	var siding := Color("#778079") if closed else Color("#939887")
	world.box(p+Vector3(0,1.38,0),Vector3(6.7,2.77,4.8),siding)
	roof_piece(world,p+Vector3(0,3.09,0),Vector3(7.3,1.05,5.45),Color("#505d59"))
	world.box(p+Vector3(0,.088,2.89),Vector3(6.4,.17,1.05),Color("#a2957d"))
	world.box(p+Vector3(0,.92,2.44),Vector3(.99,1.82,.085),Color("#514e45"))
	for x in [-2.15,2.15]:
		world.box(p+Vector3(x,1.53,2.45),Vector3(1.2,.96,.095),Color("#384f50") if closed else Color("#d2bd8e"))
		if closed:
			for row in range(2):
				var board: MeshInstance3D = world.box(p+Vector3(x,1.34+row*.34,2.53),Vector3(1.32,.17,.12),Color("#a28b6b"))
				board.rotation.z = -.21 if row==0 else .15

func build_maple_lake(world: Node3D):
	world.destination_sign("MAPLE LAKE & PARK",Vector3(-118,2.5,77.5),44)
	ellipse_surface(world,Vector4(LAKE.x,LAKE.y,LAKE.z+3.1,LAKE.w+2.7),.069,Color("#b4ad7d"))
	ellipse_surface(world,LAKE,.098,Color("#5f929b"))
	ellipse_surface(world,Vector4(LAKE.x+.25,LAKE.y+.2,LAKE.z*.85,LAKE.w*.82),.1,Color("#4f828d"))
	var footpath := PackedVector3Array()
	for i in range(65):
		var angle := i*TAU/64.0
		footpath.append(Vector3(LAKE.x+cos(angle)*(LAKE.z+4.8),0,LAKE.y+sin(angle)*(LAKE.w+4.15)))
	world.town_strip(footpath,1.45,.102,Color("#b8a887"))
	var back_loop := PackedVector3Array([Vector3(-182,0,111),Vector3(-196,0,118),PARK_PHOTOS[0],Vector3(-190,0,151),PARK_PHOTOS[1],Vector3(-129,0,157),PARK_PHOTOS[2],Vector3(-94,0,121),Vector3(-101,0,97),PARK_DESK])
	world.town_strip(back_loop,1.75,.062,Color("#b3a283"))
	for i in range(PARK_PHOTOS.size()):
		var station: Vector3 = PARK_PHOTOS[i]
		ellipse_surface(world,Vector4(station.x,station.z,5.8,4.3),.076,Color("#aaac7d"))
		world.box(station+Vector3(0,.43,2.9),Vector3(2.45,.15,.91),Color("#a07855"))
		world.box(station+Vector3(-.89,.20,2.9),Vector3(.16,.41,.76),Color("#6e624c"))
		world.box(station+Vector3(.89,.20,2.9),Vector3(.16,.41,.76),Color("#6e624c"))
		var title: String = ["HERON HIDE","MAPLE GROVE","WILDFLOWER HILL"][i]
		world.destination_sign(title,station+Vector3(0,1.59,3.45),37)
	world.box(Vector3(-117,.064,81),Vector3(14,.13,7.8),Color("#c9b691"))
	world.box(PARK_DESK+Vector3(0,.55,-.73),Vector3(3.3,1.08,.83),Color("#937153"))
	world.box(PARK_DESK+Vector3(0,1.12,-.73),Vector3(3.52,.13,1.01),Color("#bf9861"))
	for side in [-1.0,1.0]:
		world.box(PARK_DESK+Vector3(side*1.53,1.21,-1),Vector3(.13,2.42,.14),Color("#806851"))
	roof_piece(world,PARK_DESK+Vector3(0,2.52,-1),Vector3(3.86,.68,2.35),Color("#62856d"))
	world.destination_sign("PARK KEEPERS",PARK_DESK+Vector3(0,2.05,.2),33)
	for i in range(LAKE_DOCKS.size()):
		var tip: Vector3 = LAKE_DOCKS[i]
		var length := tip.z-82.0
		world.box(Vector3(tip.x,.177,82.0+length*.5),Vector3(2.9,.18,length+1.0),Color("#ac8257"))
		var grooves := PackedVector3Array()
		for row in range(int(length/.70)): grooves.append(Vector3(tip.x,.276,82.3+row*.70))
		world.repeated_road_boxes(grooves,Vector3(2.84,.022,.045),Color("#876c52"))
		for side in [-1.0,1.0]:
			for offset in [-.65,-length*.57]:
				world.box(tip+Vector3(side*1.32,.35,offset),Vector3(.16,.71,.15),Color("#785b46"))
		world.destination_sign("LAKE PIER %d" % (i+1),Vector3(tip.x,1.1,84),30)
	for p in [Vector3(-103,0,94),Vector3(-103,0,116),Vector3(-181,0,110),Vector3(-150,0,133)]:
		world.box(p+Vector3(0,.055,0),Vector3(6.4,.105,5.4),Color("#a4b181"))
		world.box(p+Vector3(0,.81,0),Vector3(2.15,.14,1.22),Color("#a87956"))
		for side in [-1.0,1.0]:
			world.box(p+Vector3(side*.75,.40,0),Vector3(.16,.78,1.2),Color("#726354"))
			world.box(p+Vector3(0,.46,side*.94),Vector3(2.13,.14,.36),Color("#b78d60"))
	var swing := Vector3(-99,0,104)
	for x in [-2.5,2.5]:
		for z in [-.8,.8]:
			var leg: MeshInstance3D = world.box(swing+Vector3(x,1.37,z),Vector3(.14,2.9,.15),Color("#ae7754"))
			leg.rotation.x = signf(z)*.23
	world.box(swing+Vector3(0,2.82,0),Vector3(5.3,.14,.16),Color("#d2a95f"))
	for x in [-1.15,1.15]:
		world.box(swing+Vector3(x,.72,0),Vector3(.85,.14,.55),Color("#598a8d"))
		for strap in [-.32,.32]:
			world.box(swing+Vector3(x+strap,1.80,0),Vector3(.045,2.04,.045),Color("#647570"))
	var trees: Array[Vector3] = []
	var heights: Array[float] = []
	for i in range(18):
		var angle := i*TAU/18.0
		var point := Vector3(LAKE.x+cos(angle)*39.3,0,LAKE.y+sin(angle)*25.9)
		if point.z>85.0 and not (point.x> -113 and point.z>92 and point.z<123):
			trees.append(point)
			heights.append(1.3+sin(i)*.22)
	for i in range(35):
		var x := -220.0+fmod(float(i)*17.43,134.0)
		var z := 126.0+fmod(float(i)*7.57,54.0)
		var site := Vector3(x,0,z)
		if ellipse_contains(site,Vector4(LAKE.x,LAKE.y,LAKE.z+8,LAKE.w+8)) or on_path(site,back_loop,4.8): continue
		trees.append(site)
		heights.append(1.25+absf(sin(i*1.71))*.8)
	plant_grove(world,trees,heights,false)

func build_forest(world: Node3D):
	var main_trail := PackedVector3Array(FOREST_TRAIL)
	world.town_strip(main_trail,2.35,.087,Color("#a38e67"))
	var ridge := PackedVector3Array([Vector3(134,0,76),Vector3(142,0,82),Vector3(149,0,91),Vector3(159,0,100),Vector3(168,0,106)])
	world.town_strip(ridge,1.85,.086,Color("#9a845f"))
	var forest_loop := PackedVector3Array(FOREST_LOOP)
	world.town_strip(forest_loop,2.1,.088,Color("#9d8866"))
	ellipse_surface(world,Vector4(FOREST_GLADE.x,FOREST_GLADE.z,12,7),.068,Color("#869471"))
	world.destination_sign("PINEWATCH LOOP • FERN GLADE",FOREST_GLADE+Vector3(0,1.45,3),40)
	for x in [-5.5,5.5]:
		world.box(FOREST_GLADE+Vector3(x,.48,1.3),Vector3(2.8,.23,1),Color("#947456"))
	world.box(Vector3(143,.055,69),Vector3(12,.15,7.8),Color("#bda787"))
	world.box(Vector3(136,1.42,69),Vector3(6.3,2.85,5.5),Color("#91694c"))
	roof_piece(world,Vector3(136,3.3,69),Vector3(7.12,1.36,6.16),Color("#435d4c"))
	world.box(Vector3(136,1.0,66.21),Vector3(1.13,2,.15),Color("#654b39"))
	world.destination_sign("PINEWATCH RANGER STATION",Vector3(138,3.0,65.55),41)
	world.destination_sign("BEAR COUNTRY",Vector3(145,2,74),40)
	var sites: Array[Vector3] = []
	var sizes: Array[float] = []
	for x_index in range(17):
		for z_index in range(14):
			if (x_index*17+z_index*13)%9<4: continue
			var x := 94.0+x_index*9.05+sin(z_index+x_index)*2.3
			var z := 71.5+z_index*8.75+sin(x_index*3+z_index)*2.1
			if x>128.0 and z<74.0: continue
			var site := Vector3(x,0,z)
			if on_path(site,main_trail,6.0) or on_path(site,ridge,5.7) or on_path(site,forest_loop,5.6): continue
			if site.distance_to(FIELD_KIT)<7.0 or site.distance_to(FOREST_GLADE)<14.0: continue
			sites.append(site)
			sizes.append(1.20+absf(sin(x*z))*.72)
	plant_grove(world,sites,sizes,true)
	for den in BEAR_DENS:
		world.ball(den+Vector3(-1.7,.53,.6),Vector3(2.2,1.1,1.9),Color("#6d7569"))
		world.ball(den+Vector3(1.35,.23,-1.1),Vector3(1.2,.6,.92),Color("#7b8273"))

func on_path(site: Vector3, path: PackedVector3Array, distance: float) -> bool:
	for i in range(1,path.size()):
		if Geometry3D.get_closest_point_to_segment(site,path[i-1],path[i]).distance_to(site)<distance: return true
	return false

func roof_piece(world: Node3D, p: Vector3, dimensions: Vector3, color: Color):
	var roof: MeshInstance3D = world.mesh_at(PrismMesh.new(),p,color)
	roof.scale = dimensions

func plant_grove(world: Node3D, sites: Array[Vector3], sizes: Array[float], conifers: bool):
	var trunk := CylinderMesh.new()
	trunk.top_radius = .11
	trunk.bottom_radius = .19
	trunk.height = 1.7
	trunk.radial_segments = 5
	world.forest_batch(trunk,sites,sizes,false)
	if conifers:
		var pine := CylinderMesh.new()
		pine.top_radius = 0.0
		pine.bottom_radius = .87
		pine.height = 2.05
		pine.radial_segments = 7
		var top: Array[Vector3] = []
		var upper_sizes: Array[float] = []
		for i in range(sites.size()):
			top.append(sites[i]+Vector3(0,sizes[i]*.66,0))
			upper_sizes.append(sizes[i]*.71)
		world.forest_batch(pine,sites,sizes,true)
		world.forest_batch(pine,top,upper_sizes,true)
	else:
		var crown := SphereMesh.new()
		crown.radial_segments = 8
		crown.rings = 5
		world.forest_batch(crown,sites,sizes,true)
