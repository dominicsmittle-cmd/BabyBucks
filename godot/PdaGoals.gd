extends RefCounted

const Hall := preload("res://HistoryHall.gd")
const Cases := preload("res://FieldCaseCatalog.gd")
const NONE := -1
const GRAYWATER := 4
const LOST_FOUND := 5
const TOWN_START := 6
const FIRST_TOWN_CASE := 4
const RANGER := TOWN_START+6
const FERRY := RANGER+1
const RELAY := FERRY+1
const DOG_CASE := RELAY+1
const TOM_SHIFT := DOG_CASE+1
const BORROWED_FACE := TOM_SHIFT+1
const PHOTO_HUNT := BORROWED_FACE+1
const NEIGHBOR_FAVOR := PHOTO_HUNT+1
const LEGEND_START := NEIGHBOR_FAVOR+1
const TownLegacy := preload("res://TownLegacy.gd")
# Append the ship leads after the two original legends to preserve saved quest IDs.
const NEW_PART_START := LEGEND_START+2
const ACTIVITY_NAMES := ["The Dog That Came Home Twice","One Shift at Tom’s","Borrowed Face","Town Scavenger Hunt"]
var world: Node3D
var objective := NONE
var tracked_target := Vector3.INF
var discovered := 0
var sewer_log_read := false

func setup(game: Node3D):
	world = game

func current_objective() -> int:
	if known(objective) and not finished(objective): return objective
	if world.neith.job>=0: return LOST_FOUND
	for id in range(quest_count()):
		if known(id) and not finished(id): return id
	return NONE

func quest_count() -> int:
	return pod_link_quest()+1

func pod_link_quest() -> int:
	return NEW_PART_START+world.adventure.PARTS.size()-FIRST_TOWN_CASE

func part_quest(part: int) -> int:
	return part if part<FIRST_TOWN_CASE else NEW_PART_START+part-FIRST_TOWN_CASE

func ship_part(id: int) -> int:
	if id in range(FIRST_TOWN_CASE): return id
	if id>=NEW_PART_START and id<pod_link_quest(): return id-NEW_PART_START+FIRST_TOWN_CASE
	return -1

func discover(id: int, follow_when_idle: bool = false) -> bool:
	if id==0 or id not in range(quest_count()): return false
	var tracking: bool = is_active_quest(objective) or (objective==NONE and world.adventure.casebook.waypoint_target.is_finite())
	discovered |= 1<<id
	if not follow_when_idle or tracking or not is_active_quest(id): return false
	objective = id
	return true

func is_active_quest(id: int) -> bool:
	return known(id) and not finished(id)

func active_quests() -> Array[int]:
	var ids: Array[int] = []
	for id in range(quest_count()):
		if is_active_quest(id): ids.append(id)
	return ids

func known(id: int) -> bool:
	if id==0 or id not in range(quest_count()): return false
	if id==pod_link_quest(): return world.pod_link.known()
	var story = world.adventure
	var part := ship_part(id)
	if part>=0:
		if bool(discovered&(1<<id)) or bool(story.recovered&story.bit(part)): return true
		return story.casebook.state(part).evidence!=0 if part<FIRST_TOWN_CASE else story.has_ship_clue(part)
	if id==NEIGHBOR_FAVOR: return world.resident_life.active_favor()
	if id>=LEGEND_START: return world.town_legacy.state.legend_steps[id-LEGEND_START]>0
	if id>=DOG_CASE: return world.town_activities.quest_known(id)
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
	return bool(discovered&(1<<id)) or story.casebook.state(id-TOWN_START+FIRST_TOWN_CASE).evidence!=0

func quest_name(id: int) -> String:
	if id==pod_link_quest(): return world.pod_link.TITLE
	var part := ship_part(id)
	if part>=0: return world.adventure.PARTS[part]
	if id==NEIGHBOR_FAVOR: return world.resident_life.favor_title()
	if id>=LEGEND_START: return TownLegacy.LEGENDS[id-LEGEND_START].name
	if id>=DOG_CASE: return ACTIVITY_NAMES[id-DOG_CASE]
	match id:
		GRAYWATER: return "Operation Graywater"
		LOST_FOUND: return world.neith.JOBS[world.neith.job].name if world.neith.job>=0 else "Lost & Found"
		RANGER: return "The Empty Lookout"
		FERRY: return "The Last Ferry"
		RELAY: return "Relay Nine"
	return Cases.CASES[id-TOWN_START+FIRST_TOWN_CASE].title

func archive_location(id: int) -> Vector3:
	if id==pod_link_quest(): return world.escape_pod.hole()
	var story = world.adventure
	var part := ship_part(id)
	if part>=FIRST_TOWN_CASE: return story.recovery_map_target(part)
	if id==NEIGHBOR_FAVOR: return world.resident_life.favor_location()
	if id>=LEGEND_START: return TownLegacy.COMMUNITY_DESK+Vector3(id-LEGEND_START,0,0)
	if id>=DOG_CASE: return world.town_activities.quest_start(id)
	match id:
		GRAYWATER: return world.Area51.FOG_REPORT
		LOST_FOUND: return world.escape_pod.hole()
		RANGER: return story.sites[story.Site.RANGER_STATION].global_position
		FERRY: return story.sites[story.Site.GRAVE_LEDGER].global_position
		RELAY: return story.sites[story.Site.RUINS_PUMP].global_position
	var index := id if id<FIRST_TOWN_CASE else id-TOWN_START+FIRST_TOWN_CASE
	return story.sites[story.casebook.station_index(index,0)].global_position

func finished(next: int) -> bool:
	if next==pod_link_quest(): return world.pod_link.linked()
	var part := ship_part(next)
	if part>=0: return bool(world.adventure.installed&world.adventure.bit(part))
	if next==NEIGHBOR_FAVOR: return not world.resident_life.active_favor()
	if next>=LEGEND_START: return world.town_legacy.legend_finished(next-LEGEND_START)
	if next>=DOG_CASE: return world.town_activities.quest_finished(next)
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
	if not known(next): return {"label":"Explore town for leads."}
	if next==pod_link_quest(): return world.pod_link.details()
	var index := ship_part(next)
	if index>=0:
		var part: String = story.PARTS[index]
		if story.installed&story.bit(index): return {"label":part+" installed"}
		if story.recovered&story.bit(index):
			return {"label":"Install the "+part.to_lower(),
				"bring":"Fit the part at the ship repair console.","at":world.escape_pod.hole()}
		if index<FIRST_TOWN_CASE:
			var site: int = story.casebook.next_station(index)
			if site>=0: return station_details(site)
		return story.recovery_step(index)
	if next==NEIGHBOR_FAVOR: return world.resident_life.favor_details()
	if next>=LEGEND_START: return world.town_legacy.legend_step(next-LEGEND_START)
	if next>=DOG_CASE: return world.town_activities.quest_step(next)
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
		var case_index := next-TOWN_START+FIRST_TOWN_CASE
		var site: int = story.casebook.next_station(case_index)
		if site>=0: return station_details(site)
		return {"label":Cases.CASES[case_index].title+" complete"}
	if world.neith.job<0:
		return {"label":"Check for new jobs","bring":"Use the Lost & Found at your pod.","at":world.escape_pod.hole()}
	if world.neith.finished():
		var delivery: bool = world.neith.job==world.neith.DELIVERY
		return {"label":"Deliver the sealed parcel" if delivery else "Pick up your reward",
			"bring":"Take the rear hatch in History Hall to reach Iven." if delivery else "Use the Lost & Found at your pod.",
			"at":Hall.DOOR if delivery else world.escape_pod.hole()}
	var active: Dictionary = world.neith.JOBS[world.neith.job]
	var stop: Array = active.steps[world.neith.step]
	return {"label":str(stop[1]),"bring":str(stop[2]),"at":world.neith.target()}

func station_details(site: int) -> Dictionary:
	var story = world.adventure
	return {"label":story.casebook.station_instruction(site),"bring":story.casebook.station_destination(site),
		"at":story.sites[site].global_position,"site":site}

func show_details(next: int):
	var part := ship_part(next)
	if next==pod_link_quest():
		world.pod_link.show_log()
	elif part>=0:
		world.adventure.show_lead(part)
	elif next>=LEGEND_START:
		world.town_legacy.show_legend(next-LEGEND_START,false)
	elif next==PHOTO_HUNT:
		world.town_activities.show_hunt()
	elif next>=DOG_CASE:
		var step := objective_details(next)
		var words := str(step.label)
		if next==NEIGHBOR_FAVOR and step.has("bring"): words += "\n"+str(step.bring)
		world.technology.open_panel(quest_name(next),"Town activity",words)
		if next==NEIGHBOR_FAVOR and world.resident_life.active_favor():
			world.technology.add_choice("Leave this favor",world.resident_life.drop_favor)
		world.technology.add_choice("Close",world.technology.close_panel)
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

func track_quest(next: int) -> bool:
	if not is_active_quest(next): return false
	objective = next
	update_tracked_route(true)
	return true

func update_tracked_route(force: bool = false):
	if objective==NONE: return
	var cases = world.adventure.casebook
	var owns_waypoint: bool = tracked_target.is_finite() and cases.waypoint_target==tracked_target
	if not is_active_quest(objective):
		objective = NONE
		tracked_target = Vector3.INF
		if owns_waypoint: cases.clear_waypoint()
		return
	var details := objective_details(objective)
	var target: Vector3 = details.get("at",Vector3.INF)
	var changed := target!=tracked_target
	tracked_target = target
	if not force and (not changed or (not owns_waypoint and cases.waypoint_target.is_finite())): return
	if details.has("at"):
		var site: int = details.get("site",-1)
		var caption: String = cases.station_name(site) if site>=0 else details.label
		cases.set_waypoint(target,caption,site)
	else:
		cases.clear_waypoint()

func follow_quest(next: int):
	if track_quest(next): world.technology.show_pda_home()

func map_objective(next: int):
	if not is_active_quest(next): return
	var details := objective_details(next)
	if not details.has("at"): return
	world.adventure.focus_map(details.at)
	if world.wall_map_open: track_quest(next)

func snapshot() -> Dictionary:
	return {"objective":objective,"discovered":discovered,"sewer_log_read":sewer_log_read,"encounters":true}

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	var pin: Variant = data.get("objective",NONE)
	var seen: Variant = data.get("discovered",0)
	return pin is int and pin in range(NONE,quest_count()) \
		and seen is int and seen>=0 and seen<(1<<quest_count()) and data.get("sewer_log_read",false) is bool \
		and data.get("encounters",false) is bool

func restore(data: Dictionary, legacy_legend_ids: bool = false):
	objective = data.get("objective",NONE)
	if objective==0: objective = NONE
	tracked_target = Vector3.INF
	discovered = int(data.get("discovered",0))&~1
	if legacy_legend_ids:
		# The standalone seasons build assigned the first legend the resident favor ID.
		if objective>=NEIGHBOR_FAVOR: objective += 1
		var previous_legend_mask := ((1<<TownLegacy.LEGENDS.size())-1)<<NEIGHBOR_FAVOR
		discovered = (discovered&~previous_legend_mask) | ((discovered&previous_legend_mask)<<1)
	if not data.get("encounters",false):
		var story = world.adventure
		for id in range(FIRST_TOWN_CASE):
			if story.has_ship_clue(id): discover(id)
	sewer_log_read = data.get("sewer_log_read",false)
