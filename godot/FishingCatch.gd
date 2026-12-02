extends RefCounted

const BOOT := 0
const CAN := 1
const FIRST_FISH := 2
const TIRE := 7
const SPECIES := ["Bluegill", "Trout", "Bass", "Perch", "Pike", "Catfish"]
const LEGACY_SPECIES_COUNT := 3
const RIVER_DOCKS := 4
const BOG_FIRST_DOCK := 6
const LAKE_SPECIES := [0,3,4]
const BOG_SPECIES := [5,5,5,5,0,2]
const BOG_SCALE_RATES := [35,185,70,235,115]
const SIZE_NAMES := ["Tiny", "Small", "Medium", "Large", "Trophy"]
const GRAM_RANGES := [
	Vector2i(60,170),Vector2i(180,400),Vector2i(410,850),
	Vector2i(860,1800),Vector2i(1810,3800),
]
const DOCK_ODDS := [
	[13,16,31,22,12,5,1],
	[19,17,32,20,8,3,1],
	[5,9,26,27,20,10,3],
	[8,14,24,24,18,9,3],
	[8,13,29,24,17,7,2],
	[5,9,22,24,21,14,5],
	[4,6,13,20,20,16,4,17],
	[3,4,12,19,21,18,6,17],
]
const SPECIES_STRIDE := 10000

static func daily_odds(day: int, dock: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = day*74197+dock*110123
	var weights: Array = DOCK_ODDS[dock].duplicate()
	# Move a few percentage points between outcomes while keeping the total at 100.
	for i in range(9):
		var from := rng.randi_range(0,weights.size()-1)
		var to := (from+rng.randi_range(1,weights.size()-1))%weights.size()
		var amount := mini(rng.randi_range(1,3),weights[from]-1)
		weights[from] -= amount
		weights[to] += amount
	return weights

static func outcome_at(weights: Array, roll: int) -> int:
	for i in range(weights.size()):
		if roll<weights[i]: return i
		roll -= weights[i]
	return weights.size()-1

static func fish_only_outcome(weights: Array, roll: int) -> int:
	return FIRST_FISH+outcome_at(weights.slice(FIRST_FISH,TIRE),roll % fish_weight(weights))

static func fish_weight(weights: Array) -> int:
	var weight := 0
	for i in range(FIRST_FISH,TIRE): weight += int(weights[i])
	return weight

static func peanut_melts(roll: int) -> bool:
	return roll<10

static func bog_scale_rate(day: int) -> int:
	return BOG_SCALE_RATES[posmod(day-1,BOG_SCALE_RATES.size())]

static func new_fish(outcome: int, dock: int = 0) -> int:
	var grams: Vector2i = GRAM_RANGES[outcome-FIRST_FISH]
	var species := randi_range(0,LEGACY_SPECIES_COUNT-1)
	if dock>=BOG_FIRST_DOCK:
		species = BOG_SPECIES.pick_random()
	elif dock>=RIVER_DOCKS:
		species = LAKE_SPECIES.pick_random()
	return species*SPECIES_STRIDE+randi_range(grams.x/10,grams.y/10)*10

static func from_legacy(species: int) -> int:
	# These representative weights keep the old $1.00, $2.00 and $3.50 offers.
	return species*SPECIES_STRIDE+[395,920,1710][species]

static func species_of(fish: int) -> int:
	return fish/SPECIES_STRIDE

static func weight_of(fish: int) -> int:
	return fish%SPECIES_STRIDE

static func size_of(fish: int) -> String:
	var grams := weight_of(fish)
	for i in range(GRAM_RANGES.size()):
		if grams<=GRAM_RANGES[i].y: return SIZE_NAMES[i]
	return SIZE_NAMES.back()

static func value_cents(fish: int) -> int:
	return 25+roundi(weight_of(fish)*.19)

static func valid_fish(fish: int) -> bool:
	return fish>=0 and species_of(fish)<SPECIES.size() and weight_of(fish)>=GRAM_RANGES[0].x and weight_of(fish)<=GRAM_RANGES[-1].y
