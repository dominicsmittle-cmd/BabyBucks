extends RefCounted

const HALF_WIDTH := 316.0
const HALF_DEPTH := 246.0
const LAYOUT := 10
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

static func river_z(x: float) -> float:
	var west := 1.0-smoothstep(-172.0,-142.0,x)
	var east := smoothstep(149.0,197.0,x)
	var meander := 7.5*(smoothstep(-140.0,-115.0,x)-smoothstep(-96.0,-64.0,x))
	meander -= 6.2*(smoothstep(65.0,91.0,x)-smoothstep(117.0,142.0,x))
	var west_bay := 13.0*(smoothstep(-273.0,-244.0,x)-smoothstep(-217.0,-192.0,x))
	var east_bay := 16.0*(smoothstep(79.0,106.0,x)-smoothstep(115.0,150.0,x))
	return -27.0+sin(x*.065)*2.0+meander-west*(72.0+sin(x*.044)*11.0)-east*(38.0+sin(x*.037)*5.0)+west_bay-east_bay

const MAIN_RIVER := 0
const EAST_RIVER := 1
const WEST_BROOK := 2
const WEST_FORK := 3
const SOUTH_STREAM := 4
const COAST_TRAIL_BRIDGE := -116.0
const CHANNEL_STARTS := [-HALF_WIDTH-5.0,166.0,-HALF_WIDTH-5.0,-103.0,-242.0]
const WEST_FORK_ROAD := 4.7
const WEST_FORK_FOOTPATH := -56.0
const CIVIC_RIVER_CROSSING := Vector3(178,0,4.7)
const CHANNEL_ENDS := [HALF_WIDTH+5.0,HALF_WIDTH+5.0,-185.0,80.0,-49.0]
const CHANNEL_WIDTHS := [3.4,3.1,2.6,2.75,2.1]

static func channel_center(channel: int, x: float) -> float:
	match channel:
		EAST_RIVER:
			var downstream := 39.0+sin((x-191.0)*.042)*9.0+smoothstep(240.0,304.0,x)*24.0
			downstream += 8.0*(smoothstep(265.0,280.0,x)-smoothstep(286.0,304.0,x))
			return lerpf(river_z(x),downstream,smoothstep(166.0,185.0,x))
		WEST_BROOK: return 76.0+sin((x+285.0)*.054)*7.0
		SOUTH_STREAM: return 234.0+3.9*sin((x+238.0)*.062)+17.0*smoothstep(-87.0,-50.0,x)
		WEST_FORK: return -278.0+6.4*sin((x+103.0)*.037)*sin(clampf((x+103.0)/183.0,0.0,1.0)*PI)+4.0*smoothstep(42.0,80.0,x)
	return river_z(x)

static func channel_axes(channel: int, at: Vector3) -> Vector2:
	return Vector2(at.z,at.x) if channel==WEST_FORK else Vector2(at.x,at.z)

static func channel_point(channel: int, along: float, lateral: float = 0.0, height: float = 0.0) -> Vector3:
	var cross := channel_center(channel,along)+lateral
	return Vector3(cross,height,along) if channel==WEST_FORK else Vector3(along,height,cross)

static func rounded_shore(at: Vector3, half_width: float, half_depth: float) -> Vector3:
	var xy := Vector2(clampf(at.x,-half_width,half_width),clampf(at.z,-half_depth,half_depth))
	var arc := Vector2(51.0,42.0)
	var shoulder := Vector2(half_width,half_depth)-arc
	var corner := (xy.abs()-shoulder).max(Vector2.ZERO)/arc
	if corner.length_squared()>1.0:
		xy = (shoulder+corner.normalized()*arc)*xy.sign()
	return Vector3(xy.x,at.y,xy.y)

static func walkable_shore(at: Vector3) -> Vector3:
	return rounded_shore(at,HALF_WIDTH,HALF_DEPTH)
