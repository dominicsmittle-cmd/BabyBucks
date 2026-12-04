extends RefCounted

const Orbit := preload("res://AlienOrbit.gd")
const District := preload("res://WestDistricts.gd")
const Areas := preload("res://OuterAreas.gd")
const Cliffs := preload("res://NorthsideCliffs.gd")
const Pod := preload("res://EscapePod.gd")
const Mine := preload("res://QuarryMine.gd")
const QuarryInvestigation := preload("res://QuarryInvestigation.gd")

enum Part { REGULATOR, COMPUTER, ANTENNA, RADIATOR }
enum Site {
	MINE_FEED, MINE_COOLANT, MINE_CORE,
	RUINS_PUMP, RUINS_GARDEN, RUINS_VAULT,
	CLIFF_SURVEY, CLIFF_RELAY, BOG_PILINGS,
	RANGER_STATION, RANGER_POST, RANGER_RELAY,
	GRAVE_LEDGER, GRAVE_STONE, GRAVE_RECORDER,
	MINE_SCHEDULE, MINE_HATCH, MINE_BYPASS,
}

const PARTS := ["Fuel regulator","Flight computer","High-gain antenna","Radiator"]
const REGIONS := ["Quarry","Overgrown Ruins","Northside Cliffs","Eastbank Forgotten Town"]
const HINTS := [
	"Read the shift board at the Quarry trailhead. Follow the spiral ramp to the main entrance by day, or take the east service ladder after 9 PM.",
	"A vault under the Watchtower Foundations takes two symbols. The Old Pump Court and Sunken Garden each hold part of the inscription.",
	"Follow the trail from the Northside Cliffs bus stop. The survey post near the lookout records the relay band. The antenna is down the east trail.",
	"Follow the Eastbank boardwalk to the eastern arm of the big pool. Check the salvage rack beside the pilings. Keep to the boards.",
]
const TARGETS := [Site.MINE_CORE,Site.RUINS_VAULT,Site.CLIFF_RELAY,Site.BOG_PILINGS]
const SITE_LABELS := [
	"Fuel feed valve","Coolant vent","Sealed regulator","Pump inscription","Garden inscription",
	"Watchtower vault","Survey post","Relay cabinet","Salvage rack","Ranger logbook",
	"Pinewatch marker","Forest relay","Cemetery ledger","Ferry crew memorial","Old ferry recorder",
	"Quarry shift board","Service hatch","Service controls",
]
const SITE_POINTS := [
	Vector3(-4.4,0,-8.15),Vector3(4.1,0,-11.8),Vector3(0,0,-15.1),
	District.RUIN_COURTS[0]+Vector3(-.8,0,.5),District.RUIN_COURTS[1]+Vector3(-.9,0,.4),
	District.RUIN_COURTS[2]+Vector3(.2,0,-.9),
	Cliffs.LOOKOUT+Vector3(2.3,0,4.1),Vector3(31.4,0,-171.5),Vector3(212.85,0,-142.8),
	Areas.FOREST_DESK+Vector3(-2.1,0,1.7),Vector3(121.3,0,88.8),Vector3(108.7,0,104.2),
	District.GRAVE_GATE+Vector3(1.4,0,-3.0),District.GRAVE_GATE+Vector3(-1.7,0,4.9),
	District.GRAVE_GATE+Vector3(3.6,0,5.9),
	District.QUARRY_GATE+Vector3(1.9,0,-2.15),District.SERVICE_HATCH,Mine.SERVICE_TERMINAL,
]
const PART_MASK := (1<<(Part.RADIATOR+1))-1
const READ_MASK := (1<<Site.MINE_FEED)|(1<<Site.MINE_COOLANT)|(1<<Site.RUINS_PUMP)|(1<<Site.RUINS_GARDEN) \
	|(1<<Site.CLIFF_SURVEY)|(1<<Site.RANGER_POST)|(1<<Site.GRAVE_LEDGER)|(1<<Site.GRAVE_STONE)
const MAX_ATTENTION := 3
const SHROUD_COST := 2
const FERRY_OUTFIT := preload("res://TownEconomy.gd").RETAIL_OUTFITS
const REACH := 2.05

var world: Node3D
var sites: Array[Node3D] = []
var labels: Array[Label3D] = []
var recovered := 0
var installed := 0
var clues := 0
var attention := 0
var orbit_complete := false
var ranger_done := false
var ferry_ending := 0
var shroud := false
var action: Button
var launch: Orbit
var lights: Array[MeshInstance3D] = []
var ferry_lamp: MeshInstance3D
var quarry := QuarryInvestigation.new()

func setup(game: Node3D, root: Control):
	world = game
	for i in range(SITE_POINTS.size()):
		build_site(i)
	quarry.setup(world)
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
	sync_parts()

func build_site(index: int):
	var marker := Node3D.new()
	marker.name = SITE_LABELS[index].replace(" ","")
	var underground := underground_site(index)
	var at: Vector3 = SITE_POINTS[index]
	if underground:
		world.quarry_mine.room.add_child(marker)
	else:
		world.add_child(marker)
		var clear: Vector3 = world.clear_item_position(at)
		if clear.is_finite(): at = clear
		at.y = world.ground_height(at)+(.14 if index==Site.BOG_PILINGS else .0)
	marker.position = at
	sites.append(marker)
	var metal := Color("#4b6263")
	var glow := Color("#81dcca")
	if index==Site.MINE_HATCH:
		quarry.build_hatch(world,marker)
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
		if index in [Site.CLIFF_RELAY,Site.RANGER_RELAY]:
			world.room_piece(marker,Vector3(-.24,.99,-.05),Vector3(.053,.76,.05),metal)
			world.room_piece(marker,Vector3(-.24,1.27,-.05),Vector3(.61,.038,.07),glow)
	var label := Label3D.new()
	marker.add_child(label)
	label.position.y = 1.65 if index==Site.MINE_SCHEDULE else 1.02
	label.text = SITE_LABELS[index]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 36
	label.pixel_size = .009
	label.modulate = Color("#f2e7c7")
	label.hide()
	labels.append(label)

func attach_workbench(parent: Node3D, at: Vector3):
	for i in range(PARTS.size()):
		var center := at + Vector3((i-1.5)*.29,0,0)
		world.room_piece(parent,center,Vector3(.23,.075,.23),Color("#53796e"))
		var core: MeshInstance3D = world.room_piece(parent,center+Vector3(0,.067,0),Vector3(.15,.10,.14),Color("#75d7ba"))
		core.material_override.emission_enabled = true
		core.material_override.emission = Color("#75d7ba")
		core.material_override.emission_energy_multiplier = .72
		lights.append(core)
	sync_parts()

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
		lights[i].visible = (installed&bit(i))!=0

func underground_site(index: int) -> bool:
	return index<=Site.MINE_CORE or index==Site.MINE_BYPASS

func site_context(index: int) -> bool:
	if underground_site(index): return world.active_business==world.QUARRY_MINE
	return not world.escape_pod.inside and not world.at_home_mode and not world.inside_mode and world.active_business<0

func can_inspect(index: int) -> bool:
	return world.technology.field_safe() and site_context(index) \
		and world.alien.position.distance_to(sites[index].global_position)<REACH

func tick():
	if world.technology.panel.visible or world.shop_life.panel.visible or not world.technology.field_safe():
		hide_action()
		return
	var index := closest_site(true)
	action.visible = index>=0
	if action.visible: action.text = "Inspect "+SITE_LABELS[index].to_lower()

func closest_site(update_labels: bool = false) -> int:
	var nearest := -1
	var distance := REACH*REACH
	for i in range(sites.size()):
		var gap: float = world.alien.position.distance_squared_to(sites[i].global_position) if site_context(i) else INF
		if update_labels: labels[i].visible = gap<8.0*8.0
		if gap<distance:
			distance = gap
			nearest = i
	return nearest

func hide_action():
	if action: action.hide()

func interact():
	var index := closest_site()
	if index>=0 and not world.technology.panel.visible and not world.shop_life.panel.visible and can_inspect(index):
		show_site(index)

func reveal(index: int, text: String):
	clues |= bit(index)
	story(SITE_LABELS[index],text)

func story(title: String, text: String):
	world.technology.open_panel(title,"",text)
	world.technology.add_choice("Close",world.technology.close_panel)

func show_site(index: int):
	var notes = world.technology
	match index:
		Site.MINE_FEED:
			notes.open_panel("Fuel feed valve","Quarry mine","The regulator draws pressure from the old feed line."+mine_warning())
			notes.add_choice("Shut off feed" if not saw(index) else "Feed isolated",set_valve.bind(index),saw(index))
		Site.MINE_COOLANT:
			notes.open_panel("Coolant vent","Quarry mine","The pressure gauge shares a line with the coolant jacket."+mine_warning())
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
			reveal(index,"The pump stone shows a wave carved deep into the first socket. Someone etched a small spacecraft under the waterline.")
		Site.RUINS_GARDEN:
			reveal(index,"The garden carving shows a star above a second socket. Its inscription reads: 'Water below. Home above.'")
		Site.RUINS_VAULT:
			show_part(index,Part.COMPUTER,"Two dials open the vault. The pump carving marks the first symbol and the garden marks the second.")
			if (recovered&bit(Part.COMPUTER))==0:
				for option in ["Star, then wave","Wave, then star","Leaf, then wave"]:
					notes.add_choice(option,choose_riddle.bind(index,option))
		Site.CLIFF_SURVEY:
			reveal(index,"The surveyor matched the unknown beacon to the middle band. Its carrier swells twice, then cuts out.")
		Site.CLIFF_RELAY:
			show_part(index,Part.ANTENNA,"The relay will retract its antenna when tuned to the right band. The survey post by the lookout records the signal.")
			if (recovered&bit(Part.ANTENNA))==0:
				for option in ["Low band","Middle band","High band"]:
					notes.add_choice(option,choose_riddle.bind(index,option))
		Site.BOG_PILINGS:
			show_part(index,Part.RADIATOR,"Flood marks run across a ship radiator strapped to the salvage rack. A faded tag reads: 'Keep this under the planks. They came asking about the lights.'")
			offer_part(index,Part.RADIATOR,"Unstrap radiator")
		Site.RANGER_STATION:
			story("The Empty Lookout","A ranger logged radio calls coming from an empty lookout. The entry names a trail marker at the first bend and a relay farther uphill. She left instructions for a shield in the relay housing.")
		Site.RANGER_POST:
			reveal(index,"The marker says the crew unhooked the red wire when the relay went out of service. The orange and green wires still feed the trail lamps.")
		Site.RANGER_RELAY:
			notes.open_panel("The Empty Lookout","Forest relay","You took the shielding pattern from the relay." if ranger_done else "A ranger sealed the schematic in the relay. One wire was disconnected before it was shut. Choose it to open the inspection hatch.")
			if not ranger_done:
				for option in ["Red wire","Orange wire","Green wire"]:
					notes.add_choice(option,choose_riddle.bind(index,option))
		Site.GRAVE_LEDGER:
			reveal(index,"A ferry captain left a recorder for the families. The cemetery ledger says the last crossing was at dusk. The crew is listed under the ferry memorial.")
		Site.GRAVE_STONE:
			reveal(index,"Under the ferry crew's names, a second line reads: 'We made it across. Leave the lamp burning for the next boat.' An old recorder sits beside the last headstone.")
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
	if index in [Site.MINE_FEED,Site.MINE_COOLANT,Site.MINE_CORE,Site.RUINS_VAULT,Site.CLIFF_RELAY,Site.BOG_PILINGS,Site.RANGER_RELAY] or (index==Site.GRAVE_RECORDER and ferry_ending==0):
		notes.add_choice("Close",notes.close_panel)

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

func has_uninstalled_regulator() -> bool:
	return bool((recovered&~installed)&bit(Part.REGULATOR))

func show_shift_board():
	var notes = world.technology
	notes.open_panel("Quarry shift board","Main entrance • 6 AM to 9 PM",
		"Day shift: isolate the fuel feed on the left and vent the coolant on the right. The regulator is at the back. After closing, the service ladder opens on the east rim.")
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
	notes.open_panel("Quarry service hatch","Ladder open" if available else "Opens at 9 PM",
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
	notes.open_panel("Quarry service controls","Service ladder",words)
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
			if answer=="Wave, then star":
				recover_part(index,Part.COMPUTER)
				return
		Site.CLIFF_RELAY:
			if answer=="Middle band":
				recover_part(index,Part.ANTENNA)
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

func recover_part(index: int, part: int):
	if part not in range(PARTS.size()) or index!=TARGETS[part] or not can_inspect(index) or (recovered&bit(part))!=0: return
	if part==Part.REGULATOR and not regulator_ready(): return
	recovered |= bit(part)
	var outcome := "Bring it to the pod workstation whenever you’re ready. The other leads are still open."
	if part==Part.REGULATOR and quarry.use_tools(index):
		outcome += " Mara saw you. Check her search in your PDA, or hide the regulator in the pod lockbox."
	elif witnessed():
		attention = mini(MAX_ATTENTION,attention+1)
		outcome = "Someone noticed your tools. The town’s attention rose. Keeping a low profile until tomorrow will help it fade. At 2 or more, night patrol starts at 11 PM and launch is delayed."
	story(PARTS[part]+" recovered",outcome)

func witnessed() -> bool:
	if world.active_business==world.QUARRY_MINE: return false
	var people: Array = world.local_residents+world.walkers+world.northside.visitors+world.shop_owners
	for resident in world.bog_town.residents:
		people.append(resident.person)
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
	world.town_economy.outfits |= bit(FERRY_OUTFIT)
	var words := "The captain's voice plays for the first time in years." if choice==1 else "You sealed the recording so the crew's families can hear it in private."
	story("The Last Ferry complete",words+" A Harbor Signal Jacket is yours. Equip it in your PDA wardrobe.")

func read_ferry_recording():
	story("The captain’s recording","'Eastbank tower, this is the last ferry. Everyone's ashore. If the radio goes quiet, hang the lamp high. The next boat will be looking for home, same as us.'")

func next_day():
	attention = maxi(0,attention-1)
	quarry.next_day()

func show_investigation():
	var notes = world.technology
	var installed_count := seen_count(installed)
	var heading := "Ship investigation"
	var words := "The crash scattered your ship’s systems across town. Follow any of the four leads, then install the parts at the pod in secret so you can fly home."
	if installed==PART_MASK:
		words = "All four systems are installed. Check launch readiness at the pod workstation."
	if orbit_complete: words = "You reached orbit. Your flight record is saved at the workstation."
	notes.open_panel(heading,"%d/%d installed  •  Attention %d/%d" % [installed_count,PARTS.size(),attention,MAX_ATTENTION],words)
	for part in range(PARTS.size()):
		var state: String = "Installed" if installed&bit(part) else ("Recovered" if recovered&bit(part) else REGIONS[part])
		notes.add_choice(PARTS[part]+" · "+state,show_lead.bind(part))
	notes.add_choice("Back to PDA",notes.show_pda_home)

func show_lead(part: int):
	var notes = world.technology
	var words: String = HINTS[part]
	if recovered&bit(part)!=0: words = "Recovered. Install it at the pod workstation." if installed&bit(part)==0 else "You installed this component."
	if part==Part.REGULATOR and quarry.regulator_stowed: words = "The regulator is in the pod lockbox. Take it out when you’re ready to install it."
	notes.open_panel(PARTS[part],REGIONS[part],words)
	if recovered&bit(part)==0 and world.active_business<0:
		notes.add_choice("Show area on map",show_on_map.bind(part))
		if part==Part.REGULATOR: notes.add_choice("Show service hatch on map",focus_map.bind(sites[Site.MINE_HATCH].global_position))
	if part==Part.REGULATOR: notes.add_choice("Quarry witness log",show_quarry_report)
	notes.add_choice("Back to investigation",show_investigation)

func show_quarry_report():
	var notes = world.technology
	notes.open_panel("Quarry witness log","Mara Vale • Quarry foreperson",quarry.status())
	notes.add_choice("Back to fuel regulator",show_lead.bind(Part.REGULATOR))

func show_on_map(part: int):
	focus_map(District.QUARRY_GATE if part==Part.REGULATOR else sites[TARGETS[part]].global_position)

func focus_map(map_target: Vector3):
	if not world.technology.field_safe() or world.active_business>=0: return
	world.technology.close_panel()
	world.open_wall_map()
	if not world.wall_map_open: return
	world.camera_focus = map_target
	world.view_camera.position = map_target+world.map_offset()
	world.view_camera.look_at(map_target)
	world.view_camera.size = 47.0

func show_side_stories():
	var notes = world.technology
	notes.open_panel("Side stories","","Local mysteries with their own rewards.")
	notes.add_choice("The Empty Lookout"+(" · Complete" if ranger_done else ""),show_ranger_lead)
	notes.add_choice("The Last Ferry"+(" · Complete" if ferry_ending else ""),show_ferry_lead)
	notes.add_choice("Back to PDA",notes.show_pda_home)

func show_ranger_lead():
	var notes = world.technology
	var words := "Look for the ranger's log at the Pinewatch trailhead. The marker at the first bend points toward the relay."
	if ranger_done: words = "Shielding pattern recovered. Craft the signal shroud at the pod workstation."
	notes.open_panel("The Empty Lookout","Pinewatch Forest",words)
	notes.add_choice("Back to side stories",show_side_stories)

func show_ferry_lead():
	var notes = world.technology
	var words := "Read the ledger beside the cemetery gate. The memorial in the first rows remembers a crew and their last crossing."
	if ferry_ending!=0: words = "The captain’s recording is safe. Your Harbor Signal Jacket is in the PDA wardrobe."
	notes.open_panel("The Last Ferry","Old cemetery",words)
	notes.add_choice("Back to side stories",show_side_stories)

func at_workstation() -> bool:
	return world.escape_pod.inside and world.technology.field_safe() \
		and world.escape_pod.near_workstation(world.alien.position-Pod.ORIGIN)

func show_workstation():
	if not at_workstation(): return
	var notes = world.technology
	var pending := recovered & ~installed
	var words := "Recovered parts fit into the four sockets. Install them in any order. Work here keeps the ship hidden."
	if quarry.regulator_stowed: words = "Take the fuel regulator out of the pod lockbox when you’re ready to install it."
	if installed==PART_MASK: words = "All systems online. Check the launch panel when you’re ready to leave."
	notes.open_panel("Alien workstation","%d/%d installed" % [seen_count(installed),PARTS.size()],words)
	for part in range(PARTS.size()):
		if pending&bit(part)!=0 and (part!=Part.REGULATOR or not quarry.regulator_stowed):
			notes.add_choice("Install "+PARTS[part].to_lower(),install.bind(part))
	if installed==PART_MASK: notes.add_choice("Launch controls",show_launch_controls)
	if ranger_done and not shroud: notes.add_choice("Craft signal shroud · 2 scrap metal",craft_shroud,world.collected_litter[3]<SHROUD_COST)
	notes.add_choice("Ship investigation",show_investigation)
	notes.add_choice("Close",notes.close_panel)

func install(part: int):
	if not at_workstation() or part not in range(PARTS.size()) or not recovered&bit(part) or installed&bit(part): return
	if part==Part.REGULATOR and quarry.regulator_stowed: return
	installed |= bit(part)
	sync_parts()
	show_workstation()

func craft_shroud():
	if not at_workstation() or not ranger_done or shroud or world.collected_litter[3]<SHROUD_COST: return
	world.collected_litter[3] -= SHROUD_COST
	shroud = true
	world.refresh_recycling_hud()
	story("Signal shroud equipped","Fitted to your tools. People now have to be closer to notice alien equipment in use.")

func show_launch_controls():
	if not at_workstation() or installed!=PART_MASK: return
	var notes = world.technology
	var words := "The chimney vent will hide the exhaust. Navigation and flight systems are ready for orbit."
	if attention>=2: words = "People are watching the crash site. Let attention fall below 2 overnight before you launch."
	notes.open_panel("Launch controls","Attention %d/%d" % [attention,MAX_ATTENTION],words)
	notes.add_choice("Replay launch" if orbit_complete else "Launch for orbit",begin_launch,attention>=2)
	notes.add_choice("Back to workstation",show_workstation)

func begin_launch():
	if not at_workstation() or installed!=PART_MASK or attention>=2 or launch.visible: return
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
	if not launch.visible or launch.elapsed<Orbit.ASCENT: return
	launch.hide()
	world.town_hud.show()
	world.stick_base.show()
	world.escape_pod.update_view()

func snapshot() -> Dictionary:
	return {"recovered":recovered,"installed":installed,"clues":clues,"attention":attention,
		"orbit":orbit_complete,"ranger":ranger_done,"ferry":ferry_ending,"shroud":shroud,"quarry":quarry.snapshot()}

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	for key in ["recovered","installed","clues","attention","ferry"]:
		if not data.get(key,0) is int: return false
	for key in ["orbit","ranger","shroud"]:
		if not data.get(key,false) is bool: return false
	var found: int = data.get("recovered",0)
	var built: int = data.get("installed",0)
	var read: int = data.get("clues",0)
	return found in range(PART_MASK+1) and built in range(PART_MASK+1) and (built&~found)==0 \
		and read>=0 and (read&~READ_MASK)==0 and data.get("attention",0) in range(MAX_ATTENTION+1) \
		and data.get("ferry",0) in range(3) and (not data.get("orbit",false) or built==PART_MASK) \
		and (not data.get("shroud",false) or data.get("ranger",false)) \
		and quarry.valid_snapshot(data.get("quarry",{}),bool((found&~built)&bit(Part.REGULATOR)),data.get("attention",0))

func restore(data: Dictionary):
	recovered = data.get("recovered",0)
	installed = data.get("installed",0)
	clues = data.get("clues",0)
	attention = data.get("attention",0)
	orbit_complete = data.get("orbit",false)
	ranger_done = data.get("ranger",false)
	ferry_ending = data.get("ferry",0)
	ferry_lamp.visible = ferry_ending==1
	shroud = data.get("shroud",false)
	quarry.restore(data.get("quarry",{}))
	launch.hide()
	world.town_hud.show()
	hide_action()
	sync_parts()
