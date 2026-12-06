extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const WestDistricts := preload("res://WestDistricts.gd")
var expansion := WestDistricts.new()
var bog_mist: ShaderMaterial
var hollis_boards: Array[MeshInstance3D] = []

const Pod := preload("res://EscapePod.gd")
const TRAIL_COLOR := Color("#aa9675")
const FOREST_CROSSING := 225.0
const PARK_BENCHES := [(Vector3(-24,0,134)+WorldExpansion.MAPLE_SHIFT),(Vector3(24,0,166)+WorldExpansion.MAPLE_SHIFT),Vector3(133,0,152)]
const PARK_PICNICS := [Vector3(135,0,89),Vector3(162,0,137),(Vector3(-15.5,0,105)+WorldExpansion.MAPLE_SHIFT),Vector3(98,0,174)]
const PARK_SWINGS := Vector3(151,0,96)
const GLADE_BENCHES := [(Vector3(147.5,0,176.6)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(158.5,0,177.3)+WorldExpansion.PINEWATCH_SHIFT)]
const FOREST_SHELTER := Vector3(-192,0,-212.36)
const FOREST_DESK := (Vector3(141,0,68.5)+WorldExpansion.PINEWATCH_SHIFT)
const FOREST_RECOVERY := (Vector3(143.4,0,70.3)+WorldExpansion.PINEWATCH_SHIFT)
const FOREST_TRAIL := [
	(Vector3(141,0,70)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(134,0,76)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(128,0,83)+WorldExpansion.PINEWATCH_SHIFT),
	(Vector3(121,0,87)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(115,0,95)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(107,0,103)+WorldExpansion.PINEWATCH_SHIFT),
]
const FOREST_MARKS := [(Vector3(134,0,76)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(121,0,87)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(107,0,103)+WorldExpansion.PINEWATCH_SHIFT)]
const FOREST_SIGN_SPOTS := [(Vector3(131.4,0,74.7)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(119.8,0,84.4)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(103.9,0,103.2)+WorldExpansion.PINEWATCH_SHIFT)]
const FIELD_KIT := (Vector3(159,0,101)+WorldExpansion.PINEWATCH_SHIFT)
const PAIRED_STONES := (Vector3(154.7,0,167.4)+WorldExpansion.PINEWATCH_SHIFT)
const SPLIT_ROCK := (Vector3(222,0,154)+WorldExpansion.PINEWATCH_SHIFT)
const FOREST_STASH := (Vector3(169,0,113)+WorldExpansion.PINEWATCH_SHIFT)
const EASTBANK_TUNER := (Vector3(226,0,-82)+WorldExpansion.EASTBANK_SHIFT)
const FOREST_FLOWERS := (Vector3(147,0,175)+WorldExpansion.PINEWATCH_SHIFT)
const FIND_CLEARINGS := [FIELD_KIT,PAIRED_STONES,SPLIT_ROCK,FOREST_STASH,EASTBANK_TUNER,FOREST_FLOWERS,FOREST_DESK,FOREST_RECOVERY]
const FOREST_LOOP := [(Vector3(107,0,103)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(106,0,125)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(125,0,155)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(153,0,171)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(190,0,168)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(222,0,147)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(216,0,117)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(191,0,99)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(168,0,106)+WorldExpansion.PINEWATCH_SHIFT)]
const EAST_FOOTBRIDGE := 234.0
const PINEWATCH := Rect2(92+WorldExpansion.PINEWATCH_SHIFT.x,64+WorldExpansion.PINEWATCH_SHIFT.z,158,129)
const WEST_WOODS := Rect2(-246,16,125,177)
const FOREST_GLADE := (Vector3(153,0,171)+WorldExpansion.PINEWATCH_SHIFT)
const BEAR_TERRITORIES := [(Vector3(109,0,113)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(142,0,128)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(226,0,159)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(206,0,113)+WorldExpansion.PINEWATCH_SHIFT)]
const BEAR_CAVE := (Vector3(179,0,154)+WorldExpansion.PINEWATCH_SHIFT)
const BEAR_CAVE_ROOM := Rect2(173+WorldExpansion.PINEWATCH_SHIFT.x,146+WorldExpansion.PINEWATCH_SHIFT.z,12,13.1)
const BEAR_CAVE_ROUTES := [
	[(Vector3(175,0,149)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(175,0,155)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(176,0,158)+WorldExpansion.PINEWATCH_SHIFT)],
	[(Vector3(182,0,149)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(183,0,153)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(182,0,157)+WorldExpansion.PINEWATCH_SHIFT)],
	[(Vector3(178,0,150)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(180,0,155)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(179,0,159.6)+WorldExpansion.PINEWATCH_SHIFT)],
	[(Vector3(173,0,161)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(171,0,158)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(174,0,163.5)+WorldExpansion.PINEWATCH_SHIFT)],
	[(Vector3(184,0,162)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(186,0,159.5)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(185,0,165)+WorldExpansion.PINEWATCH_SHIFT)],
	[(Vector3(178.9,0,163.5)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(182,0,161)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(180,0,157.7)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(176,0,160)+WorldExpansion.PINEWATCH_SHIFT)],
]
var cave_roof: Node3D
const Westwood := preload("res://Westwood.gd")
const NorthsideCliffs := preload("res://NorthsideCliffs.gd")
const Southside := preload("res://Southside.gd")
const Compound := preload("res://Area51Compound.gd")
const BASE_AREA_NAMES := ["Westwood","Eastbank Forgotten Town","Maple Lake & Park","Pinewatch Forest","Northside Cliffs","Southside"]
const AREA_NAMES := BASE_AREA_NAMES+WestDistricts.NAMES
const BOG_HOMES := [
	(Vector3(105,0,-97)+WorldExpansion.EASTBANK_SHIFT),(Vector3(123,0,-96)+WorldExpansion.EASTBANK_SHIFT),(Vector3(150,0,-97)+WorldExpansion.EASTBANK_SHIFT),(Vector3(168,0,-97)+WorldExpansion.EASTBANK_SHIFT),
	(Vector3(82,0,-133)+WorldExpansion.EASTBANK_SHIFT),(Vector3(132,0,-149)+WorldExpansion.EASTBANK_SHIFT),(Vector3(250,0,-120)+WorldExpansion.EASTBANK_SHIFT),(Vector3(225,0,-191)+WorldExpansion.EASTBANK_SHIFT),
]
const HOLLIS_HOME := 5
const BOG_BOARDING_ROUTES := [
	[(Vector3(98,0,-87)+WorldExpansion.EASTBANK_SHIFT),(Vector3(90,0,-95)+WorldExpansion.EASTBANK_SHIFT),(Vector3(87,0,-107)+WorldExpansion.EASTBANK_SHIFT),(Vector3(88,0,-118)+WorldExpansion.EASTBANK_SHIFT),(Vector3(93,0,-135)+WorldExpansion.EASTBANK_SHIFT),(Vector3(104,0,-142)+WorldExpansion.EASTBANK_SHIFT),(Vector3(113.3,0,-142)+WorldExpansion.EASTBANK_SHIFT)],
	[(Vector3(142,0,-171.66)+WorldExpansion.EASTBANK_SHIFT),(Vector3(149,0,-172)+WorldExpansion.EASTBANK_SHIFT),(Vector3(161,0,-181)+WorldExpansion.EASTBANK_SHIFT),(Vector3(179,0,-184)+WorldExpansion.EASTBANK_SHIFT),(Vector3(201,0,-181)+WorldExpansion.EASTBANK_SHIFT),(Vector3(225,0,-174)+WorldExpansion.EASTBANK_SHIFT),(Vector3(235,0,-171)+WorldExpansion.EASTBANK_SHIFT),(Vector3(242.4,0,-162.3)+WorldExpansion.EASTBANK_SHIFT)],
	[(Vector3(218,0,-87)+WorldExpansion.EASTBANK_SHIFT),(Vector3(224,0,-91)+WorldExpansion.EASTBANK_SHIFT),(Vector3(238,0,-99)+WorldExpansion.EASTBANK_SHIFT),(Vector3(242.4,0,-111)+WorldExpansion.EASTBANK_SHIFT),(Vector3(242.4,0,-130)+WorldExpansion.EASTBANK_SHIFT)],
]
const BOG_SHACKS := [(Vector3(76,0,-103)+WorldExpansion.EASTBANK_SHIFT),(Vector3(130,0,-104)+WorldExpansion.EASTBANK_SHIFT),(Vector3(187,0,-124)+WorldExpansion.EASTBANK_SHIFT),(Vector3(81,0,-155)+WorldExpansion.EASTBANK_SHIFT),
	(Vector3(133,0,-182)+WorldExpansion.EASTBANK_SHIFT),(Vector3(145,0,-154)+WorldExpansion.EASTBANK_SHIFT),(Vector3(248,0,-178)+WorldExpansion.EASTBANK_SHIFT)]
const BOG_POOLS := [Vector4(115+WorldExpansion.EASTBANK_SHIFT.x,-116,17,11),Vector4(159+WorldExpansion.EASTBANK_SHIFT.x,-120,21,12),Vector4(180+WorldExpansion.EASTBANK_SHIFT.x,-108,10,8),Vector4(190+WorldExpansion.EASTBANK_SHIFT.x,-156,40,24),Vector4(104+WorldExpansion.EASTBANK_SHIFT.x,-162,15,12),Vector4(244+WorldExpansion.EASTBANK_SHIFT.x,-149,8,13)]
const BOG_CHANNELS := [Vector4(164,-116,12,5.6),Vector4(204,-129,12,9),Vector4(219,-134,12,10)]
const BOG_MAINTENANCE_DOCK := Rect2(213.45+WorldExpansion.EASTBANK_SHIFT.x,-149.1,6.2,3.05)
const BOG_BOARDWALKS := [Rect2(108+WorldExpansion.EASTBANK_SHIFT.x,-114,70,2.7),Rect2(137+WorldExpansion.EASTBANK_SHIFT.x,-132,2.7,42),Rect2(174+WorldExpansion.EASTBANK_SHIFT.x,-113,2.5,26),Rect2(174+WorldExpansion.EASTBANK_SHIFT.x,-155,2.7,44),Rect2(174+WorldExpansion.EASTBANK_SHIFT.x,-155,42,2.9),Rect2(212+WorldExpansion.EASTBANK_SHIFT.x,-155,3.0,57.3),Rect2(112+WorldExpansion.EASTBANK_SHIFT.x,-183,2.65,71),Rect2(112+WorldExpansion.EASTBANK_SHIFT.x,-173,31,2.68),Rect2(213+WorldExpansion.EASTBANK_SHIFT.x,-153,32,2.72),Rect2(241+WorldExpansion.EASTBANK_SHIFT.x,-163,2.80,34),BOG_MAINTENANCE_DOCK]
const BOG_DOCKS := [(Vector3(175.35,0,-150)+WorldExpansion.EASTBANK_SHIFT),(Vector3(213.5,0,-150)+WorldExpansion.EASTBANK_SHIFT)]
const BOG_TACKLE_DOOR := (Vector3(215,0,-89.6)+WorldExpansion.EASTBANK_SHIFT)
const BOG_BELL := (Vector3(168,0,-113)+WorldExpansion.EASTBANK_SHIFT)
const PARK_OFFSET := Vector3(180,0,0)
const OLD_PARK_AREA := Rect2(-224,77,140,109)
const PARK_AREA := Rect2(4,77,175,123)
const LAKE := Vector4(95,125,62,38)
const LAKE_SEGMENTS := 112
const MAPLE_ISLET := Vector4(119,117,10.1,7.4)
const MAPLE_CAUSEWAY := Rect2(127.5,115.7,40.5,2.6)
const LAKE_DOCKS := [(Vector3(24,0,96)+WorldExpansion.MAPLE_SHIFT),(Vector3(48,0,98)+WorldExpansion.MAPLE_SHIFT)]
const PARK_DESK := (Vector3(68,0,81.8)+WorldExpansion.MAPLE_SHIFT)
const PARK_LITTER := [Vector3(113,0,85),Vector3(163,0,111),Vector3(85,0,174),Vector3(35,0,123)]
const PARK_PHOTOS := [(Vector3(-19,0,133)+WorldExpansion.MAPLE_SHIFT),Vector3(73,0,174),Vector3(149,0,153)]
const BOATHOUSE := Vector3(84,0,82)
const BOATHOUSE_FOOTPRINT := Rect2(80.84,79.74,6.32,4.52)
const RIVERSIDE_COTTAGES := [Vector3(-108,0,-3),Vector3(127,0,36),Vector3(221,0,55),Vector3(235,0,61)]

static func cottage_footprint(site: Vector3) -> Rect2:
	return Rect2(site.x-2.6,site.z-2.2,5.2,4.4)

static func is_maple_pier(p: Vector3) -> bool:
	if ellipse_contains(p,MAPLE_ISLET) or MAPLE_CAUSEWAY.has_point(Vector2(p.x,p.z)): return true
	for tip in LAKE_DOCKS:
		if absf(p.x-tip.x)<1.43 and p.z>=82.0 and p.z<tip.z+.51: return true
	return false

static func ellipse_contains(p: Vector3, ellipse: Vector4) -> bool:
	return Vector2((p.x-ellipse.x)/ellipse.z,(p.z-ellipse.y)/ellipse.w).length_squared()<.98

static func in_district_water(p: Vector3) -> bool:
	if maple_depth(p) > 0.0: return true
	return in_bog_water(p)

static func maple_radius(angle: float) -> float:
	return .98 + .09*cos(angle*3.0+.48) + .068*sin(angle*5.0-.6) + .034*cos(angle*8.0+1.1)

static func maple_shore(angle: float, padding: float = 0.0) -> Vector3:
	var radius := maple_radius(angle)
	return Vector3(LAKE.x+cos(angle)*(LAKE.z*radius+padding),0,LAKE.y+sin(angle)*(LAKE.w*radius+padding))

static func maple_depth(p: Vector3) -> float:
	if absf(p.x-LAKE.x)>LAKE.z*1.18 or absf(p.z-LAKE.y)>LAKE.w*1.18: return 0.0
	if is_maple_pier(p): return 0.0
	var delta := Vector2((p.x-LAKE.x)/LAKE.z,(p.z-LAKE.y)/LAKE.w)
	return maxf(0.0,(maple_radius(delta.angle())-delta.length())*LAKE.w)

static func on_bog_boardwalk(p: Vector3) -> bool:
	var point := Vector2(p.x,p.z)
	for crossing in BOG_BOARDWALKS:
		if crossing.has_point(point): return true
	return false

static func in_bog_water(p: Vector3) -> bool:
	if p.x<84.0 or p.z> -96.0 or on_bog_boardwalk(p): return false
	for pool in BOG_POOLS:
		if ellipse_contains(p,pool): return true
	for pool in BOG_CHANNELS:
		if ellipse_contains(p,pool): return true
	return false

var map_labels: Array[PanelContainer] = []
var map_detail_markers: Array[Label3D] = []
var map_label_positions: Array[Vector3] = []
var countryside_road: Curve3D
var western_bypass: Curve3D
var access_roads: Array[Curve3D] = []
const AuctionDistrict := preload("res://AuctionDistrict.gd")
var park_road := AuctionDistrict.road()
var market_road: Curve3D

static func relocate_old_position(p: Vector3) -> Vector3:
	var point := Vector2(p.x,p.z)
	if OLD_PARK_AREA.has_point(point): return p+PARK_OFFSET
	if Southside.OLD_AREA.has_point(point): return p+Southside.OFFSET-WorldExpansion.SOUTHSIDE_SHIFT+WorldExpansion.PREVIEW_SOUTHSIDE_SHIFT
	return relocate_previous_layout(p)

static func relocate_previous_layout(p: Vector3) -> Vector3:
	var point := Vector2(p.x,p.z)
	if Westwood.OLD_PROPERTY.has_point(point): return Westwood.FRONT_GATE+Vector3(0,0,5)
	if Southside.PREVIOUS_AREA.has_point(point) and p.x<-119.0: return p+Southside.PREVIOUS_SHIFT-WorldExpansion.SOUTHSIDE_SHIFT+WorldExpansion.PREVIEW_SOUTHSIDE_SHIFT
	if NorthsideCliffs.FORMER_LOOKOUT.has_point(point): return p+Vector3(0,0,-30)
	return p

static func area_at(point: Vector3) -> int:
	var district := WestDistricts.area_index(point)
	if district>=0: return BASE_AREA_NAMES.size()+district
	var p := Vector2(point.x,point.z)
	if NorthsideCliffs.AREA.has_point(p): return 4
	if Southside.AREA.has_point(p): return 5
	if PARK_AREA.has_point(p): return 2
	if Westwood.PROPERTY.grow(7.0).has_point(p): return 0
	if PINEWATCH.has_point(p): return 3
	if point.x>WorldExpansion.EASTBANK_ORIGINAL.position.x+WorldExpansion.EASTBANK_SHIFT.x and point.z<-76.0: return 1
	return -1

static func is_forest(point: Vector3) -> bool:
	return area_at(point)==3

static func ground_rim_at(point: Vector3) -> Vector3:
	var angle := atan2((point.z-Pod.HOLE.z)/Pod.OPENING.y,(point.x-Pod.HOLE.x)/Pod.OPENING.x)
	return Pod.HOLE+Vector3(cos(angle)*Pod.OPENING.x,-.05,sin(angle)*Pod.OPENING.y)

static func build_land(world: Node3D, half_width: float, half_depth: float):
	var rim := PackedVector3Array()
	var slopes := PackedVector3Array()
	var corners := [Vector3(-half_width,-.05,-half_depth),Vector3(half_width,-.05,-half_depth),
		Vector3(half_width,-.05,half_depth),Vector3(-half_width,-.05,half_depth)]
	for side in range(corners.size()):
		var first: Vector3 = corners[side]
		var last: Vector3 = corners[(side+1)%corners.size()]
		var samples := ceili(first.distance_to(last)/3.2)
		for i in range(samples):
			var point := WorldExpansion.rounded_shore(first.lerp(last,float(i)/samples),half_width,half_depth)
			var radial := Vector3(point.x/half_width,0,point.z/half_depth).normalized()
			var distance := 13.0+7.5*sin(radial.x*12.0+radial.z*13.0)+4.6*cos(radial.x*27.0-radial.z*22.0)
			distance += 1.7*sin(point.x*.43+point.z*.37)
			if absf(point.x)>=half_width-1.0:
				for channel in range(WorldExpansion.CHANNEL_STARTS.size()):
					if channel==WorldExpansion.WEST_FORK or point.x<WorldExpansion.CHANNEL_STARTS[channel] or point.x>WorldExpansion.CHANNEL_ENDS[channel]: continue
					distance *= smoothstep(5.5,22.0,absf(point.z-WorldExpansion.channel_center(channel,point.x)))
			if side==2:
				distance *= smoothstep(5.0,25.0,absf(point.x-WorldExpansion.CHANNEL_ENDS[WorldExpansion.SOUTH_STREAM]))
			rim.append(point)
			slopes.append(point+radial*distance-Vector3(0,distance*.058,0))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rim.size()):
		var next := (i+1)%rim.size()
		var a := ground_rim_at(rim[i])
		var b := ground_rim_at(rim[next])
		land_face(surface,[a,rim[i],rim[next]],half_width,half_depth)
		land_face(surface,[a,rim[next],b],half_width,half_depth)
		land_face(surface,[rim[i],slopes[i],slopes[next],rim[i],slopes[next],rim[next]],half_width,half_depth)
	var terrain: MeshInstance3D = world.mesh_at(surface.commit(),Vector3.ZERO,Color.WHITE)
	terrain.material_override = world.landscape.build_ground_material()
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	build_island_face(world,slopes)

static func build_island_face(world: Node3D, rim: PackedVector3Array):
	var ledge := SurfaceTool.new()
	ledge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strata := [0.0,.22,.59,1.0]
	for i in range(rim.size()):
		var j := (i+1)%rim.size()
		for layer in range(strata.size()-1):
			for corner in [Vector2i(i,layer),Vector2i(j,layer),Vector2i(j,layer+1),
					Vector2i(i,layer),Vector2i(j,layer+1),Vector2i(i,layer+1)]:
				var point := rim[corner.x]
				var depth: float = strata[corner.y]
				var scallop := sin(point.x*.135+point.z*.142)
				var along := (rim[(corner.x+1)%rim.size()]-rim[posmod(corner.x-1,rim.size())]).normalized()
				var outward := Vector3(-along.z,0,along.x)
				var thrust := (sin(point.x*.68+point.z*.49)+1.0)*.60
				var rock := Color("#ada07b").lerp(Color("#535b50"),clampf(depth*.75+thrust*.32,0.0,1.0))
				if corner.y==1: rock = rock.lerp(Color("#829357"),.36)
				ledge.set_color(rock)
				point += outward*(depth*(2.65+thrust+scallop*.9))
				point.y -= depth*(9.5+scallop*2.15)
				ledge.add_vertex(point)
	ledge.generate_normals()
	var sides: MeshInstance3D = world.mesh_at(ledge.commit(),Vector3.ZERO,Color.WHITE)
	sides.material_override.vertex_color_use_as_albedo = true
	sides.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	sides.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func land_face(surface: SurfaceTool, points: Array, half_width: float, half_depth: float):
	for point: Vector3 in points:
		surface.set_normal(Vector3.UP)
		surface.set_uv(Vector2(point.x/(2.0*half_width)+.5,point.z/(2.0*half_depth)+.5))
		surface.add_vertex(point)

func build(world: Node3D):
	var routes := [
		[Vector3(-145,0,4.7),Vector3(-145,0,-13),Vector3(-151,0,-21),Vector3(-167,0,-24),Westwood.FRONT_GATE+Vector3(0,0,4),Vector3(-215,0,-24),Vector3(-239,0,-24)],
		[Vector3(145,0,-49),Vector3(145,0,-65),Vector3(151,0,-76),Vector3(138,0,-85)+WorldExpansion.EASTBANK_SHIFT,Vector3(177,0,-85)+WorldExpansion.EASTBANK_SHIFT],
		[],
		[Vector3(-145,0,-49),Vector3(-147,0,-72),Vector3(-151,0,-88),Vector3(-156,0,-108),Vector3(-151,0,-134),Vector3(-156,0,-180),Vector3(-175,0,-216),Vector3(-202,0,-217)],
	]
	for points in routes:
		if points.is_empty():
			access_roads.append(Southside.build(world))
			continue
		var curve := Curve3D.new()
		for i in range(points.size()):
			var tangent: Vector3 = (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])*.13
			curve.add_point(points[i],-tangent,tangent)
		access_roads.append(curve)
		world.town_strip(curve.get_baked_points(),3.35,.084,Color("#c3b49e"))
		world.town_strip(curve.get_baked_points(),2.45,.17,Color("#515462"))
	var estate_end := access_roads[0].get_point_position(access_roads[0].point_count-1)
	var southside_roads := Southside.neighborhood_streets(access_roads[2])
	var foundry_turn := southside_roads[0].get_closest_point(Vector3(-286,0,119))
	western_bypass = WestDistricts.craft_street([estate_end,Vector3(-253,0,-24),Vector3(-260,0,-14),
		Vector3(-266,0,25),Vector3(-263,0,51),Vector3(-260,0,65),Vector3(-260,0,86),Vector3(-264,0,96),Vector3(-267,0,106),Vector3(-280,0,112),foundry_turn])
	world.town_strip(western_bypass.get_baked_points(),3.05,.083,Color("#c0ae8a"))
	world.town_strip(western_bypass.get_baked_points(),2.25,.17,Color("#515462"))
	await world.startup_step(55,"Building Westwood")
	Westwood.build_estate(world)
	market_road = preload("res://WestwoodMarket.gd").build(world,access_roads[3])
	world.town_strip(PackedVector3Array([Westwood.FRONT_GATE+Vector3(0,0,4),Westwood.FRONT_GATE]),2.35,.182,Color("#515462"))
	AuctionDistrict.build_road(world,park_road)
	AuctionDistrict.build_exterior(world)
	await world.startup_step(57,"Building Eastbank")
	build_forgotten_town(world)
	countryside_road = WestDistricts.craft_street([Vector3(259,0,4.7),Vector3(259,0,66),
		Vector3(254,0,84),Vector3(238,0,97),Vector3(206,0,101),Vector3(184,0,115),Vector3(176,0,139),
		Vector3(159,0,171),Vector3(135,0,186),Vector3(105,0,191),Vector3(68,0,186),
		Vector3(46,0,169),Vector3(31,0,151),Vector3(26,0,130),Vector3(29,0,110),Vector3(30,0,75),Vector3(36.8,0,75)])
	await world.startup_step(58,"Building Maple Lake")
	build_maple_lake(world)
	await world.startup_step(59,"Building Pinewatch Forest")

	build_forest(world)
	NorthsideCliffs.build(world)
	await world.startup_step(60,"Building the amphitheatre and Old Town")
	expansion.build(world,access_roads[1],park_road,access_roads[2])
	await world.startup_step(61,"Preparing the outskirts")
	build_outskirts(world)
	build_countryside(world)
	build_riverside_cottages(world)

func build_map_labels(root: Control):
	var positions := [Vector3(-215,10,-150)+WorldExpansion.WESTWOOD_SHIFT,Vector3(216,8,-157),Vector3(LAKE.x-4.0,3,LAKE.y+15.0),
		Vector3(156,7,155)+WorldExpansion.PINEWATCH_SHIFT,NorthsideCliffs.LOOKOUT+Vector3(4,12,13),Vector3(22,9,136)+Southside.OFFSET]
	positions.append_array(WestDistricts.MAP_POSITIONS)
	positions.append_array([Vector3(12,7,16),Vector3(-111,7,-104),AuctionDistrict.FRONT+Vector3(0,5,0)])
	var titles := ["Westwood","Eastbank\nForgotten Town","Maple Lake","Pinewatch Forest","Northside Cliffs",
		"Southside\nShady District","Historic\nOld Town","Ruins","Cemetery","Town Center","Westwood Mall","Auction House"]
	var subtitles := ["Ultra-Rich District","Boglands","Park District","Wildlands","Cliff Trail","Underworld",
		"Heritage District","Overgrown Site","","Civic District","",""]
	var parchment_image := Image.new()
	parchment_image.load_svg_from_string("""<svg xmlns="http://www.w3.org/2000/svg" width="64" height="48">
	<defs><linearGradient id="paper" x2="0" y2="1"><stop stop-color="#fff0c7"/><stop offset="1" stop-color="#e8ca90"/></linearGradient></defs>
	<path fill="#482e22" opacity=".32" d="M11 4H53L63 12V37L54 47H10L1 39V13Z"/>
	<path fill="url(#paper)" stroke="#97643c" stroke-width="2" d="M10 2H54L62 10V36L54 44H10L2 36V10Z"/>
	<path fill="none" stroke="#fff5d6" opacity=".64" d="M11 5H53L59 11V35L53 41H11L5 35V11Z"/>
	</svg>""")
	var parchment := StyleBoxTexture.new()
	parchment.texture = ImageTexture.create_from_image(parchment_image)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		parchment.set_texture_margin(side,12)
		parchment.set_content_margin(side,9 if side in [SIDE_LEFT,SIDE_RIGHT] else 5)
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = .55
	for i in range(titles.size()):
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel",parchment)
		var text := VBoxContainer.new()
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_theme_constant_override("separation",0)
		panel.add_child(text)
		var title := Label.new()
		title.text = titles[i]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_color",Color("#24170c"))
		title.add_theme_font_size_override("font_size",21)
		title.add_theme_font_override("font",bold)
		text.add_child(title)
		if not subtitles[i].is_empty():
			var subtitle := Label.new()
			subtitle.text = "("+subtitles[i]+")"
			subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			subtitle.add_theme_color_override("font_color",Color("#3a2817"))
			subtitle.add_theme_font_size_override("font_size",16)
			text.add_child(subtitle)
		root.add_child(panel)
		panel.hide()
		map_labels.append(panel)
		map_label_positions.append(positions[i])

func update_map_names(camera: Camera3D):
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var label_scale := clampf(viewport_size.x/1920.0,.50,.64)
	var is_overview := camera.size>180.0
	for marker in map_detail_markers: marker.visible = not is_overview
	for i in range(map_labels.size()):
		var panel := map_labels[i]
		var point := camera.unproject_position(map_label_positions[i])
		var detail := i in [8,10,11]
		panel.visible = (not detail or not is_overview) and Rect2(Vector2.ZERO,viewport_size).grow(48).has_point(point)
		if panel.visible:
			panel.scale = Vector2.ONE*label_scale
			panel.position = point-panel.size*label_scale*.5

func hide_map_names():
	for label in map_labels: label.hide()
	for marker in map_detail_markers: marker.hide()

func build_countryside(world: Node3D):
	world.town_strip(countryside_road.get_baked_points(),3.05,.083,Color("#c0ae8a"))
	world.town_strip(countryside_road.get_baked_points(),2.25,.17,Color("#515462"))
	for road in [countryside_road,western_bypass,access_roads[1],access_roads[3]]:
		paint_country_lane(world,road)
	var walks := [
		smooth_walk([Vector3(-246,0,74),Vector3(-264,0,83),Vector3(-283,0,101),Vector3(-278,0,126),
			Vector3(-260,0,143),Vector3(-257,0,174),Vector3(-241,0,201),Vector3(-212,0,215),Vector3(-181,0,212)]),
		smooth_walk([Vector3(-30,0,166),Vector3(-30,0,180),Vector3(-26,0,200),Vector3(9,0,215),
			Vector3(54,0,215),Vector3(86,0,195),Vector3(93,0,171),Vector3(106,0,163)]),
		smooth_walk([Vector3(-184,0,211),Vector3(-164,0,223),Vector3(-140,0,227),
			Vector3(-116,0,227),WorldExpansion.channel_point(WorldExpansion.SOUTH_STREAM,WorldExpansion.COAST_TRAIL_BRIDGE),
			Vector3(-116,0,242),Vector3(-101,0,241)]),
		smooth_walk([Vector3(225,0,155),Vector3(240,0,165),Vector3(264,0,177),Vector3(282,0,161),
			Vector3(286,0,125),Vector3(278,0,102),Vector3(261,0,79)]),
		smooth_walk([Vector3(113.3,0,-142),Vector3(118,0,-151),Vector3(125,0,-150),
			Vector3(130,0,-142),BOG_BOARDING_ROUTES[0][-1]]),
	]
	for trail in walks: world.landscape.walk(world,trail,1.0)
	var groves := [Vector3(-269,0,107),Vector3(-275,0,151),Vector3(-263,0,207),Vector3(-165,0,216),
		Vector3(-101,0,199),Vector3(-44,0,207),Vector3(26,0,205),Vector3(96,0,203),Vector3(156,0,214),
		Vector3(217,0,212),Vector3(267,0,144),Vector3(284,0,64),Vector3(260,0,-52),Vector3(286,0,-96),
		Vector3(247,0,127),Vector3(238,0,164),Vector3(285,0,193),Vector3(193,0,185),Vector3(186,0,146),
		Vector3(157,0,99),Vector3(122,0,186),Vector3(62,0,197),Vector3(6,0,193),Vector3(-31,0,187),
		Vector3(-260,0,-155),Vector3(-195,0,-224),Vector3(-130,0,-199),Vector3(-93,0,-173),Vector3(-78,0,-191),
		Vector3(79,0,-191),Vector3(111,0,-181),Vector3(162,0,-204),Vector3(232,0,-218),Vector3(276,0,-193),
		Vector3(117,0,-63),Vector3(165,0,-56),Vector3(-268,0,-167),Vector3(-228,0,-190),
		Vector3(-271,0,-105),Vector3(-264,0,25),Vector3(-221,0,23),Vector3(-181,0,73),
		Vector3(-137,0,112),Vector3(-44,0,138),Vector3(-165,0,128),Vector3(15,0,148),
		Vector3(258,0,-169),Vector3(268,0,-193),Vector3(261,0,-25),Vector3(268,0,38),
		Vector3(195,0,65),Vector3(175,0,111),Vector3(225,0,198),Vector3(141,0,204),Vector3(-228,0,226),Vector3(-136,0,226),
		Vector3(-54,0,224),Vector3(53,0,226),Vector3(104,0,220),Vector3(169,0,223),
		Vector3(255,0,220),Vector3(298,0,145),Vector3(-302,0,-46),Vector3(285,0,-224),
		Vector3(-298,0,216),Vector3(-257,0,225),Vector3(-197,0,228),Vector3(-163,0,231),
		Vector3(-81,0,229),Vector3(-38,0,235),Vector3(12,0,234),Vector3(187,0,230),
		Vector3(-149,0,-232),Vector3(-112,0,-230),Vector3(-75,0,-228),Vector3(-41,0,-230),
		Vector3(8,0,-231),Vector3(43,0,-233),Vector3(73,0,-228),Vector3(103,0,-221),
		Vector3(-101,0,88),Vector3(-50,0,63),Vector3(-93,0,-82),Vector3(-71,0,-86),
		Vector3(62,0,-91),Vector3(88,0,-81),Vector3(107,0,-73),Vector3(130,0,53),
		Vector3(151,0,66),Vector3(137,0,71),Vector3(211,0,111),Vector3(-294,0,180)]
	for center in groves:
		var sites: Array[Vector3] = []
		var sizes: Array[float] = []
		for i in range(18):
			var angle: float = float(i)*2.4+center.x
			var point: Vector3 = center+Vector3(cos(angle)*sqrt(float(i)+1.0)*4,0,sin(angle)*sqrt(float(i)+1.0)*3.4)
			if not WorldExpansion.walkable_shore(point).is_equal_approx(point): continue
			if absf(point.x)>WorldExpansion.HALF_WIDTH-6.0 or absf(point.z)>WorldExpansion.HALF_DEPTH-5.0: continue
			if absf(point.z-world.river_z(point.x))<8 or absf(point.z-world.highway_z(point.x))<8 or expansion.reserves_ground(point): continue
			if Westwood.inside(point) or Southside.AREA.has_point(Vector2(point.x,point.z)) or in_district_water(point): continue
			if is_forest(point) or Compound.reserves(point,3.0) or point.distance_to(WorldExpansion.EAST_MEADOW)<5.0: continue
			if countryside_road.get_closest_point(point).distance_squared_to(point)<31.0 or western_bypass.get_closest_point(point).distance_squared_to(point)<31.0 or world.water.river_channel(point): continue
			if walks.any(func(trail): return on_path(point,trail,3.7)): continue
			if access_roads.any(func(road): return road.get_closest_point(point).distance_squared_to(point)<35.0): continue
			if NorthsideCliffs.height(point)>.25 or not world.item_ground_is_clear(point): continue
			if center.z>214 and WorldExpansion.channel_axes(WorldExpansion.SOUTH_STREAM,point).x>=WorldExpansion.CHANNEL_STARTS[WorldExpansion.SOUTH_STREAM] and point.x<=WorldExpansion.CHANNEL_ENDS[WorldExpansion.SOUTH_STREAM]:
				if absf(point.z-WorldExpansion.channel_center(WorldExpansion.SOUTH_STREAM,point.x))<4.1: continue
			sites.append(point)
			sizes.append(1.4+.56*absf(sin(angle)))
		world.build_tree_grove(sites,sizes,true,1.56)

func build_riverside_cottages(world: Node3D):
	var plaster := [Color("#d5b184"),Color("#d29b81"),Color("#d8c59d"),Color("#8caaa6")]
	var slate := [Color("#64788a"),Color("#885448"),Color("#506a85"),Color("#6f5245")]
	var trim := Color("#eadac2")
	var art: RefCounted = world.district_art
	for i in range(RIVERSIDE_COTTAGES.size()):
		var site: Vector3 = RIVERSIDE_COTTAGES[i]
		var cottage := Node3D.new()
		cottage.name = "Riverside cottage"
		world.add_child(cottage)
		cottage.position = site
		art.piece(world,cottage,Vector3(0,1.74,0),Vector3(5.2,3.48,4.4),plaster[i],"brick")
		art.piece(world,cottage,Vector3(0,.17,0),Vector3(5.35,.34,4.48),Color("#a59b86"),"stone")
		art.gable(world,cottage,Vector3(0,4.11,0),Vector3(5.69,1.41,4.92),slate[i])
		art.piece(world,cottage,Vector3(1.37,4.67,-.9),Vector3(.58,1.40,.62),plaster[i].darkened(.22),"brick")
		art.door(world,cottage,Vector3(0,1.07,2.27),slate[i])
		art.window(world,cottage,Vector3(0,3.02,2.27),Vector2(.76,.67),trim)
		for side in [-1.0,1.0]:
			art.window(world,cottage,Vector3(side*1.67,1.65,2.27),Vector2(.98,1.04),trim)
			art.planter(world,cottage,Vector3(side*1.68,0,2.59),Color("#c6ac89"))
		world.register_world_solid(cottage_footprint(site),true)
		world.landscape.walk(world,PackedVector3Array([site+Vector3(0,0,2.2),site+Vector3(0,0,3.5),
			site+Vector3(1.07,0,4.08)]),.58)

func paint_country_lane(world: Node3D, road: Curve3D):
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,int(road.get_baked_length()/7.0)):
		var start := road.sample_baked(i*7.0)
		var finish := road.sample_baked(i*7.0+1.62)
		var direction := (finish-start).normalized()
		var across := Vector3(-direction.z,0,direction.x)*.105
		for point in [start-across,start+across,finish+across,start-across,finish+across,finish-across]:
			paint.set_normal(Vector3.UP)
			paint.add_vertex(point+Vector3.UP*.176)
	var detail: MeshInstance3D = world.mesh_at(paint.commit(),Vector3.ZERO,Color("#d6b76e"))
	detail.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func ellipse_surface(world: Node3D, shape: Vector4, height: float, tint: Color) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 1.0
	cylinder.bottom_radius = 1.0
	cylinder.height = .08
	cylinder.radial_segments = 64
	var mesh: MeshInstance3D = world.mesh_at(cylinder,Vector3(shape.x,height-.04,shape.y),tint)
	mesh.scale = Vector3(shape.z,1.0,shape.w)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

static func smooth_walk(points: Array) -> PackedVector3Array:
	var curve := Curve3D.new()
	curve.bake_interval = .65
	for i in range(points.size()):
		var before: Vector3 = points[maxi(0,i-1)]
		var after: Vector3 = points[mini(points.size()-1,i+1)]
		var tangent := (after-before)*.15
		curve.add_point(points[i],-tangent,tangent)
	return curve.get_baked_points()

func ground_tint(world: Node3D, center: Vector3, radius: Vector2, tint: Color):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(24):
		for band in range(1,4):
			var inside := float(band-1)/3.0
			var outside := float(band)/3.0
			for corner in [Vector2(i,inside),Vector2(i,outside),Vector2(i+1,outside),Vector2(i,inside),Vector2(i+1,outside),Vector2(i+1,inside)]:
				var angle: float = corner.x*TAU/24.0
				var edge := 1.0+.09*sin(angle*3)+.05*cos(angle*7)
				var alpha := tint.a*(1.0-smoothstep(.32,1.0,corner.y))
				surface.set_color(Color(tint,alpha))
				surface.add_vertex(center+Vector3(cos(angle)*radius.x*edge,0,sin(angle)*radius.y*edge)*corner.y)
	var mesh: MeshInstance3D = world.mesh_at(surface.commit(),Vector3.ZERO,Color.WHITE)
	var material := mesh.material_override as StandardMaterial3D
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_outskirts(world: Node3D):
	var trees: Array[Vector3] = []
	var sizes: Array[float] = []
	for site in [Vector3(-223,0,-155),Vector3(-241,0,-97),Vector3(-220,0,-48),Vector3(-228,0,24),Vector3(-211,0,58),Vector3(-228,0,135),Vector3(-207,0,183),Vector3(-81,0,176),Vector3(-56,0,107),Vector3(24,0,184),Vector3(84,0,172),Vector3(235,0,73),Vector3(237,0,23),Vector3(221,0,-55),Vector3(83,0,-140),Vector3(-82,0,-154)]:
		ground_tint(world,site+Vector3(0,-.035,0),Vector2(17,11),Color("#6f805472"))
		for i in range(4):
			var angle: float = i*2.4+site.x*.13
			var point: Vector3 = site+Vector3(cos(angle)*(4.0+i*2.35),0,sin(angle)*(2.0+i*2.0))
			if expansion.reserves_ground(point) or Compound.reserves(point,2.0) or Southside.AREA.has_point(Vector2(point.x,point.z)) or Westwood.inside(point) or is_forest(point): continue
			trees.append(point)
			sizes.append(1.1+.68*absf(sin(point.x+point.z)))
	world.build_tree_grove(trees,sizes)
	for point in trees:
		var stone := point+Vector3(2.6,.18,1.6)
		var scale := .54+.42*absf(sin(point.x))
		if not expansion.reserves_ground(stone) and world.cover_is_clear(stone,scale*.5):
			world.register_cover(stone,scale*.53,scale*.46)
			world.ball(stone,Vector3(scale,.43,.62),Color("#88907b"))
	var west_trail := smooth_walk([Vector3(-225,0,9),Vector3(-249,0,13),Vector3(-251,0,31),Vector3(-251,0,58),Vector3(-244,0,72),Vector3(-220,0,74),Vector3(-195,0,74),Vector3(-178,0,73),Vector3(-165,0,82),Vector3(-154,0,84)])
	var western_loop := smooth_walk([Vector3(-195,0,74),Vector3(-190,0,86),Vector3(-207,0,106),Vector3(-220,0,124),
		Vector3(-225,0,136),Vector3(-215,0,136),Vector3(-197,0,137),Vector3(-181,0,135)])
	world.town_strip(west_trail,1.42,.087,Color("#a28e6b"))
	world.town_strip(western_loop,1.32,.085,Color("#a28e6b"))
	world.destination_sign("WEST WOODS • SOUTHSIDE WALK",Vector3(-244,1.73,72),38)
	for site in [Vector3(-222,0,39),Vector3(-201,0,69),Vector3(-237,0,109),Vector3(-226,0,164),Vector3(-178,0,176),Vector3(-130,0,137),Vector3(-117,0,104)]:
		ground_tint(world,site+Vector3(0,.021,0),Vector2(17,9),Color("#4f72564f"))
	woodland(world,WEST_WOODS,8.0,[west_trail,western_loop,access_roads[2].get_baked_points()],true)

func woodland(world: Node3D, zone: Rect2, spacing: float, paths: Array, west: bool):
	var sites: Array[Vector3] = []
	var sizes: Array[float] = []
	for column in range(ceili(zone.size.x/spacing)):
		for row in range(ceili(zone.size.y/spacing)):
			if (column*17+row*13)%9<3: continue
			var site := Vector3(zone.position.x+column*spacing+sin(column+row)*2.4,0,zone.position.y+row*spacing+cos(column*3+row)*2.1)
			if world.water.channel_at(site,2.6)>=0 or world.world_blocked(site,Vector3.INF): continue
			if west:
				if expansion.reserves_ground(site) or Compound.reserves(site,2.4): continue
				if site.x> -142 and site.z<80 or Southside.AREA.grow(3).has_point(Vector2(site.x,site.z)): continue
			else:
				if Westwood.PROPERTY.grow(4).has_point(Vector2(site.x,site.z)): continue
				if site.distance_to(FIELD_KIT)<7.0 or site.distance_to(FOREST_GLADE)<14.0 or site.distance_to(BEAR_CAVE)<17.0 or site.distance_to(FOREST_SHELTER)<6.5: continue
				if absf(site.z-4.7)<8.2 or absf(site.z-world.river_z(site.x))<6.8: continue
			var clear := true
			for path in paths:
				if on_path(site,path,5.65 if not west else 5.2):
					clear = false
					break
			if not clear: continue
			sites.append(site)
			sizes.append(1.15+absf(sin(site.x*site.z))*.97)
	world.build_tree_grove(sites,sizes,true,1.15 if west else 1.72)

func build_forgotten_town(world: Node3D):
	ground_tint(world,(Vector3(149,-.034,-112)+WorldExpansion.EASTBANK_SHIFT),Vector2(73,54),Color("#718064a4"))
	ground_tint(world,(Vector3(167,-.032,-137)+WorldExpansion.EASTBANK_SHIFT),Vector2(96,59),Color("#76866a88"))
	for route in BOG_BOARDING_ROUTES:
		world.town_strip(smooth_walk(route),1.48,.091,TRAIL_COLOR)
	path_join(world,(Vector3(98,0,-87)+WorldExpansion.EASTBANK_SHIFT),1.48,.101)
	world.destination_sign("NORTH BOARDWALK",(Vector3(111,1.6,-140)+WorldExpansion.EASTBANK_SHIFT),31)
	world.destination_sign("MIST ROAD",(Vector3(236,1.6,-106)+WorldExpansion.EASTBANK_SHIFT),31)
	ground_tint(world,(Vector3(188,-.031,-155)+WorldExpansion.EASTBANK_SHIFT),Vector2(64,44),Color("#657a66bd"))
	world.town_strip(PackedVector3Array([(Vector3(97,0,-87)+WorldExpansion.EASTBANK_SHIFT),(Vector3(139,0,-88)+WorldExpansion.EASTBANK_SHIFT),(Vector3(172,0,-87)+WorldExpansion.EASTBANK_SHIFT),(Vector3(209,0,-86)+WorldExpansion.EASTBANK_SHIFT),(Vector3(216,0,-87)+WorldExpansion.EASTBANK_SHIFT)]),2.12,.08,TRAIL_COLOR)
	var bypass := smooth_walk([(Vector3(207,0,-86)+WorldExpansion.EASTBANK_SHIFT),(Vector3(207.2,0,-94)+WorldExpansion.EASTBANK_SHIFT),(Vector3(209.6,0,-98.6)+WorldExpansion.EASTBANK_SHIFT),(Vector3(213.5,0,-99)+WorldExpansion.EASTBANK_SHIFT)])
	world.town_strip(bypass,1.48,.106,TRAIL_COLOR)
	world.destination_sign("BOARDWALK",(Vector3(207.3,1.45,-91.2)+WorldExpansion.EASTBANK_SHIFT),31)
	world.town_strip(PackedVector3Array([(Vector3(179,0,-87)+WorldExpansion.EASTBANK_SHIFT),(Vector3(179,0,-99.35)+WorldExpansion.EASTBANK_SHIFT),(Vector3(175.35,0,-99.35)+WorldExpansion.EASTBANK_SHIFT)]),.78,.073,Color("#aa9675"))
	world.destination_sign("EASTBANK FORGOTTEN TOWN",Vector3(137,2.8,-79),45)
	world.destination_sign("ALLIGATORS • STAY ON THE BOARDS",(Vector3(177,1.6,-101)+WorldExpansion.EASTBANK_SHIFT),34)
	build_bog_tackle(world)
	build_marsh_surface(world,1.65,.064,Color("#69715a"))
	var marsh := build_marsh_surface(world,0.0,.088,Color("#526865"))
	world.landscape.paint_water(marsh,Vector4(195,-134,62,46),true)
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
		bog_house(world,BOG_HOMES[i],i in [1,HOLLIS_HOME],i,i==HOLLIS_HOME)
	for i in range(BOG_SHACKS.size()): bog_house(world,BOG_SHACKS[i],true,i+1)
	for p in [(Vector3(103,0,-90.1)+WorldExpansion.EASTBANK_SHIFT),(Vector3(141,0,-103)+WorldExpansion.EASTBANK_SHIFT),(Vector3(175,0,-91.3)+WorldExpansion.EASTBANK_SHIFT),(Vector3(141.2,0,-128)+WorldExpansion.EASTBANK_SHIFT)]:
		world.box(p+Vector3(0,1.15,0),Vector3(.12,2.3,.12),Color("#655d51"))
		world.ball(p+Vector3(0,2.28,0),Vector3(.32,.34,.32),Color("#e6c17c"))
	var reeds := PackedVector3Array()
	for i in range(96):
		var pool: Vector4 = BOG_POOLS[i%BOG_POOLS.size()]
		var angle := i*2.39
		var point := Vector3(pool.x+cos(angle)*pool.z,0,pool.y+sin(angle)*pool.w)
		if not BOG_BOARDWALKS.any(func(path): return path.grow(.75).has_point(Vector2(point.x,point.z))):
			reeds.append(point+Vector3(0,.59,0))
	var shore_reeds: Array[Vector3] = []
	for p in reeds: shore_reeds.append(p-Vector3.UP*.59)
	world.landscape.add_rushes(world,shore_reeds)
	for site in [(Vector3(148,0,-140)+WorldExpansion.EASTBANK_SHIFT),(Vector3(164,0,-177)+WorldExpansion.EASTBANK_SHIFT),(Vector3(204,0,-185)+WorldExpansion.EASTBANK_SHIFT),(Vector3(232,0,-165)+WorldExpansion.EASTBANK_SHIFT),(Vector3(248,0,-138)+WorldExpansion.EASTBANK_SHIFT),(Vector3(235,0,-89)+WorldExpansion.EASTBANK_SHIFT),(Vector3(97,0,-144)+WorldExpansion.EASTBANK_SHIFT)]:
		world.imported_prop("tree-oak-dark",site,4.0,world)
	for i in range(BOG_DOCKS.size()):
		var p: Vector3 = BOG_DOCKS[i]
		world.box(p+Vector3(0,.16,0),Vector3(2.68,.21,3.1),Color("#917456"))
		world.destination_sign("BOG FISHING %d" % (i+1),p+Vector3(0,1.0,1.8),27)
	for site in [Vector3(167,0,-133),Vector3(180,0,-149),Vector3(199,0,-128),
			Vector3(215,0,-175),Vector3(247,0,-163),Vector3(257,0,-171),Vector3(267,0,-118)]:
		var trunk := world.box(site+Vector3(0,2.1,0),Vector3(.41,4.56,.43),Color("#675e4d")) as MeshInstance3D
		trunk.rotation.z = .16*sin(site.x)
		trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for side in [-1.0,1.0]:
			var limb := world.box(site+Vector3(side*.53,2.79+side*.31,.1),Vector3(.19,1.81,.19),Color("#766952")) as MeshInstance3D
			limb.rotation.z = -side*.72
			limb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bog_mist = ShaderMaterial.new()
	bog_mist.shader = preload("res://BogMist.gdshader")
	bog_mist.set_shader_parameter("density",.30)
	bog_mist.set_shader_parameter("mist_color",Color("#b0c8cb"))
	bog_mist.set_shader_parameter("bypass_outfall",Vector2(Compound.VENT_EXIT.x,Compound.VENT_EXIT.z))
	for layer in range(3):
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(187-layer*7,137-layer*11)
		var mist: MeshInstance3D = world.mesh_at(sheet,Vector3(165+WorldExpansion.EASTBANK_SHIFT.x+layer*2,1.37+layer*2.3,-132-layer*3),Color.WHITE)
		mist.material_override = bog_mist
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_marsh_surface(world: Node3D, padding: float, y: float, tint: Color) -> MeshInstance3D:
	var outlines: Array[PackedVector2Array] = []
	for pool: Vector4 in BOG_POOLS + BOG_CHANNELS:
		var outline := PackedVector2Array()
		for i in range(48):
			var angle := i*TAU/48.0
			outline.append(Vector2(pool.x,pool.y)+Vector2(cos(angle)*(pool.z+padding),sin(angle)*(pool.w+padding)))
		var index := 0
		while index<outlines.size():
			var combined := Geometry2D.merge_polygons(outline,outlines[index])
			if combined.size()==1:
				outline = combined[0]
				outlines.remove_at(index)
				index = 0
			else:
				index += 1
		outlines.append(outline)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for outline in outlines:
		for index in Geometry2D.triangulate_polygon(outline):
			var point := outline[index]
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(point.x,y,point.y))
	var mesh: MeshInstance3D = world.mesh_at(surface.commit(),Vector3.ZERO,tint)
	mesh.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func set_graywater_pump_off(stopped: bool):
	bog_mist.set_shader_parameter("bypass_stopped",stopped)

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

func bog_house(world: Node3D, p: Vector3, closed: bool, index: int, hollis: bool = false):
	var siding: Color = [Color("#81906f"),Color("#805f4c"),Color("#587b79"),Color("#8e8175"),Color("#6f7480")][index%5]
	var roof: Color = [Color("#475a53"),Color("#575750"),Color("#625b51"),Color("#555363")][index%4]
	var cabin := Node3D.new()
	world.add_child(cabin)
	cabin.position = p
	var art: RefCounted = world.district_art
	art.piece(world,cabin,Vector3(0,1.57,0),Vector3(6.63,2.98,4.78),siding,"siding")
	art.piece(world,cabin,Vector3(0,.13,0),Vector3(6.77,.25,4.87),Color("#5f614f"),"brick")
	if index%3==2:
		var shed: MeshInstance3D = art.piece(world,cabin,Vector3(0,3.21,0),Vector3(7.41,.20,5.51),roof,"roof")
		shed.rotation.x = .13
	else:
		art.gable(world,cabin,Vector3(0,3.19,0),Vector3(7.37,1.24 if index%3==1 else 1.60,5.62),roof)
	if index%2==0:
		art.piece(world,cabin,Vector3(-2.14,3.44,-.87),Vector3(.45,1.36,.52),siding.darkened(.21),"brick")
	art.piece(world,cabin,Vector3(0,.14,2.92),Vector3(6.37,.24,1.11),Color("#aa8765"),"siding")
	art.door(world,cabin,Vector3(0,1.16,2.49),roof.darkened(.17))
	if hollis:
		for y in [.73,1.25,1.77]:
			var plank: MeshInstance3D = art.piece(world,cabin,Vector3(0,y,2.62),Vector3(1.49,.17,.08),Color("#8e795e"))
			plank.rotation.z = .16 if y<1.0 else -.10
			hollis_boards.append(plank)
	art.piece(world,cabin,Vector3(0,.074,3.60),Vector3(1.70,.135,.61),Color("#9b7e5e"))
	for x in [-2.14,2.14]:
		art.window(world,cabin,Vector3(x,1.55,2.42),Vector2(1.11,.91),Color("#b8ad8e"))
		if closed:
			var board: MeshInstance3D = art.piece(world,cabin,Vector3(x,1.54,2.60),Vector3(1.33,.16,.087),Color("#8e795e"))
			board.rotation.z = -.21
			if hollis: hollis_boards.append(board)
		else:
			art.planter(world,cabin,Vector3(x,0,3.22),siding.darkened(.20),2)
		art.piece(world,cabin,Vector3(x,1.35,3.23),Vector3(.11,2.31,.11),roof)
	art.piece(world,cabin,Vector3(0,2.56,2.92),Vector3(6.08,.14,1.26),roof,"roof")

func build_maple_lake(world: Node3D):
	world.destination_sign("MAPLE LAKE & PARK",(Vector3(62,2.5,77.5)+WorldExpansion.MAPLE_SHIFT),44)
	world.destination_sign("DROP-OFF PAST SHALLOWS",(Vector3(63,1.45,98)+WorldExpansion.MAPLE_SHIFT),30)
	maple_surface(world,4.0,.052,Color("#93a653"))
	maple_surface(world,1.65,.070,Color("#c0ad77"))
	var lake_surface := maple_surface(world,0.0,.098,Color("#38a1b9"))
	world.landscape.paint_water(lake_surface,LAKE,false,-1,true)
	build_maple_islet(world)
	build_lakeside_boathouse(world)
	var footpath := PackedVector3Array()
	for i in range(LAKE_SEGMENTS+1):
		footpath.append(maple_shore(i*TAU/LAKE_SEGMENTS,3.55))
	world.town_strip(footpath,1.08,.103,TRAIL_COLOR)
	var back_loop := smooth_walk([Vector3(34,0,95),Vector3(30,0,116),PARK_PHOTOS[0],
		Vector3(39,0,151),PARK_PHOTOS[1],Vector3(100,0,175),Vector3(121,0,165),PARK_PHOTOS[2],
		Vector3(160,0,142),Vector3(168,0,119),Vector3(148,0,94),PARK_DESK])
	world.town_strip(back_loop,1.22,.084,TRAIL_COLOR)
	build_maple_camp(world)
	var town_walk := smooth_walk([Vector3(82,0,77.5),Vector3(91,0,81),Vector3(104,0,81),PARK_DESK])
	var stop_walk := smooth_walk([Vector3(93,0,80.5),Vector3(93,0,83.0),Vector3(96,0,85.5),Vector3(96,0,89.0)])
	world.landscape.walk(world,stop_walk,.97,.111)
	world.town_strip(town_walk,1.42,.087,TRAIL_COLOR)
	path_join(world,PARK_DESK,1.44,.103)
	world.destination_sign("← MAPLE LAKE",Vector3(171,1.38,128),38)
	for i in range(PARK_BENCHES.size()):
		var seat: Vector3 = PARK_BENCHES[i]
		trail_bench(world,seat)
		var title: String = ["HERON HIDE","MAPLE GROVE","WILDFLOWER HILL"][i]
		world.destination_sign(title,seat+Vector3(0,1.46,-.68),37)
		if i==1: world.TownPurchases.mark_sign(world.get_child(-1),0)
	world.box((Vector3(63,.064,81)+WorldExpansion.MAPLE_SHIFT),Vector3(14,.13,7.8),Color("#c9b691"))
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
		if i==0: world.TownPurchases.mark_sign(world.get_child(-1),1)
	for p in PARK_PICNICS:
		ground_tint(world,p+Vector3(0,.035,0),Vector2(2.43,1.91),Color("#a79c75ac"))
		world.box(p+Vector3(0,.81,0),Vector3(2.15,.14,1.22),Color("#a87956"))
		for side in [-1.0,1.0]:
			world.box(p+Vector3(side*.75,.40,0),Vector3(.16,.78,1.2),Color("#726354"))
			world.box(p+Vector3(0,.46,side*.94),Vector3(2.13,.14,.36),Color("#b78d60"))
	var swing := PARK_SWINGS
	ground_tint(world,swing+Vector3(0,.032,0),Vector2(3.25,2.25),Color("#aa946883"))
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
		var point := maple_shore(angle,6.3)
		if point.distance_to(Vector3(157,0,162))<3.0: continue
		if point.z>85.0 and not (point.x>67+WorldExpansion.MAPLE_SHIFT.x and point.z>92 and point.z<123):
			trees.append(point)
			heights.append(1.68+sin(i)*.28)
	var reeds: Array[Vector3] = []
	for i in range(56):
		var angle := i*TAU/56.0
		var shore := maple_shore(angle,1.3)
		if LAKE_DOCKS.any(func(tip): return absf(tip.x-shore.x)<3.7 and shore.z<LAKE.y): continue
		var edge_scale := .54+.39*absf(cos(i*1.73))
		world.ball(shore+Vector3(0,.15,0),Vector3(edge_scale,.41,edge_scale*.88),Color("#8d9580"))
		if i%3!=0: reeds.append(shore)
	world.landscape.add_rushes(world,reeds)
	for i in range(35):
		var x := -40.0+fmod(float(i)*17.43,134.0)
		var z := 126.0+fmod(float(i)*7.57,54.0)
		var site := (Vector3(x,0,z)+WorldExpansion.MAPLE_SHIFT)
		if maple_depth(site)>0.0 or on_path(site,back_loop,4.8) or site.distance_to(Vector3(128,0,172))<11.0: continue
		trees.append(site)
		heights.append(1.25+absf(sin(i*1.71))*.8)
	for i in range(trees.size()-1,-1,-1):
		if countryside_road.get_closest_point(trees[i]).distance_squared_to(trees[i])<28.0:
			trees.remove_at(i)
			heights.remove_at(i)
	world.build_tree_grove(trees,heights)

	for site in [Vector3(43,0,92),maple_shore(2.78,5.1),maple_shore(2.05,4.7),
			maple_shore(1.04,4.9),maple_shore(.35,4.1),Vector3(132,0,91),Vector3(114,.33,114),
			Vector3(45,0,145),Vector3(78,0,174),Vector3(119,0,163),Vector3(164,0,125)]:
		var trunk := world.box(site+Vector3.UP*1.02,Vector3(.27,2.04,.29),Color("#7b5d42")) as MeshInstance3D
		trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for limb in range(4):
			var angle: float = TAU*float(limb)/4.0+site.x*.13
			var crown := world.ball(site+Vector3(cos(angle)*.77,2.47+sin(angle)*.37,sin(angle)*.72),
				Vector3(2.95,2.21,2.70),Color("#b96591").lerp(Color("#efb6c0"),limb*.24)) as MeshInstance3D
			crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func maple_surface(world: Node3D, padding: float, y: float, tint: Color) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(LAKE_SEGMENTS):
		var a := maple_shore(i*TAU/LAKE_SEGMENTS,padding)
		var b := maple_shore((i+1)*TAU/LAKE_SEGMENTS,padding)
		for point in [Vector3(LAKE.x,0,LAKE.y),a,b]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(point+Vector3.UP*y)
	var mesh: MeshInstance3D = world.mesh_at(surface.commit(),Vector3.ZERO,tint)
	mesh.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func build_lakeside_boathouse(world: Node3D):
	var house := Node3D.new()
	house.name = "Maple Lake boathouse"
	world.add_child(house)
	house.position = BOATHOUSE
	var roof := Color("#587b76")
	var timber := Color("#ab7850")
	var trim := Color("#f1d7a2")
	var art: RefCounted = world.district_art
	art.piece(world,house,Vector3(0,.19,0),Vector3(7.8,.38,5.9),timber.darkened(.21),"siding")
	art.piece(world,house,Vector3(0,1.66,0),Vector3(6.32,2.60,4.52),timber,"siding")
	art.gable(world,house,Vector3(0,3.38,0),Vector3(7.25,1.43,5.39),roof)
	art.door(world,house,Vector3(0,1.42,2.29),roof.darkened(.27))
	for x in [-2.02,2.02]:
		art.window(world,house,Vector3(x,1.58,2.28),Vector2(.92,.92),trim)
		art.piece(world,house,Vector3(x,.94,2.51),Vector3(1.32,.27,.58),roof)
	for x in [-3.29,3.29]:
		art.piece(world,house,Vector3(x,1.33,3.23),Vector3(.19,2.18,.19),timber)
	art.gable(world,house,Vector3(0,2.67,2.93),Vector3(7.02,.81,1.81),roof.lightened(.12))
	world.register_world_solid(BOATHOUSE_FOOTPRINT,true)

func build_maple_camp(world: Node3D):
	var camp := Vector3(128,0,172)
	world.landscape.walk(world,smooth_walk([Vector3(119,0,165),Vector3(124,0,169),camp]),1.08,.09)
	ground_tint(world,camp+Vector3.UP*.048,Vector2(12,8),Color("#cbb782b5"))
	var tent_colors := [Color("#e1c3a2"),Color("#bd866a"),Color("#f0d9b3"),Color("#9baf80")]
	for i in range(tent_colors.size()):
		var angle := 3.2+i*.82
		var site := camp+Vector3(cos(angle)*7.3,0,sin(angle)*5.1)
		var anchor := Node3D.new()
		world.add_child(anchor)
		anchor.position = site
		anchor.rotation.y = angle
		world.box(Vector3(0,.10,0),Vector3(3.45,.2,3.55),Color("#8e8066"),anchor)
		world.district_art.gable(world,anchor,Vector3(0,.22,0),Vector3(3.58,2.0,3.6),tent_colors[i])
	world.destination_sign("MAPLE SHORE CAMP",camp+Vector3(0,1.52,4.7),30)
	trail_bench(world,camp+Vector3(4,0,-1.2))

func build_maple_islet(world: Node3D):
	ellipse_surface(world,MAPLE_ISLET,.29,Color("#a7a16d"))
	ellipse_surface(world,Vector4(MAPLE_ISLET.x,MAPLE_ISLET.y,MAPLE_ISLET.z-.65,MAPLE_ISLET.w-.65),.33,Color("#85a954"))
	var center := Vector3(MAPLE_ISLET.x-.65,.35,MAPLE_ISLET.y-.1)
	var deck := Vector3(MAPLE_CAUSEWAY.get_center().x,.20,MAPLE_CAUSEWAY.get_center().y)
	world.box(deck,Vector3(MAPLE_CAUSEWAY.size.x,.20,MAPLE_CAUSEWAY.size.y),Color("#c39d6b"))
	var slats := PackedVector3Array()
	for i in range(int(MAPLE_CAUSEWAY.size.x/.72)): slats.append(deck+Vector3(-MAPLE_CAUSEWAY.size.x*.5+.40+i*.72,.11,0))
	world.repeated_road_boxes(slats,Vector3(.05,.023,MAPLE_CAUSEWAY.size.y),Color("#8f6948"))
	for x in [-2.25,2.25]:
		for z in [-1.75,1.75]:
			world.box(center+Vector3(x,1.57,z),Vector3(.18,3.14,.18),Color("#855936"))
	world.box(center+Vector3(0,.09,0),Vector3(5.3,.18,4.3),Color("#d4b77d"))
	roof_piece(world,center+Vector3(0,3.35,0),Vector3(6.2,1.65,5.2),Color("#4e7467"))
	for offset in [Vector3(-4,0,1.8),Vector3(3.6,0,-2.25)]:
		world.ball(center+offset+Vector3(0,.55,0),Vector3(2.3,1.35,2.0),Color("#668a42"))

func build_pinewatch_falls(world: Node3D):
	var cascade := SurfaceTool.new()
	cascade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var waterline := PackedVector3Array()
	for i in range(32):
		var z := -181.0+i*.63
		var point := Vector3(-116.0+sin(i*.13)*.92,0,z)
		waterline.append(NorthsideCliffs.on_ground(point)+Vector3.UP*.25)
	for i in range(8):
		var z := -161.47+i*.72
		var x := -116.7+i*.34
		waterline.append(Vector3(x,lerpf(waterline[31].y,.12,float(i)/7.0),z))
	for i in range(waterline.size()-1):
		var start := waterline[i]
		var finish := waterline[i+1]
		for corner in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
			cascade.set_uv(corner)
			cascade.add_vertex(start.lerp(finish,corner.x)+Vector3.RIGHT*(corner.y-.5)*(4.8+.9*sin(i*.37)))
	var sheet: MeshInstance3D = world.mesh_at(cascade.commit(),Vector3.ZERO,Color("#64b9ca"))
	world.landscape.paint_water(sheet,Vector4.ZERO,false,WorldExpansion.MAIN_RIVER)
	var pool := Vector4(-115,-154.2,10.8,6.1)
	world.register_world_solid(Rect2(-122,-158.2,13,7.4),true)
	var basin := ellipse_surface(world,Vector4(pool.x,pool.y,pool.z+1.1,pool.w+.9),.07,Color("#aeaa7c"))
	basin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.landscape.paint_water(ellipse_surface(world,pool,.095,Color("#69b4c9")),pool)
	var spray := PackedVector3Array()
	for i in range(11):
		spray.append(Vector3(-119.2+i*.63,.164,-155.8+sin(i*1.4)*.88))
	world.repeated_road_boxes(spray,Vector3(.71,.065,.96),Color("#d3eee3"),true)
	for site in [Vector3(-126,0,-158),Vector3(-107,0,-164),Vector3(-104,0,-158),Vector3(-119,0,-154)]:
		world.ball(site+Vector3(0,.63,0),Vector3(3.5,1.45,2.2),Color("#7c7e65"))

func build_forest(world: Node3D):
	build_pinewatch_falls(world)
	var main_trail := smooth_walk(FOREST_TRAIL)
	world.town_strip(main_trail,2.15,.095,TRAIL_COLOR)
	var ridge := smooth_walk([FOREST_MARKS[0],(Vector3(142,0,82)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(149,0,91)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(159,0,100)+WorldExpansion.PINEWATCH_SHIFT),FOREST_LOOP[-1]])
	world.town_strip(ridge,1.68,.099,TRAIL_COLOR)
	var forest_loop := smooth_walk(FOREST_LOOP)
	world.town_strip(forest_loop,1.98,.093,TRAIL_COLOR)
	for junction in [FOREST_MARKS[0],FOREST_LOOP[0],FOREST_LOOP[-1],(Vector3(191,0,99)+WorldExpansion.PINEWATCH_SHIFT)]:
		path_join(world,junction,1.83,.107)
	var glade := FOREST_GLADE+Vector3(0,0,5.9)
	ground_tint(world,glade+Vector3(0,.054,0),Vector2(10.8,5.2),Color("#a49c70ab"))
	world.destination_sign("PINEWATCH LOOP • FERN GLADE",glade+Vector3(0,1.55,.55),40)
	for seat in GLADE_BENCHES: trail_bench(world,seat)
	world.box((Vector3(143,.055,69)+WorldExpansion.PINEWATCH_SHIFT),Vector3(12,.15,7.8),Color("#bda787"))
	world.box((Vector3(136,1.42,69)+WorldExpansion.PINEWATCH_SHIFT),Vector3(6.3,2.85,5.5),Color("#91694c"))
	roof_piece(world,(Vector3(136,3.3,69)+WorldExpansion.PINEWATCH_SHIFT),Vector3(7.12,1.36,6.16),Color("#435d4c"))
	world.box((Vector3(136,1.0,66.21)+WorldExpansion.PINEWATCH_SHIFT),Vector3(1.13,2,.15),Color("#654b39"))
	world.destination_sign("PINEWATCH RANGER STATION",(Vector3(138,3.0,65.55)+WorldExpansion.PINEWATCH_SHIFT),41)
	world.destination_sign("BEAR COUNTRY",(Vector3(145,2,74)+WorldExpansion.PINEWATCH_SHIFT),40)
	var ridge_link := smooth_walk([FOREST_LOOP[0],FOREST_LOOP[0]+Vector3(13,0,-2),
		Vector3(-203,0,-185),Vector3(-183,0,-173),Vector3(-168,0,-166),Vector3(-151,0,-157),Vector3(-132,0,-149)])
	world.town_strip(ridge_link,1.32,.16,TRAIL_COLOR,NorthsideCliffs.height)
	world.destination_sign("PINEWATCH LOOP ↗",FOREST_MARKS[0]+Vector3(3,1.65,3),36)
	build_bear_cave(world)
	woodland(world,PINEWATCH,8.0,[main_trail,ridge,forest_loop,ridge_link,access_roads[3].get_baked_points(),market_road.get_baked_points()],false)

func build_bear_cave(world: Node3D):
	var spur := smooth_walk([(Vector3(180,0,167.5)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(179.4,0,164)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(179,0,158.5)+WorldExpansion.PINEWATCH_SHIFT)])
	world.town_strip(spur,1.25,.091,Color("#9d8b70"))
	ground_tint(world,BEAR_CAVE+Vector3(0,.031,0),Vector2(12.1,14.8),Color("#5d594c"))
	world.destination_sign("PINEWATCH BEAR CAVE • KEEP YOUR DISTANCE",(Vector3(174,1.84,165)+WorldExpansion.PINEWATCH_SHIFT),34)
	var stone := Color("#686d63")
	for side in [-1.0,1.0]:
		var x: float = BEAR_CAVE.x+side*7.0
		world.register_world_solid(Rect2(x-1.15,146.3+WorldExpansion.PINEWATCH_SHIFT.z,2.3,13.0),true)
		for i in range(4):
			var wall: MeshInstance3D = world.ball(Vector3(x+side*sin(i*2.7)*.48,1.42,147.4+i*3.35+WorldExpansion.PINEWATCH_SHIFT.z),
				Vector3(3.8,4.0+cos(i*1.7)*.55,5.3),stone.darkened(float(i)*.042))
			wall.rotation.y = side*.26
	world.register_world_solid(Rect2(172+WorldExpansion.PINEWATCH_SHIFT.x,144.2+WorldExpansion.PINEWATCH_SHIFT.z,14,2.1),true)
	world.box((Vector3(179,1.55,145.2)+WorldExpansion.PINEWATCH_SHIFT),Vector3(13.4,3.1,1.8),Color("#454842"))
	cave_roof = Node3D.new()
	world.add_child(cave_roof)
	for i in range(5):
		var cap: MeshInstance3D = world.ball(Vector3(172.8+i*3.1,3.53+sin(i*.72)*.72,151.6+cos(i)*.55)+WorldExpansion.PINEWATCH_SHIFT,
			Vector3(6.5,3.2+sin(i)*.55,14.9),stone.lightened(float(i%3)*.035),cave_roof)
		cap.rotation.y = .10*sin(i)
	for i in range(6):
		var at := Vector3(178.1+float(i%2)*.72,.113,164.5-i*.82)+WorldExpansion.PINEWATCH_SHIFT
		var paw := Color("#796950")
		world.ball(at,Vector3(.30,.04,.25),paw)
		for toe in range(3):
			world.ball(at+Vector3((toe-1)*.104,0,-.16),Vector3(.077,.035,.105),paw)

func path_join(world: Node3D, at: Vector3, radius: float, height: float):
	var pad := CylinderMesh.new()
	pad.radial_segments = 24
	pad.top_radius = radius
	pad.bottom_radius = radius
	pad.height = .018
	var mesh: MeshInstance3D = world.mesh_at(pad,at+Vector3(0,height-.009,0),TRAIL_COLOR)
	mesh.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func trail_bench(world: Node3D, at: Vector3):
	var timber := Color("#a27f59")
	for x in [-.88,.88]:
		world.box(at+Vector3(x,.23,0),Vector3(.16,.45,.67),Color("#6e5945"))
		world.box(at+Vector3(x,.69,-.35),Vector3(.13,.60,.15),Color("#6e5945"))
	for z in [-.23,0.0,.23]:
		world.box(at+Vector3(0,.48,z),Vector3(2.37,.13,.211),timber)
	for h in [.75,.95]:
		world.box(at+Vector3(0,h,-.43),Vector3(2.37,.145,.11),timber.lightened(.11))

func on_path(site: Vector3, path: PackedVector3Array, distance: float) -> bool:
	for i in range(1,path.size()):
		if Geometry3D.get_closest_point_to_segment(site,path[i-1],path[i]).distance_to(site)<distance: return true
	return false

func roof_piece(world: Node3D, p: Vector3, dimensions: Vector3, color: Color):
	var roof: MeshInstance3D = world.mesh_at(PrismMesh.new(),p,color)
	roof.scale = dimensions

