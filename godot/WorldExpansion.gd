extends RefCounted

const HALF_WIDTH := 382.0
const HALF_DEPTH := 335.0
const LAYOUT := 11
const REFERENCE_LAYOUT := 10
const ReferenceMap := preload("res://ReferenceMap.gd")
static var coast := ReferenceMap.outline(ReferenceMap.COAST, 3)
const OLD_TOWN_SHIFT := Vector3(438,0,72)
const SOUTHSIDE_SHIFT := Vector3(-47,0,10)
const PREVIEW_OLD_TOWN_SHIFT := Vector3(-38,0,0)
const PREVIEW_SOUTHSIDE_SHIFT := Vector3(24,0,29)
const WESTWOOD_SHIFT := Vector3(0,0,119)
const RUINS_SHIFT := Vector3(-16,0,365)
const PINEWATCH_SHIFT := Vector3(-350,0,-285)
const MAPLE_SHIFT := Vector3(48,0,0)
const COMPOUND_SHIFT := Vector3(-43,0,28)
const EASTBANK_SHIFT := Vector3(28,0,0)
const EASTBANK_ORIGINAL := Rect2(76,-197,177,119)
const OLD_TOWN_ORIGINAL := Rect2(-249,-136,94,102)
const SOUTHSIDE_ORIGINAL := Rect2(-246,85,121,105)

const WEST_MEADOW := Vector3(-260,0,89)
const PARK_MEADOW := Vector3(-16,0,197)
const EAST_MEADOW := Vector3(275,0,91)

static func relocate(at: Vector3, move_southside: bool) -> Vector3:
	var point := Vector2(at.x,at.z)
	if OLD_TOWN_ORIGINAL.has_point(point): return at+PREVIEW_OLD_TOWN_SHIFT
	if move_southside and SOUTHSIDE_ORIGINAL.has_point(point): return at+PREVIEW_SOUTHSIDE_SHIFT
	if EASTBANK_ORIGINAL.has_point(point) and not Rect2(125,-143,8,10).has_point(point):
		return at+EASTBANK_SHIFT
	return at

static func relocate_reference(at: Vector3) -> Vector3:
	var point := Vector2(at.x,at.z)
	if Rect2(-247,-192,91,45).has_point(point): return at+WESTWOOD_SHIFT
	if Rect2(-155,-194,89,56).has_point(point): return at+RUINS_SHIFT
	if Rect2(-250,161,33,27).has_point(point): return at+COMPOUND_SHIFT
	if Rect2(-287,-136,94,102).has_point(point): return at+OLD_TOWN_SHIFT-PREVIEW_OLD_TOWN_SHIFT
	if Rect2(-222,114,121,105).has_point(point): return at+SOUTHSIDE_SHIFT-PREVIEW_SOUTHSIDE_SHIFT
	if Rect2(96,65,154,128).has_point(point): return at+PINEWATCH_SHIFT
	if Rect2(-44,77,140,109).has_point(point): return at+MAPLE_SHIFT
	return at

const MAIN_RIVER := 0
const EAST_RIVER := 1
const WEST_BROOK := 2
const WEST_FORK := 3
const SOUTH_STREAM := 4
const COAST_TRAIL_BRIDGE := -182.0
const BOG_OUTLET := 5
const CHANNEL_STARTS := [-313.0,172.0,-367.0,-28.0,-273.0,-117.0]
const CHANNEL_ENDS := [-145.0,361.0,-206.0,72.0,-155.0,-13.0]
const CHANNEL_WIDTHS := [3.7,3.45,2.9,3.0,2.15,3.35]
const WEST_FORK_ROAD := 4.7
const WESTWOOD_CROSSING := -14.0
const WEST_FORK_FOOTPATH := 36.0
const CIVIC_RIVER_CROSSING := Vector3(178,0,4.7)
const BOG_ROAD_CROSSING := -82.0
const BOG_PATH_CROSSING := -52.0

# Shared channel profiles. The eastern branch comes out of the bog; the
# Westwood river turns south toward Southside instead of running to the east coast.
const MAIN_PROFILE := [
	Vector2(-313,-143), Vector2(-291,-131), Vector2(-267,-115), Vector2(-238,-107),
	Vector2(-210,-98), Vector2(-180,-78), Vector2(-165,-65), Vector2(-145,-29),
]
const BOG_OUTLET_PROFILE := [
	Vector2(-117,147), Vector2(-108,146), Vector2(-98,139), Vector2(-93,123),
	Vector2(-88,109), Vector2(-81,96), Vector2(-70,96), Vector2(-59,105),
	Vector2(-49,117), Vector2(-39,139), Vector2(-31,153), Vector2(-23,168), Vector2(-13,172),
]
const EAST_PROFILE := [
	Vector2(172,-13), Vector2(175,-6), Vector2(178,4.7), Vector2(179,24),
	Vector2(190,38), Vector2(201,42), Vector2(217,52), Vector2(235,69),
	Vector2(259,82), Vector2(276,100), Vector2(296,143), Vector2(310,151),
	Vector2(331,154), Vector2(348,168), Vector2(361,175),
]
const WEST_PROFILE := [
	Vector2(-367,91), Vector2(-350,79), Vector2(-328,68), Vector2(-296,62), Vector2(-280,63),
	Vector2(-260,69), Vector2(-244,73), Vector2(-221,70), Vector2(-206,67),
]
const FORK_PROFILE := [
	Vector2(-28,-145), Vector2(-20,-138), Vector2(-14,-153), Vector2(-8,-156), Vector2(-3,-156), Vector2(4.7,-159),
	Vector2(19,-160), Vector2(29,-162), Vector2(41,-173), Vector2(50,-181), Vector2(61,-191), Vector2(69,-211), Vector2(72,-223),
]
const SOUTH_PROFILE := [
	Vector2(-273,242), Vector2(-255,244), Vector2(-240,248), Vector2(-222,250), Vector2(-208,255),
	Vector2(-192,256), Vector2(-182,257), Vector2(-172,263), Vector2(-161,272), Vector2(-155,281),
]

static func river_z(x: float) -> float:
	return ReferenceMap.profile(MAIN_PROFILE,x)

static func channel_center(channel: int, x: float) -> float:
	match channel:
		BOG_OUTLET: return ReferenceMap.profile(BOG_OUTLET_PROFILE,x)
		EAST_RIVER: return ReferenceMap.profile(EAST_PROFILE,x)
		WEST_BROOK: return ReferenceMap.profile(WEST_PROFILE,x)
		WEST_FORK: return ReferenceMap.profile(FORK_PROFILE,x)
		SOUTH_STREAM: return ReferenceMap.profile(SOUTH_PROFILE,x)
	return river_z(x)

static func channel_axes(channel: int, at: Vector3) -> Vector2:
	return Vector2(at.z,at.x) if channel==WEST_FORK or channel==BOG_OUTLET else Vector2(at.x,at.z)

static func channel_point(channel: int, along: float, lateral: float = 0.0, height: float = 0.0) -> Vector3:
	var cross := channel_center(channel,along)+lateral
	return Vector3(cross,height,along) if channel==WEST_FORK or channel==BOG_OUTLET else Vector3(along,height,cross)

static func walkable_shore(at: Vector3) -> Vector3:
	var point := Vector2(at.x,at.z)
	# Most gameplay is well inside the island.
	if Rect2(-280,-179,568,373).has_point(point): return at
	var edge_point := point*1.018
	if Geometry2D.is_point_in_polygon(edge_point,coast): return at
	var closest := Vector2.INF
	var distance := INF
	for i in range(coast.size()):
		var site := Geometry2D.get_closest_point_to_segment(edge_point,coast[i],coast[(i+1)%coast.size()])
		var gap := site.distance_squared_to(edge_point)
		if gap<distance:
			closest = site
			distance = gap
	closest /= 1.018
	return Vector3(closest.x,at.y,closest.y)
