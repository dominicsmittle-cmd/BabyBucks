extends RefCounted

const Catalog := preload("res://FieldCaseCatalog.gd")
const CASES := Catalog.CASES
const SHIP_CASES := 4
const PAGE_SIZE := 3
const INK := Color("#4d615d")
const BRASS := Color("#b59667")
const Encounters := preload("res://QuestEncounters.gd")

var graywater_case := CASES.size()-1
var world: Node3D
var first_site := 0
var stations: Array[Vector2i] = []
var case_starts: Array[int] = []
var lamps: Array[StandardMaterial3D] = []
var records := {}
var encounters := Encounters.new()
var waypoint: Label3D
var waypoint_site := -1
var waypoint_target := Vector3.INF
var waypoint_name := ""
var waypoint_alerted := false

func setup(game: Node3D):
	world = game
	encounters.setup(world)
	first_site = world.adventure.sites.size()
	for c in range(CASES.size()):
		var entry: Dictionary = CASES[c]
		case_starts.append(world.adventure.sites.size())
		for e in range(entry.evidence.size()):
			add_station(c,e,entry.evidence[e])
		add_station(c,-1,entry.terminal)
	waypoint = Label3D.new()
	world.add_child(waypoint)
	waypoint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	waypoint.font_size = 44
	waypoint.pixel_size = .025
	waypoint.outline_size = 12
	waypoint.modulate = Color("#ffe2a0")
	waypoint.no_depth_test = true
	waypoint.hide()

func add_station(case_index: int, clue_index: int, info: Dictionary):
	var marker := Node3D.new()
	marker.name = info.name.replace(" ","")
	world.add_child(marker)
	var at: Vector3 = world.clear_item_position(info.at)
	if not at.is_finite(): at = info.at
	at.y = world.ground_height(at)
	marker.position = at
	stations.append(Vector2i(case_index,clue_index))
	if case_index==Encounters.MARA:
		if clue_index==0: encounters.decorate_start(marker,case_index)
		if clue_index==-1: lamps.append(null)
		marker.hide()
		world.adventure.add_marker(marker,"",0)
		return
	var terminal := clue_index==-1
	var tint := Color("#54766a") if case_index<SHIP_CASES else Color("#8d6d5a")
	if terminal:
		build_terminal(marker,case_index,tint)
	elif clue_index==0 and case_index<graywater_case:
		encounters.decorate_start(marker,case_index)
	else:
		build_clue(marker,case_index,clue_index,tint)
	world.adventure.add_marker(marker,info.name,1.42)

func build_terminal(marker: Node3D, case_index: int, tint: Color):
	var face := Vector3(0,.70,.30)
	match case_index:
		4:
			world.room_piece(marker,Vector3(0,.55,0),Vector3(.13,1.10,.14),Color("#857158"))
			world.room_piece(marker,Vector3(0,1.07,0),Vector3(.69,.42,.48),Color("#5d8071"))
			world.room_piece(marker,Vector3(0,1.12,.25),Vector3(.40,.075,.022),INK)
			face = Vector3(0,.98,.25)
		5:
			world.room_piece(marker,Vector3(0,.36,0),Vector3(1.24,.72,.57),Color("#785e45"))
			world.room_piece(marker,Vector3(0,.75,0),Vector3(1.38,.10,.72),tint)
			world.room_piece(marker,Vector3(0,.85,.13),Vector3(.62,.13,.39),INK)
			face = Vector3(0,.922,.213)
		6:
			world.room_piece(marker,Vector3(0,.33,0),Vector3(.99,.65,.69),Color("#806249"))
			var bell := CylinderMesh.new()
			bell.top_radius = .19
			bell.bottom_radius = .41
			bell.height = .44
			world.mesh_at(bell,Vector3(0,.88,0),BRASS,marker)
			face = Vector3(0,.52,.35)
		7:
			for x in [-.58,.58]:
				world.room_piece(marker,Vector3(x,.26,0),Vector3(.12,.52,.44),Color("#71654f"))
			world.room_piece(marker,Vector3(0,.51,0),Vector3(1.54,.13,.51),Color("#ae835d"))
			for y in [.73,.91]:
				world.room_piece(marker,Vector3(0,y,-.24),Vector3(1.54,.125,.105),Color("#b99471"))
			face = Vector3(0,.53,.267)
		8:
			for x in [-.41,.41]:
				world.room_piece(marker,Vector3(x,.76,0),Vector3(.10,1.53,.11),Color("#775845"))
			world.room_piece(marker,Vector3(0,1.19,.04),Vector3(1.09,.75,.16),BRASS)
			world.room_piece(marker,Vector3(0,1.19,.133),Vector3(.93,.57,.031),Color("#91a0aa"))
			world.room_piece(marker,Vector3(0,1.02,.157),Vector3(.92,.21,.018),Color("#596470"))
			face = Vector3(.21,1.13,.16)
		9:
			world.room_piece(marker,Vector3(0,.67,0),Vector3(.19,1.33,.19),INK)
			world.room_piece(marker,Vector3(0,1.35,0),Vector3(.51,.44,.47),tint)
			world.room_piece(marker,Vector3(0,1.61,0),Vector3(.62,.13,.54),INK)
			face = Vector3(0,1.38,.25)
		_:
			world.room_piece(marker,Vector3(0,.30,0),Vector3(.95,.61,.52),tint)
			world.room_piece(marker,Vector3(0,.64,0),Vector3(1.16,.13,.69),INK)
			for x in [-.36,.34]:
				world.room_piece(marker,Vector3(x,.726,-.072),Vector3(.12,.10,.15),BRASS)
			if case_index==graywater_case:
				for x in [-.38,.38]:
					world.room_piece(marker,Vector3(x,.21,.48),Vector3(.17,.22,.93),INK)
	var light: MeshInstance3D = world.room_piece(marker,face,Vector3(.23,.063,.028),BRASS)
	var material := light.material_override as StandardMaterial3D
	material.emission_enabled = true
	material.emission_energy_multiplier = .64
	lamps.append(material)

func build_clue(marker: Node3D, case_index: int, clue_index: int, tint: Color):
	# The clues sit on objects that belong at their locations.
	match case_index:
		0:
			if clue_index==1:
				for x in [-.52,.52]:
					world.room_piece(marker,Vector3(x,.71,0),Vector3(.12,1.40,.12),INK)
				world.room_piece(marker,Vector3(0,1.23,0),Vector3(1.27,.73,.14),Color("#725640"))
				world.room_piece(marker,Vector3(.09,1.23,.075),Vector3(.65,.45,.029),Color("#ead6a4"))
				for y in [1.14,1.24,1.34]:
					world.room_piece(marker,Vector3(.1,y,.10),Vector3(.52,.02,.019),INK)
			else:
				world.room_piece(marker,Vector3(0,.22,0),Vector3(.77,.42,.61),Color("#6e776b"))
				world.room_piece(marker,Vector3(.15,.45,.036),Vector3(.37,.02,.28),BRASS)
		1:
			world.ball(Vector3(0,.30,0),Vector3(.86,.61,.63),Color("#778276"),marker)
			var insert: MeshInstance3D = world.room_piece(marker,Vector3(.043,.49,.16),Vector3(.37,.16,.062),Color("#b2a268"))
			insert.rotation.x = -.28
		2:
			world.room_piece(marker,Vector3(.20,.50,0),Vector3(.10,1.01,.11),INK)
			world.room_piece(marker,Vector3(-.02,.82,.07),Vector3(.45,.29,.08),tint)
			world.room_piece(marker,Vector3(-.10,.78,.13),Vector3(.27,.04,.012),Color("#dbbe86"))
		4:
			world.room_piece(marker,Vector3(0,1.30,-.53),Vector3(.71,.57,.051),Color("#dbc29a"))
			for y in [1.16,1.27,1.38]:
				world.room_piece(marker,Vector3(0,y,-.499),Vector3(.48,.02,.016),INK)
		5,7,8:
			world.room_piece(marker,Vector3(0,.53,0),Vector3(.88,.12,.62),Color("#a07c5e"))
			for x in [-.32,.32]:
				world.room_piece(marker,Vector3(x,.25,0),Vector3(.12,.50,.46),Color("#6b5548"))
			world.room_piece(marker,Vector3(.14,.60,.035),Vector3(.37,.027,.27),Color("#ead7a8"))
			world.room_piece(marker,Vector3(-.24,.62,-.13),Vector3(.25,.16,.18),tint)
		_:
			world.room_piece(marker,Vector3(0,.26,0),Vector3(.73,.48,.61),tint)
			world.room_piece(marker,Vector3(0,.51,0),Vector3(.78,.09,.65),INK)
			world.room_piece(marker,Vector3(.16,.34,.32),Vector3(.30,.16,.028),BRASS)

func station_name(site: int) -> String:
	var pair := stations[site-first_site]
	return station_info(pair.x,pair.y).name

func station_instruction(site: int) -> String:
	var pair := stations[site-first_site]
	var name := station_name(site).to_lower()
	return ("Use the " if pair.y<0 else "Read the ")+name

func next_step_text(case_index: int) -> String:
	var site := next_station(case_index)
	if site<0: return ""
	var pair := stations[site-first_site]
	var info := station_info(pair.x,pair.y)
	return station_instruction(site)+".
"+str(info.get("directions",info.where))

func follow_next_step(case_index: int):
	var goals = world.technology.goals
	goals.map_objective(goals.case_objective(case_index))

func station_destination(site: int) -> String:
	var pair := stations[site-first_site]
	return station_info(pair.x,pair.y).where.get_slice(" · ",0)

func station_info(case_index: int, clue_index: int) -> Dictionary:
	var entry: Dictionary = CASES[case_index]
	return entry.terminal if clue_index<0 else entry.evidence[clue_index]

func station_index(case_index: int, clue_index: int) -> int:
	var entry: Dictionary = CASES[case_index]
	return case_starts[case_index]+(entry.evidence.size() if clue_index<0 else clue_index)

func station_unlocked(site: int) -> bool:
	var pair := stations[site-first_site]
	if pair.x==Encounters.MARA: return false
	if pair.x==graywater_case: return world.area51.fog_known
	return encounters.accepted(pair.x)

func next_station(case_index: int) -> int:
	if case_index==Encounters.MARA or done(case_index): return -1
	var evidence: int = state(case_index).evidence
	for clue in range(CASES[case_index].evidence.size()):
		if (evidence&(1<<clue))==0:
			return station_index(case_index,clue)
	return station_index(case_index,-1)

func state(case_index: int) -> Dictionary:
	return records.get(CASES[case_index].id,{"evidence":0,"step":0,"choice":-1})

func done(case_index: int) -> bool:
	return state(case_index).step==CASES[case_index].tasks.size()

func all_clues(case_index: int) -> bool:
	return state(case_index).evidence==evidence_mask(CASES[case_index])

func evidence_mask(entry: Dictionary) -> int:
	return (1<<entry.evidence.size())-1

func write_state(case_index: int, next: Dictionary):
	records[CASES[case_index].id] = next
	sync_station(case_index)

func sync_station(case_index: int):
	if case_index==Encounters.MARA: return
	var tint := Color("#87d3a5") if done(case_index) else BRASS
	lamps[case_index].albedo_color = tint
	lamps[case_index].emission = tint
	if case_index==graywater_case:
		var stopped := done(case_index)
		world.adventure.chapters.pump_stopped = stopped
		world.outer_areas.set_graywater_pump_off(stopped)

func linked_title(part: int) -> String:
	return CASES[part].title

func brief(part: int):
	var ui = world.technology
	var title := linked_title(part)
	var started := encounters.accepted(part)
	var words: String
	if started:
		words = "Finish %s to release this ship part." % title
	else:
		words = [
			"Someone was checking the old service report by the west side of the quarry trailhead.",
			"Look for the missing-survey poster on the front wall of History Hall.",
			"Someone with a repeater folder was running near the cliffs trail entrance.",
			"Take the east boardwalk into the mist. Watch for the ferry lamp.",
		][part]
	ui.open_panel("Recovery interlock","Investigation incomplete",words)
	if started: ui.add_choice(title,show_file.bind(part))
	ui.add_choice("Close",ui.close_panel)

func start_from_encounter(case_index: int):
	if not encounters.available(case_index): return
	var goals = world.technology.goals
	var id: int = goals.case_objective(case_index)
	var begin_tracking: bool = goals.discover(id,true)
	var next := state(case_index)
	next.evidence |= 1
	write_state(case_index,next)
	if begin_tracking: goals.track_quest(id)
	show_note(case_index,0,true)

func inspect(site: int):
	if not station_unlocked(site): return
	var pair := stations[site-first_site]
	var ui = world.technology
	var id: int = ui.goals.case_objective(pair.x)
	ui.goals.discover(id,true)
	if pair.y<0:
		show_terminal(pair.x)
		return
	var following := waypoint_site==site
	if following: clear_waypoint()
	var next := state(pair.x)
	next.evidence |= 1<<pair.y
	write_state(pair.x,next)
	if pair.x==graywater_case:
		ui.robot.remind(station_info(pair.x,pair.y).text)
		if ui.goals.objective==id and not waypoint_target.is_finite():
			point_to_station(next_station(pair.x))
	else:
		if following and ui.goals.objective==id: point_to_station(next_station(pair.x))
		show_note(pair.x,pair.y)

func show_note(case_index: int, clue_index: int, opening: bool = false):
	var ui = world.technology
	var info := station_info(case_index,clue_index)
	var encountered: bool = clue_index<0 or (state(case_index).evidence&(1<<clue_index))!=0
	var words: String = info.text if encountered else info.get("directions","Find this clue at the marked spot.")
	if opening:
		open(CASES[case_index].title,"First clue · "+str(info.name),words)
	else:
		open(info.name,"Clue found" if encountered else "Look for this clue",words)
	if encountered and not done(case_index): add_next_step(case_index)
	elif not encountered and world.active_business<0:
		ui.add_choice("Show on map",pin_station.bind(station_index(case_index,clue_index)))
	ui.add_choice("Quest details",show_file.bind(case_index))

func add_next_step(case_index: int):
	if world.active_business<0:
		world.technology.add_choice("Show next step on map",follow_next_step.bind(case_index))

func pin_station(site: int):
	if not station_unlocked(site): return
	var marker: Node3D = world.adventure.sites[site]
	pin_location(marker.global_position,station_name(site),site)

func pin_location(target: Vector3, caption: String, site: int = -1):
	world.adventure.focus_map(target)
	if world.wall_map_open: set_waypoint(target,caption,site)

func point_to_station(site: int):
	if site<0 or not station_unlocked(site): return
	var marker: Node3D = world.adventure.sites[site]
	set_waypoint(marker.global_position,station_name(site),site)

func set_waypoint(target: Vector3, caption: String, site: int):
	if waypoint_target!=target: waypoint_alerted = false
	waypoint_site = site
	waypoint_target = target
	waypoint_name = caption
	waypoint.global_position = target+Vector3(0,2.18,0)
	waypoint.text = caption+"\n▼"
	refresh_waypoint()

func clear_location(target: Vector3):
	if waypoint_site<0 and waypoint_target==target: clear_waypoint()

func refresh_waypoint():
	if not waypoint_target.is_finite():
		waypoint.hide()
		world.technology.robot.set_route("")
		return
	var on_map: bool = world.wall_map_open
	var outdoors: bool = world.disguise.outdoors() and world.alien.visible
	var offset: Vector3 = waypoint_target-world.alien.position
	var distance := Vector2(offset.x,offset.z).length()
	var guide: bool = world.neith.firmware>=world.neith.TRAIL_GUIDE
	var marker_range := 38.0 if guide else 22.0
	waypoint.visible = (on_map and world.wall_map_route) or (not on_map and outdoors and distance<marker_range)
	waypoint.no_depth_test = on_map
	waypoint.pixel_size = .026 if on_map else .012
	if not outdoors or on_map:
		world.technology.robot.set_route("")
		return
	var compass := ["N","NE","E","SE","S","SW","W","NW"]
	var heading := posmod(roundi(atan2(offset.x,-offset.z)*4.0/PI),8)
	var range_text := "%d m %s" % [roundi(distance),compass[heading]] if distance>=3.0 else "Nearby"
	var ui = world.technology
	ui.robot.set_route(waypoint_name+"  ·  "+range_text)
	if guide and not waypoint_alerted and distance<=18.0 and not ui.panel.visible and ui.outdoor_safe() and ui.robot.speech_time<=0.0:
		waypoint_alerted = true
		ui.robot.remind("You’re close to "+waypoint_name.to_lower()+".")

func clear_waypoint():
	waypoint_site = -1
	waypoint_target = Vector3.INF
	refresh_waypoint()

func show_file(case_index: int):
	if not world.technology.goals.known(world.technology.goals.case_objective(case_index)): return
	if done(case_index):
		show_terminal(case_index)
		return
	var entry: Dictionary = CASES[case_index]
	var ui = world.technology
	open(entry.title,"Next step",next_step_text(case_index))
	add_next_step(case_index)
	var row = ui.add_row()
	if state(case_index).evidence!=0: ui.add_choice("Clues found",show_clues.bind(case_index),false,row)
	var goals = ui.goals
	ui.add_choice("Track quest",goals.follow_quest.bind(goals.case_objective(case_index)),false,row)
	ui.add_choice("Back",return_to_list.bind(case_index))

func show_clues(case_index: int):
	var entry: Dictionary = CASES[case_index]
	var ui = world.technology
	open(entry.title,"Clues found","")
	for index in range(entry.evidence.size()):
		if state(case_index).evidence&(1<<index): ui.add_choice(entry.evidence[index].name,show_note.bind(case_index,index))
	ui.add_choice("Quest details",show_file.bind(case_index))

func return_to_list(case_index: int):
	if case_index<SHIP_CASES:
		world.adventure.show_lead(case_index)
	elif case_index==graywater_case:
		world.area51.read_fog_account()
	else:
		show_town((case_index-SHIP_CASES)/PAGE_SIZE)

func show_terminal(case_index: int, rejected: bool = false):
	var entry: Dictionary = CASES[case_index]
	if done(case_index):
		var words: String = entry.get("result","")
		if entry.has("endings"): words = entry.endings[state(case_index).choice]
		if entry.has("reward"): words += "\n\nKeepsake added • "+str(entry.reward)
		open(entry.title,"Complete",words)
	elif not all_clues(case_index):
		open(entry.title,"Find the missing clue",next_step_text(case_index))
		add_next_step(case_index)
	else:
		var step: int = state(case_index).step
		var task: Dictionary = entry.tasks[step]
		var words: String = task.get("prompt",entry.terminal.text)
		if rejected: words = "Try again. Check your clues.\n"+words
		var subtitle: String = entry.terminal.name
		if entry.tasks.size()>1: subtitle = "Calibration %d/%d" % [step+1,entry.tasks.size()]
		open(entry.title,subtitle,words)
		for option in range(task.choices.size()):
			world.technology.add_choice(task.choices[option],answer.bind(case_index,step,option))
	if done(case_index):
		var ui = world.technology
		var row = ui.add_row()
		ui.add_choice("Clues found",show_clues.bind(case_index),false,row)
		ui.add_choice("Back",return_to_list.bind(case_index),false,row)
	elif state(case_index).evidence!=0:
		world.technology.add_choice("Clues found",show_clues.bind(case_index))

func answer(case_index: int, step: int, option: int):
	if not world.adventure.can_inspect(station_index(case_index,-1)) or done(case_index) or not all_clues(case_index): return
	var next := state(case_index)
	if next.step!=step: return
	var task: Dictionary = CASES[case_index].tasks[step]
	if option not in range(task.choices.size()): return
	var wrong: bool = task.has("answer") and option!=task.answer
	if wrong:
		next.step = 0
	else:
		next.step += 1
		if CASES[case_index].has("endings"): next.choice = option
	write_state(case_index,next)
	if case_index==graywater_case and done(case_index):
		world.bog_town.record_pump_shutdown()
	show_terminal(case_index,wrong)

func open(title: String, subtitle: String, words: String):
	world.technology.open_panel(title,subtitle,words)

func show_town(page: int = 0):
	var start := SHIP_CASES+page*PAGE_SIZE
	var finish := mini(start+PAGE_SIZE,graywater_case)
	open("Town quests","Pick a quest","")
	var listed := 0
	for c in range(start,finish):
		if not world.technology.goals.known(world.technology.goals.case_objective(c)): continue
		listed += 1
		var name: String = CASES[c].title
		if done(c): name += " ✓"
		world.technology.add_choice(name,show_file.bind(c))
	var ui = world.technology
	if listed==0:
		ui.description.text = "People and events around town can start new quests."
		ui.description.show()
	var row = ui.add_row()
	ui.add_choice("More town quests" if page==0 else "Previous town quests",show_town.bind(1-page),false,row)
	ui.add_choice("Back",world.adventure.show_side_stories,false,row)

func keepsakes() -> PackedStringArray:
	var items := PackedStringArray()
	for c in range(SHIP_CASES,graywater_case):
		if done(c): items.append(CASES[c].reward)
	return items

func show_keepsakes():
	var items := keepsakes()
	var words := "Finish a town quest to add its keepsake here." if items.is_empty() else "\n".join(items)
	open("Keepsakes","%d/%d collected" % [items.size(),graywater_case-SHIP_CASES],words)
	world.technology.add_choice("Back to side stories",world.adventure.show_side_stories)

func snapshot() -> Dictionary:
	return records.duplicate(true)

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	for entry: Dictionary in CASES:
		if not data.has(entry.id): continue
		var saved: Variant = data[entry.id]
		if not saved is Dictionary: return false
		var evidence: Variant = saved.get("evidence")
		var step: Variant = saved.get("step")
		var choice: Variant = saved.get("choice")
		var mask := evidence_mask(entry)
		if not evidence is int or evidence not in range(mask+1): return false
		if not step is int or step not in range(entry.tasks.size()+1) or (step>0 and evidence!=mask): return false
		if not choice is int: return false
		if entry.has("endings") and step==entry.tasks.size():
			if choice not in range(entry.endings.size()): return false
		elif choice!=-1: return false
	return true

func restore(data: Dictionary):
	clear_waypoint()
	records = data.duplicate(true)
	records.erase(CASES[Encounters.MARA].id)
	encounters.reset()
	for c in range(CASES.size()):
		sync_station(c)
