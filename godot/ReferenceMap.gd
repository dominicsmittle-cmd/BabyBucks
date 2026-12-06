extends RefCounted

# Ground-plane trace of the 1536 × 864 map reference. Coordinates are measured
# in the image so the terrain, water, paths and overview can be checked together.
const ORIGIN := Vector2(768,405)
const PIXELS_PER_METRE := Vector2(2.0,1.28)
const CAMERA_OFFSET := Vector3(0,448,537.86244)
const CAMERA_DEPTH := 432.0
const CAMERA_FOCUS := Vector3(0,0,21.09375)

const COAST := [
	Vector2(13,638), Vector2(23,605), Vector2(38,564), Vector2(53,528), Vector2(45,483),
	Vector2(29,449), Vector2(22,420), Vector2(39,393), Vector2(38,362), Vector2(52,333),
	Vector2(51,303), Vector2(77,270), Vector2(114,248), Vector2(144,225), Vector2(158,198),
	Vector2(177,171), Vector2(179,145), Vector2(207,114), Vector2(249,85), Vector2(270,62),
	Vector2(316,50), Vector2(378,44), Vector2(434,31), Vector2(480,35), Vector2(541,42),
	Vector2(567,51), Vector2(614,47), Vector2(666,60), Vector2(707,52), Vector2(746,38),
	Vector2(797,34), Vector2(851,33), Vector2(896,49), Vector2(934,62), Vector2(977,75),
	Vector2(1016,86), Vector2(1051,103), Vector2(1102,99), Vector2(1142,91), Vector2(1190,98),
	Vector2(1241,109), Vector2(1297,115), Vector2(1341,128), Vector2(1384,135), Vector2(1423,135),
	Vector2(1454,146), Vector2(1494,148), Vector2(1517,158), Vector2(1516,198), Vector2(1510,227),
	Vector2(1520,260), Vector2(1517,293), Vector2(1504,324), Vector2(1514,350), Vector2(1515,380),
	Vector2(1505,415), Vector2(1504,454), Vector2(1522,484), Vector2(1521,519), Vector2(1500,558),
	Vector2(1491,592), Vector2(1472,616), Vector2(1468,655), Vector2(1435,682), Vector2(1396,701),
	Vector2(1370,719), Vector2(1354,755), Vector2(1324,772), Vector2(1304,803), Vector2(1260,815),
	Vector2(1208,826), Vector2(1154,830), Vector2(1112,820), Vector2(1072,803), Vector2(1024,805),
	Vector2(982,804), Vector2(940,809), Vector2(895,804), Vector2(853,800), Vector2(818,810),
	Vector2(770,797), Vector2(724,790), Vector2(676,794), Vector2(632,782), Vector2(593,785),
	Vector2(551,772), Vector2(500,764), Vector2(454,760), Vector2(406,760), Vector2(365,772),
	Vector2(314,771), Vector2(267,757), Vector2(223,745), Vector2(179,748), Vector2(137,731),
	Vector2(88,721), Vector2(54,712), Vector2(38,682), Vector2(18,661),
]
const MAPLE := [
	Vector2(1120,646), Vector2(1131,659), Vector2(1135,673), Vector2(1124,688),
	Vector2(1100,698), Vector2(1078,699), Vector2(1054,704), Vector2(1035,704),
	Vector2(1011,712), Vector2(984,717), Vector2(948,718), Vector2(919,718), Vector2(894,714),
	Vector2(873,704), Vector2(853,686), Vector2(837,676), Vector2(815,668), Vector2(798,657),
	Vector2(787,646), Vector2(781,632), Vector2(780,618), Vector2(786,606), Vector2(800,598),
	Vector2(818,594), Vector2(831,597), Vector2(847,599), Vector2(864,595), Vector2(888,594),
	Vector2(904,597), Vector2(922,596), Vector2(944,590), Vector2(965,583), Vector2(991,578),
	Vector2(1015,577), Vector2(1040,580), Vector2(1064,583), Vector2(1087,590), Vector2(1101,600),
	Vector2(1111,612), Vector2(1117,625), Vector2(1113,634),
]

static func ground(pixel: Vector2) -> Vector2:
	return (pixel-ORIGIN)/PIXELS_PER_METRE

static func outline(trace: Array, subdivisions: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(trace.size()):
		var first: Vector2 = trace[i]
		var second: Vector2 = trace[(i+1)%trace.size()]
		var before: Vector2 = trace[posmod(i-1,trace.size())]
		var after: Vector2 = trace[(i+2)%trace.size()]
		for n in range(subdivisions):
			points.append(ground(first.cubic_interpolate(second,before,after,float(n)/subdivisions)))
	return points

# Interpolate river profiles through every surveyed point using the adjacent
# slopes. Coordinates here are world metres, so docks and crossings can share them.
static func profile(knots: Array, along: float) -> float:
	var lo := 0
	var hi := knots.size()-1
	while hi-lo>1:
		var mid := (lo+hi)/2
		if along<knots[mid].x: hi = mid
		else: lo = mid
	var a: Vector2 = knots[lo]
	var b: Vector2 = knots[hi]
	var before: Vector2 = knots[maxi(lo-1,0)]
	var after: Vector2 = knots[mini(hi+1,knots.size()-1)]
	var span := b.x-a.x
	var t := clampf((along-a.x)/span,0,1)
	var start_tangent := (b.y-before.y)/(b.x-before.x)*span
	var end_tangent := (after.y-a.y)/(after.x-a.x)*span
	return lerpf(a.y,b.y,smoothstep(0,1,t)) + t*(1-t)*lerpf(start_tangent,-end_tangent,t)
