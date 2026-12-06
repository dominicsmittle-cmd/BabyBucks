extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const Orbit := preload("res://AlienOrbit.gd")
const District := preload("res://WestDistricts.gd")
const Areas := preload("res://OuterAreas.gd")
const Cliffs := preload("res://NorthsideCliffs.gd")
const Pod := preload("res://EscapePod.gd")
const Mine := preload("res://QuarryMine.gd")
const QuarryInvestigation := preload("res://QuarryInvestigation.gd")
const RuinsInvestigation := preload("res://RuinsInvestigation.gd")
const SignalInvestigations := preload("res://SignalInvestigations.gd")
const FieldCases := preload("res://FieldCases.gd")
const EventScenes := preload("res://ShipEventScenes.gd")
const Chapters := preload("res://StoryChapters.gd")

enum Part { REGULATOR, COMPUTER, ANTENNA, RADIATOR, STABILIZER, COUPLER }
enum Ending { NONE, EARTH, HOMECOMING, BRIDGE, EXPOSE }

const ENDINGS := {
	Ending.EXPOSE: ["Expose the conspiracy","The town radio airs the Graywater file and Hollis’s account. The fog pumps are shut down and the recovered gear is on record. Tomorrow the town will have questions, and this time you can answer them."],
	Ending.EARTH: ["Stay on Earth","You power down the launch engines and leave the hatch open. Tomorrow you’ll wake up in the town you chose to call home."],
	Ending.HOMECOMING: ["Return to Neith","Relay Nine guides you home. You hand over the flight recorder, tell them who helped you, and ask for a return route. The next time the hatch opens, it’s back in your yard on Earth."],
	Ending.BRIDGE: ["Link both worlds","You send Elin’s recording to Relay Nine and keep the channel open. Your pod becomes the place where neighbors on two worlds can hear each other."],
}
enum Site {
	MINE_FEED, MINE_COOLANT, MINE_CORE,
	RUINS_PUMP, RUINS_GARDEN, RUINS_VAULT,
	CLIFF_SURVEY, CLIFF_RELAY, BOG_PILINGS,
	RANGER_STATION, RANGER_POST, RANGER_RELAY,
	GRAVE_LEDGER, GRAVE_STONE, GRAVE_RECORDER,
	MINE_SCHEDULE, MINE_HATCH, MINE_BYPASS,
	RUINS_CISTERN, RUINS_HATCH, RUINS_COMPUTER,
	BOG_LANDING, BOG_FIRST_TAG, BOG_SECOND_TAG, BOG_MAINTENANCE, CLIFF_VALLEY, CLIFF_WINCH,
	LAKE_SALVAGE, LAKE_TAG, LAKE_CRATE, FOREST_SURVEY, FOREST_MARKER, FOREST_CACHE,
}

const PARTS := ["Fuel regulator","Flight computer","High-gain antenna","Radiator","Inertial stabilizer","Power coupler"]
const REGIONS := ["Ruins Amphitheatre","Overgrown Ruins","Northside Cliffs","Eastbank Forgotten Town","Maple Lake","Pinewatch Forest"]
const HINTS := [
	"Read the shift board at the amphitheatre trailhead. Follow the path through the arches to the undercroft by day, or take the east service ladder after 9 PM.",
	"Find the carvings at the Old Pump Court and Sunken Garden, or scan for footprints at the old cistern after dark. Both paths lead beneath the watchtower.",
	"Take receiver readings at Valley View and the summit lookout to use the sheltered winch, or head straight to the exposed east-ridge relay and tune it yourself.",
	"Start at the abandoned ferry landing. Follow cargo tags on the east boardwalk, or listen for a repeating knock and follow it to a maintenance dock.",
	"Read the salvage log at the Maple Lake park office. Match its tag to the winch on the north shore before opening the recovered crate.",
	"Read the ranger’s search notes at Pinewatch. Follow the marked trail to check the beacon before opening the survey cache.",
]
const TARGETS := [Site.MINE_CORE,Site.RUINS_COMPUTER,Site.CLIFF_RELAY,Site.BOG_PILINGS,Site.LAKE_CRATE,Site.FOREST_CACHE]
const FIELD_ROUTES := {
	Part.STABILIZER: [Site.LAKE_SALVAGE,Site.LAKE_TAG,Site.LAKE_CRATE],
	Part.COUPLER: [Site.FOREST_SURVEY,Site.FOREST_MARKER,Site.FOREST_CACHE],
}
const LEAD_EVENTS := {
	Part.ANTENNA: {"time":37.5,"name":"Northside relay test","pending":"Reach Becoming Human.","beat":EventScenes.Beat.RELAY,
		"report":"The relay is back on. Kit is checking the readings near the Northside trail."},
	Part.RADIATOR: {"time":81.25,"name":"Eastbank ferry lantern lighting","pending":"Investigate the Eastbank storm-line log.","beat":EventScenes.Beat.LANTERN,
		"report":"The ferry lantern is lit. A waybill has turned up on the east boardwalk."},
	Part.COMPUTER: {"time":18.75,"name":"History Hall archive opening","pending":"Copy the Graywater experiment file from Area 51.","beat":EventScenes.Beat.ARCHIVE,
		"report":"The archive is open. Look for a new notice outside History Hall."},
	Part.STABILIZER: {"time":18.75,"name":"Maple Lake salvage lift","pending":"Recover the flight computer from the ruins.","beat":EventScenes.Beat.SALVAGE,
		"report":"The lake crew hauled up an unmarked crate. Check the salvage log at the park office."},
	Part.COUPLER: {"time":37.5,"name":"Pinewatch ridge search","pending":"Recover the stabilizer from Maple Lake.","beat":EventScenes.Beat.SEARCH,
		"report":"The ranger found a search beacon under a fallen branch. Check the log at the ranger station."},
}
const SITE_LABELS := [
	"Fuel feed valve","Coolant vent","Sealed regulator","Pump inscription","Garden inscription",
	"Watchtower vault","Survey post","Relay cabinet","Salvage rack","Ranger logbook",
	"Pinewatch marker","Forest relay","Cemetery ledger","Ferry crew memorial","Old ferry recorder",
	"Ruins shift board","Service hatch","Service controls",
	"Old cistern","Cistern hatch","Flight computer cradle",
	"Abandoned ferry landing","Cargo tag 27","Cargo tag 31","Hidden maintenance dock","Valley View receiver post","Sheltered antenna winch",
	"Lake salvage log","Salvage winch tag","Recovered crate","Ranger’s search log","Pinewatch search beacon","Survey cache",
]
const SITE_POINTS := [
	Vector3(-4.4,0,-8.15),Vector3(4.1,0,-11.8),Vector3(0,0,-15.1),
	District.RUIN_COURTS[0]+Vector3(-.8,0,.5),District.RUIN_COURTS[1]+Vector3(-.9,0,.4),
	RuinsInvestigation.FRONT,
	Cliffs.LOOKOUT+Vector3(2.3,0,4.1),SignalInvestigations.RELAY,(Vector3(212.85,0,-142.8)+WorldExpansion.EASTBANK_SHIFT),
	Areas.FOREST_DESK+Vector3(-2.1,0,1.7),(Vector3(121.3,0,88.8)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(108.7,0,104.2)+WorldExpansion.PINEWATCH_SHIFT),
	District.GRAVE_GATE+Vector3(1.4,0,-3.0),District.GRAVE_GATE+Vector3(-1.7,0,4.9),
	District.GRAVE_GATE+Vector3(3.6,0,5.9),
	District.QUARRY_GATE+Vector3(1.9,0,-2.15),District.SERVICE_HATCH,Mine.SERVICE_TERMINAL,
	RuinsInvestigation.CISTERN,RuinsInvestigation.HATCH,RuinsInvestigation.COMPUTER,
	SignalInvestigations.LANDING,SignalInvestigations.TAGS[0],SignalInvestigations.TAGS[1],SignalInvestigations.DOCK,SignalInvestigations.VALLEY,SignalInvestigations.WINCH,
	Areas.PARK_DESK+Vector3(-3.8,0,2.1),(Vector3(44.8,0,84.5)+WorldExpansion.MAPLE_SHIFT),(Vector3(31.0,0,84.8)+WorldExpansion.MAPLE_SHIFT),
	Areas.FOREST_DESK+Vector3(-6.2,0,1.7),(Vector3(129.7,0,78.8)+WorldExpansion.PINEWATCH_SHIFT),(Vector3(118.6,0,89.8)+WorldExpansion.PINEWATCH_SHIFT),
]
const ORIGINAL_PART_MASK := (1<<FieldCases.SHIP_CASES)-1
const PART_MASK := (1<<(Part.COUPLER+1))-1
const FACTORY_PARTS := 1<<Part.REGULATOR
const EVENT_MASK := PART_MASK & ~FACTORY_PARTS
const EVENTS_PER_PAGE := 3
const READ_MASK := (1<<Site.MINE_FEED)|(1<<Site.MINE_COOLANT)|(1<<Site.RUINS_PUMP)|(1<<Site.RUINS_GARDEN) \
	|(1<<Site.CLIFF_SURVEY)|(1<<Site.RANGER_STATION)|(1<<Site.RANGER_POST)|(1<<Site.GRAVE_LEDGER)|(1<<Site.GRAVE_STONE) \
	|(1<<Site.BOG_FIRST_TAG)|(1<<Site.BOG_SECOND_TAG)|(1<<Site.CLIFF_VALLEY)|(1<<Site.LAKE_SALVAGE)|(1<<Site.LAKE_TAG) \
	|(1<<Site.FOREST_SURVEY)|(1<<Site.FOREST_MARKER)
const MAX_ATTENTION := 3
const SHROUD_COST := 2
const FERRY_OUTFIT := preload("res://TownEconomy.gd").RETAIL_OUTFITS
const REACH := 2.05

var world: Node3D
var sites: Array[Node3D] = []
var labels: Array[Label3D] = []
var recovered := FACTORY_PARTS
var installed := FACTORY_PARTS
var clues := 0
var attention := 0
var orbit_complete := false
var ending := Ending.NONE
var ranger_done := false
var ferry_ending := 0
var shroud := false
var action: Button
var launch: Orbit
var lights: Array[MeshInstance3D] = []
var socket_parts: Array[Node3D] = []
var ferry_lamp: MeshInstance3D
var quarry := QuarryInvestigation.new()
var ruins := RuinsInvestigation.new()
var signals := SignalInvestigations.new()
var casebook := FieldCases.new()
var event_scenes := EventScenes.new()
var chapters := Chapters.new()

func setup(game: Node3D, root: Control):
	world = game
	chapters.world = world
	signals.setup(world)
	for i in range(SITE_POINTS.size()):
		build_site(i)
	casebook.setup(world)
	event_scenes.setup(world)
	ruins.setup()
	action = Button.new()
	root.add_child(action)
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.offset_left = -154
	action.offset_right = 154
	action.offset_top = -78
	action.offset_bottom = -24
	action.add_theme_font_size_override("font_size",17)
	action.pressed.connect(interact)
	action.hide()
	launch = Orbit.new()
	root.add_child(launch)
	launch.build()
	launch.orbit_reached.connect(complete_launch)
	launch.returned.connect(return_to_pod)
	launch.aborted.connect(return_to_pod)
	sync_parts()

func build_site(index: int):
	var marker := Node3D.new()
	marker.name = SITE_LABELS[index].replace(" ","")
	if retired_site(index):
		world.add_child(marker)
		marker.hide()
		add_marker(marker,"",0)
		return
	var underground := underground_site(index)
	var at: Vector3 = SITE_POINTS[index]
	if index==Site.RUINS_COMPUTER:
		ruins.room.add_child(marker)
	elif underground:
		world.quarry_mine.room.add_child(marker)
	else:
		world.add_child(marker)
		var clear: Vector3 = world.clear_item_position(at)
		if clear.is_finite(): at = clear
		at.y = world.ground_height(at)+(.285 if index in [Site.BOG_PILINGS,Site.BOG_FIRST_TAG,Site.BOG_SECOND_TAG,Site.BOG_MAINTENANCE] else .0)
	marker.position = at
	var metal := Color("#4b6263")
	var glow := Color("#81dcca")
	if index in [Site.LAKE_SALVAGE,Site.FOREST_SURVEY]:
		world.room_piece(marker,Vector3(0,.45,0),Vector3(.17,.9,.21),Color("#7a604c"))
		world.room_piece(marker,Vector3(0,.96,0),Vector3(.86,.61,.13),Color("#5a7367"))
		world.room_piece(marker,Vector3(0,.96,.073),Vector3(.59,.43,.028),Color("#f2daac"))
		marker.hide()
	elif index in [Site.LAKE_CRATE,Site.FOREST_CACHE]:
		world.room_piece(marker,Vector3(0,.29,0),Vector3(1.18,.55,.73),Color("#80634c"))
		for x in [-.4,.4]:
			world.room_piece(marker,Vector3(x,.55,0),Vector3(.09,.045,.76),Color("#c4aa78"))
		if index==Site.LAKE_CRATE:
			var ring := TorusMesh.new()
			ring.inner_radius = .105
			ring.outer_radius = .151
			world.mesh_at(ring,Vector3(0,.32,.38),Color("#e4b760"),marker).rotation.x = PI*.5
		else:
			world.room_piece(marker,Vector3(0,.35,.38),Vector3(.19,.12,.07),Color("#75c78b"))
		marker.hide()
	elif index==Site.MINE_HATCH:
		quarry.build_hatch(world,marker)
	elif index==Site.BOG_LANDING:
		signals.decorate_landing(marker)
	elif index==Site.BOG_MAINTENANCE:
		signals.decorate_dock(marker)
	elif index==Site.CLIFF_RELAY:
		signals.decorate_relay(marker)
	elif index==Site.CLIFF_WINCH:
		signals.decorate_winch(marker)
	elif index in [Site.BOG_FIRST_TAG,Site.BOG_SECOND_TAG]:
		world.room_piece(marker,Vector3(0,.34,0),Vector3(.14,.67,.14),Color("#795f4c"))
		world.room_piece(marker,Vector3(0,.54,.084),Vector3(.49,.28,.05),Color("#d6b883"))
	elif index==Site.RUINS_HATCH:
		ruins.decorate_hatch(marker)
	elif index==Site.RUINS_CISTERN:
		world.room_piece(marker,Vector3(0,.16,0),Vector3(1.32,.32,1.17),Color("#687565"))
		world.room_piece(marker,Vector3(0,.33,0),Vector3(.96,.036,.83),Color("#445e59"))
	elif index in [Site.RANGER_STATION,Site.GRAVE_LEDGER]:
		var actor := Node3D.new()
		marker.add_child(actor)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5733+index
		var tint := Color("#68855c") if index==Site.RANGER_STATION else Color("#786c8c")
		world.build_cozy_person(actor,tint,rng)
	elif index==Site.MINE_SCHEDULE:
		world.room_piece(marker,Vector3(0,.56,0),Vector3(.13,1.12,.17),metal)
		world.room_piece(marker,Vector3(0,1.1,0),Vector3(.93,.69,.14),Color("#896447"))
		world.room_piece(marker,Vector3(0,1.1,.079),Vector3(.67,.48,.022),Color("#e5d7ae"))
	elif index in [Site.MINE_FEED,Site.MINE_COOLANT]:
		var valve := TorusMesh.new()
		valve.inner_radius = .15
		valve.outer_radius = .22
		world.room_piece(marker,Vector3(0,.37,0),Vector3(.23,.74,.24),metal)
		world.mesh_at(valve,Vector3(0,.79,0),Color("#ac7057"),marker).rotation.x = PI/2
	elif index in [Site.RUINS_PUMP,Site.RUINS_GARDEN,Site.GRAVE_STONE]:
		world.room_piece(marker,Vector3(0,.26,0),Vector3(.59,.52,.33),Color("#928d7c"))
		for j in range(3):
			world.room_piece(marker,Vector3((j-1)*.145,.30+.045*(j%2),.17),Vector3(.095,.10,.023),metal)
		if index==Site.RUINS_PUMP:
			world.room_piece(marker,Vector3(.01,.15,.18),Vector3(.39,.085,.043),Color("#a5875e"))
		if index==Site.GRAVE_STONE:
			world.room_piece(marker,Vector3(0,.58,0),Vector3(.27,.13,.26),metal)
			ferry_lamp = world.room_piece(marker,Vector3(0,.72,0),Vector3(.18,.19,.18),Color("#efab59"))
			ferry_lamp.material_override.emission_enabled = true
			ferry_lamp.material_override.emission = Color("#efab59")
			ferry_lamp.hide()
	else:
		world.room_piece(marker,Vector3(0,.28,0),Vector3(.78,.55,.52),metal)
		world.room_piece(marker,Vector3(0,.58,-.014),Vector3(.80,.095,.55),metal.lightened(.26))
		var lamp: MeshInstance3D = world.room_piece(marker,Vector3(.17,.40,.268),Vector3(.17,.075,.025),glow)
		lamp.material_override.emission_enabled = true
		lamp.material_override.emission = glow
		lamp.material_override.emission_energy_multiplier = .46
		if index==Site.MINE_BYPASS: quarry.bypass_lamp = lamp.material_override
		if index==Site.RANGER_RELAY:
			world.room_piece(marker,Vector3(-.24,.99,-.05),Vector3(.053,.76,.05),metal)
			world.room_piece(marker,Vector3(-.24,1.27,-.05),Vector3(.61,.038,.07),glow)
		if index in [Site.LAKE_TAG,Site.FOREST_MARKER]: marker.hide()
	var height := 1.65 if index in [Site.MINE_SCHEDULE,Site.BOG_LANDING,Site.BOG_MAINTENANCE,Site.CLIFF_RELAY] else 1.02
	add_marker(marker,SITE_LABELS[index],height)

func add_marker(marker: Node3D, caption: String, height: float):
	sites.append(marker)
	var label := Label3D.new()
	marker.add_child(label)
	label.position.y = height
	label.text = caption
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 36
	label.pixel_size = .009
	label.modulate = Color("#f2e7c7")
	label.hide()
	labels.append(label)

func site_name(index: int) -> String:
	return SITE_LABELS[index] if index<SITE_LABELS.size() else casebook.station_name(index)

func attach_workbench(parent: Node3D, at: Vector3):
	var shell := Color("#324b56")
	for part in range(PARTS.size()):
		var center := at+Vector3((part%3-1.0)*.63,float(part/3)*.42,0)
		world.room_piece(parent,center,Vector3(.63,.32,.13),shell)
		world.room_piece(parent,center+Vector3(0,0,.069),Vector3(.43,.19,.045),shell.darkened(.32))
		var core: MeshInstance3D = world.room_piece(parent,center+Vector3(.23,-.092,.10),Vector3(.08,.065,.037),Color.WHITE)
		lights.append(core)
		var model := Node3D.new()
		parent.add_child(model)
		model.position = center+Vector3(0,0,.11)
		build_socket_model(model,part)
		socket_parts.append(model)
	sync_parts()

func build_socket_model(model: Node3D, part: int):
	var tint: Color = [Color("#cb9362"),Color("#81b0b9"),Color("#c3abd9"),Color("#9dbb83"),Color("#d3b46c"),Color("#88cab4")][part]
	match part:
		Part.REGULATOR:
			world.ball(Vector3.ZERO,Vector3(.30,.115,.13),tint,model)
			for x in [-.095,.095]:
				world.room_piece(model,Vector3(x,0,0),Vector3(.042,.148,.14),tint.darkened(.2))
		Part.COMPUTER:
			world.room_piece(model,Vector3.ZERO,Vector3(.23,.13,.094),tint)
			for x in [-.068,0.0,.068]:
				world.room_piece(model,Vector3(x,0,.063),Vector3(.028,.082,.025),tint.lightened(.28))
		Part.ANTENNA:
			for angle in [-.64,.64]:
				var rod: MeshInstance3D = world.room_piece(model,Vector3(angle*.084,.02,.025),Vector3(.032,.17,.045),tint)
				rod.rotation.z = angle
			world.ball(Vector3(0,-.062,.027),Vector3(.13,.044,.06),tint,model)
		Part.RADIATOR:
			for x in [-.10,-.05,0.0,.05,.10]:
				world.room_piece(model,Vector3(x,0,.026),Vector3(.026,.15,.093),tint)
		Part.STABILIZER:
			world.ball(Vector3.ZERO,Vector3(.19,.19,.13),tint,model)
			world.ball(Vector3(0,0,.063),Vector3(.091,.091,.041),tint.darkened(.36),model)
		Part.COUPLER:
			world.room_piece(model,Vector3.ZERO,Vector3(.19,.10,.10),tint)
			for x in [-.061,0,.061]:
				world.room_piece(model,Vector3(x,0,.074),Vector3(.026,.064,.065),tint.lightened(.36))

func bit(index: int) -> int:
	return 1<<index

func saw(index: int) -> bool:
	return (clues&bit(index))!=0

func seen_count(mask: int) -> int:
	var count := 0
	for i in range(SITE_LABELS.size()):
		if (mask&bit(i))!=0: count += 1
	return count

func sync_parts():
	for i in range(lights.size()):
		socket_parts[i].visible = bool(installed&bit(i))
		var tint := Color("#8ff3be") if installed&bit(i) else (Color("#ebbd78") if recovered&bit(i) else Color("#59707a"))
		var material := lights[i].material_override as StandardMaterial3D
		material.albedo_color = tint
		material.emission_enabled = bool(recovered&bit(i))
		material.emission = tint
		material.emission_energy_multiplier = .55

static func retired_site(index: int) -> bool:
	return index in [Site.MINE_FEED,Site.MINE_COOLANT,Site.MINE_CORE,Site.MINE_SCHEDULE,Site.MINE_HATCH,Site.MINE_BYPASS]

func underground_site(index: int) -> bool:
	return index<=Site.MINE_CORE or index in [Site.MINE_BYPASS,Site.RUINS_COMPUTER]

func lead_event_happened(part: int) -> bool:
	match part:
		Part.ANTENNA: return chapters.current()>=Chapters.Chapter.HUMAN
		Part.RADIATOR: return chapters.current()>=Chapters.Chapter.MYSTERY
		Part.COMPUTER: return chapters.file_copied()
		Part.STABILIZER: return chapters.file_copied() and bool(recovered&bit(Part.COMPUTER))
		Part.COUPLER: return chapters.file_copied() and bool(recovered&bit(Part.STABILIZER))
	return true

func lead_available(part: int) -> bool:
	if part==Part.REGULATOR: return false
	# Existing saves keep any lead they already found, explored, or saw announced.
	return lead_event_happened(part) or bool(event_scenes.seen&bit(part)) or bool(recovered&bit(part)) 		or world.technology.goals.known(world.technology.goals.part_quest(part)) or has_ship_clue(part) \
		or (part==Part.COMPUTER and (ruins.scan_step>=0 or ruins.routes!=0))

func town_event_notices(page: int) -> String:
	var notices: PackedStringArray = []
	for part: int in LEAD_EVENTS.keys().slice(page*EVENTS_PER_PAGE,(page+1)*EVENTS_PER_PAGE):
		var event: Dictionary = LEAD_EVENTS[part]
		var detail: String = event.report if lead_available(part) else event.pending
		notices.append("%s\n%s" % [event.name,detail])
	return "\n\n".join(notices)

func later_lead_at(index: int) -> int:
	match index:
		Site.CLIFF_SURVEY, Site.CLIFF_RELAY, Site.CLIFF_VALLEY, Site.CLIFF_WINCH: return Part.ANTENNA
		Site.BOG_LANDING, Site.BOG_FIRST_TAG, Site.BOG_SECOND_TAG, Site.BOG_PILINGS, Site.BOG_MAINTENANCE: return Part.RADIATOR
		Site.RUINS_PUMP, Site.RUINS_GARDEN, Site.RUINS_VAULT, Site.RUINS_CISTERN, Site.RUINS_HATCH, Site.RUINS_COMPUTER: return Part.COMPUTER
		Site.LAKE_SALVAGE, Site.LAKE_TAG, Site.LAKE_CRATE: return Part.STABILIZER
		Site.FOREST_SURVEY, Site.FOREST_MARKER, Site.FOREST_CACHE: return Part.COUPLER
	return -1

func site_context(index: int) -> bool:
	if retired_site(index): return false
	var part := later_lead_at(index)
	if part>=0 and not lead_available(part): return false
	if FIELD_ROUTES.has(part):
		var route: Array = FIELD_ROUTES[part]
		if index!=route[0] and not saw(route[0]): return false
	if index==Site.RUINS_COMPUTER: return world.active_business==world.RUINS_VAULT
	if underground_site(index): return world.active_business==world.QUARRY_MINE
	if index==Site.RUINS_HATCH and not ruins.hatch_available(): return false
	if index==Site.BOG_MAINTENANCE and not signals.dock_found(): return false
	if index in [Site.RANGER_POST,Site.RANGER_RELAY] and not world.technology.goals.known(world.technology.goals.RANGER): return false
	if index==Site.GRAVE_STONE and not world.technology.goals.known(world.technology.goals.FERRY): return false
	if index>=casebook.first_site and not casebook.station_unlocked(index): return false
	return not world.escape_pod.inside and not world.at_home_mode and not world.inside_mode and world.active_business<0

func can_inspect(index: int) -> bool:
	return world.technology.field_safe() and site_context(index) \
		and world.alien.position.distance_to(sites[index].global_position)<REACH

func tick(delta: float = 0.0):
	var ready: bool = not world.technology.panel.visible and not world.shop_life.panel.visible and not world.house_co_owner.panel.visible \
		and world.technology.field_safe()
	signals.relay_lamp.visible = lead_available(Part.ANTENNA)
	for part: int in FIELD_ROUTES:
		var unlocked := lead_available(part)
		for site: int in FIELD_ROUTES[part]:
			sites[site].visible = unlocked and (site==FIELD_ROUTES[part][0] or saw(FIELD_ROUTES[part][0]))
	ruins.tick(ready)
	ruins.catacombs.update_surface(delta,ready)
	if world.world_cutscenes.active():
		hide_action()
		return
	signals.tick(delta,ready)
	casebook.encounters.update_encounters(delta,ready)
	if not ready:
		hide_action()
		return
	var encounter := casebook.encounters.offered
	if encounter>=0:
		action.text = casebook.Encounters.STARTS[encounter].action
		action.show()
		return
	var index := closest_site(true)
	var ruin_action := ruins.catacombs.surface_label() if index<0 else ""
	action.visible = index>=0 or not ruin_action.is_empty()
	if not ruin_action.is_empty():
		action.text = ruin_action
		return
	if not action.visible: return
	match index:
		Site.RANGER_STATION: action.text = "Talk to the lookout ranger"
		Site.GRAVE_LEDGER: action.text = "Talk to the ferry caretaker"
		_: action.text = "Inspect "+site_name(index).to_lower()

func closest_site(update_labels: bool = false) -> int:
	var nearest := -1
	var distance := REACH*REACH
	for i in range(sites.size()):
		var gap: float = world.alien.position.distance_squared_to(sites[i].global_position) if site_context(i) else INF
		if update_labels: labels[i].hide()
		if gap<distance:
			distance = gap
			nearest = i
	return nearest

func hide_action():
	if action: action.hide()

func interact():
	if casebook.encounters.offered>=0:
		casebook.encounters.open_offer()
		return
	var index := closest_site()
	if index>=0 and not world.technology.panel.visible and not world.shop_life.panel.visible and can_inspect(index):
		show_site(index)
	elif index<0:
		ruins.catacombs.use_surface()

func reveal(index: int, text: String):
	clues |= bit(index)
	story(SITE_LABELS[index],text)

func story(title: String, text: String):
	world.technology.open_panel(title,"",text)
	world.technology.add_choice("Close",world.technology.close_panel)

func show_site(index: int):
	if index>=casebook.first_site:
		casebook.inspect(index)
		return
	var part := recovery_site_part(index)
	if part in range(FieldCases.SHIP_CASES) and (recovered&bit(part))==0 and not casebook.done(part):
		casebook.brief(part)
		return
	var notes = world.technology
	match index:
		Site.MINE_FEED:
			notes.open_panel("Fuel feed valve","Ruins undercroft","The regulator draws pressure from the old feed line."+mine_warning())
			notes.add_choice("Shut off feed" if not saw(index) else "Feed isolated",set_valve.bind(index),saw(index))
		Site.MINE_COOLANT:
			notes.open_panel("Coolant vent","Ruins undercroft","The pressure gauge shares a line with the coolant jacket."+mine_warning())
			notes.add_choice("Open vent" if not saw(index) else "Coolant vented",set_valve.bind(index),saw(index))
		Site.MINE_CORE:
			show_part(index,Part.REGULATOR,"Two valves isolate the housing. The service bypass can also depressurize it after closing.")
			if regulator_ready(): offer_part(index,Part.REGULATOR,"Slide out fuel regulator")
		Site.MINE_SCHEDULE:
			show_shift_board()
		Site.MINE_HATCH:
			show_service_hatch()
		Site.MINE_BYPASS:
			show_service_controls()
		Site.RUINS_PUMP:
			reveal(index,recorded_clue_text(index))
			if orbit_complete: notes.add_choice("Open the surveyor’s log",show_survey_log)
		Site.RUINS_GARDEN:
			reveal(index,recorded_clue_text(index))
		Site.RUINS_VAULT:
			show_watchtower()
		Site.RUINS_CISTERN:
			show_cistern()
		Site.RUINS_HATCH:
			notes.open_panel("Cistern hatch","Beneath the roots","The tracks end at a hatch opened from the inside. Its handle is still warm. Whoever used it left through the garden.")
			notes.add_choice("Climb down into the vault",enter_ruins.bind(index,true))
			notes.add_choice("Close",notes.close_panel)
		Site.RUINS_COMPUTER:
			if (recovered&bit(Part.COMPUTER))!=0:
				show_flight_recording(false)
			else:
				notes.open_panel("Flight computer cradle","Emergency power","An old flight computer is still drawing power. One transmission is queued for Pilot Seven.")
				offer_part(index,Part.COMPUTER,"Recover computer and play recording")
				notes.add_choice("Close",notes.close_panel)
		Site.CLIFF_SURVEY, Site.CLIFF_VALLEY:
			show_receiver_post(index)
		Site.CLIFF_RELAY:
			show_receiver_relay()
		Site.CLIFF_WINCH:
			show_part(index,Part.ANTENNA,"The service cable reaches the exposed relay. Bring matching readings from Valley View and the summit to tune the relay remotely and reel in the antenna.")
			if both_cliff_readings(): offer_part(index,Part.ANTENNA,"Tune relay and reel in antenna")
		Site.BOG_LANDING:
			show_ferry_landing()
		Site.BOG_FIRST_TAG:
			reveal(index,recorded_clue_text(index))
		Site.BOG_SECOND_TAG:
			reveal(index,recorded_clue_text(index))
		Site.BOG_PILINGS:
			show_part(index,Part.RADIATOR,"Salt marks outline a hidden compartment. Two cargo tags on the east boardwalk say how to open the rack.")
			if saw(Site.BOG_FIRST_TAG) and saw(Site.BOG_SECOND_TAG): offer_part(index,Part.RADIATOR,"Lift the false front")
		Site.BOG_MAINTENANCE:
			show_part(index,Part.RADIATOR,"The knock comes from a loose return valve. Beneath the workbench, a service hatch opens into the same compartment as the salvage rack.")
			offer_part(index,Part.RADIATOR,"Open the service compartment")
		Site.LAKE_SALVAGE, Site.FOREST_SURVEY:
			var lead := later_lead_at(index)
			var id: int = notes.goals.part_quest(lead)
			clues |= bit(index)
			if notes.goals.discover(id,true): notes.goals.track_quest(id)
			story(SITE_LABELS[index],recorded_clue_text(index))
		Site.LAKE_TAG, Site.FOREST_MARKER:
			reveal(index,recorded_clue_text(index))
		Site.LAKE_CRATE, Site.FOREST_CACHE:
			var route: Array = FIELD_ROUTES[part]
			show_part(index,part,"The latch marker matches the one in the log." if saw(route[1]) else
				"Check the nearby marker listed in the log before opening this.")
			if saw(route[1]):
				offer_part(index,part,"Open the crate" if part==Part.STABILIZER else "Release the coupler")
			if not recovered&bit(part): notes.add_choice("Close",notes.close_panel)
		Site.RANGER_STATION:
			talk_to_local(index,true)
		Site.RANGER_POST:
			reveal(index,recorded_clue_text(index))
		Site.RANGER_RELAY:
			notes.open_panel("The Empty Lookout","Forest relay","You took the shielding pattern from the relay." if ranger_done else "A ranger sealed the schematic in the relay. One wire was disconnected before it was shut. Choose it to open the inspection hatch.")
			if not ranger_done:
				for option in ["Red wire","Orange wire","Green wire"]:
					notes.add_choice(option,choose_riddle.bind(index,option))
		Site.GRAVE_LEDGER:
			talk_to_local(index,false)
		Site.GRAVE_STONE:
			reveal(index,recorded_clue_text(index))
			if ferry_ending==1:
				notes.add_choice("Read the captain’s recording",read_ferry_recording)
		Site.GRAVE_RECORDER:
			match ferry_ending:
				1: story("The Last Ferry","You left the lamp burning and returned the recording to the memorial. Families passing the gate can hear the captain's last crossing.")
				2: story("The Last Ferry","You saved the captain's voice in the recorder and switched off the speaker. The message stays here with the crew.")
				_:
					notes.open_panel("The Last Ferry","Cemetery recorder","The log and memorial are nearby. Together they explain whose voice is on the recording.")
					var ready := saw(Site.GRAVE_LEDGER) and saw(Site.GRAVE_STONE)
					notes.add_choice("Play it at the memorial",finish_ferry.bind(1),not ready)
					notes.add_choice("Keep the recording private",finish_ferry.bind(2),not ready)
	if index in [Site.MINE_FEED,Site.MINE_COOLANT,Site.MINE_CORE,Site.BOG_PILINGS,Site.BOG_MAINTENANCE,Site.CLIFF_WINCH,Site.RANGER_RELAY] or (index==Site.GRAVE_RECORDER and ferry_ending==0):
		notes.add_choice("Close",notes.close_panel)

func talk_to_local(index: int, ranger: bool):
	var ui = world.technology
	if saw(index):
		reveal(index,recorded_clue_text(index))
		return
	var speaker := "Lookout ranger" if ranger else "Ferry caretaker"
	var words := "Last night somebody called down from the lookout. Nobody’s been up there for days. Can you check the trail?" if ranger \
		else "The captain left one last recording. The crew never agreed who should hear it. Would you find out what he wanted?"
	ui.open_panel(speaker,"",words)
	ui.add_choice("I’ll help",start_local_story.bind(index,ranger))
	ui.add_choice("Later",ui.close_panel)

func start_local_story(index: int, ranger: bool):
	if not can_inspect(index): return
	var goals = world.technology.goals
	goals.discover(goals.RANGER if ranger else goals.FERRY,true)
	reveal(index,recorded_clue_text(index))

func recorded_clue_text(site: int) -> String:
	match site:
		Site.RANGER_STATION: return "The ranger heard calls from an empty lookout. Read the marker at the first bend."
		Site.RANGER_POST: return "The crew disconnected the red wire. Orange and green still power the lamps."
		Site.GRAVE_LEDGER: return "The captain left a recording for the families. Read the ferry crew’s memorial."
		Site.GRAVE_STONE: return "We made it across. Leave the lamp burning for the next boat."
		Site.RUINS_PUMP: return "A wave marks the first dial. E.R. drew a channel from the watchtower into the hill."
		Site.RUINS_GARDEN: return "A star marks the second dial. Water below. Home above."
		Site.BOG_FIRST_TAG: return "Tag 27. The heat exchanger went to a rack farther north along the east arm."
		Site.BOG_SECOND_TAG: return "Rack 27 has a false front. Lift the spare planks to find the heat exchanger."
		Site.CLIFF_SURVEY, Site.CLIFF_VALLEY: return "The middle band has two sharp pulses. Compare both overlooks for the sheltered winch."
		Site.LAKE_SALVAGE: return "We pulled two crates out with the north-shore winch. One kept turning itself upright. Check the tag on the winch to see which crate the crew set aside."
		Site.LAKE_TAG: return "The crate with a gold ring is the one that kept turning. It’s on the grass west of the winch. The other crate is full of bricks."
		Site.FOREST_SURVEY: return "A green beacon woke up when we cleared the trail. The survey crew followed its light and found a case. Look for their marker at the first bend."
		Site.FOREST_MARKER: return "The blinking beacon points toward a case farther up the first trail. Its latch is green. The case beside it is the crew’s tool kit."
	return ""

func has_ship_clue(part: int) -> bool:
	match part:
		Part.REGULATOR: return saw(Site.MINE_FEED) or saw(Site.MINE_COOLANT)
		Part.COMPUTER: return saw(Site.RUINS_PUMP) or saw(Site.RUINS_GARDEN)
		Part.ANTENNA: return saw(Site.CLIFF_SURVEY) or saw(Site.CLIFF_VALLEY)
		Part.RADIATOR: return saw(Site.BOG_FIRST_TAG) or saw(Site.BOG_SECOND_TAG) or signals.listening() or signals.dock_found()
		Part.STABILIZER, Part.COUPLER: return saw(FIELD_ROUTES[part][0])
	return false

func side_quest_step(ranger: bool) -> Dictionary:
	var next := Site.RANGER_STATION if ranger else Site.GRAVE_LEDGER
	if ranger:
		if saw(Site.RANGER_POST): next = Site.RANGER_RELAY
		elif saw(Site.RANGER_STATION): next = Site.RANGER_POST
	else:
		if saw(Site.GRAVE_LEDGER) and saw(Site.GRAVE_STONE): next = Site.GRAVE_RECORDER
		elif saw(Site.GRAVE_LEDGER): next = Site.GRAVE_STONE
	var action := "Read the "
	if next==Site.RANGER_RELAY: action = "Check the "
	if next==Site.GRAVE_RECORDER: action = "Listen to the "
	return {"label":action+site_name(next).to_lower(),"bring":"Pinewatch Forest" if ranger else "Old cemetery",
		"at":sites[next].global_position}

func show_ferry_landing():
	var notes = world.technology
	var words := "Cargo for the east arm went past the tackle shop. Follow tags 27 and 31. The ferry crew also noted three knocks somewhere beyond the south boardwalk."
	if signals.dock_found(): words = "The knocks led to the maintenance dock. The deck branches off the east boardwalk near the old salvage rack."
	notes.open_panel("Abandoned ferry landing","Eastbank",words)
	if not signals.dock_found(): notes.add_choice("Listen for the knocks",listen_at_landing)
	notes.add_choice("Show cargo route on map",focus_map.bind(sites[Site.BOG_FIRST_TAG].global_position))
	notes.add_choice("Close",notes.close_panel)

func listen_at_landing():
	if not can_inspect(Site.BOG_LANDING): return
	signals.start_listening()
	world.technology.close_panel()
	signals.notify("Follow the knocks to the next boardwalk post. Watch for ripples.")

func show_receiver_post(index: int):
	var notes = world.technology
	var valley := index==Site.CLIFF_VALLEY
	var words := "The pod paired a handheld receiver with your PDA. Take a reading here, then compare it with the other overlook."
	if saw(index):
		words = "One low-band beat is a valley echo. The middle band has two sharp pulses." if valley else "Three high-band beats reflect off the ridge. The same two sharp middle-band pulses come from east of the lookout."
	notes.open_panel("Receiver • Valley View" if valley else "Receiver • Summit lookout","Handheld receiver",words)
	notes.add_choice("Sample with handheld receiver",sample_receiver.bind(index))
	notes.add_choice("Close",notes.close_panel)

func sample_receiver(index: int):
	if not can_inspect(index): return
	clues |= bit(index)
	show_receiver_post(index)
	signals.play_band(SignalInvestigations.CARRIER)

func both_cliff_readings() -> bool:
	return saw(Site.CLIFF_SURVEY) and saw(Site.CLIFF_VALLEY)

func show_receiver_relay(band: int = -1):
	var notes = world.technology
	var words := "The antenna interlock accepts a two-pulse carrier. Test a band here, or use both overlook readings to tune it."
	if (recovered&bit(Part.ANTENNA))!=0:
		story("Relay cabinet","The high-gain antenna has already been recovered.")
		return
	if witnessed(): words += " Someone nearby can see you work."
	if band>=0:
		var count: int = SignalInvestigations.PULSE_COUNTS[band]
		words = "%s · %s\n%s" % [SignalInvestigations.BANDS[band],"● ".repeat(count).strip_edges(),
			"Two clear pulses. Lock this carrier to release the antenna." if band==SignalInvestigations.CARRIER else "Try a band with two pulses."]
	notes.open_panel("Receiver • Exposed relay","East ridge",words)
	if band==SignalInvestigations.CARRIER:
		notes.add_choice("Lock signal and detach antenna",detach_antenna.bind(band))
		notes.add_choice("Choose a different band",show_receiver_relay)
	elif band>=0:
		notes.add_choice("Choose a different band",show_receiver_relay)
	else:
		if both_cliff_readings():
			notes.add_choice("Use saved middle-band readings",sample_relay.bind(SignalInvestigations.CARRIER))
		else:
			for option in range(SignalInvestigations.BANDS.size()):
				notes.add_choice("Test "+SignalInvestigations.BANDS[option].to_lower(),sample_relay.bind(option))
	notes.add_choice("Close",notes.close_panel)

func sample_relay(band: int):
	if not can_inspect(Site.CLIFF_RELAY): return
	show_receiver_relay(band)
	signals.play_band(band)

func detach_antenna(band: int):
	if band==SignalInvestigations.CARRIER: recover_part(Site.CLIFF_RELAY,Part.ANTENNA)

func show_relay_message():
	if not orbit_complete: return
	signals.message_read = true
	world.technology.goals.discover(world.technology.goals.RELAY,true)
	var words := "Pilot Seven, go back to the Old Pump Court. Lift the brass flange on the survey stone. The person who left your computer kept a log there."
	if signals.answer_found: words = "You found Elin Rook’s survey log beneath the brass flange at the Old Pump Court. Her entry traces the warning to a signal she received two days early."
	var notes = world.technology
	notes.open_panel("Relay Nine message","Received after landing",words)
	if world.active_business<0: notes.add_choice("Show pump court on map",focus_map.bind(sites[Site.RUINS_PUMP].global_position))
	notes.add_choice("Back to PDA",notes.show_pda_home)

func show_survey_log():
	if not orbit_complete or not can_inspect(Site.RUINS_PUMP): return
	signals.message_read = true
	signals.answer_found = true
	story("Elin Rook’s survey log","I’m Elin Rook, the Eastbank ferry mechanic. Your distress call came through two days before the crash. I heard the coordinates, hid the computer, and repaired the radiator while I waited. The call carried your voice, Pilot Seven. I still have the original tape.")

func show_watchtower():
	var notes = world.technology
	var gathered := saw(Site.RUINS_PUMP) and saw(Site.RUINS_GARDEN)
	var words := "Find the first dial’s symbol at the Old Pump Court and the second at the Sunken Garden."
	if gathered: words = "Set the pump symbol first and the garden symbol second."
	notes.open_panel("Watchtower vault","Surface entrance",words)
	if ruins.routes&RuinsInvestigation.DAY_PATH:
		notes.description.text = "The dials are aligned. The stairs lead down to a chamber beneath the hill."
		notes.add_choice("Enter the vault",enter_ruins.bind(Site.RUINS_VAULT,false))
	elif gathered:
		for option in ["Star, then wave","Wave, then star","Leaf, then wave"]:
			notes.add_choice(option,choose_riddle.bind(Site.RUINS_VAULT,option))
	notes.add_choice("Close",notes.close_panel)

func show_cistern():
	var notes = world.technology
	var words := "The pod’s field scanner can pick up heat left in the stone once the sun has gone down. Return after 9 PM to trace it."
	if ruins.after_dark(): words = "Scan the ground, then walk to the glowing footprints. More tracks appear as you follow them east."
	if ruins.hatch_available(): words = "You traced the footprints to a hatch east of the cistern. Follow them back to the ladder."
	notes.open_panel("Old cistern","Paired pod scanner",words)
	if ruins.after_dark() and ruins.scan_step<0:
		notes.add_choice("Scan for footprints",scan_ruins)
	if not ruins.after_dark(): notes.add_choice("Wait here until 9 PM",wait_at_cistern)
	notes.add_choice("Close",notes.close_panel)

func wait_at_cistern():
	if not can_inspect(Site.RUINS_CISTERN) or ruins.after_dark(): return
	world.day_time = RuinsInvestigation.DUSK
	world.refresh_day_hud()
	world.update_daylight()
	show_cistern()

func scan_ruins():
	if not can_inspect(Site.RUINS_CISTERN) or not ruins.after_dark(): return
	ruins.start_scan()
	world.technology.close_panel()

func enter_ruins(index: int, from_hatch: bool):
	if not can_inspect(index): return
	if from_hatch and not ruins.hatch_available(): return
	world.technology.close_panel()
	world.enter_business_room(world.RUINS_VAULT,from_hatch)

func vault_surface_exit() -> Vector3:
	var index := Site.RUINS_HATCH if ruins.via_hatch else Site.RUINS_VAULT
	var exit := sites[index].global_position+Vector3(0,0,1.45)
	exit.y = world.ground_height(exit)
	return exit

func show_flight_recording(from_pda: bool, play: bool = false):
	if not (recovered&bit(Part.COMPUTER)): return
	var notes = world.technology
	notes.open_panel("Flight computer recording","Recorded two days before impact",RuinsInvestigation.RECORDING)
	if play: ruins.play_recording()
	notes.add_choice("Replay transmission",ruins.play_recording)
	if from_pda: notes.add_choice("Back to flight computer",show_lead.bind(Part.COMPUTER))
	else: notes.add_choice("Close",notes.close_panel)

func set_valve(index: int):
	if not can_inspect(index) or saw(index): return
	clues |= bit(index)
	if quarry.use_tools(index):
		story("Mara saw your tools",quarry.status())
	else:
		show_site(index)

func regulator_ready() -> bool:
	return quarry.bypass==2 or (saw(Site.MINE_FEED) and saw(Site.MINE_COOLANT))

func mine_warning() -> String:
	return " Mara is facing this station. Wait for her to turn away." if quarry.can_see_tools() else ""

func show_shift_board():
	var notes = world.technology
	notes.open_panel("Ruins shift board","Main entrance • 6 AM to 9 PM",
		"Day shift: isolate the fuel feed on the left and vent the coolant on the right. The regulator is at the back. After closing, the service ladder opens on the east side of the ruins.")
	if not quarry.after_hours(): notes.add_choice("Wait here until 9 PM",wait_at_quarry)
	notes.add_choice("Show service hatch on map",focus_map.bind(sites[Site.MINE_HATCH].global_position))
	notes.add_choice("Close",notes.close_panel)

func wait_at_quarry():
	if not can_inspect(Site.MINE_SCHEDULE) or quarry.after_hours(): return
	quarry.wait_for_closing()
	show_shift_board()

func show_service_hatch():
	var notes = world.technology
	var available := quarry.after_hours()
	notes.open_panel("Ruins service hatch","Ladder open" if available else "Opens at 9 PM",
		"A tag on the hatch reads: VENT before FEED. The service ladder leads to the bypass controls at the back of the mine.")
	if available: notes.add_choice("Climb down the service ladder",enter_service_hatch)
	notes.add_choice("Close",notes.close_panel)

func enter_service_hatch():
	if can_inspect(Site.MINE_HATCH): quarry.enter_service()

func show_service_controls(message: String = ""):
	var notes = world.technology
	var available := quarry.after_hours()
	var words := "The overnight bypass is online. The panel can also send a test signal down the east shaft." if available else \
		"The bypass powers on at 9 PM. The test signal works during either shift."
	if quarry.bypass==2: words = "The bypass has depressurized the regulator housing."
	if not message.is_empty(): words = message
	notes.open_panel("Ruins service controls","Service ladder",words)
	if available and quarry.bypass<2:
		notes.add_choice("Vent pressure",use_bypass.bind(true),quarry.bypass==1)
		notes.add_choice("Bypass feed",use_bypass.bind(false))
	if quarry.report==QuarryInvestigation.Report.SEARCHING: notes.add_choice("Send decoy signal",send_quarry_decoy)
	if available: notes.add_choice("Climb out the service ladder",leave_service_hatch)
	notes.add_choice("Close",notes.close_panel)

func use_bypass(vent: bool):
	if can_inspect(Site.MINE_BYPASS) and quarry.after_hours(): show_service_controls(quarry.advance_bypass(vent))

func send_quarry_decoy():
	if not can_inspect(Site.MINE_BYPASS): return
	quarry.decoy()
	show_service_controls(quarry.status())

func leave_service_hatch():
	if not can_inspect(Site.MINE_BYPASS) or not quarry.after_hours(): return
	world.technology.close_panel()
	world.leave_business_room(true)

func show_part(index: int, part: int, text: String):
	var notes = world.technology
	if (recovered&bit(part))!=0:
		notes.open_panel(SITE_LABELS[index],PARTS[part]+" recovered","The ship component is safe.")
		return
	var warning := mine_warning() if part==Part.REGULATOR else (" Someone nearby can see you work." if witnessed() else "")
	notes.open_panel(SITE_LABELS[index],PARTS[part],text+warning)

func offer_part(index: int, part: int, caption: String):
	if (recovered&bit(part))==0:
		world.technology.add_choice(caption,recover_part.bind(index,part))

func choose_riddle(index: int, answer: String):
	if not can_inspect(index): return
	match index:
		Site.RUINS_VAULT:
			if answer=="Wave, then star" and saw(Site.RUINS_PUMP) and saw(Site.RUINS_GARDEN):
				enter_ruins(index,false)
				return
		Site.RANGER_RELAY:
			if answer=="Red wire" and not ranger_done:
				ranger_done = true
				story("The Empty Lookout complete","Inside the relay is the ranger's shielding pattern. Craft the signal shroud at your pod workstation to make your field tools harder to spot.")
				return
	var reminder := "\n\nThe latch stayed shut. Check the nearby clue and try again."
	if not world.technology.description.text.ends_with(reminder):
		world.technology.description.text += reminder
	for button in world.technology.actions.get_children():
		if button.text==answer: button.disabled = true

func recovery_site_part(index: int) -> int:
	if index==Site.BOG_MAINTENANCE: return Part.RADIATOR
	if index==Site.CLIFF_WINCH: return Part.ANTENNA
	return TARGETS.find(index)

func recover_part(index: int, part: int):
	if part not in range(PARTS.size()) or (recovered&bit(part))!=0: return
	if recovery_site_part(index)!=part: return
	if not can_inspect(index): return
	if part<FieldCases.SHIP_CASES and not casebook.done(part): return
	if FIELD_ROUTES.has(part) and not saw(FIELD_ROUTES[part][1]): return
	if index==Site.CLIFF_WINCH and not both_cliff_readings(): return
	if part==Part.RADIATOR and index==Site.BOG_PILINGS and not (saw(Site.BOG_FIRST_TAG) and saw(Site.BOG_SECOND_TAG)): return
	if part==Part.REGULATOR and not regulator_ready(): return
	recovered |= bit(part)
	sync_parts()
	var component: int = [
		world.WorldCutscenes.Prop.REGULATOR,world.WorldCutscenes.Prop.COMPUTER,
		world.WorldCutscenes.Prop.ANTENNA,world.WorldCutscenes.Prop.RADIATOR,
		world.WorldCutscenes.Prop.STABILIZER,world.WorldCutscenes.Prop.COUPLER,
	][part]
	if part==Part.COMPUTER:
		world.world_cutscenes.recovery(component,sites[index].global_position,PARTS[part],show_flight_recording.bind(false,true))
		return
	var outcome := "Bring it to the pod workstation to install it."
	if part==Part.REGULATOR and quarry.use_tools(index):
		outcome += " Mara saw you. Check the undercroft witness log, or fit the regulator at the pod repair console to mask its signal."
	elif witnessed():
		attention = mini(MAX_ATTENTION,attention+1)
		world.area51.record_sighting(world.alien.position,2)
		outcome = "Someone noticed your tools. The town’s attention rose. Keeping a low profile until tomorrow will help it fade. At 2 or more, night patrol starts at 11 PM and launch is delayed."
	if part==Part.RADIATOR:
		outcome = "The repair stamp is dated before your crash. E.R. pressure-tested the radiator.\n\n"+outcome
	world.world_cutscenes.recovery(component,sites[index].global_position,PARTS[part],story.bind(PARTS[part]+" recovered",outcome))

func civilian_witnesses() -> Array:
	var people: Array = world.local_residents+world.walkers+world.northside.visitors+world.shop_owners+world.travelers
	for resident in world.bog_town.residents:
		people.append(resident.person)
	return people

func witnessed() -> bool:
	if world.active_business==world.QUARRY_MINE: return false
	var people := civilian_witnesses()
	var player: Vector3 = world.alien.position
	var radius := 3.2 if shroud else 8.0
	for person in people:
		if person.visible and person.position.distance_to(player)<radius and world.police_has_sight(person.position,player):
			return true
	return false

func finish_ferry(choice: int):
	if ferry_ending!=0 or not can_inspect(Site.GRAVE_RECORDER) or not (saw(Site.GRAVE_LEDGER) and saw(Site.GRAVE_STONE)): return
	ferry_ending = choice
	ferry_lamp.visible = ferry_ending==1
	if not world.lan_coop.is_guest(): world.town_economy.outfits |= bit(FERRY_OUTFIT)
	var words := "The captain's voice plays for the first time in years." if choice==1 else "You sealed the recording so the crew's families can hear it in private."
	story("The Last Ferry complete",words+" A Harbor Signal Jacket is yours. Equip it in your PDA wardrobe.")

func read_ferry_recording():
	story("The captain’s recording","'Eastbank tower, this is the last ferry. Everyone's ashore. If the radio goes quiet, hang the lamp high. The next boat will be looking for home, same as us.'")

func next_day():
	attention = maxi(0,attention-1)

func show_investigation():
	var ui = world.technology
	var found: Array[int] = []
	for part in range(PARTS.size()):
		if ui.goals.known(ui.goals.part_quest(part)): found.append(part)
	var words := "Check the Community Plaza notice board for town events and new leads." if found.size()<PARTS.size()-1 else ""
	ui.open_panel("Ship parts","%d of %d installed" % [seen_count(installed),PARTS.size()],words)
	for index in range(0,found.size(),2):
		var row = ui.add_row()
		for part in found.slice(index,index+2):
			ui.add_choice(PARTS[part]+(" ✓" if installed&bit(part) else ""),show_lead.bind(part),false,row)
	ui.add_choice("Back to quests",ui.show_quests)

func show_lead(part: int):
	var ui = world.technology
	var id: int = ui.goals.part_quest(part)
	if not ui.goals.known(id): return
	var step: Dictionary = ui.goals.objective_details(id)
	ui.open_panel(PARTS[part],step.label,step.get("bring",""))
	if step.has("at") and world.active_business<0:
		ui.add_choice("Show on map",ui.goals.map_objective.bind(id))
	var tracking: bool = ui.goals.is_active_quest(id)
	var clues_left := part<FieldCases.SHIP_CASES and not casebook.done(part)
	if tracking or clues_left:
		var row = ui.add_row()
		if tracking: ui.add_choice("Track quest",ui.goals.follow_quest.bind(id),false,row)
		if clues_left: ui.add_choice("Find clues",casebook.show_file.bind(part),false,row)
	var footer = ui.add_row()
	ui.add_choice("Other routes",show_part_extras.bind(part),false,footer)
	ui.add_choice("Back to ship parts",show_investigation,false,footer)

func show_part_extras(part: int):
	var ui = world.technology
	ui.open_panel(PARTS[part],"Other routes",HINTS[part])
	if world.active_business<0 and not recovered&bit(part):
		var row = ui.add_row()
		ui.add_choice("Map area",show_on_map.bind(part),false,row)
		match part:
			Part.REGULATOR:
				ui.add_choice("Map service hatch",focus_map.bind(sites[Site.MINE_HATCH].global_position),false,row)
			Part.COMPUTER:
				ui.add_choice("Map cistern",focus_map.bind(sites[Site.RUINS_CISTERN].global_position),false,row)
			Part.ANTENNA:
				ui.add_choice("Map east relay",focus_map.bind(sites[Site.CLIFF_RELAY].global_position),false,row)
				var target: int = Site.CLIFF_WINCH if both_cliff_readings() else Site.CLIFF_SURVEY
				ui.add_choice("Map winch" if both_cliff_readings() else "Map lookout",focus_map.bind(sites[target].global_position),false,row)
			Part.RADIATOR:
				if signals.listening(): ui.add_choice("Map next knock",focus_map.bind(signals.next_knock()),false,row)
				if signals.dock_found(): ui.add_choice("Map hidden dock",focus_map.bind(sites[Site.BOG_MAINTENANCE].global_position),false,row)
	var footer = ui.add_row()
	if part==Part.COMPUTER and recovered&bit(part):
		ui.add_choice("Flight computer recording",show_flight_recording.bind(true),false,footer)
	if part==Part.REGULATOR:
		ui.add_choice("Undercroft witness log",show_quarry_report,false,footer)
	ui.add_choice("Back",show_lead.bind(part),false,footer)

func show_quarry_report():
	var notes = world.technology
	notes.open_panel("Undercroft witness log","Mara Vale • Ruins caretaker",quarry.status())
	notes.add_choice("Back to fuel regulator",show_lead.bind(Part.REGULATOR))

func show_on_map(part: int):
	focus_map(recovery_map_target(part))

func recovery_map_target(part: int) -> Vector3:
	var target := sites[TARGETS[part]].global_position
	if part==Part.REGULATOR: target = District.QUARRY_GATE
	if part==Part.COMPUTER: target = sites[Site.RUINS_VAULT].global_position
	if part==Part.ANTENNA: target = sites[Site.CLIFF_VALLEY].global_position
	if part==Part.RADIATOR: target = sites[Site.BOG_LANDING].global_position
	if FIELD_ROUTES.has(part): target = sites[FIELD_ROUTES[part][0]].global_position
	return target

func recovery_step(part: int) -> Dictionary:
	if FIELD_ROUTES.has(part):
		var route: Array = FIELD_ROUTES[part]
		var next: int = route[1] if not saw(route[1]) else route[2]
		var action := "Check the " if next==route[1] else "Open the "
		return {"label":action+site_name(next).to_lower(),"bring":REGIONS[part],"at":sites[next].global_position}
	match part:
		Part.REGULATOR:
			if quarry.after_hours():
				return {"label":"Find the east ladder at the ruins","bring":"The main gate is closed at night.","at":sites[Site.MINE_HATCH].global_position}
			return {"label":"Go to the ruins undercroft","bring":"The regulator is inside the mine.","at":District.QUARRY_GATE}
		Part.COMPUTER:
			if not saw(Site.RUINS_PUMP):
				return {"label":"Read the pump carving","bring":"Old Pump Court","at":sites[Site.RUINS_PUMP].global_position}
			if not saw(Site.RUINS_GARDEN):
				return {"label":"Read the garden carving","bring":"Sunken Garden","at":sites[Site.RUINS_GARDEN].global_position}
			return {"label":"Open the watchtower vault","bring":"Use the carvings to set the two dials.","at":sites[Site.RUINS_VAULT].global_position}
		Part.ANTENNA:
			if both_cliff_readings():
				return {"label":"Use the sheltered winch","bring":"Northside Cliffs","at":sites[Site.CLIFF_WINCH].global_position}
			return {"label":"Tune the east relay","bring":"Find the signal with two pulses.","at":sites[Site.CLIFF_RELAY].global_position}
		Part.RADIATOR:
			if signals.dock_found():
				return {"label":"Open the dock’s service box","bring":"Eastbank maintenance dock","at":sites[Site.BOG_MAINTENANCE].global_position}
			if signals.listening():
				return {"label":"Follow the next knock","bring":"Stay on the boardwalk.","at":signals.next_knock()}
			for tag in [Site.BOG_FIRST_TAG,Site.BOG_SECOND_TAG]:
				if not saw(tag):
					return {"label":"Read "+site_name(tag).to_lower(),"bring":"Eastbank boardwalk","at":sites[tag].global_position}
			return {"label":"Open the salvage rack","bring":"Eastbank boardwalk","at":sites[Site.BOG_PILINGS].global_position}
	return {}

func focus_map(map_target: Vector3):
	if not world.technology.field_safe() or world.active_business>=0: return
	world.technology.close_panel()
	world.open_wall_map(true)
	if not world.wall_map_open: return
	world.camera_focus = map_target
	world.view_camera.position = map_target+world.map_offset()
	world.view_camera.look_at(map_target)
	world.view_camera.size = 47.0

func show_side_stories():
	var notes = world.technology
	notes.open_panel("Side quests","Found in town","")
	if notes.goals.known(notes.goals.RANGER):
		notes.add_choice("The Empty Lookout"+(" ✓" if ranger_done else ""),show_ranger_lead)
	if notes.goals.known(notes.goals.FERRY):
		notes.add_choice("The Last Ferry"+(" ✓" if ferry_ending else ""),show_ferry_lead)
	var row = notes.add_row()
	notes.add_choice("Town quests",casebook.show_town,false,row)
	notes.add_choice("Keepsakes",casebook.show_keepsakes,false,row)
	notes.add_choice("Back to quests",notes.show_quests)

func show_ranger_lead():
	var notes = world.technology
	var words := "Read the ranger’s log at the Pinewatch trailhead."
	if saw(Site.RANGER_STATION):
		words = "Read the marker at the first bend."
	if saw(Site.RANGER_POST):
		words = "Use the clue from the marker to open the relay."
	if ranger_done: words = "Shielding pattern recovered. Craft the signal shroud at the pod workstation."
	notes.open_panel("The Empty Lookout","Pinewatch Forest",words)
	if not ranger_done and world.active_business<0:
		notes.add_choice("Show on map",notes.goals.map_objective.bind(notes.goals.RANGER))
	notes.add_choice("Back to side stories",show_side_stories)

func show_ferry_lead():
	var notes = world.technology
	var words := "Read the ledger beside the cemetery gate."
	if saw(Site.GRAVE_LEDGER):
		words = "Read the ferry crew’s memorial."
	if saw(Site.GRAVE_LEDGER) and saw(Site.GRAVE_STONE):
		words = "Listen to the old ferry recorder."
	if ferry_ending!=0:
		words = "The captain’s recording is safe."
		if world.town_economy.outfits&bit(FERRY_OUTFIT): words += " Your Harbor Signal Jacket is in the PDA wardrobe."
	notes.open_panel("The Last Ferry","Old cemetery",words)
	if ferry_ending==0 and world.active_business<0:
		notes.add_choice("Show on map",notes.goals.map_objective.bind(notes.goals.FERRY))
	notes.add_choice("Back to side stories",show_side_stories)

func at_workstation() -> bool:
	return world.escape_pod.inside and world.technology.field_safe() \
		and world.escape_pod.near_workstation(world.alien.position-Pod.ORIGIN)

func flight_ready() -> bool:
	# Saves that already flew or ended the story retain access to their flight log and controls.
	return installed==PART_MASK or ((installed&ORIGINAL_PART_MASK)==ORIGINAL_PART_MASK and (orbit_complete or ending!=Ending.NONE))

func show_workstation():
	if not at_workstation(): return
	var notes = world.technology
	var words := "Choose a socket to inspect or fit a recovered part."
	if installed==PART_MASK: words = "All six systems are online."
	notes.open_panel("Ship repair","%d of %d systems online" % [seen_count(installed),PARTS.size()],words)
	var row: HBoxContainer
	for part in range(PARTS.size()):
		if part%2==0: row = notes.add_row()
		var state := "Online" if installed&bit(part) else ("Ready" if recovered&bit(part) else "Missing")
		notes.add_choice("%s · %s" % [PARTS[part],state],show_socket.bind(part),false,row)
	if flight_ready():
		var flight_row: HBoxContainer = notes.add_row()
		notes.add_choice("Launch controls",show_launch_controls,false,flight_row)
		notes.add_choice("Choose an ending" if ending==Ending.NONE else "Flight log",show_endings,false,flight_row)
	if ranger_done and not shroud: notes.add_choice("Craft signal shroud · 2 scrap metal",craft_shroud,world.collected_litter[3]<SHROUD_COST)
	if world.pod_link.step==world.pod_link.Step.WORKBENCH:
		notes.add_choice("Assemble Pod Link Key",world.pod_link.assemble)

func show_socket(part: int):
	if not at_workstation() or part not in range(PARTS.size()): return
	var notes = world.technology
	var fitted := bool(installed&bit(part))
	var found := bool(recovered&bit(part))
	var description: String = [
		"Controls fuel pressure to the launch engines.",
		"Runs navigation and manages the flight instruments.",
		"Sends your signal beyond the clouds.",
		"Keeps the engines cool on the way to orbit.",
		"Holds the pod steady as it leaves the atmosphere.",
		"Connects the pod’s power cells to the flight systems.",
	][part]
	if not found:
		if notes.goals.known(notes.goals.part_quest(part)):
			description += "\nCheck the quest table for your next step."
		elif not lead_available(part):
			description += "\nCheck the Community Plaza notice board for upcoming events."
	notes.open_panel(PARTS[part],"Online" if fitted else ("Ready to fit" if found else "Missing"),description)
	if found and not fitted: notes.add_choice("Install "+PARTS[part].to_lower(),install.bind(part))
	notes.add_choice("Back to ship repair",show_workstation)

func install(part: int):
	if not at_workstation() or part not in range(PARTS.size()) or not recovered&bit(part) or installed&bit(part): return
	installed |= bit(part)
	if part==Part.REGULATOR: quarry.shield_regulator()
	sync_parts()
	show_workstation()

func craft_shroud():
	if not at_workstation() or not ranger_done or shroud or world.collected_litter[3]<SHROUD_COST: return
	world.collected_litter[3] -= SHROUD_COST
	shroud = true
	world.refresh_recycling_hud()
	story("Signal shroud equipped","Fitted to your tools. People now have to be closer to notice alien equipment in use.")

func show_launch_controls():
	if not at_workstation() or not flight_ready(): return
	var notes = world.technology
	var words := "Steer through the cloud corridor, then hold your aim on the signal to make contact."
	if attention>=2: words = "People are watching the crash site. Let attention fall below 2 overnight before you launch."
	notes.open_panel("Launch controls","Attention %d/%d" % [attention,MAX_ATTENTION],words)
	notes.add_choice("Replay launch" if orbit_complete else "Launch for orbit",begin_launch,attention>=2)
	notes.add_choice("Back to ship repair",show_workstation)

func show_endings():
	if not at_workstation() or not flight_ready(): return
	var ui = world.technology
	if ending!=Ending.NONE:
		ui.open_panel(ENDINGS[ending][0],"Post-story",ENDINGS[ending][1])
		if world.old_town.has(world.old_town.PROOF): ui.add_choice("Read the founders’ testimony",show_old_town_testimony)
		ui.add_choice("Back to ship repair",show_workstation)
		return
	var words := "Your ship is ready. You can settle here now or fly to orbit to open more routes."
	if orbit_complete:
		words = "Relay Nine is listening. Decide where you want to take the ship’s story."
		if not chapters.file_copied() and not signals.answer_found:
			words = "You made contact in orbit. Follow Relay Nine’s lead to find another way to end the story."
	elif ending_available(Ending.EXPOSE):
		words = "Settle here, publish the Graywater file, or make contact in orbit for a route home."
	ui.open_panel("Choose your ending","",words)
	ui.add_choice(ENDINGS[Ending.EARTH][0],preview_ending.bind(Ending.EARTH))
	if orbit_complete: ui.add_choice(ENDINGS[Ending.HOMECOMING][0],preview_ending.bind(Ending.HOMECOMING))
	if ending_available(Ending.EXPOSE): ui.add_choice(ENDINGS[Ending.EXPOSE][0],preview_ending.bind(Ending.EXPOSE))
	elif ending_available(Ending.BRIDGE): ui.add_choice(ENDINGS[Ending.BRIDGE][0],preview_ending.bind(Ending.BRIDGE))
	if world.old_town.has(world.old_town.PROOF): ui.add_choice("Read the founders’ testimony",show_old_town_testimony)
	ui.add_choice("Back to ship repair",show_workstation)

func show_old_town_testimony():
	world.old_town.show_proof()
	world.technology.add_choice("Back to endings",show_endings)

func ending_available(choice: int) -> bool:
	if choice==Ending.EARTH: return true
	if choice==Ending.HOMECOMING: return orbit_complete
	if choice==Ending.EXPOSE: return chapters.file_copied() and installed==PART_MASK
	return choice==Ending.BRIDGE and not chapters.file_copied() and orbit_complete and signals.answer_found

func preview_ending(choice: int):
	if not at_workstation() or not flight_ready() or ending!=Ending.NONE or not ending_available(choice): return
	var ui = world.technology
	var words: String = {
		Ending.EARTH:"Settle in town with the repaired ship beneath your home.",
		Ending.HOMECOMING:"Follow Relay Nine home to Neith. The epilogue brings you back to town.",
		Ending.BRIDGE:"Stay on Earth and keep a permanent relay connection with Neith.",
		Ending.EXPOSE:"Publish the Graywater experiment file and Hollis’s account through the town radio.",
	}[choice]
	ui.open_panel(ENDINGS[choice][0],"Final story choice",words+"
You can keep playing in town afterward.")
	ui.add_choice("Choose this ending",finish_story.bind(choice))
	ui.add_choice("Back",show_endings)

func finish_story(choice: int):
	if not at_workstation() or not flight_ready() or ending!=Ending.NONE or not ending_available(choice): return
	ending = choice
	if world.autosave_enabled and world.save_ready: world.save_progress(true)
	var ui = world.technology
	ui.open_panel(ENDINGS[choice][0],"Post-story",ENDINGS[choice][1])
	ui.add_choice("Continue in town",ui.close_panel)

func begin_launch():
	if not at_workstation() or not flight_ready() or attention>=2 or launch.visible: return
	world.technology.close_panel()
	world.lock_player_controls()
	world.town_hud.hide()
	world.recall_button.hide()
	world.escape_pod.hide_actions()
	hide_action()
	launch.begin()

func complete_launch():
	if orbit_complete: return
	orbit_complete = true
	if world.save_ready and world.autosave_enabled: world.save_progress(true)

func return_to_pod():
	if not launch.visible: return
	launch.hide()
	world.town_hud.show()
	world.stick_base.show()
	world.escape_pod.update_view()
	if launch.phase==Orbit.Phase.ORBIT and not signals.message_read: signals.notify("New PDA message from Relay Nine")

func snapshot() -> Dictionary:
	return {"recovered":recovered,"installed":installed,"clues":clues,"attention":attention,
		"orbit":orbit_complete,"ending":ending,"ranger":ranger_done,"ferry":ferry_ending,"shroud":shroud,"ruins":ruins.snapshot(),
		"signals":signals.snapshot(),"cases":casebook.snapshot(),"event_scenes":event_scenes.seen,"chapter_flags":chapters.flags}

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	for key in ["recovered","installed","clues","attention","ferry","ending"]:
		if not data.get(key,0) is int: return false
	for key in ["orbit","ranger","shroud"]:
		if not data.get(key,false) is bool: return false
	var found: int = data.get("recovered",0)
	var built: int = data.get("installed",0)
	var read: int = data.get("clues",0)
	var finale: int = data.get("ending",Ending.NONE)
	var original_installed := (built&ORIGINAL_PART_MASK)==ORIGINAL_PART_MASK
	var chapter_flags: Variant = data.get("chapter_flags",0)
	if not chapter_flags is int or chapter_flags<0 or (chapter_flags&~Chapters.FLAGS)!=0: return false
	if chapter_flags!=0 and (chapter_flags&Chapters.SETTLED)==0: return false
	if finale==Ending.EXPOSE and ((chapter_flags&Chapters.FILE_COPIED)==0 or built!=PART_MASK): return false
	if chapter_flags&Chapters.FILE_COPIED:
		var records: Variant = data.get("cases",{})
		var graywater: Dictionary = casebook.CASES[casebook.graywater_case]
		if not records is Dictionary: return false
		var record: Variant = records.get(graywater.id,{})
		if not record is Dictionary or record.get("step",0)!=graywater.tasks.size(): return false
	var watched: Variant = data.get("event_scenes",0)
	if not watched is int or watched<0 or (watched&~EVENT_MASK)!=0: return false
	if finale not in Ending.values() or (finale!=Ending.NONE and not original_installed): return false
	if finale in [Ending.HOMECOMING,Ending.BRIDGE] and not data.get("orbit",false): return false
	if finale==Ending.BRIDGE and (not data.get("signals",{}) is Dictionary or not data.get("signals",{}).get("answer",false)): return false
	return found in range(PART_MASK+1) and built in range(PART_MASK+1) and (built&~found)==0 \
		and read>=0 and (read&~READ_MASK)==0 and data.get("attention",0) in range(MAX_ATTENTION+1) \
		and data.get("ferry",0) in range(3) and (not data.get("orbit",false) or original_installed) \
		and (not data.get("shroud",false) or data.get("ranger",false)) \
		and quarry.valid_snapshot(data.get("quarry",{}),bool((found&~built)&bit(Part.REGULATOR)),data.get("attention",0)) \
		and ruins.valid_snapshot(data.get("ruins",{})) and signals.valid_snapshot(data.get("signals",{}),data.get("orbit",false)) \
		and casebook.valid_snapshot(data.get("cases",{}))

func restore(data: Dictionary):
	recovered = int(data.get("recovered",0))|FACTORY_PARTS
	installed = int(data.get("installed",0))|FACTORY_PARTS
	clues = data.get("clues",0)
	var quarry_record: Dictionary = data.get("quarry",{})
	attention = maxi(0,int(data.get("attention",0))-int(quarry_record.get("attention",0)))
	orbit_complete = data.get("orbit",false)
	ending = data.get("ending",Ending.NONE)
	ranger_done = data.get("ranger",false)
	ferry_ending = data.get("ferry",0)
	ferry_lamp.visible = ferry_ending==1
	shroud = data.get("shroud",false)
	ruins.restore(data.get("ruins",{}))
	signals.restore(data.get("signals",{}))
	casebook.restore(data.get("cases",{}))
	event_scenes.restore(data.get("event_scenes",recovered&EVENT_MASK))
	chapters.flags = data.get("chapter_flags",0)
	if not data.has("chapter_flags") and ((recovered&EVENT_MASK)!=0 or event_scenes.seen!=0):
		chapters.flags = Chapters.SETTLED
	launch.hide()
	world.town_hud.show()
	hide_action()
	sync_parts()
