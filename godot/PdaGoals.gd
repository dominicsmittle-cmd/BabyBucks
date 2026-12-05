extends RefCounted

const Pod := preload("res://EscapePod.gd")
const Market := preload("res://NeithMarket.gd")
const Cases := preload("res://FieldCaseCatalog.gd")
const NONE := -1
const GRAYWATER := 4
const LOST_FOUND := 5
const TOWN_START := 6
const FIRST_TOWN_CASE := 4
const FISHING := 0
const SHED := 1
const RESERVE := 2
const SAVINGS := ["Fishing rod and bait","Salvaged shed","$25 cash reserve"]

var world: Node3D
var objective := NONE
var savings := NONE

func setup(game: Node3D):
	world = game

func current_objective() -> int:
	if objective!=NONE and not finished(objective): return objective
	var story = world.adventure
	if world.neith.job>=0: return LOST_FOUND
	if world.area51.fog_known and not world.bog_town.hollis_heard: return GRAYWATER
	for part in range(story.PARTS.size()):
		if not story.installed&story.bit(part): return part
	return NONE

func finished(next: int) -> bool:
	if next in range(FIRST_TOWN_CASE): return bool(world.adventure.installed&world.adventure.bit(next))
	if next==GRAYWATER: return world.bog_town.hollis_heard
	if next==LOST_FOUND: return world.neith.job<0
	return next>=TOWN_START and world.adventure.casebook.done(next-TOWN_START+FIRST_TOWN_CASE)

func case_objective(case_index: int) -> int:
	if case_index<FIRST_TOWN_CASE: return case_index
	if case_index==world.adventure.casebook.graywater_case: return GRAYWATER
	return TOWN_START+case_index-FIRST_TOWN_CASE

func objective_details(next: int) -> Dictionary:
	var story = world.adventure
	if next==NONE: return {"label":"All ship parts installed","bring":"Pick a quest or visit the pod to launch."}
	if next in range(story.PARTS.size()):
		var part: String = story.PARTS[next]
		if story.installed&story.bit(next): return {"label":part+" installed"}
		if story.recovered&story.bit(next):
			var bring := "Take the regulator out of the lockbox." if next==0 and story.quarry.regulator_stowed else "Install the part at the pod workstation."
			return {"label":"Install the "+part.to_lower(),"bring":bring,"at":Pod.HOLE}
		var site: int = story.casebook.next_station(next)
		if site>=0: return station_details(site)
		return story.recovery_step(next)
	if next==GRAYWATER:
		if not world.area51.fog_known: return {"label":"Operation Graywater"}
		var site: int = story.casebook.next_station(story.casebook.graywater_case)
		if site>=0: return station_details(site)
		if world.bog_town.hollis_heard: return {"label":"Hollis’s story saved"}
		if not world.bog_town.porch_open(): return {"label":"Visit Hollis tomorrow","bring":"Go to the house by the sewer in the morning."}
		return {"label":"Talk to Hollis","bring":"Visit the porch in Eastbank during the day.","at":world.bog_town.PORCH}
	if next>=TOWN_START:
		var index := next-TOWN_START+FIRST_TOWN_CASE
		var site: int = story.casebook.next_station(index)
		if site>=0: return station_details(site)
		return {"label":Cases.CASES[index].title+" complete"}
	if world.neith.job<0:
		return {"label":"Check for new jobs","bring":"Use the Lost & Found at your pod.","at":Pod.HOLE}
	if world.neith.finished():
		var delivery: bool = world.neith.job==world.neith.DELIVERY
		return {"label":"Deliver the sealed parcel" if delivery else "Pick up your reward",
			"bring":"Talk to Iven in the Undermarket." if delivery else "Use the Lost & Found at your pod.",
			"at":Market.HATCH if delivery else Pod.HOLE}
	var active: Dictionary = world.neith.JOBS[world.neith.job]
	var stop: Array = active.steps[world.neith.step]
	return {"label":str(stop[1]),"bring":str(stop[2]),"at":world.neith.target()}

func station_details(site: int) -> Dictionary:
	var story = world.adventure
	return {"label":story.casebook.station_instruction(site),"bring":story.casebook.station_destination(site),
		"at":story.sites[site].global_position,"site":site}

func summary(details: Dictionary) -> String:
	var lines := PackedStringArray()
	if details.has("bring"): lines.append(details.bring)
	if savings!=NONE: lines.append(savings_summary())
	return "\n".join(lines)

func savings_summary() -> String:
	var cash: int = world.cash_cents()
	match savings:
		FISHING:
			if world.fishing_pole and world.fishing_bait>0: return "Fishing gear is ready."
			var needed: float = (0.0 if world.fishing_pole else world.ROD_PRICE)+(0.0 if world.fishing_bait>0 else world.BAIT_PRICE)
			return "Fishing gear • $%.2f of $%.2f" % [cash/100.0,needed]
		SHED:
			if world.lot.level>0: return "Shed built."
			return "Shed • $%.2f of $7 and %d of 3 cardboard" % [cash/100.0,world.collected_litter[2]]
		RESERVE:
			return "Save $25 • $%.2f so far" % (cash/100.0)
	return ""

func show_savings():
	var ui = world.technology
	ui.open_panel("Savings","Pick something to save for","")
	for index in range(SAVINGS.size()):
		ui.add_choice(SAVINGS[index]+(" ✓" if index==savings else ""),set_savings.bind(index))
	var footer = ui.add_row()
	if savings!=NONE: ui.add_choice("Clear goal",set_savings.bind(NONE),false,footer)
	ui.add_choice("Back to PDA",ui.show_pda_home,false,footer)

func show_details(next: int):
	if next in range(FIRST_TOWN_CASE):
		world.adventure.show_lead(next)
	elif next==GRAYWATER:
		world.area51.read_fog_account()
	elif next==LOST_FOUND:
		if world.neith.job>=0: world.neith.show_job(world.neith.job)
		else: world.neith.show_board()
	elif next>=TOWN_START:
		world.adventure.casebook.show_file(next-TOWN_START+FIRST_TOWN_CASE)

func follow_quest(next: int):
	objective = next
	world.technology.show_pda_home()

func set_savings(next: int):
	savings = next
	world.technology.show_pda_home()

func map_objective(next: int):
	var details := objective_details(next)
	if details.has("at"):
		world.adventure.casebook.pin_location(details.at,details.label,details.get("site",-1))
		if world.wall_map_open: objective = next

func snapshot() -> Dictionary:
	return {"objective":objective,"savings":savings}

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	var pin: Variant = data.get("objective",NONE)
	var goal: Variant = data.get("savings",NONE)
	return pin is int and pin in range(NONE,TOWN_START+Cases.CASES.size()-FIRST_TOWN_CASE-1) \
		and goal is int and goal in range(NONE,SAVINGS.size())

func restore(data: Dictionary):
	objective = data.get("objective",NONE)
	savings = data.get("savings",NONE)
