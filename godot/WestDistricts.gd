extends RefCounted

const OLD_TOWN := Rect2(-233,-116,79,75)
const RUINS := Rect2(-145,-179,70,54)
const CEMETERY := Rect2(-231,16,49,40)
const QUARRY := Rect2(-114,93,73,76)
const QUARRY_CENTER := Vector2(-77,131)
const QUARRY_RADIUS := Vector2(32,34)
const OLD_BRIDGE_X := -197.0
const GRAVE_GATE := Vector3(-213,0,17.0)
const QUARRY_GATE := Vector3(-77,0,95.0)
const QUARRY_APPROACH := [
	Vector3(-77,0,87.36), Vector3(-80.9,0,87.36), Vector3(-81.1,0,90.5),
	Vector3(-80.9,0,92.6), QUARRY_GATE,
]
const RUINS_TRAIL := [
	Vector3(-116.4,0,-103.7), Vector3(-116.45,0,-113.5), Vector3(-115.9,0,-126),
	Vector3(-116,0,-139.8), Vector3(-117.5,0,-143.5), Vector3(-117.1,0,-146.6),
	Vector3(-111,0,-150.5), Vector3(-111,0,-154.8), Vector3(-101,0,-160), Vector3(-91,0,-163),
]
const QUARRY_SAMPLE_STEPS := [32,76,126]
const QuarryGround := preload("res://QuarryGround.gdshader")
const STONE := Color("#93897c")
const IRON := Color("#414c49")
const EARTH := Color("#bb986d")
const NAMES := ["Historic Old Town","Overgrown Ruins","Cemetery","Quarry"]
const MAP_POSITIONS := [Vector3(-196,8,-79),Vector3(-110,8,-153),Vector3(-207,8,38),Vector3(-77,8,132)]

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
		world.box(Vector3(-116.4,.190,-100.77+i*.69),Vector3(1.51,.017,.27),Color("#ece0c4")).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.destination_sign("RUINS TRAIL ↑",Vector3(-116.47,1.48,-104.8),34)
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

func cemetery(world: Node3D):
	var fence_z := 18.0
	for x in range(-229,-183):
		if absf(x-GRAVE_GATE.x)<2.45: continue
		world.box(Vector3(x,.42,fence_z),Vector3(.14,.84,.14),IRON)
	for ends in [Vector2(-229,-215.4),Vector2(-210.6,-184)]:
		for y in [.32,.73]:
			world.box(Vector3((ends.x+ends.y)*.5,y,fence_z),Vector3(ends.y-ends.x,.09,.08),IRON)
		world.register_world_solid(Rect2(ends.x,fence_z-.14,ends.y-ends.x,.28),false)
	for x in [-215.4,-210.6]:
		world.box(Vector3(x,.89,fence_z),Vector3(.62,1.78,.63),STONE)
		world.box(Vector3(x,1.84,fence_z),Vector3(.79,.17,.80),STONE.lightened(.17))
	var path := PackedVector3Array([Vector3(GRAVE_GATE.x,0,9.9),GRAVE_GATE,Vector3(GRAVE_GATE.x,0,44)])
	world.landscape.walk(world,path,1.14,.096)
	for z in [26.0,34.0,42.0]:
		world.landscape.walk(world,PackedVector3Array([Vector3(-225,0,z),Vector3(-193,0,z)]),.65,.104)
		for row in [-1.0,1.0]:
			for i in range(9):
				var x := -226.0+i*4.25
				if absf(x-GRAVE_GATE.x)<2.6: continue
				var at := Vector3(x,0,z+row*2.38)
				var height := .62+.16*float(posmod(i+roundi(z),4))
				var tint := STONE.lightened(.035*i)
				world.box(at+Vector3(0,.093,0),Vector3(.97,.168,.52),STONE.darkened(.13))
				var memorial: MeshInstance3D = world.box(at+Vector3(0,height*.5,.02),Vector3(.74,height,.25),tint)
				memorial.rotation.z = sin(x*.31+z)*.09
				world.box(at+Vector3(0,height+.013,.02),Vector3(.82,.16,.31),tint)
				world.register_world_solid(Rect2(at.x-.45,at.z-.28,.90,.56),false)
				if i%4==0: world.ball(at+Vector3(.29,.16,.36),Vector3(.27,.29,.30),Color("#b28a74"))
	var monument := Vector3(-213,0,50)
	world.box(monument+Vector3(0,.13,0),Vector3(3.6,.26,2.8),STONE)
	world.box(monument+Vector3(0,.39,0),Vector3(2.55,.28,2.02),STONE.lightened(.05))
	world.box(monument+Vector3(0,1.12,0),Vector3(1.04,1.31,1.04),STONE)
	world.district_art.gable(world,world,monument+Vector3(0,2.01,0),Vector3(1.45,.50,1.45),STONE.lightened(.13))
	world.register_world_solid(Rect2(-214.66,48.6,3.32,2.8),false)
	for at in [Vector3(-227,0,22),Vector3(-227,0,46),Vector3(-191,0,23),Vector3(-191,0,46),Vector3(-220,0,51),Vector3(-202,0,51)]:
		world.imported_prop("tree-oak-dark",at,4.75,world)
	world.destination_sign("CEMETERY",GRAVE_GATE+Vector3(0,1.86,0),43)
	world.landscape.walk(world,craft_street([Vector3(-193,0,42),Vector3(-189,0,50),Vector3(-184,0,57),Vector3(-180,0,66)]).get_baked_points(),.79,.095)

static func spiral_route() -> PackedVector3Array:
	var path := PackedVector3Array([QUARRY_GATE])
	for i in range(151):
		var t := float(i)/150.0
		var theta := -PI*.5+t*TAU*1.80
		var radius := lerpf(1.0,.115,t)
		path.append(Vector3(QUARRY_CENTER.x+cos(theta)*QUARRY_RADIUS.x*radius,0,QUARRY_CENTER.y+sin(theta)*QUARRY_RADIUS.y*radius))
	return path

static func quarry_height(at: Vector3) -> float:
	var relative := (Vector2(at.x,at.z)-QUARRY_CENTER)/QUARRY_RADIUS
	var radius := relative.length()
	if radius>=1.0: return 0.0
	var shelves := smoothstep(.20,.33,radius)+smoothstep(.42,.56,radius)+smoothstep(.65,.78,radius)+smoothstep(.88,1.0,radius)
	var height := -9.8+2.45*shelves
	if radius<.12: return height
	var angle := fposmod(atan2(relative.y,relative.x)+PI*.5,TAU)
	var nearest := INF
	var grade := height
	for lap in [0.0,1.0]:
		var t: float = (angle+lap*TAU)/(TAU*1.80)
		if t>1.0: continue
		var gap := absf(radius-lerpf(1.0,.115,t))*31.0
		if gap<nearest:
			nearest = gap
			grade = -9.8*t
	return lerpf(grade,height,smoothstep(1.32,3.05,nearest))

static func in_quarry_cut(at: Vector3) -> bool:
	return ((Vector2(at.x,at.z)-QUARRY_CENTER)/QUARRY_RADIUS).length_squared()<1.0

func quarry(world: Node3D):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(int(QUARRY.position.x),int(QUARRY.end.x)):
		for z in range(int(QUARRY.position.y),int(QUARRY.end.y)):
			var grid := [Vector3(x,0,z),Vector3(x+1,0,z),Vector3(x+1,0,z+1),Vector3(x,0,z+1)]
			for index in [0,1,2,0,2,3]:
				var v: Vector3 = grid[index]
				v.y = quarry_height(v)-.05
				var gravel := .45+.18*sin(v.x*.69+v.z*.56)+.12*sin(v.z*1.83)
				var dirt := Color("#9f9b78").lerp(Color("#b4a58c"),gravel)
				surface.set_color(dirt)
				surface.set_uv(Vector2(v.x/(world.GROUND_HALF_WIDTH*2.0)+.5,v.z/(world.GROUND_HALF_DEPTH*2.0)+.5))
				surface.add_vertex(v)
	surface.index()
	surface.generate_normals()
	var bowl: MeshInstance3D = world.mesh_at(surface.commit(),Vector3.ZERO,Color.WHITE)
	var ground := ShaderMaterial.new()
	ground.shader = QuarryGround
	ground.set_shader_parameter("meadow",world.landscape.terrain_texture(world.GROUND_HALF_WIDTH,world.GROUND_HALF_DEPTH))
	bowl.material_override = ground
	var ramp := spiral_route()
	world.town_strip(ramp,1.35,.078,EARTH,quarry_height)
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
	for side in [-1.0,1.0]:
		world.box(Vector3(-77+side*1.6,.61,95.8),Vector3(.22,1.22,.25),IRON)
		for i in range(7):
			var theta: float = -PI*.5+side*(.18+i*.07)
			var at := Vector3(QUARRY_CENTER.x+cos(theta)*32.8,0,QUARRY_CENTER.y+sin(theta)*34.8)
			world.box(at+Vector3(0,.47,0),Vector3(.15,.94,.16),IRON)
		world.box(Vector3(-77+side*7.2,.22,96.0),Vector3(6.8,.44,.39),STONE)
	world.destination_sign("QUARRY • SPIRAL WALK",Vector3(-80.25,1.67,94.8),40)
	wayfinding(world,Vector3(-44,0,103),"Maple Lake →")
	for i in range(46):
		var angle := float(i)*2.39996
		var radius := .08+.78*fmod(i*.376,1.0)
		var at := Vector3(QUARRY_CENTER.x+cos(angle)*32.0*radius,0,QUARRY_CENTER.y+sin(angle)*34.0*radius)
		if near_ramp(at,ramp): continue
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
