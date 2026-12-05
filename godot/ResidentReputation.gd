extends RefCounted

const Areas := preload("res://OuterAreas.gd")
const PLAZA := 0
const STARTER := 1
const TOWN := 2
const AREA_OFFSET := 3
const MAX_SCORE := 10

var scores: Dictionary = {}
var pending: Dictionary = {}
var pending_day := 0

static func area_at(at: Vector3) -> int:
	if Rect2(-49,51,99,31).has_point(Vector2(at.x,at.z)): return PLAZA
	if Rect2(-64,-62,128,113).has_point(Vector2(at.x,at.z)): return STARTER
	var district := Areas.area_at(at)
	return AREA_OFFSET+district if district>=0 else TOWN

static func area_name(area: int) -> String:
	match area:
		PLAZA: return "Community Plaza"
		STARTER: return "Starter neighborhood"
		TOWN: return "Outlying streets"
	return Areas.AREA_NAMES[area-AREA_OFFSET]

func score(area: int) -> int:
	return scores.get(area,0)

func awaiting(area: int) -> int:
	return pending.get(area,0)

func earn(area: int, amount: int, day: int) -> bool:
	advance(day)
	var previous := awaiting(area)
	var added := mini(MAX_SCORE-score(area)-previous,amount)
	if added<=0: return false
	pending[area] = previous+added
	pending_day = day
	return true

func advance(day: int):
	if pending.is_empty() or day<=pending_day: return
	for area in pending: scores[area] = score(area)+awaiting(area)
	pending.clear()
	pending_day = 0

func snapshot() -> Dictionary:
	return {"scores":scores.duplicate(),"pending":pending.duplicate(),"day":pending_day}

func restore(state: Dictionary):
	scores = state.get("scores",{}).duplicate()
	pending = state.get("pending",{}).duplicate()
	pending_day = state.get("day",0)

func valid_snapshot(state: Variant, day: int) -> bool:
	if not state is Dictionary: return false
	var current: Variant = state.get("scores",{})
	var queued: Variant = state.get("pending",{})
	var earned_day: Variant = state.get("day",0)
	if not valid_scores(current) or not valid_scores(queued): return false
	if not earned_day is int or earned_day<0 or earned_day>day or queued.is_empty()!=(earned_day==0): return false
	for area in queued:
		if int(current.get(area,0))+int(queued[area])>MAX_SCORE: return false
	return true

func valid_scores(state: Variant) -> bool:
	if not state is Dictionary: return false
	for area in state:
		var value: Variant = state[area]
		if not area is int or area not in range(AREA_OFFSET+Areas.AREA_NAMES.size()) or not value is int or value<1 or value>MAX_SCORE:
			return false
	return true
