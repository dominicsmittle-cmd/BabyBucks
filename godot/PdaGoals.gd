extends RefCounted

const Pod := preload("res://EscapePod.gd")
const Hall := preload("res://HistoryHall.gd")
const Catalog := preload("res://HouseCatalog.gd")
const Cases := preload("res://FieldCaseCatalog.gd")
const NONE := -1
const GRAYWATER := 4
const LOST_FOUND := 5
const TOWN_START := 6
const FIRST_TOWN_CASE := 4
const RANGER := TOWN_START+6
const FERRY := RANGER+1
const RELAY := FERRY+1
const FISHING := 0
const TENT_GEAR := 1
const RESERVE := 2
const SAVINGS := ["Fishing rod and bait","Tackle tin for the tent","$25 cash reserve"]

var world: Node3D
var objective := NONE
var savings := NONE
var discovered := 0
var sewer_log_read := false

func setup(game: Node3D):
	world = game

func current_objective() -> int:
	if known(objective) and not finished(objective): return objective
	var story = world.adventure
	if world.neith.job>=0: return LOST_FOUND
	for id in range(quest_count()):
		if known(id) and not finished(id): return id
	return NONE

func quest_count() -> int:
	return RELAY+1

func discover(id: int, follow: bool = false):
	if id not in range(quest_count()): return
	discovered |= 1<<id
	if follow: objective = id

func known(id: int) -> bool:
	if id not in range(quest_count()): return false
	var story = world.adventure
	match id:
		GRAYWATER:
			return world.area51.fog_known or story.casebook.state(story.casebook.graywater_case).evidence!=0
		LOST_FOUND:
			return world.neith.job>=0
		RANGER:
			return bool(discovered&(1<<id)) or story.ranger_done or story.saw(story.Site.RANGER_STATION) or story.saw(story.Site.RANGER_POST)
		FERRY:
			return bool(discovered&(1<<id)) or story.ferry_ending!=0 or story.saw(story.Site.GRAVE_LEDGER) or story.saw(story.Site.GRAVE_STONE)
		RELAY:
			return story.signals.message_read or story.signals.answer_found
	if id<FIRST_TOWN_CASE:
		return bool(discovered&(1<<id)) or bool(story.recovered&story.bit(id)) \
			or story.casebook.state(id).evidence!=0 or story.has_ship_clue(id)
	return bool(discovered&(1<<id)) or story.casebook.state(id-TOWN_START+FIRST_TOWN_CASE).evidence!=0

func quest_name(id: int) -> String:
	match id:
		GRAYWATER: return "Operation Graywater"
		LOST_FOUND: return world.neith.JOBS[world.neith.job].name if world.neith.job>=0 else "Lost & Found"
		RANGER: return "The Empty Lookout"
		FERRY: return "The Last Ferry"
		RELAY: return "Relay Nine"
	if id<FIRST_TOWN_CASE: return world.adventure.PARTS[id]
	return Cases.CASES[id-TOWN_START+FIRST_TOWN_CASE].title

func archive_location(id: int) -> Vector3:
	var story = world.adventure
	match id:
		GRAYWATER: return world.Area51.FOG_REPORT
		LOST_FOUND: return Pod.HOLE
		RANGER: return story.sites[story.Site.RANGER_STATION].global_position
		FERRY: return story.sites[story.Site.GRAVE_LEDGER].global_position
		RELAY: return story.sites[story.Site.RUINS_PUMP].global_position
	var index := id if id<FIRST_TOWN_CASE else id-TOWN_START+FIRST_TOWN_CASE
	return story.sites[story.casebook.station_index(index,0)].global_position

func finished(next: int) -> bool:
	if next in range(FIRST_TOWN_CASE): return bool(world.adventure.installed&world.adventure.bit(next))
	if next==GRAYWATER: return world.bog_town.hollis_heard
	if next==LOST_FOUND: return world.neith.job<0
	if next==RANGER: return world.adventure.ranger_done
	if next==FERRY: return world.adventure.ferry_ending!=0
	if next==RELAY: return world.adventure.signals.answer_found
	return next>=TOWN_START and world.adventure.casebook.done(next-TOWN_START+FIRST_TOWN_CASE)

func case_objective(case_index: int) -> int:
	if case_index<FIRST_TOWN_CASE: return case_index
	if case_index==world.adventure.casebook.graywater_case: return GRAYWATER
	return TOWN_START+case_index-FIRST_TOWN_CASE

func objective_details(next: int) -> Dictionary:
	var story = world.adventure
	if not known(next): return {"label":"Look for a clue in town."}
	if next in range(story.PARTS.size()):
		var part: String = story.PARTS[next]
		if story.installed&story.bit(next): return {"label":part+" installed"}
		if story.recovered&story.bit(next):
			return {"label":"Install the "+part.to_lower(),
				"bring":"Fit the part at the ship repair console.","at":Pod.HOLE}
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
	if next==RANGER or next==FERRY:
		if finished(next): return {"label":"Quest complete"}
		return story.side_quest_step(next==RANGER)
	if next==RELAY:
		if finished(next): return {"label":"Elin’s story saved"}
		return {"label":"Read the surveyor’s log","bring":"Old Pump Court","at":story.sites[story.Site.RUINS_PUMP].global_position}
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
			"bring":"Take the rear hatch in History Hall to reach Iven." if delivery else "Use the Lost & Found at your pod.",
			"at":Hall.DOOR if delivery else Pod.HOLE}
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
		TENT_GEAR:
			if world.house_owned.has(Catalog.TACKLE_TIN): return "Tackle tin purchased."
			return "Tackle tin • $%.2f of $%.2f" % [cash/100.0,Catalog.PRODUCTS[Catalog.TACKLE_TIN][1]/100.0]
		RESERVE:
			return "Save $25 • $%.2f so far" % (cash/100.0)
	return ""

func show_savings():
	var ui = world.technology
	ui.open_panel("Goals","Pick something to save for",savings_summary())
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
	elif next==RANGER: world.adventure.show_ranger_lead()
	elif next==FERRY: world.adventure.show_ferry_lead()
	elif next==RELAY: world.adventure.show_relay_message()
	elif next>=TOWN_START:
		world.adventure.casebook.show_file(next-TOWN_START+FIRST_TOWN_CASE)

func follow_quest(next: int):
	if not known(next): return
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
	return {"objective":objective,"savings":savings,"discovered":discovered,"sewer_log_read":sewer_log_read}

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	var pin: Variant = data.get("objective",NONE)
	var goal: Variant = data.get("savings",NONE)
	var seen: Variant = data.get("discovered",0)
	return pin is int and pin in range(NONE,quest_count()) and goal is int and goal in range(NONE,SAVINGS.size()) \
		and seen is int and seen>=0 and seen<(1<<quest_count()) and data.get("sewer_log_read",false) is bool

func restore(data: Dictionary):
	objective = data.get("objective",NONE)
	savings = data.get("savings",NONE)
	discovered = data.get("discovered",0)
	sewer_log_read = data.get("sewer_log_read",false)
