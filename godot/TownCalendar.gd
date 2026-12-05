extends RefCounted

const DAYS_PER_MONTH := 14
const MONTHS_PER_YEAR := 8
const MONTHS_PER_SEASON := 2
const SEASONS := ["Spring","Summer","Autumn","Winter"]
const SKY := [Color("#bad8d8"),Color("#c1d9d4"),Color("#ddc6ac"),Color("#c6d7e5")]
const RAIN_CHANCE := [.36,.16,.29,.27]

static func month(day: int) -> int:
	return (day-1)/DAYS_PER_MONTH

static func day_of_month(day: int) -> int:
	return (day-1)%DAYS_PER_MONTH+1

static func year(day: int) -> int:
	return month(day)/MONTHS_PER_YEAR+1

static func season(day: int) -> int:
	return (month(day)%MONTHS_PER_YEAR)/MONTHS_PER_SEASON

static func derby_open(day: int) -> bool:
	return day_of_month(day)>=DAYS_PER_MONTH-2

static func days_to_derby(day: int) -> int:
	return maxi(0,DAYS_PER_MONTH-2-day_of_month(day))

static func championship(month_index: int) -> bool:
	return month_index%MONTHS_PER_YEAR==MONTHS_PER_YEAR-1

static func adjust_fishing(weights: Array, day: int, lake_improved: bool):
	# Shift a few outcomes while preserving the daily total and keeping every size possible.
	match season(day):
		0: shift_weight(weights,1,3,3)
		1: shift_weight(weights,2,4,4)
		2: shift_weight(weights,3,5,3)
		3: shift_weight(weights,4,2,3)
	if lake_improved: shift_weight(weights,0,6,2)

static func shift_weight(weights: Array, from: int, to: int, amount: int):
	var moved := mini(amount,int(weights[from])-1)
	weights[from] -= moved
	weights[to] += moved
