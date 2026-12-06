extends RefCounted

const HALL := Vector3(82,0,62.5)
const FRONT := HALL+Vector3(0,0,6.40)
const SCHEDULE_SIGN := HALL+Vector3(3.02,1.15,8.17)
const CROSSING := Vector3(HALL.x,0,75)
const GROUNDS := Rect2(64,54,35,24.7)
const ROAD_HALF_WIDTH := 2.65
const SIDEWALK_HALF_WIDTH := 3.65
const ROAD_HEIGHT := .173
const ASPHALT := Color("#515462")
const PAVING := Color("#c6b8a0")
const PAINT := Color("#f1e7cb")
const ROOF := Color("#733e49")
const BRICK := Color("#ad8264")
const STONE := Color("#d5b893")
const TIMBER := Color("#583d39")
const GOLD := Color("#e7b562")

static func road() -> Curve3D:
	var route := Curve3D.new()
	route.bake_interval = .45
	route.add_point(Vector3(29.5,0,53))
	route.add_point(Vector3(29.5,0,72.8),Vector3(0,0,-3),Vector3(0,0,3))
	route.add_point(Vector3(36.8,0,75),Vector3(-3,0,0),Vector3(9,0,0))
	route.add_point(Vector3(90,0,75),Vector3(-9,0,0),Vector3(6,0,0))
	route.add_point(Vector3(101,0,64),Vector3(0,0,6),Vector3(0,0,-5))
	route.add_point(Vector3(92,0,51.5),Vector3(5,0,1.7),Vector3(-5,0,-1.7))
	route.add_point(Vector3(76,0,48),Vector3(5,0,1),Vector3(-6,0,-1.2))
	route.add_point(Vector3(60,0,40),Vector3(6,0,0))
	return route

static func widened_half_width(at: Vector3, approach_width: float, district_width: float) -> float:
	# Keep the original clearance between the community plaza and the fenced home.
	return lerpf(approach_width,district_width,smoothstep(47.0,54.0,at.x))

static func clears_vegetation(route: Curve3D, at: Vector3, radius: float) -> bool:
	var ground := Vector3(at.x,0,at.z)
	if not Rect2(23,34,85,47).grow(radius).has_point(Vector2(at.x,at.z)): return false
	var center := route.get_closest_point(ground)
	return GROUNDS.grow(radius).has_point(Vector2(at.x,at.z)) \
		or center.distance_to(ground)<widened_half_width(center,2.08,SIDEWALK_HALF_WIDTH)+radius

static func build_road(world: Node3D, route: Curve3D):
	var points := route.get_baked_points()
	world.town_strip(points,SIDEWALK_HALF_WIDTH,.118,PAVING,Callable(),
		widened_half_width.bind(2.08,SIDEWALK_HALF_WIDTH)).name = "Maple Lake sidewalks"
	world.town_strip(points,ROAD_HALF_WIDTH,ROAD_HEIGHT,ASPHALT,Callable(),
		widened_half_width.bind(1.90,ROAD_HALF_WIDTH)).name = "Maple Lake through road"
	for i in range(3, floori((route.get_baked_length()-5.0)/3.8)):
		var distance := float(i)*3.8
		var at := route.sample_baked(distance)
		if at.distance_to(CROSSING)<1.65: continue
		var heading := route.sample_baked(distance+.3)-route.sample_baked(distance-.3)
		var dash: MeshInstance3D = world.district_art.piece(world,world,at+Vector3(0,.19,0),
			Vector3(.085,.012,1.5),Color("#dfc88d"))
		dash.rotation.y = atan2(heading.x,heading.z)
	var stripes := PackedVector3Array()
	for i in range(8): stripes.append(CROSSING+Vector3(0,.194,-2.21+i*.63))
	world.repeated_road_boxes(stripes,Vector3(2.7,.012,.29),PAINT,true)

static func build_exterior(world: Node3D):
	var hall := Node3D.new()
	hall.name = "Maple Lake Auction House"
	world.add_child(hall)
	hall.position = HALL
	var art: RefCounted = world.district_art
	art.piece(world,hall,Vector3(0,2.06,0),Vector3(14.8,4.12,10.0),BRICK,"brick")
	art.piece(world,hall,Vector3(0,.36,0),Vector3(14.96,.72,10.14),STONE,"brick")
	art.gable(world,hall,Vector3(0,5.19,0),Vector3(10.95,2.25,15.55),ROOF).rotation.y = PI*.5
	art.piece(world,hall,Vector3(0,4.13,0),Vector3(15.38,.22,10.7),TIMBER,"siding")
	art.piece(world,hall,Vector3(0,2.21,4.96),Vector3(6.0,4.42,1.72),STONE,"brick")
	art.gable(world,hall,Vector3(0,5.19,3.73),Vector3(6.8,2.12,5.05),ROOF)
	art.piece(world,hall,Vector3(0,4.16,5.88),Vector3(5.88,1.06,.18),GOLD)
	art.piece(world,hall,Vector3(0,4.16,5.99),Vector3(5.67,.88,.10),TIMBER)
	art.paint_sign(hall,"AUCTION HOUSE",Vector3(0,4.17,6.055),51,PAINT)
	art.door(world,hall,Vector3(0,1.08,5.86),TIMBER)
	art.window(world,hall,Vector3(0,2.94,5.85),Vector2(2.9,.88),TIMBER)
	for side in [-1.0,1.0]:
		for offset in [3.95,6.12]:
			art.window(world,hall,Vector3(offset*side,2.05,5.04),Vector2(1.26,1.64),STONE)
		art.piece(world,hall,Vector3(2.18*side,1.57,5.92),Vector3(.63,1.74,.10),ROOF)
		art.piece(world,hall,Vector3(2.18*side,2.01,5.99),Vector3(.44,.06,.05),GOLD)
		art.planter(world,hall,Vector3(3.74*side,0,6.72),STONE)
		art.planter(world,hall,Vector3(5.18*side,0,6.72),STONE)
		light_post(world,HALL+Vector3(side*4.72,0,9.05))
	var emblem: MeshInstance3D = art.piece(world,hall,Vector3(.25,5.35,6.19),Vector3(.82,.33,.18),GOLD)
	emblem.rotation.z = -.52
	var handle: MeshInstance3D = art.piece(world,hall,Vector3(.06,5.03,6.19),Vector3(.15,.78,.16),GOLD.darkened(.23))
	handle.rotation.z = -.52
	art.piece(world,hall,Vector3(0,.09,6.26),Vector3(3.55,.18,1.36),STONE,"concrete")
	world.box(SCHEDULE_SIGN+Vector3(0,-.56,-.09),Vector3(.12,1.18,.13),TIMBER)
	world.box(SCHEDULE_SIGN+Vector3(0,0,-.1),Vector3(2.85,.58,.16),TIMBER)
	build_forecourt(world)

static func build_forecourt(world: Node3D):
	var art: RefCounted = world.district_art
	art.piece(world,world,Vector3(82.2,.067,70.46),Vector3(16.0,.13,3.7),PAVING,"concrete")
	art.piece(world,world,Vector3(74.03,.07,70.46),Vector3(.70,.13,1.38),PAVING,"concrete")
	world.town_strip(PackedVector3Array([FRONT,CROSSING+Vector3(0,0,-2.55)]),1.42,.151,PAVING)
	world.town_strip(PackedVector3Array([CROSSING+Vector3(0,0,2.57),Vector3(82,0,81.6),Vector3(79,0,87),
		Vector3(76.5,0,89.25)]),.92,.111,PAVING)
	# Parking stalls face an aisle that opens directly onto the road.
	art.piece(world,world,Vector3(69.56,.067,65.9),Vector3(8.7,.13,13.5),ASPHALT)
	world.town_strip(PackedVector3Array([Vector3(71.85,0,71.5),Vector3(71.85,0,74.94)]),1.9,.169,ASPHALT)
	art.piece(world,world,Vector3(67.65,.135,70.93),Vector3(4.26,.014,2.86),Color("#486c90"))
	for z in [59.81,62.73,65.66,68.58,72.4]:
		art.piece(world,world,Vector3(67.65,.146,z),Vector3(4.22,.013,.085),PAINT)
	art.piece(world,world,Vector3(65.55,.146,66.1),Vector3(.085,.013,12.66),PAINT)
	world.imported_prop("sedan",Vector3(67.7,.143,64.14),3.4,world)
	world.imported_prop("suv",Vector3(67.7,.143,67.08),3.4,world)
	# Deliveries stay to the east of the entrance and the pedestrian crossing.
	art.piece(world,world,Vector3(93.66,1.56,62.0),Vector3(5.12,3.12,6.2),BRICK.darkened(.1),"brick")
	art.piece(world,world,Vector3(93.66,3.22,62.0),Vector3(5.55,.26,6.57),Color("#4d5b6d"),"roof")
	art.piece(world,world,Vector3(93.66,1.18,65.14),Vector3(3.20,2.35,.11),Color("#574f52"))
	for y in [.32,.67,1.02,1.37,1.72,2.07]:
		art.piece(world,world,Vector3(93.66,y,65.21),Vector3(3.1,.05,.025),Color("#8e8079"))
	art.paint_sign(world,"LOADING",Vector3(93.66,2.72,65.17),29,PAINT)
	art.piece(world,world,Vector3(93.66,.068,69.24),Vector3(5.25,.134,8.15),ASPHALT)
	world.town_strip(PackedVector3Array([Vector3(93.66,0,72.6),Vector3(93.66,0,74.75)]),2.12,.167,ASPHALT)
	for side in [-1.0,1.0]:
		art.piece(world,world,Vector3(93.66+side*1.74,.143,68.62),Vector3(.08,.013,4.58),GOLD)
	world.imported_prop("van",Vector3(93.66,.142,68.75),3.8,world)

static func light_post(world: Node3D, at: Vector3):
	var art: RefCounted = world.district_art
	art.piece(world,world,at+Vector3(0,1.21,0),Vector3(.1,2.42,.1),TIMBER)
	art.piece(world,world,at+Vector3(0,2.43,0),Vector3(.35,.38,.35),GOLD)
	art.piece(world,world,at+Vector3(0,2.65,0),Vector3(.43,.09,.43),TIMBER)
