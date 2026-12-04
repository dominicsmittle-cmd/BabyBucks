extends RefCounted

const Districts := preload("res://WestDistricts.gd")
const QUARRY_DESK := Vector3(-74.4,0,94.4)
const RUINS_DESK := Vector3(-116.2,0,-139.3)
const CISTERN := Vector3(-91,0,-164)
const SAMPLE_NAMES := ["Copper seam", "Fossil shelf", "Quartz pocket"]
const SAMPLES := ["copper sample", "fossil sample", "quartz sample"]
const RELIC_SPOTS := [Vector3(-108,0,-149), Vector3(-119,0,-155), Vector3(-101,0,-164)]
const RELIC_NAMES := ["Water wheel", "Bell post", "Canal gate"]
const INSCRIPTIONS := [
	"Water wheel • Open the gate first, then let the wheel turn.",
	"Bell post • Ring once the wheel has turned.",
	"Canal gate • Draw water before anything else.",
]
const ALL_RELICS := 7
const RUINS_ARCHIVE := Vector3(-112.9,0,-139.4)
const ROUTE_NAMES := [
	["Clock tower","Market well","Stone bridge"],
	["Pump court","Sunken garden","Watchtower"],
]
const ROUTE_NOTES := [
	["Before clocks were common, this bell told the bakers when to start and ferry crews when to tie up.",
	 "Every house had a mark on the well. When the water ran low, neighbors took turns hauling barrels uphill.",
	 "The bridge replaced the old ferry. Its lowest stones still carry the waterworks crew’s mason marks."],
	["The pump’s brass plate lists four families who took turns keeping the market well full.",
	 "The garden’s stone channels caught water from the pump. The darkest grooves still fill when it rains.",
	 "A watchkeeper used the iron bell to signal floods to Old Town. A rubbing preserves the warning symbols."],
]

var world: Node3D
var quarry_step := 0
var quarry_paid_day := 0
var ruins_started := false
var relics := 0
var cistern_open := false
var ruins_paid := false
var cistern_lid: Node3D
var tour_started := [false,false]
var tour_masks := [0,0]
var tour_paid := [false,false]

func setup(game: Node3D):
	world = game
	var notes = world.technology
	var quarry: Node3D = notes.add_site("quarry_desk", QUARRY_DESK, "", "quarry_desk")
	var ruins: Node3D = notes.add_site("ruins_desk", RUINS_DESK, "", "ruins_desk")
	add_attendant(quarry,Color("#ae784a"))
	add_attendant(ruins,Color("#668477"))
	var ramp := Districts.spiral_route()
	for i in range(Districts.QUARRY_SAMPLE_STEPS.size()):
		var at := ramp[Districts.QUARRY_SAMPLE_STEPS[i]]
		at.y = Districts.quarry_height(at)
		notes.add_site("quarry_sample_%d" % i, at, "Collect "+SAMPLES[i], "sample")
	for i in range(RELIC_SPOTS.size()):
		notes.add_site("ruins_relic_%d" % i, RELIC_SPOTS[i], "Read "+RELIC_NAMES[i].to_lower(), "relic")
	var cistern: Node3D = notes.add_site("ruins_cistern", CISTERN, "", "cistern")
	cistern_lid = cistern.get_node("Lid")
	setup_tour(notes,0,Districts.HISTORY_DESK,Districts.HISTORY_STOPS)
	setup_tour(notes,1,RUINS_ARCHIVE,Districts.RUIN_COURTS)
	refresh()

func tour_desk(index: int) -> String:
	return "history_desk" if index==0 else "ruins_archive"

func setup_tour(notes: RefCounted, index: int, start: Vector3, stops: Array):
	var desk := tour_desk(index)
	var label := "History Hall" if index==0 else "Restoration board"
	var stand: Node3D = notes.add_site(desk,start,"Talk to Mae" if index==0 else "Read the restoration board")
	world.room_piece(stand,Vector3(0,.56,0),Vector3(1.24,1.12,.48),Color("#7d6656"))
	world.room_piece(stand,Vector3(0,1.14,.05),Vector3(1.37,.13,.61),Color("#b89a74"))
	notes.set_site_marker(desk,label,2.13)
	if index==0: add_attendant(stand,Color("#8b666c"))
	for i in range(stops.size()):
		var id := "history_stop_%d" % i if index==0 else "ruins_rubbing_%d" % i
		var plaque: Node3D = notes.add_site(id,stops[i],"Read "+ROUTE_NAMES[index][i].to_lower() if index==0 else "Make a rubbing")
		world.room_piece(plaque,Vector3(0,.41,0),Vector3(.43,.82,.41),Color("#858476"))
		world.room_piece(plaque,Vector3(0,.89,.09),Vector3(.65,.145,.51),Color("#c1a673")).rotation.x = .22
		notes.set_site_marker(id,ROUTE_NAMES[index][i],1.30)

func add_attendant(desk: Node3D, shirt: Color):
	var person := Node3D.new()
	desk.add_child(person)
	person.position = Vector3(0,0,-.7)
	world.build_cozy_person(person,shirt)

func owns(id: String) -> bool:
	return id.begins_with("quarry_") or id.begins_with("ruins_") or id.begins_with("history_")

func ready(id: String) -> bool:
	match id:
		"history_desk","ruins_archive":
			var tour := 0 if id=="history_desk" else 1
			return not tour_paid[tour] and (tour==0 or ruins_paid)
		"quarry_desk": return quarry_step in [0, SAMPLE_NAMES.size()+1]
		"ruins_desk": return not ruins_started or (cistern_open and not ruins_paid)
		"ruins_cistern": return ruins_started and relics==ALL_RELICS and not cistern_open
	if id.begins_with("history_stop_") or id.begins_with("ruins_rubbing_"):
		var tour := 0 if id.begins_with("history_") else 1
		return tour_started[tour] and tour_masks[tour]&(1<<int(id.right(1)))==0
	if id.begins_with("quarry_sample_"):
		return quarry_step==int(id.right(1))+1
	if id.begins_with("ruins_relic_"):
		return ruins_started and not cistern_open and relics&(1<<int(id.right(1)))==0
	return false

func refresh():
	var notes = world.technology
	notes.points.quarry_desk.prompt = "Turn in quarry samples" if quarry_step>0 else (
		"Check tomorrow’s quarry survey" if quarry_paid_day==world.day else "Start quarry survey")
	notes.points.ruins_desk.prompt = "Return the waterworks ledger" if cistern_open else "Start ruins investigation"
	notes.points.ruins_cistern.prompt = "Work the cistern lock"
	cistern_lid.position = Vector3(1.25,.16,0) if cistern_open else Vector3.ZERO
	for i in range(tour_started.size()):
		var id := tour_desk(i)
		notes.points[id].prompt = "Turn in trail notes" if tour_masks[i]==ALL_RELICS else ("Talk to Mae" if i==0 else "Read the restoration board")

func objective(quarry: bool) -> String:
	if quarry:
		if quarry_step==0:
			return "Survey finished. Ask at the gate tomorrow for another shift." if quarry_paid_day==world.day else "Start at the survey desk beside the Quarry gate, east of Southside. Pays $6.50."
		if quarry_step>SAMPLE_NAMES.size(): return "All three samples collected. Follow the spiral back up and turn them in at the gate."
		return "Samples %d/3. Follow the amber stakes down the spiral to the %s." % [quarry_step-1,SAMPLE_NAMES[quarry_step-1].to_lower()]
	if ruins_paid: return "Investigation complete. The old waterworks ledger is back with the caretaker."
	if cistern_open: return "Take the waterworks ledger back to the caretaker by the Ruins trailhead."
	if not ruins_started: return "Start at the caretaker’s desk inside the Overgrown Ruins. Follow Ruins Trail north from Westwood Mall."
	if relics==ALL_RELICS: return "Use the three inscriptions to open the cistern at the far end of the trail."
	var remaining := PackedStringArray()
	for i in range(RELIC_NAMES.size()):
		if relics&(1<<i)==0: remaining.append(RELIC_NAMES[i])
	return "Read the inscriptions at the remaining trail sites. "+", ".join(remaining)+"."

func examine(id: String):
	if not ready(id): return
	var notes = world.technology
	if id in ["history_desk","ruins_archive"]:
		show_tour(0 if id=="history_desk" else 1)
		return
	if id.begins_with("history_stop_") or id.begins_with("ruins_rubbing_"):
		var tour := 0 if id.begins_with("history_") else 1
		var stop := int(id.right(1))
		tour_masks[tour] |= 1<<stop
		notes.show_story(ROUTE_NAMES[tour][stop],ROUTE_NOTES[tour][stop]+"\n\n"+tour_objective(tour))
		return
	match id:
		"quarry_desk":
			if quarry_step>0:
				quarry_step = 0
				quarry_paid_day = world.day
				world.recycling_cash = (world.cash_cents()+650)/100.0
				world.add_crate_stock(2,1,0.0)
				notes.show_story("Quarry survey complete","The foreman pays $6.50 and lets you keep a polished quartz collectible. Another survey opens tomorrow.")
			elif quarry_paid_day==world.day:
				notes.show_story("Quarry survey",objective(true))
			else:
				notes.open_panel("Quarry survey","$6.50 and a quartz collectible","Collect three marked samples on the spiral ramp and bring them back here. The cuts between levels are steep. Follow the amber stakes both ways.")
				notes.add_choice("Accept survey",start_quarry)
				notes.add_choice("Later",notes.close_panel)
		"ruins_desk":
			if cistern_open:
				ruins_paid = true
				world.recycling_cash = (world.cash_cents()+1000)/100.0
				world.add_crate_stock(2,1,0.0)
				notes.show_story("Ruins investigation complete","The ledger names the neighbors who built the old waterworks. The caretaker pays $10.00 for bringing it home and gives you a brass waterworks token.")
			else:
				notes.open_panel("Ruins investigation","Find the lost waterworks ledger","Read three inscriptions along the trail. Work the cistern lock using what they tell you, then bring the ledger back to this desk.")
				notes.add_choice("Accept investigation",start_ruins)
				notes.add_choice("Later",notes.close_panel)
		"ruins_cistern":
			notes.open_panel("Waterworks cistern","Set the three controls", "\n".join(INSCRIPTIONS))
			notes.add_choice("Gate → Wheel → Bell",try_cistern.bind(true))
			notes.add_choice("Wheel → Bell → Gate",try_cistern.bind(false))
			notes.add_choice("Bell → Gate → Wheel",try_cistern.bind(false))
			notes.add_choice("Back",notes.close_panel)
		_:
			var index := int(id.right(1))
			if id.begins_with("quarry_sample_"):
				quarry_step += 1
				notes.show_story(SAMPLE_NAMES[index],objective(true))
			else:
				relics |= 1<<index
				notes.show_story(RELIC_NAMES[index],INSCRIPTIONS[index]+"\n\n"+objective(false))

func tour_objective(index: int) -> String:
	if tour_paid[index]: return "Your notes are on display."
	if not tour_started[index]:
		return "Talk to Mae outside History Hall." if index==0 else "Return the waterworks ledger, then read the restoration board by the caretaker."
	if tour_masks[index]==ALL_RELICS:
		return "Take your notes back to Mae." if index==0 else "Bring all three rubbings back to the restoration board."
	var remaining := PackedStringArray()
	for i in range(3):
		if not (tour_masks[index]&(1<<i)): remaining.append(ROUTE_NAMES[index][i])
	return "Still to visit • "+", ".join(remaining)

func show_tour(index: int):
	var notes = world.technology
	var title := "Old Town heritage trail" if index==0 else "Waterworks restoration"
	if tour_paid[index] or (index==1 and not ruins_paid):
		notes.show_story(title,tour_objective(index))
		return
	if tour_started[index] and tour_masks[index]==ALL_RELICS:
		tour_paid[index] = true
		var pay := 550 if index==0 else 750
		world.recycling_cash = (world.cash_cents()+pay)/100.0
		world.add_crate_stock(2,1,0.0)
		notes.show_story(title,"Your field notes join the town archive. You earned $%.2f and a brass souvenir." % (pay/100.0))
		return
	if tour_started[index]:
		notes.show_story(title,tour_objective(index))
		return
	var words := "Mae needs notes from the clock tower, market well and bridge for History Hall’s new exhibit." if index==0 else "The ledger gives the locations of three worn carvings. Make rubbings in the pump court, sunken garden and watchtower."
	notes.open_panel(title,"$5.50 and a collectible" if index==0 else "$7.50 and a collectible",words)
	notes.add_choice("Start the trail",start_tour.bind(index))
	notes.add_choice("Later",notes.close_panel)

func start_tour(index: int):
	if tour_started[index] or (index==1 and not ruins_paid): return
	tour_started[index] = true
	world.technology.tracked_quest = "history" if index==0 else "restoration"
	world.technology.show_story("Trail started",tour_objective(index))

func start_quarry():
	if quarry_step!=0 or quarry_paid_day==world.day: return
	quarry_step = 1
	world.technology.tracked_quest = "quarry"
	world.technology.show_story("Quarry survey accepted",objective(true))

func start_ruins():
	if ruins_started: return
	ruins_started = true
	world.technology.tracked_quest = "ruins"
	world.technology.show_story("Ruins investigation accepted",objective(false))

func try_cistern(correct: bool):
	if not ready("ruins_cistern"): return
	var notes = world.technology
	if not correct:
		notes.show_story("The cistern stays shut","The controls reset. Read the plaques in your journal and try the cistern again.")
		return
	cistern_open = true
	refresh()
	notes.refresh_sites()
	notes.show_story("The cistern opens","The wheel turns, a bell rings once, and the old lock slides aside. You recover the waterworks ledger. Bring it back to the caretaker.")

func snapshot() -> Dictionary:
	return {"quarry_step":quarry_step,"quarry_paid_day":quarry_paid_day,
		"ruins_started":ruins_started,"relics":relics,"cistern_open":cistern_open,"ruins_paid":ruins_paid,
		"tour_started":tour_started.duplicate(),"tour_masks":tour_masks.duplicate(),"tour_paid":tour_paid.duplicate()}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	var limits := {"quarry_step":SAMPLE_NAMES.size()+1,"quarry_paid_day":day,"relics":ALL_RELICS}
	for field in limits:
		var value: Variant = data.get(field)
		if not value is int or value<0 or value>limits[field]: return false
	for field in ["ruins_started","cistern_open","ruins_paid"]:
		if not data.get(field) is bool: return false
	if data.quarry_step>0 and data.quarry_paid_day==day: return false
	if data.relics>0 and not data.ruins_started: return false
	if data.cistern_open and data.relics!=ALL_RELICS: return false
	if data.ruins_paid and not data.cistern_open: return false
	var started: Variant = data.get("tour_started",[false,false])
	var masks: Variant = data.get("tour_masks",[0,0])
	var paid: Variant = data.get("tour_paid",[false,false])
	for list: Variant in [started,masks,paid]:
		if not list is Array or list.size()!=2: return false
	for i in range(2):
		if not started[i] is bool or not paid[i] is bool or not masks[i] is int or masks[i] not in range(8): return false
		if (masks[i]>0 or paid[i]) and not started[i]: return false
		if paid[i] and masks[i]!=ALL_RELICS: return false
	return not started[1] or data.ruins_paid

func restore(data: Dictionary):
	quarry_step = data.get("quarry_step",0)
	quarry_paid_day = data.get("quarry_paid_day",0)
	ruins_started = data.get("ruins_started",false)
	relics = data.get("relics",0)
	cistern_open = data.get("cistern_open",false)
	ruins_paid = data.get("ruins_paid",false)
	tour_started = data.get("tour_started",[false,false]).duplicate()
	tour_masks = data.get("tour_masks",[0,0]).duplicate()
	tour_paid = data.get("tour_paid",[false,false]).duplicate()
	refresh()
