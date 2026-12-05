extends RefCounted
## A local calendar for household activities. Existing street routes supply safe anchors.

enum Phase { AT_HOME, MORNING, LUNCH, AFTERNOON, EVENING, ASLEEP }
enum Job { GARDENER, HANDYMAN, VOLUNTEER, COURIER, SHOPPER, NEIGHBOR }
const JOBS := [
	["I’m checking the planters before the sun gets too high.","I left my garden gloves behind."],
	["There’s always something around here that needs tightening.","My little tool pouch is missing."],
	["I’m checking the neighborhood path before people come through.","I can’t find the pencil tin I brought out."],
	["I’m making a few stops before lunch.","I dropped a small pouch during my rounds."],
	["I’m checking what I need for supper.","My coin purse must have slipped out."],
	["I’m taking a walk around the block.","I left my key pouch somewhere along my walk."],
]

static func phase(time: float, start: float, end: float, shift: float) -> int:
	if time<start: return Phase.AT_HOME
	if time>=end: return Phase.ASLEEP
	if time<32.0+shift: return Phase.MORNING
	if time<48.0+shift: return Phase.LUNCH
	if time<72.0+shift: return Phase.AFTERNOON
	return Phase.EVENING

static func job_for(home: int, member: int) -> int:
	return posmod(home*3+home/3+member*5,JOBS.size())

static func rest_day(day: int, job: int) -> bool:
	return posmod(day+job%2,7) in [0,6]

static func rest_length(shift: float, phase_index: int) -> float:
	return (6.0 if phase_index==Phase.LUNCH else 3.8)+shift*.4

static func stop_time(phase_index: int, job: int, resting: bool) -> float:
	if phase_index==Phase.MORNING and job<=Job.COURIER and not resting: return 22.0
	if phase_index==Phase.LUNCH: return 15.0
	if phase_index==Phase.EVENING: return 7.0
	return 12.0
