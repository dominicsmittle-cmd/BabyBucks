extends RefCounted

const Calendar := preload("res://TownCalendar.gd")
const Fish := preload("res://FishingCatch.gd")
const Plaza := preload("res://CommunityPlaza.gd")
const Hall := preload("res://HistoryHall.gd")
const Areas := preload("res://OuterAreas.gd")
const Cliffs := preload("res://NorthsideCliffs.gd")
const District := preload("res://WestDistricts.gd")

const COMMUNITY_DESK := Vector3(7.5,0,66.5)
const DERBY_DESK := Areas.PARK_DESK+Vector3(3.65,0,1.1)
const MUSEUM_DESK := Hall.DONATION_DESK+Vector3(0,0,-.7)
const PROJECT_NAMES := ["Plaza flower beds","Maple Lake pier upgrades","History Hall gallery lights"]
const PROJECT_COSTS := [2500,4500,6500]
const PROJECT_TEXT := [
	"Plant seasonal flowers beside the Community Plaza benches.",
	"Add pier lamps and improve the two Maple Lake fishing spots. Trophy fish will bite more often.",
	"Light up the museum’s donation gallery and add a plaque for its discoveries.",
]
const ARTIFACTS := [
	["Silver ferry token",District.GRAVE_GATE+Vector3(-4.0,0,-5.0),"Passengers paid with these before the bridge opened.",Color("#cad2d0")],
	["Maple regatta medal",Areas.PARK_DESK+Vector3(-6.0,0,2.8),"Maple Lake’s first race awarded this medal to a borrowed rowboat.",Color("#d9a259")],
	["Carved survey tile",District.RUIN_COURTS[1]+Vector3(2.25,0,1.3),"Its marks link the old garden to the town’s first water map.",Color("#a1b88e")],
]
const LEGENDS := [
	{
		"name":"The Lantern Line",
		"intro":"An old rescue map links three shelters. Help the town test the signal from both ends of the valley.",
		"sites":[
			["Check the Pinewatch lamp",Areas.FOREST_DESK+Vector3(4.3,0,1.3),"The ranger makes a new lens from your measurements. It needs a week to set."],
			["Test the summit relay",Cliffs.LOOKOUT+Vector3(5.8,0,2.8),"The new lens works. You send a test flash to Old Town. Give the keeper a week to log replies."],
			["Read the keeper’s reply",District.GRAVE_GATE+Vector3(6.0,0,-3.2),"The keeper logged two hikers using the signals to find the path. The Lantern Line is back in service."],
		],
		"reward":3600,
	},
	{
		"name":"The Lake That Remembered",
		"intro":"The museum found a water map with a missing inlet. Follow the survey markers and find out where the lake used to run.",
		"sites":[
			["Read the old water gauge",Areas.PARK_DESK+Vector3(6.8,0,4.0),"You record the waterline. The park keepers ask for a week of readings before comparing them."],
			["Compare the garden marker",District.RUIN_COURTS[0]+Vector3(2.7,0,1.5),"The dates line up. The museum will trace the old inlet from your notes this week."],
			["Open the survey capsule",Hall.DOOR+Vector3(4.3,0,3.0),"The new map shows how a buried inlet once fed Maple Lake. History Hall will keep your map beside the original."],
		],
		"reward":4200,
	},
]
const CHAPTER_WAIT := 7
const BUILD_DAYS := 2
const STATE_DEFAULTS := {
	"found":0, "donated":0, "projects":[0,0,0],
	"derby_month":-1, "derby_best":0, "derby_result":0, "derby_prize":0, "derby_wins":0, "championships":0,
	"legend_steps":[0,0], "legend_due":[0,0],
}

var world: Node3D
var state := STATE_DEFAULTS.duplicate(true)
var notices: Label3D
var derby_sign: Label3D
var artifact_sites: Array[Node3D] = []
var exhibits: Array[Node3D] = []
var project_props: Array[Node3D] = []
var flowers: Array[StandardMaterial3D] = []
var legend_sites: Array[Array] = []
var legend_rewards: Array[Node3D] = []

func setup(game: Node3D):
	world = game
	notices = signpost(COMMUNITY_DESK,"TOWN PROJECTS")
	derby_sign = signpost(DERBY_DESK,"FISHING DERBY")
	for i in range(ARTIFACTS.size()):
		var at: Vector3 = ARTIFACTS[i][1]
		var marker := field_node(at)
		world.room_piece(marker,Vector3(0,.16,0),Vector3(.39,.32,.32),Color("#857360"))
		relic(marker,Vector3(0,.40,0),i)
		artifact_sites.append(marker)
	for i in range(LEGENDS.size()):
		var sites: Array[Node3D] = []
		for step: Array in LEGENDS[i].sites:
			var marker := field_node(step[1])
			world.room_piece(marker,Vector3(0,.35,0),Vector3(.14,.7,.14),Color("#816c53"))
			world.room_piece(marker,Vector3(0,.74,0),Vector3(.44,.24,.19),Color("#e8b167"))
			sites.append(marker)
		legend_sites.append(sites)
	build_museum()
	build_projects()
	refresh_world()

func prop(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func field_node(at: Vector3) -> Node3D:
	var clear: Vector3 = world.clear_item_position(at)
	if clear.is_finite(): at = clear
	at.y = world.ground_height(at)
	return prop(world,at)

func signpost(at: Vector3, title: String) -> Label3D:
	var board := prop(world,at+Vector3(0,0,-.9))
	world.room_piece(board,Vector3(0,.56,0),Vector3(.13,1.12,.18),Color("#7e6149"))
	world.room_piece(board,Vector3(0,1.28,0),Vector3(1.62,.67,.16),Color("#46756e"))
	Hall.add_sign(board,Vector3(0,1.35,.12),title,26)
	Hall.add_sign(board,Vector3(0,1.10,.13),"",20)
	return board.get_child(-1) as Label3D

func relic(parent: Node3D, at: Vector3, id: int):
	var color: Color = ARTIFACTS[id][3]
	if id==2:
		world.room_piece(parent,at,Vector3(.25,.23,.10),color).rotation.z = -.15
	else:
		world.ball(at,Vector3(.27,.27,.11),color,parent)

func build_museum():
	var room: Node3D = world.business_rooms[world.HISTORY_HALL]
	var desk := prop(room,Hall.DONATION_DESK)
	world.room_piece(desk,Vector3(0,.41,0),Vector3(1.65,.82,.52),Color("#745645"))
	world.room_piece(desk,Vector3(0,.86,0),Vector3(1.80,.10,.68),Color("#a68a59"))
	Hall.add_sign(desk,Vector3(0,1.18,.08),"DONATIONS",24)
	for i in range(ARTIFACTS.size()):
		var at: Vector3 = Hall.DONATION_CASES[i]
		world.room_piece(room,at+Vector3(0,.35,0),Vector3(.86,.70,.69),Color("#745645"))
		world.room_piece(room,at+Vector3(0,.73,0),Vector3(.93,.10,.77),Color("#b8a389"))
		var item := prop(room,at)
		relic(item,Vector3(0,.94,0),i)
		Hall.add_sign(item,Vector3(-.32,1.17,.30),ARTIFACTS[i][0],18)
		exhibits.append(item)
	for i in range(LEGENDS.size()):
		var memento := prop(room,Vector3(-3.5+i*1.12,0,3.82))
		world.room_piece(memento,Vector3(0,.43,0),Vector3(.75,.86,.65),Color("#745645"))
		world.room_piece(memento,Vector3(0,1.0,0),Vector3(.35,.27,.23),Color("#e5bb73"))
		Hall.add_sign(memento,Vector3(0,1.39,.15),"Rescue lens" if i==0 else "Restored lake map",21)
		legend_rewards.append(memento)

func build_projects():
	for i in range(PROJECT_NAMES.size()): project_props.append(prop(world,Vector3.ZERO))
	for x in [-19.4,-11.3,18.65,25.2]:
		var at := Vector3(x,.7,71.55 if x<0.0 else 73.0)
		for j in range(5):
			var bloom: MeshInstance3D = world.ball(at+Vector3((j-2)*.31,.09,.79),Vector3(.23,.14,.22),Color.WHITE,project_props[0])
			flowers.append(bloom.material_override)
	for pier: Vector3 in Areas.LAKE_DOCKS:
		var lamp := prop(project_props[1],pier+Vector3(-1.0,.2,-1.05))
		world.room_piece(lamp,Vector3(0,.93,0),Vector3(.14,1.86,.14),Color("#765d49"))
		var cap: MeshInstance3D = world.room_piece(lamp,Vector3(0,1.91,0),Vector3(.35,.32,.36),Color("#f7cf85"))
		cap.material_override.emission_enabled = true
		cap.material_override.emission = Color("#ffd484")
	var room: Node3D = world.business_rooms[world.HISTORY_HALL]
	var gallery := project_props[2]
	gallery.reparent(room,false)
	for i in range(ARTIFACTS.size()):
		var light := OmniLight3D.new()
		gallery.add_child(light)
		light.position = Hall.DONATION_CASES[i]+Vector3(-.26,2.2,0)
		light.light_color = Color("#ffe7be")
		light.light_energy = .68
		light.omni_range = 2.5
	Hall.add_sign(gallery,Vector3(3.02,1.9,-4.30),"Gifts from our neighbors",26)

func refresh_world():
	var season := Calendar.season(world.day)
	for i in range(flowers.size()):
		flowers[i].albedo_color = [Color("#efa5bf"),Color("#f2cb5c"),Color("#db7c46"),Color("#f5eee1")][season].lerp(Color.WHITE,(i%3)*.13)
	for i in range(PROJECT_NAMES.size()):
		project_props[i].visible = project_finished(i)
	for i in range(ARTIFACTS.size()):
		artifact_sites[i].visible = not state.found&(1<<i)
		exhibits[i].visible = bool(state.donated&(1<<i))
	for i in range(LEGENDS.size()):
		for j in range(legend_sites[i].size()):
			legend_sites[i][j].visible = state.legend_steps[i]==j+1 and world.day>=state.legend_due[i]
		legend_rewards[i].visible = legend_finished(i)
	notices.text = "%s • Year %d" % [Calendar.SEASONS[season],Calendar.year(world.day)]
	var next := Calendar.days_to_derby(world.day)
	derby_sign.text = ("Championship open!" if Calendar.championship(Calendar.month(world.day)) else "Open for entries!") if next==0 else "Opens in %d days" % next

func next_day():
	settle_derby()
	refresh_world()

func offer_activity(activities) -> bool:
	if activities.near(COMMUNITY_DESK,1.9):
		activities.offer("Town projects & legends",show_community)
		return true
	if activities.near(DERBY_DESK,1.8):
		activities.offer("Maple Lake fishing derby",show_derby)
		return true
	for i in range(artifact_sites.size()):
		if artifact_sites[i].visible and activities.near(artifact_sites[i].position,1.28):
			activities.offer("Inspect a rare find",find_artifact.bind(i))
			return true
	for i in range(legend_sites.size()):
		for marker: Node3D in legend_sites[i]:
			if marker.visible and activities.near(marker.position,1.52):
				activities.offer(str(LEGENDS[i].sites[state.legend_steps[i]-1][0]),finish_chapter.bind(i))
				return true
	return false

func near_museum_desk(local: Vector3) -> bool:
	return local.distance_to(MUSEUM_DESK)<1.35

func close():
	world.technology.add_choice("Close",world.technology.close_panel)

func find_artifact(id: int):
	var marker := artifact_sites[id]
	if not marker.visible or not world.technology.outdoor_safe() or world.alien.position.distance_to(marker.position)>=1.3: return
	state.found |= 1<<id
	refresh_world()
	world.technology.open_panel(ARTIFACTS[id][0],"Rare discovery",ARTIFACTS[id][2]+" Bring it to the donation desk in History Hall.")
	close()

func at_museum() -> bool:
	return world.active_business==world.HISTORY_HALL and world.technology.field_safe() 		and near_museum_desk(world.alien.position-Hall.ROOM)

func show_museum():
	if not at_museum(): return
	var lines: PackedStringArray = []
	for i in range(ARTIFACTS.size()):
		if state.donated&(1<<i): lines.append(ARTIFACTS[i][0])
	var text := "Bring rare discoveries here for display. Look around Old Town, Maple Lake and the Overgrown Ruins."
	if not lines.is_empty(): text = "On display\n"+"\n".join(lines)
	world.technology.open_panel("History Hall", "Discoveries donated  %d / %d" % [lines.size(),ARTIFACTS.size()],text)
	for i in range(ARTIFACTS.size()):
		if state.found&(1<<i) and not state.donated&(1<<i):
			world.technology.add_choice("Donate "+ARTIFACTS[i][0],donate.bind(i))
	close()

func donate(id: int):
	if not at_museum() or not state.found&(1<<id) or state.donated&(1<<id): return
	state.donated |= 1<<id
	refresh_world()
	show_museum()

func show_community():
	var ui = world.technology
	var days := Calendar.days_to_derby(world.day)
	var derby := "The Maple Lake derby is open." if days==0 else "The Maple Lake derby opens in %d days." % days
	ui.open_panel("Community desk",notices.text,derby)
	ui.add_choice("Fund town projects",show_projects)
	ui.add_choice("Legendary quests",show_legends)
	close()

func project_finished(id: int) -> bool:
	return state.projects[id]>0 and world.day>=state.projects[id]

func show_projects():
	var ui = world.technology
	ui.open_panel("Town projects","Cash  $%.2f" % world.recycling_cash,"Choose a project to see what it builds.")
	for i in range(PROJECT_NAMES.size()):
		var status := "  ✓" if project_finished(i) else ("  •  Building" if state.projects[i]>0 else "")
		ui.add_choice(PROJECT_NAMES[i]+status,show_project.bind(i))
	ui.add_choice("Back",show_community)

func show_project(id: int):
	var ui = world.technology
	var due: int = state.projects[id]
	var subtitle := "Built" if project_finished(id) else ("Ready on day %d" % due if due>0 else "Cost  $%d" % (PROJECT_COSTS[id]/100))
	ui.open_panel(PROJECT_NAMES[id],subtitle,PROJECT_TEXT[id])
	if due==0:
		ui.add_choice("Fund project  •  $%d" % (PROJECT_COSTS[id]/100),fund_project.bind(id),world.cash_cents()<PROJECT_COSTS[id])
	ui.add_choice("Back",show_projects)

func fund_project(id: int):
	if not world.technology.outdoor_safe() or not world.town_activities.near(COMMUNITY_DESK,1.9): return
	if state.projects[id]>0 or not world.town_economy.spend(PROJECT_COSTS[id]): return
	state.projects[id] = world.day+BUILD_DAYS
	show_project(id)

func at_derby() -> bool:
	return world.technology.outdoor_safe() and world.town_activities.near(DERBY_DESK,1.8)

func derby_rivals(month: int) -> Array[int]:
	var offset := (month%6)*45
	if Calendar.championship(month): offset += 450
	return [1260+offset,1960+offset,2570+offset]

func derby_place(month: int, grams: int) -> int:
	var rank := 1
	for rival in derby_rivals(month):
		if grams<=rival: rank += 1
	return rank

func settle_derby():
	var entered: int = state.derby_month
	if entered<0 or entered==Calendar.month(world.day): return
	if state.derby_best>0:
		var rank := derby_place(entered,state.derby_best)
		state.derby_result = rank
		state.derby_prize += ([1800,1000,550,0] if Calendar.championship(entered) else [900,500,275,0])[rank-1]
		if rank==1:
			if Calendar.championship(entered): state.championships += 1
			else: state.derby_wins += 1
	state.derby_month = -1
	state.derby_best = 0

func show_derby():
	if not at_derby(): return
	settle_derby()
	var month := Calendar.month(world.day)
	var title := "Maple Lake Championship" if Calendar.championship(month) else "Maple Lake Derby"
	var ui = world.technology
	var status := "%s • Month %d" % [notices.text,month%Calendar.MONTHS_PER_YEAR+1]
	var words := "Opens in %d days. Come back with a rod and bait." % Calendar.days_to_derby(world.day)
	if Calendar.derby_open(world.day):
		words = "Enter free and fish from either Maple Lake pier. Your heaviest catch is entered automatically."
		if state.derby_month==month:
			words = "Fish from either Maple Lake pier before day %d ends." % ((month+1)*Calendar.DAYS_PER_MONTH)
			if state.derby_best>0:
				words += "\nBest %.2f kg  •  Place %d" % [state.derby_best/1000.0,derby_place(month,state.derby_best)]
		if state.derby_month!=month and not world.fishing_pole: words += "\nGet a rod at Bait & Tackle to enter."
	if state.derby_result>0: words += "\nLast result  #%d" % state.derby_result
	if state.derby_wins>0 or state.championships>0:
		words += "\nWins  %d monthly  •  %d annual" % [state.derby_wins,state.championships]
	ui.open_panel(title,status,words)
	if Calendar.derby_open(world.day) and state.derby_month!=month:
		ui.add_choice("Enter competition",enter_derby,not world.fishing_pole)
	if state.derby_prize>0: ui.add_choice("Collect  $%.2f" % (state.derby_prize/100.0),collect_prize)
	close()

func enter_derby():
	if not at_derby() or not world.fishing_pole or not Calendar.derby_open(world.day): return
	settle_derby()
	if state.derby_month>=0: return
	state.derby_month = Calendar.month(world.day)
	show_derby()

func record_fish(fish: int, dock: int) -> bool:
	if dock<Fish.RIVER_DOCKS or dock>=Fish.BOG_FIRST_DOCK or not Calendar.derby_open(world.day): return false
	if state.derby_month!=Calendar.month(world.day): return false
	var grams := Fish.weight_of(fish)
	if grams<=state.derby_best: return false
	state.derby_best = grams
	return true

func collect_prize():
	if not at_derby() or state.derby_prize<=0: return
	world.recycling_cash = (world.cash_cents()+state.derby_prize)/100.0
	state.derby_prize = 0
	world.refresh_recycling_hud()
	show_derby()

func show_legends():
	var ui = world.technology
	ui.open_panel("Legendary quests","","Each story unfolds over three weeks. Follow each lead when it’s ready.")
	for i in range(LEGENDS.size()):
		ui.add_choice(LEGENDS[i].name+("  ✓" if legend_finished(i) else ""),show_legend.bind(i))
	ui.add_choice("Back",show_community)

func show_legend(id: int, at_board: bool = true):
	var ui = world.technology
	var step: int = state.legend_steps[id]
	var words: String = LEGENDS[id].intro
	if step>0:
		var details := legend_step(id)
		words = details.label
		if details.has("bring"): words += "\n"+details.bring
	ui.open_panel(LEGENDS[id].name,"Legendary quest",words)
	if at_board:
		if step==0: ui.add_choice("Start quest",accept_legend.bind(id))
		ui.add_choice("Back",show_legends)
	else:
		close()

func accept_legend(id: int):
	if not world.technology.outdoor_safe() or not world.town_activities.near(COMMUNITY_DESK,1.9): return
	if state.legend_steps[id]!=0: return
	state.legend_steps[id] = 1
	state.legend_due[id] = world.day
	var goals = world.technology.goals
	goals.discover(goals.LEGEND_START+id,true)
	refresh_world()
	show_legend(id)

func finish_chapter(id: int):
	if not world.technology.outdoor_safe(): return
	var step: int = state.legend_steps[id]-1
	if step not in range(LEGENDS[id].sites.size()) or world.day<state.legend_due[id]: return
	if world.alien.position.distance_to(legend_sites[id][step].position)>=1.56: return
	state.legend_steps[id] += 1
	state.legend_due[id] = world.day+CHAPTER_WAIT if not legend_finished(id) else 0
	if legend_finished(id) and not world.lan_coop.is_guest():
		world.recycling_cash = (world.cash_cents()+int(LEGENDS[id].reward))/100.0
		world.refresh_recycling_hud()
	refresh_world()
	var title := "Quest complete" if legend_finished(id) else "Chapter %d of %d" % [step+1,LEGENDS[id].sites.size()]
	world.technology.open_panel(LEGENDS[id].name,title,LEGENDS[id].sites[step][2])
	close()

func legend_finished(id: int) -> bool:
	return state.legend_steps[id]>LEGENDS[id].sites.size()

func legend_step(id: int) -> Dictionary:
	var next: int = state.legend_steps[id]-1
	if legend_finished(id): return {"label":"Quest complete"}
	if next<0: return {"label":"Visit the community desk","at":COMMUNITY_DESK}
	var wait: int = state.legend_due[id]-world.day
	if wait>0:
		return {"label":"Next chapter opens on day %d" % state.legend_due[id],"bring":"%d days to go." % wait}
	return {"label":LEGENDS[id].sites[next][0],"at":legend_sites[id][next].position}

func snapshot() -> Dictionary:
	return state.duplicate(true)

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	for key in STATE_DEFAULTS:
		if typeof(data.get(key,STATE_DEFAULTS[key]))!=typeof(STATE_DEFAULTS[key]): return false
	var count := 1<<ARTIFACTS.size()
	var found: int = data.get("found",0)
	var donated: int = data.get("donated",0)
	if found not in range(count) or donated not in range(count) or donated&~found: return false
	var projects: Array = data.get("projects",STATE_DEFAULTS.projects)
	if projects.size()!=PROJECT_NAMES.size(): return false
	for due in projects:
		if not due is int or (due!=0 and (due<=BUILD_DAYS or due>day+BUILD_DAYS)): return false
	var month: int = data.get("derby_month",-1)
	var grams: int = data.get("derby_best",0)
	if month!=-1 and (month!=Calendar.month(day) or not Calendar.derby_open(day)): return false
	if grams!=0 and (month==-1 or grams<Fish.GRAM_RANGES[0].x or grams>Fish.GRAM_RANGES[-1].y): return false
	if data.get("derby_result",0) not in range(5): return false
	if data.get("derby_prize",0)<0 or data.get("derby_wins",0)<0 or data.get("championships",0)<0: return false
	var steps: Array = data.get("legend_steps",STATE_DEFAULTS.legend_steps)
	var deadlines: Array = data.get("legend_due",STATE_DEFAULTS.legend_due)
	if steps.size()!=LEGENDS.size() or deadlines.size()!=LEGENDS.size(): return false
	for i in range(LEGENDS.size()):
		var last: int = LEGENDS[i].sites.size()
		var step: Variant = steps[i]
		var due: Variant = deadlines[i]
		if not step is int or not due is int or step not in range(last+2): return false
		if step==0 or step>last:
			if due!=0: return false
		elif due<1 or due>day+(CHAPTER_WAIT if step>1 else 0):
			return false
	return true

func restore(data: Dictionary):
	state = STATE_DEFAULTS.duplicate(true)
	for key in state:
		if data.has(key): state[key] = data[key].duplicate() if data[key] is Array else data[key]
	refresh_world()
