extends RefCounted

const OLD_TOWN := Rect2(-233,-116,79,75)
const RUINS := Rect2(-145,-179,70,54)
const CEMETERY := Rect2(-246,18,66,50)
const QUARRY := Rect2(-114,93,73,76)
const QUARRY_CENTER := Vector2(-77,131)
const QUARRY_RADIUS := Vector2(32,34)
const OLD_BRIDGE_X := -197.0
const GRAVE_GATE := Vector3(-213,0,18.0)
const CEMETERY_SIDE_GATE := Vector3(-180,0,58)
const KEEPER_POST := Vector3(-235.5,0,22.5)
const GHOST_MONUMENT := Vector3(-213,0,63)
const QUARRY_GATE := Vector3(-77,0,95.0)
const MINE_DOOR := Vector3(-72.5,-9.6,131.8)
const MINE_EXIT := MINE_DOOR+Vector3(0,0,2.1)
const SERVICE_HATCH := Vector3(-43.6,0,113.6)
const HISTORY_DESK := Vector3(-227,0,-56.6)
const HISTORY_STOPS := [Vector3(-233,0,-58.0),Vector3(-213.4,0,-61.8),Vector3(-201.0,0,-47.0)]
const RUIN_COURTS := [Vector3(-131,0,-150),Vector3(-120,0,-173),Vector3(-82,0,-157)]
const QUARRY_APPROACH := [
	Vector3(-77,0,87.36), Vector3(-80.9,0,87.36), Vector3(-81.1,0,90.5),
	Vector3(-80.9,0,92.6), QUARRY_GATE,
]
const RUINS_TRAIL := [
	Vector3(-80,0,-103.7), Vector3(-79.0,0,-117.5), Vector3(-97,0,-120.7), Vector3(-115.9,0,-126),
	Vector3(-116,0,-139.8), Vector3(-117.5,0,-143.5), Vector3(-117.1,0,-146.6),
	Vector3(-111,0,-150.5), Vector3(-111,0,-154.8), Vector3(-101,0,-160), Vector3(-91,0,-163),
]
const QUARRY_SAMPLE_STEPS := [32,76,126]
const QuarryGround := preload("res://QuarryGround.gdshader")
const STONE := Color("#93897c")
const IRON := Color("#414c49")
const EARTH := Color("#bb986d")
const NAMES := ["Historic Old Town","Overgrown Ruins","Cemetery","Quarry"]
const MAP_POSITIONS := [Vector3(-196,8,-79),Vector3(-110,8,-153),Vector3(-213,8,40),Vector3(-77,8,132)]

var streets: Dictionary = {}

static func area_index(at: Vector3) -> int:
	var point := Vector2(at.x,at.z)
	for i in range(4):
		if [OLD_TOWN,RUINS,CEMETERY,QUARRY][i].has_point(point): return i
	return -1

func reserves_ground(at: Vector3) -> bool:
	if area_index(at)>=0: return true
	for street: Curve3D in streets.values():
		if street.get_closest_point(at).distance_squared_to(at)<23.0: return true
	return false

static func craft_street(anchors: Array) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = .45
	for i in range(anchors.size()):
		var tangent: Vector3 = (anchors[mini(i+1,anchors.size()-1)]-anchors[maxi(i-1,0)])*.12
		curve.add_point(anchors[i],-tangent,tangent)
	return curve

func build(world: Node3D, westwood: Curve3D, market: Curve3D, southside: Curve3D):
	var old_junction := westwood.get_closest_point(Vector3(-138,0,-80))
	streets.old_town = craft_street([Vector3(OLD_BRIDGE_X,0,4.7),Vector3(OLD_BRIDGE_X,0,-47),Vector3(OLD_BRIDGE_X,0,-68),
		Vector3(-189,0,-79),Vector3(-155,0,-79),old_junction])
	var ruin_junction := westwood.get_closest_point(Vector3(-162,0,-116))
	streets.ruins = craft_street([ruin_junction,Vector3(-145,0,-126),Vector3(-128,0,-134),Vector3(-80,0,-134)])
	var market_end := market.get_point_position(market.point_count-1)
	streets.market_link = craft_street([market_end,Vector3(-76,0,-99),Vector3(-72,0,-106),Vector3(-74,0,-120),Vector3(-80,0,-134)])
	var hill_junction: Vector3 = streets.market_link.get_closest_point(Vector3(-72,0,-109))
	streets.hill_link = craft_street([hill_junction,Vector3(-64,0,-99),Vector3(-61,0,-89),Vector3(-49.6,0,-84)])
	var quarry_junction := southside.get_closest_point(Vector3(-142,0,94))
	streets.quarry = craft_street([quarry_junction,Vector3(-128,0,92),Vector3(-110,0,85),Vector3(-92,0,85),
		Vector3(-58,0,85),Vector3(-49,0,89),Vector3(-46,0,96),Vector3(-46,0,105)])
	for street: Curve3D in streets.values():
		world.town_strip(street.get_baked_points(),3.0,.086,Color("#aa9d85"))
		var asphalt: MeshInstance3D = world.town_strip(street.get_baked_points(),2.27,.180,Color("#515462"))
		asphalt.material_override = world.district_art.surface("asphalt",Color("#515462"))
		var marks := PackedVector3Array()
		var length := street.get_baked_length()
		for i in range(5,int(length)-4,4):
			var point := street.sample_baked(float(i))+Vector3(0,.188,0)
			var heading := street.sample_baked(i+.3)-point
			if absf(heading.x)>absf(heading.z):
				marks.append(point)
			elif street==streets.old_town and point.z<-.1 and point.z>-62:
				var stripe: MeshInstance3D = world.box(point,Vector3(.080,.016,1.03),Color("#e2d1a5"))
				stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.repeated_road_boxes(marks,Vector3(1.02,.016,.08),Color("#e2d1a5"),true)
	# A single deck bridges the full channel without breaking up the road surface.
	var channel: float = world.river_z(OLD_BRIDGE_X)
	for side in [-1.0,1.0]:
		var x: float = OLD_BRIDGE_X+side*2.73
		world.box(Vector3(x,.34,channel),Vector3(.38,.43,10.4),STONE)
		world.box(Vector3(x,.80,channel),Vector3(.16,.17,10.4),IRON)
		for step in range(-4,5,2):
			world.box(Vector3(x,.53,channel+step),Vector3(.16,.64,.16),STONE)
	old_town(world)
	ruins(world)
	cemetery(world)
	quarry(world)

func old_town(world: Node3D):
	var colors := [Color("#a97055"),Color("#d2b89b"),Color("#8a9990"),Color("#c39170"),Color("#aea080")]
	var street_z := -79.0
	world.landscape.walk(world,craft_street([Vector3(-229,0,-90.9),Vector3(-198,0,-90.9),Vector3(-188,0,-86),Vector3(-181,0,-84.7)]).get_baked_points(),.94,.100)
	world.landscape.walk(world,PackedVector3Array([Vector3(-192,0,street_z-5.7),Vector3(-154,0,street_z-5.7)]),1.21,.099)
	world.landscape.walk(world,PackedVector3Array([Vector3(-192,0,street_z+5.9),Vector3(-157,0,street_z+5.9)]),1.08,.097)
	for i in range(5):
		var x := -224.0+i*13.8
		var z := -97.5 if i<3 else -94.5
		var color: Color = colors[i]
		var addr := Vector3(x,0,z)
		world.box(addr+Vector3(0,.032,0),Vector3(12.5,.13,13.6),Color("#9eab82"))
		var house := Vector3(x,0,z)
		var wall: MeshInstance3D = world.box(house+Vector3(0,1.78,0),Vector3(8.7,3.56,6.4),color)
		wall.material_override = world.district_art.surface("brick" if i%2==0 else "siding",color)
		world.district_art.gable(world,world,house+Vector3(0,4.12,0),Vector3(7.2,1.58,9.35),Color("#5b5655")).rotation.y = PI*.5
		world.district_art.door(world,world,house+Vector3(.0,1.10,3.20),Color("#53655b"))
		world.box(house+Vector3(2.75,4.20,-1.65),Vector3(.69,2.06,.84),color.darkened(.18))
		for side in [-1.0,1.0]:
			world.district_art.window(world,world,house+Vector3(side*2.65,1.79,3.21),Vector2(1.32,1.49))
		var walk := Vector3(x,0,-85.1 if x>-195.0 else -90.9)
		world.landscape.walk(world,PackedVector3Array([house+Vector3(0,0,3.31),walk]),.67,.117)
		world.add_household(PackedVector3Array([house+Vector3(0,0,3.47),walk,walk+Vector3(4.0,0,0),walk]),color.darkened(.17))

	var square := Vector3(-222,0,-64)
	world.box(square+Vector3(0,.060,0),Vector3(33, .18,26),Color("#b4a88c")).material_override = world.district_art.surface("concrete",Color("#b4a88c"))
	for i in range(9):
		world.box(square+Vector3(-15.0+i*3.75,.151,0),Vector3(.042,.010,24),Color("#9b9078")).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hall := square+Vector3(-5,0,1)
	world.box(hall+Vector3(0,2.25,0),Vector3(12.0,4.5,8.2),Color("#9c6450")).material_override = world.district_art.surface("brick",Color("#9c6450"))
	world.district_art.gable(world,world,hall+Vector3(0,5.2,0),Vector3(9.0,1.57,12.6),Color("#586057")).rotation.y = PI*.5
	world.box(hall+Vector3(0,5.71,1.2),Vector3(3.1,4.5,3.0),Color("#d6bd96"))
	world.district_art.gable(world,world,hall+Vector3(0,8.41,1.2),Vector3(3.7,1.33,3.6),Color("#4a625d"))
	world.district_art.door(world,world,hall+Vector3(0,1.10,4.13),Color("#6b4c40"))
	for x in [-3.4,3.4]:
		world.district_art.window(world,world,hall+Vector3(x,2.28,4.16),Vector2(1.76,2.80))
	world.district_art.paint_sign(world,"HISTORY HALL",hall+Vector3(0,3.49,4.23),38,Color("#fbdfa6"))
	world.district_art.paint_sign(world,"XII",hall+Vector3(0,6.89,2.73),46,Color("#544c46"))
	var well := square+Vector3(7,0,1)
	make_cylinder(world,well+Vector3(0,.37,0),1.14,.74,STONE)
	make_cylinder(world,well+Vector3(0,.77,0),1.24,.11,Color("#c5bba2"))
	make_cylinder(world,well+Vector3(0,.83,0),.88,.026,Color("#426f72"))
	for corner in [Vector3(-233,0,-72),Vector3(-208,0,-73),Vector3(-208,0,-53),Vector3(-235,0,-54),Vector3(-182,0,-69)]:
		world.community_lamp(corner)
	world.landscape.walk(world,PackedVector3Array([Vector3(-207,0,-64),Vector3(-199.9,0,-64)]),1.12,.092)
	world.landscape.walk(world,PackedVector3Array([Vector3(-193.5,0,-64),Vector3(-189,0,-68),Vector3(-178,0,-73.1)]),.88,.094)
	world.destination_sign("HISTORIC OLD TOWN",Vector3(-202,1.85,-52),44)
	world.destination_sign("HISTORY HALL & SQUARE ←",Vector3(-190,1.52,-71),34)
	var archive_walk := craft_street([Vector3(-199.7,0,-64),Vector3(-206,0,-60),Vector3(-213,0,-55),
		Vector3(-227,0,-54.3),Vector3(-233,0,-56.8)])
	world.landscape.walk(world,archive_walk.get_baked_points(),1.02,.194)
	world.landscape.walk(world,craft_street([Vector3(-206,0,-59.1),Vector3(-204,0,-53),HISTORY_STOPS[2]]).get_baked_points(),.88,.106)
	wayfinding(world,Vector3(-207.8,0,-56.25),"Heritage trail")
	wayfinding(world,Vector3(-202.2,0,-49.1),"Bridge overlook")
	for x in [-231.8,-219.4]:
		var booth := Vector3(x,0,-72.5)
		world.box(booth+Vector3(0,.52,0),Vector3(2.46,.88,.72),Color("#8b634e"))
		for side in [-1.0,1.0]:
			world.box(booth+Vector3(side*1.02,1.31,-.31),Vector3(.15,1.90,.15),IRON)
		for stripe in range(7):
			world.box(booth+Vector3((stripe-3)*.36,2.22,0),Vector3(.37,.12,1.2),
				Color("#b97d64") if stripe%2==0 else Color("#e5ceb0"))
		world.imported_prop("survival-barrel-open",booth+Vector3(1.7,.13,.1),.69,world)
	for at in [Vector3(-231,0,-54.9),Vector3(-216,0,-55.5),Vector3(-202.4,0,-45.2)]:
		world.box(at+Vector3(0,.36,0),Vector3(2.11,.21,.65),Color("#ad8160"))
		for side in [-1.0,1.0]:
			world.box(at+Vector3(side*.73,.20,0),Vector3(.25,.40,.49),STONE)
		world.community_lamp(at+Vector3(-1.8,0,0))


func ruins(world: Node3D):
	var path := craft_street(RUINS_TRAIL)
	world.landscape.walk(world,path.get_baked_points(),1.35,.092)
	var west_path := craft_street([Vector3(-115.7,0,-148.1),Vector3(-118,0,-151),Vector3(-119,0,-155)])
	world.landscape.walk(world,west_path.get_baked_points(),.8,.087)
	for i in range(3):
		var pad: Vector3 = [Vector3(-115.8,0,-139.9),Vector3(-101,0,-164),Vector3(-91,0,-164)][i]
		var stone: MeshInstance3D = world.box(pad+Vector3(0,.052,0),Vector3(3.55,.10,3.35),STONE)
		stone.material_override = world.district_art.surface("stone",STONE)
	for i in range(8):
		var x := -87.5-float(i)*.91
		world.box(Vector3(x,.15,-165.85),Vector3(.88,.3,.67),STONE.darkened(float(i%3)*.07))
	for lamp in [Vector3(-114.3,0,-138.5),Vector3(-109.4,0,-155.0),Vector3(-94,0,-163),Vector3(-120.4,0,-153.9)]:
		world.community_lamp(lamp)
	wayfinding(world,Vector3(-118,0,-147.3),"Bell post")
	wayfinding(world,Vector3(-101,0,-159.5),"Canal gate • Cistern")
	for i in range(6):
		world.box(Vector3(-80.05,.190,-100.77+i*.69),Vector3(1.51,.017,.27),Color("#ece0c4")).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.destination_sign("RUINS TRAIL ↑",Vector3(-80.05,1.48,-103.2),34)
	world.destination_sign("OVERGROWN RUINS",Vector3(-115,1.55,-140),42)
	for line: Array in [[-129.0,-120.0,-156.0],[-105.0,-88.0,-169.0],[-114.0,-100.0,-145.0],[-139.0,-127.0,-167.0]]:
		for i in range(ceili((line[1]-line[0])/1.56)):
			var x: float = line[0]+i*1.56
			var at := Vector3(x,0,line[2])
			var rows := 1+posmod(i*7+roundi(absf(x)),4)
			for j in range(rows):
				world.box(at+Vector3((j%2)*.13,.255+j*.51,0),Vector3(1.49,.50,.67),STONE.darkened(.05*posmod(j+i,4)))
			if rows>=2:
				world.register_world_solid(Rect2(x-.77,line[2]-.37,1.7,.74),false)
			if i%3==0:
				world.ball(at+Vector3(.34,.18,.66),Vector3(1.31,.43,.97),Color("#596745"))
	var arch := Vector3(-111,0,-153)
	for side in [-1.0,1.0]:
		for j in range(5):
			world.box(arch+Vector3(side*1.64,.24+j*.48,0),Vector3(.68,.47,.83),STONE.darkened(.035*j))
		world.register_world_solid(Rect2(arch.x+side*1.64-.34,arch.z-.415,.68,.83),false)
	for j in range(9):
		var angle := PI*float(j)/8.0
		var wedge: MeshInstance3D = world.box(arch+Vector3(cos(angle)*1.64,2.38+sin(angle)*1.02,0),Vector3(.55,.52,.86),STONE)
		wedge.rotation.z = angle-PI*.5
	wayfinding(world,Vector3(-107,0,-143),"Old cistern • North wall")
	for i in range(17):
		var x := -139.0+fmod(i*11.7,62.0)
		var z := -144.0-fmod(i*7.8,29.0)
		var at := Vector3(x,0,z)
		if minf(path.get_closest_point(at).distance_to(at),west_path.get_closest_point(at).distance_to(at))<3.4: continue
		world.imported_prop("plant-bush",at,1.36+float(i%3)*.37,world)
		if i%4==1:
			world.imported_prop("tree-oak-dark",at,4.8,world)

	extend_ruins(world)

func extend_ruins(world: Node3D):
	var lanes := [
		[Vector3(-116.5,0,-142.9),Vector3(-123,0,-143),RUIN_COURTS[0],Vector3(-129,0,-159),Vector3(-124,0,-162),RUIN_COURTS[1]],
		[RUIN_COURTS[1],Vector3(-113,0,-171),Vector3(-109.5,0,-167.8),Vector3(-104.5,0,-161.0)],
		[Vector3(-93.5,0,-161.4),Vector3(-86,0,-160.5),RUIN_COURTS[2],Vector3(-85,0,-150.5),Vector3(-98,0,-147.6),Vector3(-105,0,-141.3),Vector3(-114,0,-141.3)]
	]
	for anchors: Array in lanes:
		world.landscape.walk(world,craft_street(anchors).get_baked_points(),1.12,.098)
	for i in range(RUIN_COURTS.size()):
		var at: Vector3 = RUIN_COURTS[i]
		var flag: MeshInstance3D = world.box(at+Vector3(0,.066,0),Vector3(8.1,.12,6.4),STONE)
		flag.material_override = world.district_art.surface("stone",STONE.lightened(float(i)*.05))
		wayfinding(world,at+Vector3(-3.25,0,2.44),["Old pump court","Sunken garden","Watchtower foundations"][i])
		world.community_lamp(at+Vector3(3.62,0,-2.28))
		for side in [-1.0,1.0]:
			for j in range(4):
				var corner := at+Vector3(side*3.43,0,-1.75+float(j)*1.38)
				if (i==0 and j==2) or (i==2 and j==1): continue
				var height := .51+float((j+i)%3)*.40
				world.box(corner+Vector3(0,height*.5,0),Vector3(.73,height,1.35),STONE.darkened(.12))
				world.register_world_solid(Rect2(corner.x-.365,corner.z-.68,.73,1.36),false)
				if j%2==0: world.imported_prop("plant-bush",corner+Vector3(side*.65,0,.36),1.35,world)
	var pump := RUIN_COURTS[0]+Vector3(0,0,-2.34)
	make_cylinder(world,pump+Vector3(0,.37,0),1.05,.74,STONE)
	make_cylinder(world,pump+Vector3(0,.75,0),.81,.03,Color("#537c77"))
	world.register_world_solid(Rect2(pump.x-1.04,pump.z-.85,2.08,1.7),false)
	var garden := RUIN_COURTS[1]+Vector3(.63,0,-2.1)
	world.box(garden+Vector3(0,.09,0),Vector3(2.8,.18,1.46),Color("#5a765c"))
	for i in range(5):
		world.imported_prop("plant-bush",garden+Vector3((i-2)*.45,.14,sin(float(i))*.31),.96,world)
	var tower := RUIN_COURTS[2]+Vector3(.2,0,-1.94)
	for x in [-1.63,1.63]:
		world.box(tower+Vector3(x,1.52,0),Vector3(.86,3.04,1.32),STONE)
		world.register_world_solid(Rect2(tower.x+x-.43,tower.z-.66,.86,1.32),true)
	world.box(tower+Vector3(0,2.73,0),Vector3(3.51,.63,1.36),STONE)
	for i in range(4):
		world.box(tower+Vector3(-1.5+float(i),3.25,0),Vector3(.55,.56,1.40),STONE.lightened(.12))

func cemetery(world: Node3D):
	var nw := Vector3(CEMETERY.position.x,0,CEMETERY.position.y)
	var ne := Vector3(CEMETERY.end.x,0,CEMETERY.position.y)
	var sw := Vector3(CEMETERY.position.x,0,CEMETERY.end.y)
	var se := Vector3(CEMETERY.end.x,0,CEMETERY.end.y)
	cemetery_fence(world,nw,GRAVE_GATE-Vector3(2.4,0,0))
	cemetery_fence(world,GRAVE_GATE+Vector3(2.4,0,0),ne)
	cemetery_fence(world,nw,sw)
	cemetery_fence(world,sw,se)
	cemetery_fence(world,ne,CEMETERY_SIDE_GATE-Vector3(0,0,2.05))
	cemetery_fence(world,CEMETERY_SIDE_GATE+Vector3(0,0,2.05),se)
	for at in [GRAVE_GATE-Vector3(2.4,0,0),GRAVE_GATE+Vector3(2.4,0,0),
		CEMETERY_SIDE_GATE-Vector3(0,0,2.05),CEMETERY_SIDE_GATE+Vector3(0,0,2.05),nw,ne,sw,se]:
		world.box(at+Vector3(0,1.13,0),Vector3(.69,2.26,.69),STONE)
		world.box(at+Vector3(0,2.34,0),Vector3(.86,.16,.86),STONE.lightened(.19))
		wayfinding_lantern(world,at+Vector3(0,2.57,0))
	var gate_tint := IRON.darkened(.2)
	for side in [-1.0,1.0]:
		var x: float = GRAVE_GATE.x+side*2.39
		world.box(Vector3(x,.76,19.34),Vector3(.11,.08,2.46),gate_tint)
		for i in range(7):
			var p := Vector3(x,.88,18.26+float(i)*.34)
			world.box(p,Vector3(.10,1.76-.06*float(i),.095),gate_tint)
	world.box(GRAVE_GATE+Vector3(0,2.46,0),Vector3(5.0,.24,.32),IRON)
	world.destination_sign("CEMETERY",GRAVE_GATE+Vector3(0,2.75,.14),46)
	var entrance := PackedVector3Array([Vector3(GRAVE_GATE.x,0,9.9),GRAVE_GATE,GHOST_MONUMENT-Vector3(0,0,2.6)])
	world.landscape.walk(world,entrance,1.23,.094)
	world.landscape.walk(world,PackedVector3Array([Vector3(-239,0,22.5),Vector3(-214,0,22.5)]),.83,.098)
	for z in [28.0,37.0,46.0,58.0]:
		var end_x := -176.6 if z==58.0 else -185.0
		world.landscape.walk(world,PackedVector3Array([Vector3(-239.4,0,z),Vector3(end_x,0,z)]),.86,.103)
		for row in [-1.0,1.0]:
			for i in range(13):
				var x := -240.0+i*4.45
				if absf(x-GRAVE_GATE.x)<3.45: continue
				var at := Vector3(x,0,z+row*2.60)
				var height := .61+.17*float(posmod(i+roundi(z),4))
				var tint := STONE.lerp(Color("#b3ada1"),float(i%5)*.12)
				world.box(at+Vector3(0,.084,0),Vector3(1.13,.168,.67),tint.darkened(.15))
				var memorial: MeshInstance3D = world.box(at+Vector3(0,height*.49,.02),Vector3(.77,height,.29),tint)
				memorial.rotation.z = sin(x*.31+z)*.128
				if i%3==0:
					world.box(at+Vector3(0,height+.04,.02),Vector3(.92,.14,.36),tint.lightened(.10))
				elif i%3==1:
					world.box(at+Vector3(0,height,.02),Vector3(.99,.13,.31),tint)
				else:
					world.ball(at+Vector3(0,height*.97,.02),Vector3(.77,.47,.29),tint)
				world.register_world_solid(Rect2(at.x-.56,at.z-.34,1.12,.68),false)
				if i%4==0: world.ball(at+Vector3(.35,.16,.39),Vector3(.28,.31,.30),Color("#a6828e"))
	var shed := Vector3(-240.5,0,21.35)
	world.box(shed+Vector3(0,1.27,0),Vector3(5.1,2.55,4.0),Color("#846c57"))
	world.district_art.gable(world,world,shed+Vector3(0,2.93,0),Vector3(5.5,1.04,4.55),Color("#555956"))
	world.district_art.door(world,world,shed+Vector3(0,1.03,2.02),Color("#6b4e3f"))
	world.district_art.window(world,world,shed+Vector3(1.51,1.33,2.05),Vector2(.77,1.01))
	world.district_art.paint_sign(world,"KEEPER",shed+Vector3(0,2.14,2.09),29,Color("#e8d6b1"))
	var monument := GHOST_MONUMENT
	world.box(monument+Vector3(0,.13,0),Vector3(5.6,.26,3.2),STONE)
	world.box(monument+Vector3(0,.80,0),Vector3(4.75,1.31,2.7),STONE.darkened(.12))
	world.district_art.gable(world,world,monument+Vector3(0,2.12,0),Vector3(5.15,1.36,3.05),Color("#545a5a"))
	world.box(monument+Vector3(0,1.04,-1.38),Vector3(1.18,1.91,.08),Color("#473f47"))
	world.register_world_solid(Rect2(monument.x-2.8,monument.z-1.6,5.6,3.2),true)
	for at in [Vector3(-244,0,55),Vector3(-232,0,65),Vector3(-193,0,65),
		Vector3(-184,0,20.8),Vector3(-225,0,52),Vector3(-201,0,52)]:
		world.imported_prop("tree-oak-dark",at,4.9,world)
	for z in [23.8,34.4,49.2,59.6]:
		world.community_lamp(Vector3(-210.7,0,z))
	world.landscape.walk(world,craft_street([Vector3(-177,0,58),Vector3(-173,0,61),Vector3(-169,0,69),Vector3(-165,0,78)]).get_baked_points(),.91,.092)

func cemetery_fence(world: Node3D, a: Vector3, b: Vector3):
	var mid := a.lerp(b,.5)
	var length := a.distance_to(b)
	var along_x := absf(a.x-b.x)>.1
	for y in [.33,1.14]:
		world.box(mid+Vector3(0,y,0),Vector3(length,.11,.13) if along_x else Vector3(.13,.11,length),IRON)
	var count := ceili(length/.70)
	var bars := PackedVector3Array()
	for i in range(1,count):
		bars.append(a.lerp(b,float(i)/float(count))+Vector3(0,.75,0))
	world.repeated_road_boxes(bars,Vector3(.12,1.48,.12),IRON)
	var bounds := Rect2(Vector2(a.x,a.z),Vector2(b.x-a.x,b.z-a.z)).abs().grow(.12)
	world.register_world_solid(bounds,false)

func wayfinding_lantern(world: Node3D, at: Vector3):
	var lantern: MeshInstance3D = world.box(at,Vector3(.24,.32,.24),Color("#efc573"))
	lantern.material_override.emission_enabled = true
	lantern.material_override.emission = Color("#f7c75e")

static func spiral_route() -> PackedVector3Array:
	var path := PackedVector3Array([QUARRY_GATE])
	for i in range(151):
		var t := float(i)/150.0
		var theta := -PI*.5+t*TAU*1.80
		var radius := lerpf(1.0,.115,t)
		path.append(Vector3(QUARRY_CENTER.x+cos(theta)*QUARRY_RADIUS.x*radius,0,QUARRY_CENTER.y+sin(theta)*QUARRY_RADIUS.y*radius))
	return path

static func quarry_surface(at: Vector3) -> float:
	var radius := ((Vector2(at.x,at.z)-QUARRY_CENTER)/QUARRY_RADIUS).length()
	return -9.6+2.4*(smoothstep(.19,.37,radius)+smoothstep(.40,.58,radius)
		+smoothstep(.61,.79,radius)+smoothstep(.82,1.0,radius))

static func quarry_height(at: Vector3) -> float:
	# Match the triangles of the rendered ground, including the rim.
	var cell := Vector3(floorf(at.x),0,floorf(at.z))
	var fraction := at-cell
	var nw := quarry_surface(cell)
	var se := quarry_surface(cell+Vector3(1,0,1))
	if fraction.x>=fraction.z:
		var ne := quarry_surface(cell+Vector3.RIGHT)
		return nw+(ne-nw)*fraction.x+(se-ne)*fraction.z
	var sw := quarry_surface(cell+Vector3.BACK)
	return nw+(se-sw)*fraction.x+(sw-nw)*fraction.z

static func in_quarry_cut(at: Vector3) -> bool:
	return Rect2(QUARRY_CENTER-QUARRY_RADIUS-Vector2.ONE,QUARRY_RADIUS*2.0+Vector2.ONE*2.0).has_point(Vector2(at.x,at.z))

func quarry(world: Node3D):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each grid point supplies the same height, UV and color to its neighboring triangles.
	var columns := int(QUARRY.size.x)+1
	var rows := int(QUARRY.size.y)+1
	var ground_uv := Vector2(world.GROUND_HALF_WIDTH,world.GROUND_HALF_DEPTH)*2.0
	var sand := Color("#b19779")
	var stone_tint := Color("#726254")
	var dust := Color("#d6c0a1")
	for x in range(columns):
		for z in range(rows):
			var v := Vector3(QUARRY.position.x+x,0,QUARRY.position.y+z)
			v.y = quarry_surface(v)-.025
			var gravel := .45+.18*sin(v.x*.69+v.z*.56)+.12*sin(v.z*1.83)
			var stratum := smoothstep(.38,.66,absf(sin(v.y*PI/2.4)))
			surface.set_color(sand.lerp(stone_tint,stratum*.65).lerp(dust,gravel*.42))
			surface.set_uv(Vector2(v.x/ground_uv.x+.5,v.z/ground_uv.y+.5))
			surface.add_vertex(v)
	for x in range(columns-1):
		for z in range(rows-1):
			var northwest := x*rows+z
			var northeast := northwest+rows
			var southeast := northeast+1
			var southwest := northwest+1
			for index in [northwest,northeast,southeast,northwest,southeast,southwest]:
				surface.add_index(index)
	surface.generate_normals()
	var bowl: MeshInstance3D = world.mesh_at(surface.commit(),Vector3.ZERO,Color.WHITE)
	var ground := ShaderMaterial.new()
	ground.shader = QuarryGround
	ground.set_shader_parameter("meadow",world.landscape.terrain_texture())
	bowl.material_override = ground
	var ramp := spiral_route()
	world.town_strip(ramp,2.04,.062,Color("#ad875f"),quarry_height)
	var floor_trail := PackedVector3Array([ramp[-1],Vector3(-78,0,132.8),Vector3(-75,0,135.2),Vector3(MINE_EXIT.x,0,MINE_EXIT.z),MINE_DOOR])
	world.town_strip(floor_trail,1.75,.064,Color("#ad875f"),quarry_height)
	build_mine_portal(world)
	for at in [Vector3(-98,0,126),Vector3(-63,0,114),Vector3(-59,0,143),Vector3(-94,0,145)]:
		for i in range(4):
			var foot: Vector3 = at+Vector3(float(i)*1.6,0,sin(float(i))*.8)
			if near_ramp(foot,ramp) or foot.distance_to(Vector3(MINE_DOOR.x,0,MINE_DOOR.z))<8.0: continue
			foot.y = quarry_height(foot)
			world.box(foot+Vector3(0,.68,0),Vector3(1.66,1.45+float(i%2)*.44,1.45),STONE.darkened(.09*float(i)))
			world.register_world_solid(Rect2(foot.x-.83,foot.z-.725,1.66,1.45),true)
	for i in range(5,ramp.size()-3,7):
		var at := ramp[i]
		var tangent := (ramp[i+1]-at).normalized()
		var side := Vector3(tangent.z,0,-tangent.x)
		var post := at+side*1.66
		post.y = quarry_height(post)
		world.box(post+Vector3(0,.41,0),Vector3(.13,.82,.13),IRON)
		var cap: MeshInstance3D = world.box(post+Vector3(0,.84,0),Vector3(.21,.12,.21),Color("#dba35b"))
		cap.material_override.emission_enabled = true
		cap.material_override.emission = Color("#b68743")
		cap.material_override.emission_energy_multiplier = .65
	for i in range(QUARRY_SAMPLE_STEPS.size()):
		var index: int = QUARRY_SAMPLE_STEPS[i]
		var stop := ramp[index]
		var tangent := (ramp[index+1]-stop).normalized()
		var side := Vector3(-tangent.z,0,tangent.x)
		var color: Color = [Color("#926d58"),Color("#9a937e"),Color("#92aa9c")][i]
		for j in range(3):
			var rock := stop+side*(2.25+float(j%2)*.6)+tangent*(float(j)-1.0)*.85
			rock.y = quarry_height(rock)
			world.ball(rock+Vector3(0,.48,0),Vector3(1.65,1.12,1.48),color.darkened(float(j)*.06))
	world.landscape.walk(world,craft_street(QUARRY_APPROACH).get_baked_points(),1.17,.088)
	world.destination_sign("QUARRY TRAIL",Vector3(-82.2,1.44,88.4),29)
	world.landscape.walk(world,craft_street([Vector3(-46,0,105),Vector3(-38,0,106),Vector3(-27,0,111),Vector3(-16,0,113),Vector3(-5,0,110)]).get_baked_points(),1.01,.086)
	world.town_strip(PackedVector3Array([Vector3(-44,0,105.6),Vector3(-43.3,0,109.5),SERVICE_HATCH]),.82,.062,EARTH,quarry_height)
	for side in [-1.0,1.0]:
		world.box(Vector3(-77+side*1.6,.61,95.8),Vector3(.22,1.22,.25),IRON)
		for i in range(7):
			var theta: float = -PI*.5+side*(.18+i*.07)
			var at := Vector3(QUARRY_CENTER.x+cos(theta)*32.8,0,QUARRY_CENTER.y+sin(theta)*34.8)
			world.box(at+Vector3(0,.47,0),Vector3(.15,.94,.16),IRON)
		world.box(Vector3(-77+side*7.2,.22,96.0),Vector3(6.8,.44,.39),STONE)
	world.destination_sign("QUARRY • MINE TRAIL",Vector3(-80.25,1.67,94.8),40)
	wayfinding(world,Vector3(-44,0,103),"Maple Lake →")
	for i in range(46):
		var angle := float(i)*2.39996
		var radius := .08+.78*fmod(i*.376,1.0)
		var at := Vector3(QUARRY_CENTER.x+cos(angle)*32.0*radius,0,QUARRY_CENTER.y+sin(angle)*34.0*radius)
		if near_ramp(at,ramp) or near_ramp(at,floor_trail) or Vector2(at.x,at.z).distance_to(QUARRY_CENTER)<10.0: continue
		at.y = quarry_height(at)
		var scale := .74+fmod(i*.31,1.51)
		var stone: MeshInstance3D = world.ball(at+Vector3(0,.33,0),Vector3(scale,scale*.72,scale*.82),STONE.darkened(.14*fmod(i*.23,1.0)))
		stone.rotation.z = i*.28
	world.community_lamp(Vector3(-73.6,0,92.4))
	wayfinding(world,Vector3(-74.0,0,91.0),"Quarry surveys")
	var shed := Vector3(-94,0,91.5)
	world.box(shed+Vector3(0,1.04,0),Vector3(4.2,2.08,3.0),Color("#8c725c"))
	world.district_art.gable(world,world,shed+Vector3(0,2.41,0),Vector3(4.58,.82,3.37),Color("#5f6d6c"))
	world.district_art.door(world,world,shed+Vector3(0,1.04,1.55),Color("#5a5351"))

func build_mine_portal(world: Node3D):
	var door := MINE_DOOR
	var wood := Color("#705244")
	var stone := Color("#71685d")
	for side in [-1.0,1.0]:
		var center := door+Vector3(side*2.72,1.38,-1.23)
		world.box(center,Vector3(2.65,2.85,3.2),stone)
		world.register_world_solid(Rect2(center.x-1.325,center.z-1.6,2.65,3.2),true)
		world.box(door+Vector3(side*1.23,1.13,.14),Vector3(.23,2.26,.38),wood)
		var lamp: MeshInstance3D = world.box(door+Vector3(side*1.49,1.77,.52),Vector3(.18,.30,.18),Color("#f2b765"))
		lamp.material_override.emission_enabled = true
		lamp.material_override.emission = Color("#efab57")
	world.box(door+Vector3(0,2.22,.14),Vector3(2.7,.31,.38),wood)
	world.box(door+Vector3(0,2.74,-1.23),Vector3(3.1,.88,3.2),stone.darkened(.16))
	world.box(door+Vector3(0,1.12,-1.14),Vector3(2.35,2.24,.14),Color("#27252b"))
	world.destination_sign("QUARRY MINE",door+Vector3(0,2.84,.78),35)
	for i in range(8):
		world.box(door+Vector3(0,.045,.33+float(i)*.58),Vector3(1.52,.09,.16),wood)
	for side in [-1.0,1.0]:
		world.box(door+Vector3(side*.44,.10,2.39),Vector3(.064,.095,4.9),IRON)
	var bins := door+Vector3(4.5,.2,.74)
	for i in range(3):
		world.imported_prop("survival-barrel",bins+Vector3(float(i)*1.1,0,0),.78,world)

func near_ramp(at: Vector3, ramp: PackedVector3Array) -> bool:
	for point in ramp:
		if at.distance_squared_to(point)<11.0: return true
	return false

func wayfinding(world: Node3D, at: Vector3, words: String):
	world.box(at+Vector3(0,.58,0),Vector3(.17,1.16,.17),IRON)
	world.box(at+Vector3(0,1.16,0),Vector3(2.17,.42,.14),Color("#626c52"))
	world.district_art.paint_sign(world,words,at+Vector3(0,1.17,.091),24,Color("#f0e1b9"))

func make_cylinder(world: Node3D, at: Vector3, radius: float, height: float, tint: Color):
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 16
	world.mesh_at(shape,at,tint)
