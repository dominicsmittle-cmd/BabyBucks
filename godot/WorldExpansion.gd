extends RefCounted

const HALF_WIDTH := 299.0
const HALF_DEPTH := 229.0
const LAYOUT := 9
const OLD_TOWN_SHIFT := Vector3(-38,0,0)
const SOUTHSIDE_SHIFT := Vector3(24,0,29)
const EASTBANK_SHIFT := Vector3(28,0,0)
const EASTBANK_ORIGINAL := Rect2(76,-197,177,119)
const OLD_TOWN_ORIGINAL := Rect2(-249,-136,94,102)
const SOUTHSIDE_ORIGINAL := Rect2(-246,85,121,105)

const WEST_MEADOW := Vector3(-260,0,89)
const PARK_MEADOW := Vector3(-16,0,197)
const EAST_MEADOW := Vector3(266,0,48)

static func relocate(at: Vector3, move_southside: bool) -> Vector3:
	var point := Vector2(at.x,at.z)
	if OLD_TOWN_ORIGINAL.has_point(point): return at+OLD_TOWN_SHIFT
	if move_southside and SOUTHSIDE_ORIGINAL.has_point(point): return at+SOUTHSIDE_SHIFT
	if EASTBANK_ORIGINAL.has_point(point) and not Rect2(125,-143,8,10).has_point(point):
		return at+EASTBANK_SHIFT
	return at
