extends RefCounted

enum Chapter { ARRIVAL, HUMAN, MYSTERY, CONSPIRACY, DECISION }

const SETTLED := 1
const FOG_RELEASED := 2
const FILE_COPIED := 4
const FLAGS := SETTLED|FOG_RELEASED|FILE_COPIED
const TITLES := ["The New Arrival","Becoming Human","Something Isn’t Right","The Conspiracy","The Final Decision"]
const REPUTATION := preload("res://ResidentReputation.gd")
const FACILITY := preload("res://Area51Compound.gd")

var world: Node3D
var flags := 0
var pump_stopped := false

func current() -> int:
	var story = world.adventure
	if story.ending!=story.Ending.NONE or (file_copied() and story.flight_ready()):
		return Chapter.DECISION
	if file_copied() or world.bog_town.hollis_heard: return Chapter.CONSPIRACY
	if flags&FOG_RELEASED or world.area51.fog_known: return Chapter.MYSTERY
	if flags&SETTLED: return Chapter.HUMAN
	return Chapter.ARRIVAL

func fog_active() -> bool:
	return bool(flags&FOG_RELEASED) and not fog_cleared()

func fog_cleared() -> bool:
	return pump_stopped

func file_copied() -> bool:
	return bool(flags&FILE_COPIED)

func has_town_support() -> bool:
	var residents = world.resident_life
	for contact: Dictionary in residents.contacts.values():
		if int(contact.trust)>=2: return true
	for area in range(REPUTATION.AREA_OFFSET+REPUTATION.Areas.AREA_NAMES.size()):
		if residents.neighborhood_score(area)>=2: return true
	return false

func can_settle() -> bool:
	return current()==Chapter.ARRIVAL and world.starter_home and (
		world.first_day.progress==world.FirstDay.ALL_BOXES or bool(world.adventure.recovered&world.adventure.EVENT_MASK) or has_town_support())

func can_start_graywater() -> bool:
	var story = world.adventure
	return current()==Chapter.HUMAN and bool(story.recovered&story.bit(story.Part.ANTENNA)) and has_town_support()

func settle():
	if not can_settle(): return
	flags |= SETTLED
	show()

func show():
	var chapter := current()
	var ui = world.technology
	var story = world.adventure
	var words := ""
	match chapter:
		Chapter.ARRIVAL:
			words = "Set up your tent with Ellis. Help at House Co, get to know a neighbor, or explore the town."
			if can_settle(): words = "Your shelter is ready. Start exploring the town’s leads whenever you’re ready."
		Chapter.HUMAN:
			words = "Get to know a neighbor or earn a good name in a district. Follow the ridge relay lead to recover the antenna."
			if can_start_graywater(): words = "The antenna picked up a signal from Eastbank. Investigate the storm-line log when you’re ready. Starting Graywater will cover town in fog until you stop the pump."
		Chapter.MYSTERY:
			words = "Follow the Graywater clues to shut off the pump."
			if fog_active(): words = "Most residents are staying home. "+words
			if fog_cleared(): words = "The fog has lifted. Visit Hollis at the porch by the sewer during daylight after the next morning."
		Chapter.CONSPIRACY:
			words = "Find the west fence maintenance slip and enter Area 51. Copy the experiment file from the case console."
			if file_copied(): words = "Follow the archive, lake salvage, and ranger leads. Fit the remaining parts at the pod workstation."
		Chapter.DECISION:
			words = "Return to the pod workstation when you’re ready to choose your future."
			if story.ending!=story.Ending.NONE: words = "Your decision is in the flight log. You can keep living and working in town."
	ui.open_panel(TITLES[chapter],"Chapter %d of %d" % [chapter+1,TITLES.size()],words)
	if can_settle(): ui.add_choice("Begin Becoming Human",settle)
	if chapter==Chapter.HUMAN and world.active_business<0:
		if can_start_graywater():
			ui.add_choice("Map the storm-line log",map_location.bind(world.area51.FOG_REPORT,"Storm-line log"))
		elif not story.recovered&story.bit(story.Part.ANTENNA):
			var relay: Vector3 = story.event_scenes.event_position(story.Part.ANTENNA,false)
			ui.add_choice("Map the relay test",map_location.bind(relay,"Northside relay test"))
	if chapter==Chapter.MYSTERY and world.area51.fog_known:
		ui.add_choice("Open Graywater quest",world.area51.read_fog_account)
	if chapter==Chapter.CONSPIRACY and not file_copied() and world.active_business<0:
		ui.add_choice("Map the maintenance slip",map_location.bind(FACILITY.WORK_ORDER,"Maintenance slip"))
	if chapter==Chapter.DECISION and story.at_workstation(): ui.add_choice("Open ship repair",story.show_workstation)
	ui.add_choice("Back to quests",ui.show_quests)

func map_location(at: Vector3, label: String):
	world.adventure.casebook.pin_location(at,label)

func start_graywater():
	if not can_start_graywater() or not world.technology.outdoor_safe() or not world.can_control_after_recall(): return
	if world.alien.position.distance_to(world.area51.FOG_REPORT)>=1.26: return
	var ui = world.technology
	flags |= FOG_RELEASED
	world.area51.fog_known = true
	ui.goals.sewer_log_read = true
	ui.goals.discover(ui.goals.GRAYWATER,true)
	world.adventure.casebook.clear_location(world.area51.FOG_REPORT)
	ui.close_panel()
	world.world_cutscenes.town_event(world.area51.FOG_REPORT+Vector3(0,.75,0),
		"Chapter 3 • Something Isn’t Right","The storm gate opens. White fog pours into the streets.",world.day_time,
		animate_fog,world.update_daylight,world.area51.read_fog_account)

func animate_fog(elapsed: float):
	var environment: Environment = world.day_environment.environment
	environment.fog_density = lerpf(.001,.030,smoothstep(.15,2.1,elapsed))

func copy_file():
	if current()!=Chapter.CONSPIRACY or file_copied() or not world.area51.at_case_console(): return
	flags |= SETTLED|FILE_COPIED
	var ui = world.technology
	ui.open_panel("Graywater experiment file","Evidence copied to the pod",
		"Reyes authorized the test that blanketed Eastbank. The report lists recovered alien hardware and an archive transfer. Get it on the record once the ship is repaired.")
	ui.add_choice("Close",ui.close_panel)
