extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const AREA := Rect2(WorldExpansion.OLD_TOWN_ORIGINAL.position+Vector2(WorldExpansion.OLD_TOWN_SHIFT.x,WorldExpansion.OLD_TOWN_SHIFT.z),WorldExpansion.OLD_TOWN_ORIGINAL.size)
const HALL := (Vector3(-227,0,-63)+WorldExpansion.OLD_TOWN_SHIFT)
const SQUARE := (Vector3(-220,0,-53)+WorldExpansion.OLD_TOWN_SHIFT)
const ANTIQUES := (Vector3(-238,0,-86)+WorldExpansion.OLD_TOWN_SHIFT)
const LIBRARY := (Vector3(-218,0,-84)+WorldExpansion.OLD_TOWN_SHIFT)
const INN := (Vector3(-234,0,-105)+WorldExpansion.OLD_TOWN_SHIFT)
const WORKSHOP := (Vector3(-211,0,-105)+WorldExpansion.OLD_TOWN_SHIFT)
const TOWER := (Vector3(-209,0,-70)+WorldExpansion.OLD_TOWN_SHIFT)
const CHAPEL := (Vector3(-242,0,-64)+WorldExpansion.OLD_TOWN_SHIFT)
const MILL := (Vector3(-237,0,-40)+WorldExpansion.OLD_TOWN_SHIFT)
const MILL_WALK := (Vector3(-237,0,-35)+WorldExpansion.OLD_TOWN_SHIFT)
const FERRY_PIER := Rect2(-235.82+WorldExpansion.OLD_TOWN_SHIFT.x,-35.4+WorldExpansion.OLD_TOWN_SHIFT.z,2.16,6.34)
const GRAVE := (Vector3(-244,0,-49)+WorldExpansion.OLD_TOWN_SHIFT)
const STAGE := (Vector3(-231,0,-48)+WorldExpansion.OLD_TOWN_SHIFT)
const BULLETIN := (Vector3(-203,0,-61)+WorldExpansion.OLD_TOWN_SHIFT)
const VENUE_POINTS := [ANTIQUES,LIBRARY,INN,WORKSHOP,TOWER]
const DOORS := [
	ANTIQUES+Vector3(0,0,2.49),LIBRARY+Vector3(0,0,2.49),INN+Vector3(0,0,2.49),
	WORKSHOP+Vector3(0,0,2.49),TOWER+Vector3(0,0,2.27),
]
const SCALLOP := Color("#d8bc8b")
const STONE := Color("#a89985")
const COBBLES := Color("#aca397")
const WOOD := Color("#805342")
const IRON := Color("#414b48")
const COPPER := Color("#52786c")
const HOMES := [
	(Vector3(-240,0,-124)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-225,0,-124)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-209,0,-123)+WorldExpansion.OLD_TOWN_SHIFT),
	(Vector3(-192,0,-117)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-174,0,-107)+WorldExpansion.OLD_TOWN_SHIFT),
]
const HOME_LANE := [
	(Vector3(-242,0,-119)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-225,0,-119)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-209,0,-118)+WorldExpansion.OLD_TOWN_SHIFT),
	(Vector3(-192,0,-112)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-174,0,-102)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-170,0,-87)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-174,0,-84.5)+WorldExpansion.OLD_TOWN_SHIFT),
]
const HALL_LANE := [
	(Vector3(-243,0,-92)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-239,0,-81.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-226,0,-79.6)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-215,0,-79.6)+WorldExpansion.OLD_TOWN_SHIFT),
	(Vector3(-204,0,-81.1)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-191,0,-84.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-174,0,-84.5)+WorldExpansion.OLD_TOWN_SHIFT),
]

const RESIDENTS := ["Old Man Walter","Eleanor","Arthur","Mabel","The Clockkeeper"]
const PERSONALITIES := [5,1,8,2,7]
const WORK_PATHS := [
	[(Vector3(-243,0,-115)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-245,0,-94)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-246,0,-76)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-247.16,0,-59)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-247.16,0,-51)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-245.5,0,-48)+WorldExpansion.OLD_TOWN_SHIFT)],
	[(Vector3(-220,0,-108)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-222,0,-95)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-225,0,-79.6)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-218,0,-79.6)+WorldExpansion.OLD_TOWN_SHIFT)],
	[(Vector3(-218,0,-117)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-224,0,-113.7)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-242,0,-113.7)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-244,0,-99)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-243,0,-81.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-238,0,-81.1)+WorldExpansion.OLD_TOWN_SHIFT)],
	[(Vector3(-181,0,-106)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-170,0,-93)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-170,0,-85)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-183,0,-84.6)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-183,0,-72.7)+WorldExpansion.OLD_TOWN_SHIFT),
		(Vector3(-189,0,-68)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-194,0,-67.7)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-194,0,-64)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-200,0,-64)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-205,0,-59)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-212,0,-55.9)+WorldExpansion.OLD_TOWN_SHIFT),
		(Vector3(-224,0,-54.9)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-230,0,-46)+WorldExpansion.OLD_TOWN_SHIFT)],
	[(Vector3(-170,0,-87)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-178,0,-84.8)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-205,0,-84.8)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-203.9,0,-76)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-204.2,0,-67)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-209,0,-65.5)+WorldExpansion.OLD_TOWN_SHIFT)],
]

var world: Node3D
var art: RefCounted
var notices: Node3D
var stage: Node3D

func build(game: Node3D, road: Curve3D):
	world = game
	art = world.district_art
	lane(HOME_LANE,1.36)
	lane(HALL_LANE,1.36)
	lane([(Vector3(-239,0,-119)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-243,0,-113)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-243,0,-94)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-243,0,-92)+WorldExpansion.OLD_TOWN_SHIFT)],1.16)
	lane([(Vector3(-218,0,-118.6)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-220,0,-108)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-222,0,-95)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-225,0,-79.6)+WorldExpansion.OLD_TOWN_SHIFT)],1.28)
	lane([(Vector3(-239,0,-81.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-233,0,-77)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-220,0,-76)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-205,0,-76)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-200.2,0,-68)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-203,0,-64)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-205,0,-58)+WorldExpansion.OLD_TOWN_SHIFT)],1.34)
	lane([(Vector3(-244,0,-78)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-247,0,-71)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-247,0,-58)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-239,0,-50)+WorldExpansion.OLD_TOWN_SHIFT)],.99)
	lane([(Vector3(-225,0,-52)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-232,0,-45)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-230.5,0,-39)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-230.5,0,-35)+WorldExpansion.OLD_TOWN_SHIFT),MILL_WALK],1.13)
	lane([(Vector3(-206,0,-53)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-202,0,-53.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-201,0,-47)+WorldExpansion.OLD_TOWN_SHIFT)],1.03)
	lane([(Vector3(-204,0,-64)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-199.9,0,-64)+WorldExpansion.OLD_TOWN_SHIFT)],1.12)
	lane([(Vector3(-194,0,-64)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-194,0,-67.7)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-189,0,-68)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-178,0,-73.1)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-161,0,-73.1)+WorldExpansion.OLD_TOWN_SHIFT)],1.10)
	lane([(Vector3(-183,0,-84.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-183,0,-73.1)+WorldExpansion.OLD_TOWN_SHIFT)],1.16)
	lane([(Vector3(-172,0,-102)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-166,0,-100)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-166,0,-91.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-170,0,-87)+WorldExpansion.OLD_TOWN_SHIFT)],.88)
	crosswalk((Vector3(-183,0,-79)+WorldExpansion.OLD_TOWN_SHIFT),false)
	crosswalk(road.get_closest_point((Vector3(-197,0,-64)+WorldExpansion.OLD_TOWN_SHIFT)),true)
	archway((Vector3(-183,0,-86.1)+WorldExpansion.OLD_TOWN_SHIFT))
	build_square()
	build_hall()
	build_shops()
	build_homes()
	build_churchyard()
	build_wharf()
	build_first_landing()
	for at in [(Vector3(-243,0,-114)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-221,0,-112)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-201,0,-117)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-184,0,-107)+WorldExpansion.OLD_TOWN_SHIFT),
		(Vector3(-163,0,-97)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-190,0,-88)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-176,0,-86)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-225,0,-77)+WorldExpansion.OLD_TOWN_SHIFT),
		(Vector3(-235,0,-56)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-207,0,-63)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-207,0,-49)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-231,0,-43)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-244,0,-55)+WorldExpansion.OLD_TOWN_SHIFT)]:
		world.community_lamp(at)
	for at in [(Vector3(-247,0,-128)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-233,0,-129)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-216,0,-127)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-201,0,-127)+WorldExpansion.OLD_TOWN_SHIFT),
		(Vector3(-181,0,-121)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-164,0,-111)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-246,0,-86)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-243,0,-75)+WorldExpansion.OLD_TOWN_SHIFT),
		(Vector3(-205,0,-91)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-237,0,-56)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-205,0,-45)+WorldExpansion.OLD_TOWN_SHIFT)]:
		world.imported_prop("tree-oak-dark",at,4.2,world)

func lane(points: Array, width: float):
	var curve := Curve3D.new()
	curve.bake_interval = .62
	for i in range(points.size()):
		var tangent: Vector3 = (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)])*.13
		curve.add_point(points[i],-tangent,tangent)
	var baked := curve.get_baked_points()
	world.town_strip(baked,width+.16,.105,SCALLOP.darkened(.21))
	var strip: MeshInstance3D = world.town_strip(baked,width,.116,COBBLES)
	var surface: StandardMaterial3D = art.surface("cobble",COBBLES.darkened(.035))
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	strip.material_override = surface

func crosswalk(at: Vector3, along_x: bool):
	var marks := PackedVector3Array()
	for i in range(-3,4):
		marks.append(at+Vector3(float(i)*.64 if along_x else 0.0,.194,0.0 if along_x else float(i)*.64))
	world.repeated_road_boxes(marks,Vector3(.29,.012,1.55) if along_x else Vector3(1.55,.012,.29),Color("#e5d7bb"),true)

func node(at: Vector3) -> Node3D:
	var parent := Node3D.new()
	world.add_child(parent)
	parent.position = at
	return parent

func rect(at: Vector3, size: Vector2, tall: bool = false):
	world.register_world_solid(Rect2(Vector2(at.x,at.z)-size*.5,size),tall)

func piece(parent: Node3D, at: Vector3, size: Vector3, tint: Color, surface := "") -> MeshInstance3D:
	var mesh: MeshInstance3D = art.piece(world,parent,at,size,tint,surface)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func disc(parent: Node3D, at: Vector3, radius: float, height: float, tint: Color) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 16
	var mesh: MeshInstance3D = world.mesh_at(shape,at,tint,parent)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func archway(at: Vector3):
	var gate := node(at)
	for x in [-3.3,3.3]:
		piece(gate,Vector3(x,1.65,0),Vector3(.84,3.3,.92),STONE,"stone")
		piece(gate,Vector3(x,3.31,0),Vector3(1.08,.25,1.12),SCALLOP)
		piece(gate,Vector3(x,2.52,.49),Vector3(.37,.84,.08),Color("#a05b4e"))
		piece(gate,Vector3(x,3.64,0),Vector3(.33,.43,.33),Color("#edbb66"))
		rect(at+Vector3(x,0,0),Vector2(.87,.95),true)
	var board := piece(gate,Vector3(0,3.35,0),Vector3(5.94,.84,.21),WOOD,"siding")
	art.paint_sign(gate,"HISTORIC OLD TOWN",board.position+Vector3(0,0,.12),48,Color("#fff0c5"))
	art.paint_sign(gate,"HISTORIC OLD TOWN",board.position-Vector3(0,0,.12),48,Color("#fff0c5"),-1.0)

func build_square():
	var plaza := node((Vector3(-222,0,-61)+WorldExpansion.OLD_TOWN_SHIFT))
	piece(plaza,Vector3(0,.077,0),Vector3(33,.13,29),COBBLES,"cobble")
	var court := node(SQUARE+Vector3(1,0,0))
	disc(court,Vector3(0,.17,0),2.63,.13,STONE.darkened(.13))
	disc(court,Vector3(0,.42,0),1.75,.45,STONE)
	disc(court,Vector3(0,.66,0),1.83,.11,SCALLOP)
	disc(court,Vector3(0,.726,0),1.60,.027,Color("#549190"))
	disc(court,Vector3(0,.92,0),.35,.45,STONE)
	disc(court,Vector3(0,1.17,0),.64,.13,SCALLOP)
	disc(court,Vector3(0,1.25,0),.51,.025,Color("#81b9ae"))
	rect(court.position,Vector2(2.9,2.9))
	for i in range(8):
		var angle := float(i)*TAU/8
		flower_patch(court.position+Vector3(cos(angle)*2.34,0,sin(angle)*2.34),i)
	var well := node((Vector3(-215,0,-63)+WorldExpansion.OLD_TOWN_SHIFT))
	disc(well,Vector3(0,.4,0),.84,.72,STONE)
	disc(well,Vector3(0,.81,0),.93,.12,SCALLOP)
	disc(well,Vector3(0,.885,0),.64,.028,Color("#486d71"))
	rect(well.position,Vector2(1.59,1.59))
	for at in [(Vector3(-228,0,-53.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-210.5,0,-52)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-240,0,-54)+WorldExpansion.OLD_TOWN_SHIFT)]:
		var bench := node(at)
		piece(bench,Vector3(0,.39,0),Vector3(1.8,.15,.58),WOOD)
		piece(bench,Vector3(0,.66,-.22),Vector3(1.8,.26,.13),WOOD)
		for x in [-.62,.62]:
			piece(bench,Vector3(x,.23,0),Vector3(.17,.44,.48),IRON)
		rect(at,Vector2(1.65,.44))
	stage = node(STAGE)
	piece(stage,Vector3(0,.21,0),Vector3(4.2,.35,2.56),WOOD,"siding")
	for x in [-1.93,1.93]:
		piece(stage,Vector3(x,1.4,-.98),Vector3(.15,2.60,.16),WOOD)
	for i in range(7):
		piece(stage,Vector3((i-3)*.58,2.58,-.30),Vector3(.58,.11,1.67),Color("#b1634d") if i%2==0 else SCALLOP)
	for at in [(Vector3(-225,0,-47.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-213,0,-47.5)+WorldExpansion.OLD_TOWN_SHIFT)]:
		var stall := node(at)
		piece(stall,Vector3(0,.43,0),Vector3(2.03,.68,.72),COPPER,"siding")
		for x in [-.86,.86]:
			piece(stall,Vector3(x,1.34,-.23),Vector3(.10,1.94,.10),WOOD)
		for i in range(5):
			piece(stall,Vector3((i-2)*.42,2.22,0),Vector3(.43,.11,1.13),Color("#5d9084") if i%2==0 else SCALLOP)
		rect(at,Vector2(2.0,.68))
	notices = node(BULLETIN)
	piece(notices,Vector3(0,.73,0),Vector3(.18,1.46,.18),WOOD)
	piece(notices,Vector3(0,1.45,0),Vector3(2.47,.76,.16),WOOD)
	piece(notices,Vector3(0,1.46,.11),Vector3(2.29,.58,.07),SCALLOP)
	art.paint_sign(notices,"FOUNDER’S SQUARE",Vector3(0,1.46,.16),32,IRON)

func flower_patch(at: Vector3, seed: int):
	var planter := node(at)
	disc(planter,Vector3(0,.17,0),.34,.095,Color("#6d8256"))
	for i in range(3):
		var offset := Vector3(float(i-1)*.17,.28,float(i%2)*.18-.04)
		var bloom: Color = [Color("#ebc276"),Color("#c87473"),Color("#e8dbb5")][(i+seed)%3]
		world.ball(offset,Vector3(.14,.15,.13),bloom,planter).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_hall():
	var hall := node(HALL)
	var brick := Color("#b57a57")
	piece(hall,Vector3(0,2.28,0),Vector3(12.8,4.56,8.3),brick,"brick")
	piece(hall,Vector3(0,4.47,0),Vector3(13.12,.24,8.52),SCALLOP)
	art.gable(world,hall,Vector3(0,5.34,0),Vector3(8.95,2.20,13.4),Color("#486676")).rotation.y = PI*.5
	var tower_tint := Color("#b47a5e")
	piece(hall,Vector3(0,5.64,-.99),Vector3(4.25,3.05,3.55),tower_tint,"brick")
	piece(hall,Vector3(0,7.11,-.99),Vector3(4.52,.20,3.78),SCALLOP)
	art.gable(world,hall,Vector3(0,7.78,-.99),Vector3(4.8,1.35,4.07),Color("#536c76"))
	art.window(world,hall,Vector3(0,6.32,.83),Vector2(1.21,1.42),SCALLOP)
	piece(hall,Vector3(0,8.72,-.99),Vector3(.16,1.14,.16),IRON)
	art.gable(world,hall,Vector3(0,4.6,4.04),Vector3(3.55,1.13,7.92),Color("#715347")).rotation.y = PI*.5
	piece(hall,Vector3(0,3.85,4.41),Vector3(8.3,.65,.45),SCALLOP)
	for side in [-1,1]:
		var end: float = side*4.82
		piece(hall,Vector3(end,4.91,1.55),Vector3(2.68,1.58,2.49),brick,"brick")
		art.gable(world,hall,Vector3(end,5.75,1.55),Vector3(2.92,1.10,2.81),Color("#537387"))
		art.window(world,hall,Vector3(end,5.14,2.80),Vector2(.85,1.02),SCALLOP)
		piece(hall,Vector3(side*6.31,2.33,4.18),Vector3(.32,4.47,.34),SCALLOP)
	piece(hall,Vector3(0,.126,4.66),Vector3(8.05,.18,1.02),STONE)
	for x in [-3.69,-2.74,2.74,3.69]:
		disc(hall,Vector3(x,1.91,4.66),.20,3.39,SCALLOP)
		piece(hall,Vector3(x,.26,4.66),Vector3(.48,.25,.50),STONE)
		piece(hall,Vector3(x,3.57,4.66),Vector3(.50,.22,.51),SCALLOP.lightened(.12))
	art.door(world,hall,Vector3(0,1.13,4.18),WOOD.darkened(.30))
	for x in [-5.07,-2.23,2.23,5.07]:
		art.window(world,hall,Vector3(x,2.28,4.19),Vector2(.88,1.75),SCALLOP)
	for x in [-5.52,5.52]:
		piece(hall,Vector3(x,3.51,4.30),Vector3(.45,1.15,.08),Color("#a8453b"))
	art.paint_sign(hall,"HISTORICAL HALL",Vector3(0,3.87,4.66),57,IRON)
	rect(HALL,Vector2(12.8,8.3),true)

func build_shops():
	var names := ["ARTHUR’S ANTIQUES","ARCHIVE & LIBRARY","THE FERRY INN","RESTORATION WORKSHOP"]
	var colors := [Color("#a76348"),Color("#a57658"),Color("#857d5f"),Color("#a35749")]
	var accents := [Color("#a66d40"),COPPER,Color("#516474"),Color("#923e40")]
	for i in range(names.size()):
		var at: Vector3 = VENUE_POINTS[i]
		var shop: Node3D = art.storefront(world,at,colors[i],accents[i],names[i],"")
		var height := 1.42 if i in [0,3] else 1.95
		piece(shop,Vector3(0,3.52+height*.5,0),Vector3(7.73,height,4.53),colors[i],"brick" if i!=2 else "siding")
		for x in [-2.49,0.0,2.49]:
			art.window(world,shop,Vector3(x,3.55+height*.51,2.30),Vector2(.76,1.16),SCALLOP)
		art.gable(world,shop,Vector3(0,4.01+height,0),Vector3(4.99,1.38 if i==2 else .80,8.3),accents[i].darkened(.34)).rotation.y = PI*.5
		for stripe in range(9):
			var roof := piece(shop,Vector3((stripe-4)*.73,2.48,2.83),Vector3(.74,.10,.98),accents[i] if stripe%2==0 else SCALLOP)
			roof.rotation.x = .19
		art.planter(world,shop,Vector3(-3.16,0,2.86),accents[i])
		art.planter(world,shop,Vector3(3.16,0,2.86),accents[i])
		rect(at,Vector2(7.77,4.61),true)
		if i>=2:
			lane([at+Vector3(0,0,3),at+Vector3(0,0,7.0),(Vector3(-243,0,-98)+WorldExpansion.OLD_TOWN_SHIFT) if i==2 else (Vector3(-221,0,-98)+WorldExpansion.OLD_TOWN_SHIFT)],.99)
	var tower := node(TOWER)
	piece(tower,Vector3(0,3.73,0),Vector3(4.43,7.46,4.38),Color("#a27057"),"brick")
	piece(tower,Vector3(0,5.19,0),Vector3(4.62,.19,4.61),SCALLOP)
	piece(tower,Vector3(0,7.44,0),Vector3(4.80,.28,4.7),STONE)
	art.gable(world,tower,Vector3(0,8.31,0),Vector3(5.0,1.87,4.86),COPPER)
	art.door(world,tower,Vector3(0,1.10,2.22),WOOD.darkened(.21))
	var clockwork := node(TOWER+Vector3(0,6.30,2.25))
	clock_face(clockwork,Vector3.ZERO,1.07)
	var rear := Node3D.new()
	tower.add_child(rear)
	rear.rotation.y = PI
	clock_face(rear,Vector3(0,6.30,2.25),1.07)
	art.paint_sign(tower,"CLOCK TOWER",Vector3(0,2.35,2.24),36,SCALLOP)
	rect(TOWER,Vector2(4.43,4.38),true)

func clock_face(parent: Node3D, at: Vector3, radius: float):
	disc(parent,at,radius,.12,IRON).rotation.x = PI*.5
	disc(parent,at+Vector3(0,0,.09),radius*.88,.07,SCALLOP).rotation.x = PI*.5
	for i in range(12):
		var a := TAU*float(i)/12.0
		var tick := piece(parent,at+Vector3(sin(a)*radius*.72,cos(a)*radius*.72,.135),Vector3(radius*.07,radius*.13,.025),IRON)
		tick.rotation.z = -a
	piece(parent,at+Vector3(-radius*.14,radius*.13,.17),Vector3(radius*.10,radius*.47,.036),IRON).rotation.z = .78
	piece(parent,at+Vector3(radius*.23,radius*.04,.17),Vector3(radius*.09,radius*.56,.036),IRON).rotation.z = -1.36

func build_homes():
	var tints := [Color("#b57961"),Color("#88a093"),Color("#c2a27a"),Color("#aba496"),Color("#98766b")]
	for i in range(HOMES.size()):
		var at: Vector3 = HOMES[i]
		var cottage := node(at)
		var tint: Color = tints[i]
		piece(cottage,Vector3(0,.041,0),Vector3(10.4,.092,8.9),Color("#9eaa7d"))
		var height := 4.2 if i in [0,2] else 3.05
		piece(cottage,Vector3(0,height*.5,0),Vector3(7.0,height,5.6),tint,"brick" if i%2==0 else "siding")
		var roof: MeshInstance3D = art.gable(world,cottage,Vector3(0,height+.67,0),Vector3(6.28,1.69,7.63),tint.darkened(.43))
		roof.rotation.y = PI*.5
		if i in [0,2,4]:
			var wing: MeshInstance3D = art.gable(world,cottage,Vector3(-1.75,height+.47,1.85),Vector3(3.55,1.31,3.06),tint.darkened(.35))
			wing.rotation.y = PI*.5
			art.window(world,cottage,Vector3(-1.75,height-.42,2.84),Vector2(.80,.83),SCALLOP)
		piece(cottage,Vector3(2.21,height+.51,-1.43),Vector3(.55,1.73,.64),tint.darkened(.29),"brick")
		art.door(world,cottage,Vector3(0,1.07,2.82),COPPER.darkened(.27))
		for x in [-2.05,2.05]:
			art.window(world,cottage,Vector3(x,1.56,2.82),Vector2(1.10,1.16),SCALLOP)
			art.planter(world,cottage,Vector3(x,0,3.15),tint.darkened(.26),2)
		piece(cottage,Vector3(0,.10,3.14),Vector3(2.3,.18,.73),STONE)
		rect(at,Vector2(7.0,5.60),true)
		var front := at+Vector3(0,0,3.45)
		var walk: Vector3 = HOME_LANE[i]
		lane([front,Vector3(front.x,0,walk.z),walk],.77)
		var stop := walk+Vector3(2.0,0,0)
		for j in range(HOME_LANE.size()-1):
			var a: Vector3 = HOME_LANE[j]
			var b: Vector3 = HOME_LANE[j+1]
			if i==j or i==j+1:
				stop = walk.lerp(b if i==j else a,.42)
				if i==j: break
		var home_route := PackedVector3Array([front,Vector3(front.x,0,walk.z),walk,stop,walk])
		var work_route := PackedVector3Array([front,Vector3(front.x,0,walk.z),walk])
		work_route.append_array(PackedVector3Array(WORK_PATHS[i]))
		for j in range(work_route.size()-2,0,-1):
			work_route.append(work_route[j])
		world.add_household(home_route,tint.darkened(.18),i,work_route)

func build_churchyard():
	var chapel := node(CHAPEL)
	piece(chapel,Vector3(0,1.65,0),Vector3(5.8,3.3,5.8),Color("#c6be9f"),"siding")
	art.gable(world,chapel,Vector3(0,4.01,0),Vector3(6.22,1.65,6.45),Color("#51605e"))
	piece(chapel,Vector3(0,4.25,1.54),Vector3(1.83,2.13,1.86),SCALLOP,"siding")
	art.gable(world,chapel,Vector3(0,5.76,1.55),Vector3(2.22,1.17,2.16),COPPER)
	art.door(world,chapel,Vector3(0,1.07,2.92),WOOD)
	art.window(world,chapel,Vector3(0,4.70,2.50),Vector2(.76,.81),COPPER)
	art.paint_sign(chapel,"FERRY CHAPEL",Vector3(0,2.55,2.94),32,WOOD)
	rect(CHAPEL,Vector2(5.8,5.80),true)
	lane([(Vector3(-242,0,-60.9)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-243,0,-56.9)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-244,0,-54)+WorldExpansion.OLD_TOWN_SHIFT),GRAVE],.92)
	for i in range(8):
		var at := Vector3(-240.85-float(i%2)*5.35,0,-53.7-float(i/2)*1.67)+WorldExpansion.OLD_TOWN_SHIFT
		var headstone := node(at)
		var height := .57+float(i%3)*.16
		piece(headstone,Vector3(0,.10,0),Vector3(.91,.19,.58),STONE.darkened(.21))
		var slab := piece(headstone,Vector3(0,height*.54,0),Vector3(.64,height,.27),STONE)
		slab.rotation.z = sin(float(i))*.10
		world.ball(Vector3(0,height*.98,0),Vector3(.63,.37,.25),STONE,headstone)
		rect(at,Vector2(.82,.48))
	var memorial := node(GRAVE-Vector3(0,0,.85))
	piece(memorial,Vector3(0,.32,0),Vector3(1.20,.61,.78),STONE,"stone")
	piece(memorial,Vector3(0,.92,0),Vector3(.78,.67,.43),STONE.lightened(.14))
	art.paint_sign(memorial,"FERRY CREW",Vector3(0,.93,.23),30,IRON)
	rect(memorial.position,Vector2(1.20,.78))
	for x in [-247.8,-240.0]:
		var fence := node(Vector3(x+WorldExpansion.OLD_TOWN_SHIFT.x,0,-55.3))
		for y in [.36,.78]:
			piece(fence,Vector3(0,y,0),Vector3(.12,.08,6.3),IRON)
		for j in range(9):
			piece(fence,Vector3(0,.48,-2.87+j*.71),Vector3(.13,.96,.12),IRON)

func build_wharf():
	var mill := node(MILL)
	piece(mill,Vector3(0,1.58,0),Vector3(5.2,3.16,4.8),Color("#b78f56"),"siding")
	art.gable(world,mill,Vector3(0,3.88,0),Vector3(5.71,1.73,5.3),COPPER)
	art.window(world,mill,Vector3(1.10,2.03,2.42),Vector2(1.16,1.18),SCALLOP)
	art.paint_sign(mill,"OLD FERRY MILL",Vector3(0,2.87,2.43),32,SCALLOP)
	rect(MILL,Vector2(5.2,4.8),true)
	var wheel := node(MILL+Vector3(-2.07,1.40,2.72))
	wheel.rotation.y = .17
	for i in range(12):
		var angle := float(i)*TAU/12.0
		var paddle := piece(wheel,Vector3(cos(angle)*1.19,sin(angle)*1.19,0),Vector3(.69,.22,.45),WOOD)
		paddle.rotation.z = angle+PI*.5
		if i%2==0:
			var spoke := piece(wheel,Vector3(cos(angle)*.57,sin(angle)*.57,0),Vector3(1.26,.12,.24),SCALLOP.darkened(.24))
			spoke.rotation.z = angle
	disc(wheel,Vector3.ZERO,.22,.51,IRON).rotation.x = PI*.5
	var deck := node(MILL_WALK)
	piece(deck,Vector3(-.65,.09,0),Vector3(8.0,.18,2.29),WOOD,"siding")
	for side in [-1.0,1.0]:
		var rails := [[-.65,8.0]] if side<0.0 else [[-1.735,5.83]]
		for rail: Array in rails:
			piece(deck,Vector3(rail[0],.59,side*1.09),Vector3(rail[1],.12,.12),WOOD)
			rect(deck.position+Vector3(rail[0],0,side*1.09),Vector2(rail[1],.12))
		for i in range(8):
			var x := -4.45+i*1.08
			if side>0.0 and absf(deck.position.x+x-FERRY_PIER.get_center().x)<1.12: continue
			piece(deck,Vector3(x,.35,side*1.09),Vector3(.16,.70,.16),WOOD)

	var pier := node(Vector3(FERRY_PIER.get_center().x,0,FERRY_PIER.get_center().y))
	piece(pier,Vector3(0,.090,0),Vector3(FERRY_PIER.size.x,.18,FERRY_PIER.size.y),WOOD,"siding")
	for x in [-1.01,1.01]:
		piece(pier,Vector3(x,.58,0),Vector3(.11,.12,FERRY_PIER.size.y),WOOD)
		for i in range(4):
			piece(pier,Vector3(x,.10,-2.8+float(i)*1.86),Vector3(.19,1.58,.21),WOOD.darkened(.16))
		rect(pier.position+Vector3(x,0,0),Vector2(.13,FERRY_PIER.size.y))
	piece(pier,Vector3(0,.58,3.08),Vector3(2.14,.12,.11),WOOD)
	rect(pier.position+Vector3(0,0,3.08),Vector2(2.14,.13))

func build_first_landing():
	var at := (Vector3(-241,0,-44.8)+WorldExpansion.OLD_TOWN_SHIFT)
	var arch := node(at)
	for side in [-1.0,1.0]:
		for row in range(5):
			piece(arch,Vector3(side*1.38,float(row)*.42+.22,0),Vector3(.67,.42,.68),STONE.darkened(.025*row),"stone")
		rect(at+Vector3(side*1.38,0,0),Vector2(.67,.68),true)
	for i in range(9):
		var angle := float(i)*PI/8.0
		var wedge := piece(arch,Vector3(cos(angle)*1.36,2.13+sin(angle)*.94,0),Vector3(.46,.55,.70),STONE,"stone")
		wedge.rotation.z = angle-PI*.5
	art.paint_sign(arch,"FIRST FERRY LANDING",Vector3(0,2.99,.39),30,SCALLOP)
	lane([(Vector3(-239,0,-50)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-239,0,-47)+WorldExpansion.OLD_TOWN_SHIFT),at,(Vector3(-240,0,-45.4)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-235,0,-44.3)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-230.5,0,-39)+WorldExpansion.OLD_TOWN_SHIFT)],.79)
