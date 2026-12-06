extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const OldTownArt := preload("res://OldTownArt.gd")
const OLD_TOWN := OldTownArt.AREA
const RuinsSurface := preload("res://RuinsSurface.gd")
const RUINS := RuinsSurface.AREA
const CEMETERY := Rect2(-246,18,66,50)
const AMPHITHEATRE := Rect2(-114,93,73,76)
const OLD_TOWN_JUNCTION := 187.0
const HERITAGE_BRIDGE_X := 291.0
const GRAVE_GATE := Vector3(-213,0,18.0)
const CEMETERY_SIDE_GATE := Vector3(-180,0,58)
const KEEPER_POST := Vector3(-235.5,0,22.5)
const GHOST_MONUMENT := Vector3(-213,0,63)
const QUARRY_GATE := Vector3(-77,0,95.0)
const MINE_DOOR := Vector3(-72.5,0,131.8)
const MINE_EXIT := MINE_DOOR+Vector3(0,0,2.1)
const SERVICE_HATCH := Vector3(-43.6,0,113.6)
const HISTORY_DESK := (Vector3(-227,0,-56.6)+WorldExpansion.OLD_TOWN_SHIFT)
const RUIN_COURTS := [(Vector3(-131,0,-150)+WorldExpansion.RUINS_SHIFT),(Vector3(-120,0,-173)+WorldExpansion.RUINS_SHIFT),(Vector3(-82,0,-157)+WorldExpansion.RUINS_SHIFT)]
const QUARRY_APPROACH := [
	Vector3(-77,0,87.36), Vector3(-80.9,0,87.36), Vector3(-81.1,0,90.5),
	Vector3(-80.9,0,92.6), QUARRY_GATE,
]
const RUINS_TRAIL := [Vector3(-175,0,163),Vector3(-180,0,174),Vector3(-176,0,197),
	Vector3(-174,0,216),Vector3(-162,0,225),RuinsSurface.RECOVERY]
const UNDERCROFT_WALK := [QUARRY_GATE,Vector3(-76.5,0,107),Vector3(-76,0,118),
	Vector3(-82,0,126),Vector3(-83,0,134),Vector3(-78,0,140),Vector3(-72.5,0,138),MINE_EXIT]
const STONE := Color("#93897c")
const IRON := Color("#414c49")
const EARTH := Color("#bb986d")
const NAMES := ["Historic Old Town","Overgrown Ruins","Cemetery","Amphitheatre Ruins"]
const MAP_POSITIONS := [(Vector3(-216,8,-76)+WorldExpansion.OLD_TOWN_SHIFT),Vector3(-102,6,156),Vector3(-213,8,40)]

var streets: Dictionary = {}
var old_town := OldTownArt.new()

static func area_index(at: Vector3) -> int:
	var point := Vector2(at.x,at.z)
	for i in range(4):
		if [OLD_TOWN,RUINS,CEMETERY,AMPHITHEATRE][i].has_point(point): return i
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

func build(world: Node3D, eastbank: Curve3D, park: Curve3D, southside: Curve3D):
	var east_junction := eastbank.get_point_position(eastbank.point_count-1)
	streets.old_town = craft_street([Vector3(OLD_TOWN_JUNCTION,0,4.7),Vector3(191,0,-3.5),
		Vector3(205,0,-7),Vector3(241,0,-7),Vector3(274,0,-7),Vector3(288,0,-17),
		Vector3(HERITAGE_BRIDGE_X,0,-54),Vector3(HERITAGE_BRIDGE_X,0,-84),Vector3(270,0,-88),east_junction])
	var ruin_junction := southside.get_closest_point(Vector3(-187,0,104))
	streets.ruins = craft_street([ruin_junction,Vector3(-178,0,119),Vector3(-178,0,150),Vector3(-175,0,163),Vector3(-150,0,172)])
	streets.market_link = craft_street([park.get_point_position(0),Vector3(20,0,80),Vector3(12,0,110),
		Vector3(4,0,148),Vector3(-25,0,175),Vector3(-70,0,181),Vector3(-97,0,173),
		Vector3(-123,0,163),Vector3(-150,0,172)])
	var quarry_junction := southside.get_closest_point(Vector3(-167,0,68))
	streets.quarry = craft_street([quarry_junction,Vector3(-139,0,87),Vector3(-110,0,85),Vector3(-92,0,85),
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
	var channel: float = world.river_z(HERITAGE_BRIDGE_X)
	for side in [-1.0,1.0]:
		var x: float = HERITAGE_BRIDGE_X+side*2.73
		world.box(Vector3(x,.34,channel),Vector3(.38,.43,10.4),STONE)
		world.box(Vector3(x,.80,channel),Vector3(.16,.17,10.4),IRON)
		for step in range(-4,5,2):
			world.box(Vector3(x,.53,channel+step),Vector3(.16,.64,.16),STONE)
	old_town.build(world,streets.old_town)
	ruins(world)
	cemetery(world)
	build_amphitheatre_approaches(world)

func ruins(world: Node3D):
	# Keep the mall-side approach and all existing quest landmarks.
	var approach := craft_street(RUINS_TRAIL)
	world.landscape.walk(world,approach.get_baked_points(),.72,.092)
	world.destination_sign("RUINS TRAIL ↑",Vector3(-178,1.48,161),34)
	world.destination_sign("OVERGROWN RUINS",(Vector3(-115,1.55,-140)+WorldExpansion.RUINS_SHIFT),42)
	RuinsSurface.new().build(world)
	for i in range(RUIN_COURTS.size()):
		var at: Vector3 = RUIN_COURTS[i]
		var flag: MeshInstance3D = world.box(at+Vector3(0,.066,0),Vector3(6.7,.12,4.8),STONE)
		flag.material_override = world.district_art.surface("stone",STONE.lightened(float(i)*.05))
		wayfinding(world,at+Vector3(-3.25,0,2.44),["Old pump court","Sunken garden","Watchtower foundations"][i])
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

func build_amphitheatre_approaches(world: Node3D):
	for route in [QUARRY_APPROACH,UNDERCROFT_WALK,
		[Vector3(-46,0,105),Vector3(-38,0,106),Vector3(-27,0,111),Vector3(-16,0,113),Vector3(-5,0,110)],
		[Vector3(-77,0,143),Vector3(-77,0,156),Vector3(-86,0,166),Vector3(-96,0,179),Vector3(-116,0,194)]]:
		world.landscape.walk(world,craft_street(route).get_baked_points(),1.16,.101)
	world.destination_sign("AMPHITHEATRE RUINS",Vector3(-81,1.65,94.8),38)
	wayfinding(world,Vector3(-44,0,103),"Maple Lake →")
	wayfinding(world,Vector3(-74,0,91.0),"Ruins surveys")
	world.community_lamp(Vector3(-73.6,0,92.4))
	var shed := Vector3(-94,0,91.5)
	world.box(shed+Vector3(0,1.04,0),Vector3(4.2,2.08,3.0),Color("#8c725c"))
	world.district_art.gable(world,world,shed+Vector3(0,2.41,0),Vector3(4.58,.82,3.37),Color("#5f6d6c"))
	world.district_art.door(world,world,shed+Vector3(0,1.04,1.55),Color("#5a5351"))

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
