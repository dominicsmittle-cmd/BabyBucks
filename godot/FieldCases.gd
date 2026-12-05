extends RefCounted

const Catalog := preload("res://FieldCaseCatalog.gd")
const CASES := Catalog.CASES
const SHIP_CASES := 4
const PAGE_SIZE := 3
const INK := Color("#4d615d")
const BRASS := Color("#b59667")

var graywater_case := CASES.size()-1
var world: Node3D
var first_site := 0
var stations: Array[Vector2i] = []
var case_starts: Array[int] = []
var lamps: Array[StandardMaterial3D] = []
var records := {}
var waypoint: Label3D
var waypoint_site := -1
var waypoint_target := Vector3.INF
var waypoint_name := ""

func setup(game: Node3D):
	world = game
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
	var terminal := clue_index==-1
	var tint := Color("#54766a") if case_index<SHIP_CASES else Color("#8d6d5a")
	if terminal:
		world.room_piece(marker,Vector3(0,.31,0),Vector3(.79,.62,.41),tint)
		world.room_piece(marker,Vector3(0,.65,0),Vector3(1.10,.13,.64),INK)
		var light: MeshInstance3D = world.room_piece(marker,Vector3(0,.68,.35),Vector3(.29,.076,.061),BRASS)
		var material := light.material_override as StandardMaterial3D
		material.emission_enabled = true
		material.emission_energy_multiplier = .64
		lamps.append(material)
		if case_index==graywater_case:
			for x in [-.34,.34]:
				world.room_piece(marker,Vector3(x,.22,.49),Vector3(.17,.21,.89),INK)
	elif case_index==0 and clue_index==1:
		for x in [-.45,.45]:
			world.room_piece(marker,Vector3(x,.58,0),Vector3(.11,1.16,.12),INK)
		world.room_piece(marker,Vector3(0,.99,0),Vector3(1.21,.70,.15),tint)
		world.room_piece(marker,Vector3(0,1.01,.089),Vector3(.96,.45,.027),Color("#f6dbac"))
		for y in [.89,.99,1.09]:
			world.room_piece(marker,Vector3(.06,y,.108),Vector3(.57,.020,.016),INK)
		world.room_piece(marker,Vector3(-.339,1.045,.111),Vector3(.14,.23,.024),BRASS)
	else:
		world.room_piece(marker,Vector3(0,.37,0),Vector3(.16,.74,.17),INK)
		world.room_piece(marker,Vector3(0,.67,0),Vector3(.65,.31,.15),tint)
		world.room_piece(marker,Vector3(0,.68,.084),Vector3(.48,.17,.027),Color("#e2cfab"))
	world.adventure.add_marker(marker,info.name,1.73 if case_index==0 and clue_index==1 else 1.13)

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
	var site := next_station(case_index)
	if site<0: return
	pin_station(site)
	if world.wall_map_open:
		var goals = world.technology.goals
		goals.objective = goals.case_objective(case_index)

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
	return stations[site-first_site].x!=graywater_case or world.area51.fog_known

func next_station(case_index: int) -> int:
	if done(case_index): return -1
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
	var tint := Color("#87d3a5") if done(case_index) else BRASS
	lamps[case_index].albedo_color = tint
	lamps[case_index].emission = tint
	if case_index==graywater_case:
		world.outer_areas.set_graywater_pump_off(done(case_index))

func linked_title(part: int) -> String:
	return CASES[part].title

func brief(part: int):
	var title := linked_title(part)
	world.technology.open_panel("Recovery interlock","Investigation incomplete",
		"Finish %s to release this ship part. The case file lists the evidence and the control station." % title)
	world.technology.add_choice(title,show_file.bind(part))

func inspect(site: int):
	var pair := stations[site-first_site]
	var ui = world.technology
	var id: int = ui.goals.case_objective(pair.x)
	ui.goals.discover(id,pair.x==graywater_case or not ui.goals.known(ui.goals.objective))
	if waypoint_site==site: clear_waypoint()
	if pair.y<0:
		show_terminal(pair.x)
		return
	var next := state(pair.x)
	next.evidence |= 1<<pair.y
	write_state(pair.x,next)
	if pair.x==graywater_case:
		ui.robot.remind(station_info(pair.x,pair.y).text)
		if ui.goals.objective==id and not waypoint_target.is_finite():
			point_to_station(next_station(pair.x))
	else:
		show_note(pair.x,pair.y)

func show_note(case_index: int, clue_index: int):
	var ui = world.technology
	var info := station_info(case_index,clue_index)
	var encountered: bool = clue_index<0 or (state(case_index).evidence&(1<<clue_index))!=0
	var words: String = info.text if encountered else info.get("directions","Find this clue at the marked spot.")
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
		world.town_hud.show_waypoint("")
		return
	var on_map: bool = world.wall_map_open
	var outdoors: bool = world.disguise.outdoors() and world.alien.visible
	var offset: Vector3 = waypoint_target-world.alien.position
	var distance := Vector2(offset.x,offset.z).length()
	waypoint.visible = (on_map and world.wall_map_route) or (not on_map and outdoors and distance<22.0)
	waypoint.no_depth_test = on_map
	waypoint.pixel_size = .026 if on_map else .012
	if not outdoors or on_map:
		world.town_hud.show_waypoint("")
		return
	var compass := ["N","NE","E","SE","S","SW","W","NW"]
	var heading := posmod(roundi(atan2(offset.x,-offset.z)*4.0/PI),8)
	var range_text := "%d m %s" % [roundi(distance),compass[heading]] if distance>=3.0 else "Nearby"
	world.town_hud.show_waypoint(waypoint_name+" • "+range_text)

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
		ui.description.text = "Find clues around town to start more quests."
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
	for c in range(CASES.size()):
		sync_station(c)
