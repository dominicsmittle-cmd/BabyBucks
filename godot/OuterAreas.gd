extends RefCounted

const FOREST_DESK := Vector3(141,0,68.5)
const FOREST_RECOVERY := Vector3(143.4,0,70.3)
const FOREST_TRAIL := [
	Vector3(141,0,70),Vector3(134,0,76),Vector3(128,0,83),
	Vector3(121,0,87),Vector3(115,0,95),Vector3(107,0,103),
]
const FOREST_MARKS := [Vector3(134,0,76),Vector3(121,0,87),Vector3(107,0,103)]
const FIELD_KIT := Vector3(159,0,101)
const BEAR_DENS := [
	Vector3(100,0,95),Vector3(112,0,78),Vector3(121,0,105),
	Vector3(140,0,87),Vector3(153,0,99),Vector3(168,0,87),
]
const AREA_NAMES := ["Westwood Orchard","Eastbank Rail Yard","Maple Fairgrounds","Pinewatch Forest"]

var map_labels: Array[Label3D] = []
var access_roads: Array[Curve3D] = []

static func area_at(point: Vector3) -> int:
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
		[Vector3(129,0,-57),Vector3(129,0,-75),Vector3(138,0,-81),Vector3(164,0,-81)],
		[Vector3(-145,0,52),Vector3(-145,0,66),Vector3(-139,0,73),Vector3(-118,0,73)],
		[Vector3(145,0,52),Vector3(145,0,63),Vector3(144,0,67)],
	]
	for points in routes:
		var curve := Curve3D.new()
		for point in points: curve.add_point(point)
		access_roads.append(curve)
		world.town_strip(curve.get_baked_points(),3.35,.084,Color("#c3b49e"))
		world.town_strip(curve.get_baked_points(),2.45,.17,Color("#515462"))
	build_orchard(world)
	build_rail_yard(world)
	build_fairgrounds(world)
	build_forest(world)
	var positions := [Vector3(-131,7,-100),Vector3(131,7,-101),Vector3(-133,7,98),Vector3(133,7,98)]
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

func build_orchard(world: Node3D):
	world.box(Vector3(-133,-.016,-91),Vector3(86,.11,43),Color("#98a46a"))
	world.box(Vector3(-96,.045,-83),Vector3(8,.11,7),Color("#beaf91"))
	world.destination_sign("WESTWOOD ORCHARD",Vector3(-112,2.4,-80),48)
	var positions: Array[Vector3] = []
	var sizes: Array[float] = []
	var fruit := PackedVector3Array()
	for row in range(4):
		var z := -91.0-row*5.4
		world.box(Vector3(-125,.042,z),Vector3(44,.09,3.7),Color("#9d8556"))
		for index in range(8):
			var x := -145.0+index*5.6
			positions.append(Vector3(x,0,z))
			sizes.append(1.08+float((index+row)%3)*.13)
			fruit.append(Vector3(x-.55,1.93,z+.4))
			fruit.append(Vector3(x+.49,2.04,z-.18))
	plant_grove(world,positions,sizes,false)
	world.repeated_road_boxes(fruit,Vector3(.25,.27,.24),Color("#d46e55"))
	world.box(Vector3(-157,1.75,-99),Vector3(12,3.5,8.2),Color("#a65b45"))
	roof_piece(world,Vector3(-157,4.1,-99),Vector3(12.8,2.0,9),Color("#624237"))
	world.box(Vector3(-157,1.35,-94.85),Vector3(3.5,2.7,.16),Color("#633b32"))
	world.destination_sign("PACKING BARN",Vector3(-157,3.3,-94.75),39)
	for x in [-163.0,-160.5,-151.0,-148.5]:
		world.box(Vector3(x,.45,-91),Vector3(1.6,.9,1.45),Color("#a57545"))
		world.box(Vector3(x,.91,-91),Vector3(1.55,.2,1.4),Color("#c98453"))
	var posts := PackedVector3Array()
	for x in range(-172,-92,4): posts.append(Vector3(x,.48,-111))
	world.repeated_road_boxes(posts,Vector3(.15,.95,.16),Color("#c6ac80"))
	world.box(Vector3(-134,.63,-111),Vector3(76,.14,.13),Color("#c6ac80"))

func build_rail_yard(world: Node3D):
	world.box(Vector3(132,-.017,-92),Vector3(88,.11,45),Color("#929993"))
	world.box(Vector3(144,.06,-84),Vector3(45,.15,6),Color("#b7afa0"))
	world.destination_sign("EASTBANK RAIL YARD",Vector3(144,2.65,-84),46)
	for z in [-93.0,-104.0]:
		world.box(Vector3(135,.061,z),Vector3(80,.13,3.2),Color("#666c69"))
		for rail in [-.65,.65]:
			world.box(Vector3(135,.27,z+rail),Vector3(80,.11,.095),Color("#a8b4b6"))
		var ties := PackedVector3Array()
		for x in range(96,175,2): ties.append(Vector3(x,.185,z))
		world.repeated_road_boxes(ties,Vector3(.34,.16,2.7),Color("#695848"))
	for i in range(4):
		var x := 113.0+i*11.3
		var color: Color = [Color("#b66b54"),Color("#437b7e"),Color("#b38649"),Color("#5c8589")][i]
		world.box(Vector3(x,.68,-104),Vector3(9.5,.7,2.35),Color("#353b3c"))
		world.box(Vector3(x,1.8,-104),Vector3(9.1,1.85,2.5),color)
		for slat in range(8):
			world.box(Vector3(x-3.7+slat*1.05,1.8,-102.73),Vector3(.075,1.64,.06),color.darkened(.23))
		for axle in [-3.2,3.2]:
			for rail in [-.87,.87]:
				world.ball(Vector3(x+axle,.43,-104+rail),Vector3(.7,.70,.30),Color("#41474b"))
	world.box(Vector3(105,1.9,-82.5),Vector3(12,3.8,6.5),Color("#819c9a"))
	roof_piece(world,Vector3(105,4.4,-82.5),Vector3(12.6,1.5,7.2),Color("#38646b"))
	for dx in [-3.2,3.2]:
		world.box(Vector3(105+dx,1.85,-79.19),Vector3(1.8,1.16,.08),Color("#98bbbc"))
	world.destination_sign("FREIGHT OFFICE",Vector3(105,3.2,-79.15),37)
	for x in [159.0,169.0]:
		for z in [-89.0,-99.0]:
			world.box(Vector3(x,2.7,z),Vector3(.42,5.4,.45),Color("#a8773e"))
	world.box(Vector3(164,5.45,-94),Vector3(11,.43,.65),Color("#cba259"))
	world.box(Vector3(166,3.65,-94),Vector3(.12,3.55,.11),Color("#4d5551"))

func build_fairgrounds(world: Node3D):
	world.box(Vector3(-132,-.011,87),Vector3(84,.10,49),Color("#87a36d"))
	world.box(Vector3(-131,.05,88),Vector3(64,.13,30),Color("#cfb891"))
	world.box(Vector3(-127,.086,85),Vector3(21,.09,13),Color("#d6c9ac"))
	world.destination_sign("MAPLE FAIRGROUNDS",Vector3(-132,2.9,75),48)
	for i in range(6):
		var x := -159.0+float(i%3)*12.5
		var z := 80.0+float(i/3)*19.0
		var color: Color = [Color("#bc6655"),Color("#438486"),Color("#d1a24f")][i%3]
		for dx in [-2.3,2.3]:
			for dz in [-1.65,1.65]:
				world.box(Vector3(x+dx,1.15,z+dz),Vector3(.13,2.3,.13),Color("#9a7354"))
		roof_piece(world,Vector3(x,2.55,z),Vector3(5.45,.9,4.15),color)
		world.box(Vector3(x,.72,z),Vector3(4.2,.18,1.0),Color("#aa8057"))
		world.box(Vector3(x,1.53,z-1.68),Vector3(4.6,.55,.06),color.lightened(.25))
	var wheel := TorusMesh.new()
	wheel.inner_radius = 5.22
	wheel.outer_radius = 5.55
	wheel.rings = 32
	wheel.ring_segments = 6
	var middle := Vector3(-107,6.4,96)
	var ring: MeshInstance3D = world.mesh_at(wheel,middle,Color("#668f92"))
	ring.rotation.x = PI/2
	for i in range(8):
		var angle := TAU*float(i)/8.0
		var offset := Vector3(cos(angle),sin(angle),0)*5.32
		var beam: MeshInstance3D = world.box(middle+offset*.5,Vector3(offset.length(),.11,.09),Color("#967b61"))
		beam.rotation.z = angle
		world.box(middle+offset+Vector3(0,-.32,.15),Vector3(1.2,.60,.82),Color("#c66b58") if i%2==0 else Color("#dab36b"))
	for dx in [-2.15,2.15]:
		world.box(Vector3(middle.x+dx,2.96,96.55),Vector3(.34,5.9,.4),Color("#657e80"))
	world.box(Vector3(-107,.12,96),Vector3(13,.22,5.8),Color("#bca98b"))

func build_forest(world: Node3D):
	world.box(Vector3(133,-.022,87.7),Vector3(86,.103,54),Color("#537650"))
	world.box(Vector3(102,.016,91),Vector3(22,.07,29),Color("#4e704c"))
	world.box(Vector3(155,.014,96.5),Vector3(35,.08,32),Color("#47684a"))
	var main_trail := PackedVector3Array(FOREST_TRAIL)
	world.town_strip(main_trail,1.05,.087,Color("#a38e67"))
	var ridge := PackedVector3Array([Vector3(134,0,76),Vector3(142,0,82),Vector3(149,0,91),Vector3(159,0,100),Vector3(168,0,106)])
	world.town_strip(ridge,.82,.086,Color("#9a845f"))
	world.box(Vector3(143,.055,69),Vector3(12,.15,7.8),Color("#bda787"))
	world.box(Vector3(136,1.42,69),Vector3(6.3,2.85,5.5),Color("#91694c"))
	roof_piece(world,Vector3(136,3.3,69),Vector3(7.12,1.36,6.16),Color("#435d4c"))
	world.box(Vector3(136,1.0,66.21),Vector3(1.13,2,.15),Color("#654b39"))
	world.destination_sign("PINEWATCH RANGER STATION",Vector3(138,3.0,65.55),41)
	world.destination_sign("BEAR COUNTRY",Vector3(145,2,74),40)
	var sites: Array[Vector3] = []
	var sizes: Array[float] = []
	for x_index in range(18):
		for z_index in range(10):
			var x := 92.0+x_index*4.7+sin(z_index+x_index)*1.25
			var z := 69.5+z_index*4.4+sin(x_index*3+z_index)*1.7
			if x>128.0 and z<74.0: continue
			var site := Vector3(x,0,z)
			if on_path(site,main_trail,2.4) or on_path(site,ridge,2.4): continue
			if site.distance_to(FIELD_KIT)<3.0: continue
			sites.append(site)
			sizes.append(1.55+absf(sin(x*z))*.90)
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
