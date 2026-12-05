extends RefCounted
## Several separate days of contact are required to form a lasting bond.

enum Status { ACQUAINTANCE, FRIEND, RIVAL }
const LIMIT := 256
const MIN_DAYS := 3
const THRESHOLD := 5
const POINT_CAP := 12
const FORGET_AFTER := 21

var records: Dictionary = {}

func status(pair: String, day: int) -> int:
	var record: Dictionary = records.get(pair,{})
	if record.is_empty() or day-int(record.last)>FORGET_AFTER or record.days<MIN_DAYS:
		return Status.ACQUAINTANCE
	if record.points>=THRESHOLD: return Status.FRIEND
	if record.points<=-THRESHOLD: return Status.RIVAL
	return Status.ACQUAINTANCE

func record_encounter(pair: String, day: int, points: int):
	if not records.has(pair) and records.size()>=LIMIT: return
	var entry: Dictionary = records.get(pair,{"points":0,"days":0,"last":0,"repair":0})
	if int(entry.last)>=day: return
	if day-int(entry.last)>FORGET_AFTER:
		entry.points = 0
		entry.days = 0
	entry.last = day
	entry.days = mini(int(entry.days)+1,POINT_CAP)
	entry.points = clampi(int(entry.points)+points,-POINT_CAP,POINT_CAP)
	records[pair] = entry

func record_repair(pair: String, day: int):
	if not records.has(pair): record_encounter(pair,day,0)
	if not records.has(pair): return
	var entry: Dictionary = records[pair]
	if int(entry.repair)>=day: return
	entry.repair = day
	entry.points = clampi(int(entry.points)+3,-POINT_CAP,POINT_CAP)

func age(day: int):
	for pair in records.keys():
		if day-int(records[pair].last)>FORGET_AFTER+7: records.erase(pair)

func snapshot() -> Dictionary:
	return records.duplicate(true)

func restore(saved: Dictionary):
	records = saved.duplicate(true)

func valid_snapshot(data: Variant, day: int, pair_valid: Callable) -> bool:
	if not data is Dictionary or data.size()>LIMIT: return false
	for pair in data:
		if not pair_valid.call(pair) or not data[pair] is Dictionary: return false
		var entry: Dictionary = data[pair]
		if not bounded(entry.get("points"),-POINT_CAP,POINT_CAP) 			or not bounded(entry.get("days"),1,POINT_CAP) 			or not bounded(entry.get("last"),1,day) 			or not bounded(entry.get("repair"),0,day):
			return false
	return true

func bounded(value: Variant, low: int, high: int) -> bool:
	return value is int and value>=low and value<=high
