extends RefCounted

const Pod := preload("res://EscapePod.gd")
const Market := preload("res://NeithMarket.gd")
const NONE := -1
const GRAYWATER := 4
const LOST_FOUND := 5
const FISHING := 0
const SHED := 1
const RESERVE := 2
const SAVINGS := ["Fishing rod and bait","Salvaged shed","$25 cash reserve"]

var world: Node3D
var objective := NONE
var savings := NONE

func setup(game: Node3D):
	world = game

func objective_details() -> Dictionary:
	var story = world.adventure
	if objective==NONE: return {"label":"Choose an objective"}
	if objective in range(story.PARTS.size()):
		var part: String = story.PARTS[objective]
		if story.installed&story.bit(objective): return {"label":part+" installed"}
		if story.recovered&story.bit(objective):
			var bring := "Take the regulator from the pod lockbox." if objective==0 and story.quarry.regulator_stowed else "Bring the recovered part."
			return {"label":part+" • Pod workstation","bring":bring,"at":Pod.HOLE}
		var site: int = story.casebook.next_station(objective)
		if site>=0: return station_details(site,"Bring the PDA.")
		return {"label":part+" • "+story.REGIONS[objective],"bring":"Bring the clues you collected.","at":story.recovery_map_target(objective)}
	if objective==GRAYWATER:
		if not world.area51.fog_known: return {"label":"Operation Graywater"}
		var site: int = story.casebook.next_station(story.casebook.graywater_case)
		if site>=0: return station_details(site,"Bring the PDA.")
		if world.bog_town.hollis_heard: return {"label":"Hollis’s account saved"}
		return {"label":"Hollis’s porch • Eastbank","bring":"Visit in daylight after the fog clears.","at":world.bog_town.PORCH}
	if world.neith.job<0:
		return {"label":"Lost & Found • Pod workstation","bring":"Check the relay for assignments.","at":Pod.HOLE}
	if world.neith.finished():
		var delivery: bool = world.neith.job==world.neith.DELIVERY
		return {"label":"Iven’s relay • Undermarket" if delivery else "Lost & Found • Pod workstation",
			"bring":"Bring the sealed parcel." if delivery else "Collect your Pyrite Shards.","at":Market.HATCH if delivery else Pod.HOLE}
	var active: Dictionary = world.neith.JOBS[world.neith.job]
	var stop: Array = active.steps[world.neith.step]
	return {"label":"%s • %s" % [stop[1],stop[2]],"bring":"Bring the PDA.","at":world.neith.target()}

func station_details(site: int, bring: String) -> Dictionary:
	var story = world.adventure
	var route: String = "%s • %s" % [story.site_name(site),story.casebook.station_destination(site)]
	return {"label":route,"bring":bring,"at":story.sites[site].global_position}

func summary(details: Dictionary) -> String:
	var line: String = details.label
	if details.has("bring"): line += "\n"+str(details.bring)
	return line+"\n"+savings_summary()

func savings_summary() -> String:
	if savings==NONE: return "Choose a savings goal"
	var cash: int = world.cash_cents()
	match savings:
		FISHING:
			if world.fishing_pole and world.fishing_bait>0: return "Fishing rod and bait • Ready"
			var needed: float = (0.0 if world.fishing_pole else world.ROD_PRICE)+(0.0 if world.fishing_bait>0 else world.BAIT_PRICE)
			return "Tackle shop • $%.2f / $%.2f for fishing gear" % [cash/100.0,needed]
		SHED:
			if world.lot.level>0: return "Salvaged shed • Built"
			return "Home computer • $%.2f / $7 and %d / 3 cardboard for the shed" % [cash/100.0,world.collected_litter[2]]
		RESERVE:
			return "Cash reserve • $%.2f / $25" % (cash/100.0)
	return ""

func show_objectives():
	var ui = world.technology
	ui.open_panel("Pin one objective","PDA","")
	for part in range(world.adventure.PARTS.size()):
		var name: String = world.adventure.PARTS[part]
		ui.add_choice(name+(" ✓" if objective==part else ""),set_objective.bind(part))
	if world.area51.fog_known: ui.add_choice("Operation Graywater",set_objective.bind(GRAYWATER))
	if world.neith.connected: ui.add_choice("Alien Lost & Found",set_objective.bind(LOST_FOUND))
	if objective!=NONE: ui.add_choice("Clear objective",set_objective.bind(NONE))
	ui.use_action_scroll()

func show_savings():
	var ui = world.technology
	ui.open_panel("Track one savings goal","PDA","")
	for index in range(SAVINGS.size()):
		ui.add_choice(SAVINGS[index]+(" ✓" if index==savings else ""),set_savings.bind(index))
	if savings!=NONE: ui.add_choice("Clear savings goal",set_savings.bind(NONE))
	ui.add_choice("Back to PDA",ui.show_pda_home)

func set_objective(next: int):
	objective = next
	world.technology.show_pda_home()

func set_savings(next: int):
	savings = next
	world.technology.show_pda_home()

func map_objective():
	var details := objective_details()
	if details.has("at"): world.adventure.casebook.pin_location(details.at,details.label)

func snapshot() -> Dictionary:
	return {"objective":objective,"savings":savings}

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	var pin: Variant = data.get("objective",NONE)
	var goal: Variant = data.get("savings",NONE)
	return pin is int and pin in range(NONE,LOST_FOUND+1) and goal is int and goal in range(NONE,SAVINGS.size())

func restore(data: Dictionary):
	objective = data.get("objective",NONE)
	savings = data.get("savings",NONE)
