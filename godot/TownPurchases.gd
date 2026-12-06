extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const Auction := preload("res://AuctionHouse.gd")
const Hall := preload("res://HistoryHall.gd")
const NAMING_DESK := Vector3(13.0,0,78.5)
const DEALER := Vector3(-86,0,16.85)
const MECHANIC := 3
const SAFE_COUNTER := Vector3(2.88,0,-1.82)
const FILE_DESK := (Vector3(-231,0,-56.4)+WorldExpansion.OLD_TOWN_SHIFT)
const PROPERTY_AREAS := ["the west edge of Old Town","the river trail east of the Old Bridge"]
const PROPERTY_SITES := [(Vector3(-189,0,-62.5)+WorldExpansion.OLD_TOWN_SHIFT),(Vector3(-187,0,-15.0)+WorldExpansion.OLD_TOWN_SHIFT)]
const PROPERTY_CLUES := [Vector3(3.65,0,-.10),Vector3(-3.65,0,-.10)]
const PROPERTY_NAMES := ["Old Pump Shed","Ferry Waiting Room"]
const NAME_SITES := ["Park Bench","West Fishing Pier","Community Center"]
const NAME_SUFFIXES := [" Bench"," Pier"," Community Center"]
const NAME_PRICES := [1200,2400,4200]
const MAX_NAME := 18
const SAFE_FEE := 100
const FURNITURE := ["Wandering side table","Restless footstool","Midnight lamp"]
const FURNITURE_PRICES := [225,185,275]
const FURNITURE_SPOTS := [Vector3(-2.07,.10,.32),Vector3(-2.10,.10,1.04),Vector3(-1.64,.10,1.64)]
const EMPTY := {"names":["","",""],"owns":0,"selected":-1,"position":0,"night_day":0,"property_steps":[0,0]}

var world: Node3D
var state := EMPTY.duplicate(true)
var signs: Array = [[],[],[]]
var original_names := {}
var furniture: Array[Node3D] = []
var properties: Array[Node3D] = []
var gates: Array[Node3D] = []
var clocks: Array[Node3D] = []
var last_day := 0

static func mark_sign(sign: Label3D, index: int):
	sign.add_to_group("nameable_town_sign")
	sign.set_meta("naming_index",index)
	sign.set_meta("naming_font",sign.font_size)

static func add_property_buildings(game: Node3D):
	for index in range(PROPERTY_SITES.size()):
		var at: Vector3 = PROPERTY_SITES[index]+Vector3(0,0,-2.25)
		game.box(at+Vector3(0,1.06,0),Vector3(4.85,2.12,3.3),Color("#8e806d") if index==0 else Color("#b19175"))
		game.box(at+Vector3(0,2.20,0),Vector3(5.18,.24,3.75),Color("#52696a"))
		game.district_art.door(game,game,at+Vector3(0,1.03,1.72),Color("#604d4a"))
		for side in [-1.5,1.5]:
			game.box(at+Vector3(side,1.16,1.72),Vector3(.64,.58,.085),Color("#7c999d"))
		game.destination_sign(PROPERTY_NAMES[index].to_upper(),at+Vector3(0,1.93,1.75),24)

func setup(game: Node3D):
	world = game
	for label in world.get_tree().get_nodes_in_group("nameable_town_sign"):
		if not world.is_ancestor_of(label): continue
		signs[label.get_meta("naming_index")].append(label)
		original_names[label] = label.text
	Hall.add_sign(world,NAMING_DESK+Vector3(0,1.53,-.64),"NAME A LANDMARK",24)
	Hall.add_sign(world,DEALER+Vector3(0,1.53,-.85),"SECONDHAND FURNITURE",24)
	Hall.add_sign(world,FILE_DESK+Vector3(0,1.38,-.70),"ARCHIVE DROP-OFF",23)
	var counter: Node3D = world.business_rooms[MECHANIC]
	Hall.add_sign(counter,SAFE_COUNTER+Vector3(0,1.44,-.60),"SAFE SERVICE",22)
	for i in range(FURNITURE.size()):
		furniture.append(prop(world.interior_room,Vector3.ZERO))
		build_furniture(furniture[i],i)
		build_furniture(prop(world,DEALER+Vector3((i-1)*.84,.10,-1.5)),i)
	for i in range(PROPERTY_SITES.size()):
		var at: Vector3 = PROPERTY_SITES[i]
		var sign := prop(world,at+Vector3(1.65,0,-.12))
		Hall.add_sign(sign,Vector3(0,1.26,0),"",23)
		properties.append(sign)
		var gate := prop(world,at+Vector3(0,0,-.47))
		for y in [.62,1.28]:
			world.room_piece(gate,Vector3(0,y,0),Vector3(1.38,.17,.09),Color("#a7815b"))
		gates.append(gate)
		var clue := prop(world,at+PROPERTY_CLUES[i]+Vector3(0,0,-.60))
		world.room_piece(clue,Vector3(0,.23,0),Vector3(.74,.46,.57),Color("#9b7759"))
		world.room_piece(clue,Vector3(0,.41,.29),Vector3(.33,.08,.035),Color("#eed39b"))
		clocks.append(clue)
	last_day = world.day
	refresh()

func prop(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func build_furniture(root: Node3D, id: int):
	var wood := Color("#855f52")
	match id:
		0,1:
			var height := .55 if id==0 else .24
			for x in [-.22,.22]:
				for z in [-.17,.17]:
					world.room_piece(root,Vector3(x,height*.5,z),Vector3(.075,height,.075),wood)
			world.room_piece(root,Vector3(0,height,0),Vector3(.62,.13,.52),wood if id==0 else Color("#9b617b"))
		2:
			world.room_piece(root,Vector3(0,.04,0),Vector3(.35,.08,.31),wood)
			world.room_piece(root,Vector3(0,.32,0),Vector3(.063,.60,.063),wood)
			world.ball(Vector3(0,.63,0),Vector3(.42,.24,.39),Color("#f7bc78"),root)

func refresh():
	for i in range(signs.size()):
		var custom: String = state.names[i]
		for sign: Label3D in signs[i]:
			sign.text = original_names[sign] if custom.is_empty() else custom+NAME_SUFFIXES[i]
			var size: int = sign.get_meta("naming_font",sign.font_size)
			sign.font_size = size if custom.is_empty() else mini(31,size)
	refresh_properties()
	refresh_furniture()

func refresh_properties():
	for i in range(properties.size()):
		var owned: bool = world.auction.owns_deed(i)
		properties[i].get_child(0).text = "OWNED" if owned else "DEED AT AUCTION"
		gates[i].visible = not owned
		clocks[i].visible = owned and state.property_steps[i]==1

func refresh_furniture():
	for i in range(furniture.size()):
		furniture[i].visible = world.starter_home and state.selected==i
		furniture[i].position = FURNITURE_SPOTS[state.position]
		furniture[i].rotation.y = float(state.position)*.7

func sync_day():
	var day: int = world.day
	if day==last_day: return
	last_day = day
	if state.selected<0 or state.night_day>=day: return
	var rng := RandomNumberGenerator.new()
	rng.seed = day*8339+state.selected*391+694
	if rng.randi_range(0,2)==0:
		state.position = (state.position+rng.randi_range(1,FURNITURE_SPOTS.size()-1))%FURNITURE_SPOTS.size()
	state.night_day = day
	refresh_furniture()

func nearby(at: Vector3, radius: float = 1.65) -> bool:
	return world.technology.outdoor_safe() and world.town_activities.near(at,radius)

func offer_activity(activities) -> bool:
	if activities.near(NAMING_DESK,1.65):
		activities.offer("Name a landmark",show_naming)
	elif activities.near(DEALER,1.65):
		activities.offer("Cursed furniture",show_furniture)
	elif world.auction.state.document==1 and activities.near(FILE_DESK,1.65):
		activities.offer("Ask about the Graywater file",show_document)
	else:
		for i in range(PROPERTY_SITES.size()):
			if activities.near(PROPERTY_SITES[i],1.65):
				activities.offer("Inspect "+PROPERTY_NAMES[i],show_property.bind(i))
				return true
			if clocks[i].visible and activities.near(PROPERTY_SITES[i]+PROPERTY_CLUES[i],1.65):
				activities.offer("Check the old lockbox",show_lockbox.bind(i))
				return true
		return false
	return true

func safe_reachable() -> bool:
	return world.active_business==MECHANIC and world.technology.field_safe() \
		and world.alien.position.distance_to(world.business_rooms[MECHANIC].position+SAFE_COUNTER)<1.6

func offer_safe(activities) -> bool:
	if not safe_reachable() or world.auction.state.safe_week<0: return false
	activities.offer("Open the locked safe",show_safe)
	return true

func show_naming():
	if not nearby(NAMING_DESK): return
	var ui = world.technology
	ui.open_panel("Naming rights","","Choose a landmark. Your name will appear on its sign.")
	for i in range(NAME_SITES.size()):
		var name: String = state.names[i]
		ui.add_choice(NAME_SITES[i]+("  •  "+world.auction.money(NAME_PRICES[i]) if name.is_empty() else "  •  "+name),choose_name.bind(i),not name.is_empty())
	ui.add_choice("Close",ui.close_panel)

func clean_name(proposed: String) -> String:
	var name := proposed.strip_edges()
	if name.length()>MAX_NAME: return ""
	for i in range(name.length()):
		var code := name.unicode_at(i)
		if code<32 or code==127: return ""
	return name

func choose_name(index: int):
	if not nearby(NAMING_DESK) or not state.names[index].is_empty(): return
	var ui = world.technology
	ui.open_panel(NAME_SITES[index],world.auction.money(NAME_PRICES[index]),"Type the name you’d like on the sign.")
	var entry := LineEdit.new()
	entry.placeholder_text = "Up to %d characters" % MAX_NAME
	entry.max_length = MAX_NAME
	entry.custom_minimum_size.y = 50
	entry.virtual_keyboard_enabled = true
	entry.add_theme_font_size_override("font_size",22)
	ui.actions.add_child(entry)
	var submit: Callable = func(): buy_name(index,entry.text)
	ui.add_choice("Buy naming rights",submit,world.cash_cents()<NAME_PRICES[index])
	entry.text_submitted.connect(func(_value: String): submit.call())
	ui.add_choice("Back",show_naming)

func buy_name(index: int, proposed: String):
	if not nearby(NAMING_DESK) or not state.names[index].is_empty(): return
	var name := clean_name(proposed)
	if name.is_empty() or not world.town_economy.spend(NAME_PRICES[index]): return
	state.names[index] = name
	refresh()
	var ui = world.technology
	ui.open_panel("Sign updated",name+NAME_SUFFIXES[index],"Visit the landmark to see your name.")
	ui.add_choice("Back",show_naming)

func show_furniture():
	if not nearby(DEALER): return
	var ui = world.technology
	ui.open_panel("Cursed furniture","","Fine used furniture. The dealer strongly recommends checking where you left it before bed.")
	for id in range(FURNITURE.size()):
		var owned: bool = bool(state.owns&(1<<id))
		var suffix: String = "At home" if state.selected==id else ("Owned" if owned else world.auction.money(FURNITURE_PRICES[id]))
		ui.add_choice("%s  •  %s" % [FURNITURE[id],suffix],show_furniture_item.bind(id),state.selected==id)
	ui.add_choice("Close",ui.close_panel)

func show_furniture_item(id: int):
	if not nearby(DEALER): return
	var ui = world.technology
	var owned: bool = bool(state.owns&(1<<id))
	var words := "Already paid for. Display this piece in your tent." if owned else "Buy it and we’ll put it inside your tent. No delivery charge."
	if not world.starter_home: words = "Collect your tent at House Co before buying furniture."
	ui.open_panel(FURNITURE[id],"Owned" if owned else world.auction.money(FURNITURE_PRICES[id]),words)
	ui.add_choice("Display at home" if owned else "Buy and display",pick_furniture.bind(id),not world.starter_home or (not owned and world.cash_cents()<FURNITURE_PRICES[id]))
	ui.add_choice("Back",show_furniture)

func pick_furniture(id: int):
	if not nearby(DEALER) or not world.starter_home or state.selected==id: return
	if not state.owns&(1<<id) and not world.town_economy.spend(FURNITURE_PRICES[id]): return
	state.owns |= 1<<id
	state.selected = id
	state.position = 0
	state.night_day = world.day
	refresh_furniture()
	show_furniture()

func show_property(index: int):
	if not nearby(PROPERTY_SITES[index]): return
	var ui = world.technology
	var owned: bool = world.auction.owns_deed(index)
	var words := "A deed for this property comes up at the Plaza Auction House."
	if owned:
		words = [
			["An old pegboard hangs over a dried-out pump. The previous owner left a note by the handle.",
				"The note reads, ‘After the last shift I left my badge in the little box east of the shed.’",
				"The shed belongs to you. The pumping crew’s badge is in your collection."],
			["The old ferry timetable is still legible. Someone scratched a note in the wood.",
				"The note reads, ‘When the ferry stops, the brass key goes in the box west of the waiting room.’",
				"The waiting room belongs to you. The ferry keeper’s key is in your collection."],
		][index][state.property_steps[index]]
	ui.open_panel(PROPERTY_NAMES[index],"Yours" if owned else "Abandoned property",words)
	if owned and state.property_steps[index]==0: ui.add_choice("Read the note",read_property.bind(index))
	ui.add_choice("Close",ui.close_panel)

func read_property(index: int):
	if not nearby(PROPERTY_SITES[index]) or not world.auction.owns_deed(index) or state.property_steps[index]!=0: return
	state.property_steps[index] = 1
	refresh_properties()
	show_property(index)

func show_lockbox(index: int):
	if not nearby(PROPERTY_SITES[index]+PROPERTY_CLUES[index]) or not world.auction.owns_deed(index) or state.property_steps[index]!=1: return
	state.property_steps[index] = 2
	var prize := Auction.SHED_TROPHY+index
	world.auction.add_collectible(prize)
	refresh_properties()
	var ui = world.technology
	ui.open_panel(Auction.LOTS[prize][0],"Added to your collection","The old lockbox gives way. A dry cloth has kept its contents in surprisingly good shape.")
	ui.add_choice("Close",ui.close_panel)

func show_safe():
	if not safe_reachable() or world.auction.state.safe_week<0: return
	var ui = world.technology
	ui.open_panel("The locked safe","Auto shop","The mechanic can open your auction safe for $1.")
	ui.add_choice("Open the safe • $1",open_safe,world.cash_cents()<SAFE_FEE)
	ui.add_choice("Close",ui.close_panel)

func safe_contents(cycle: int) -> int:
	var roll := (cycle*7+3)%10
	return 0 if roll<2 else (1 if roll<5 else 2)

func open_safe():
	if not safe_reachable() or world.auction.state.safe_week<0 or not world.town_economy.spend(SAFE_FEE): return
	var outcome := safe_contents(world.auction.state.safe_week)
	world.auction.state.safe_week = -1
	var title: String
	var words: String
	match outcome:
		0:
			title = "An envelope full of cash"
			words = "The mechanic counts out $80 from a brittle payroll envelope."
			world.auction.reward(8000)
		1:
			title = "A sealed government file"
			words = "The file marks an old Graywater relay on a survey map. Ask at the archive drop-off outside History Hall."
			world.auction.state.document = maxi(1,world.auction.state.document)
			if world.auction.state.document==2: words = "It’s a copy of the Graywater file you already took to History Hall."
		_:
			title = "A single rubber duck"
			words = "The mechanic leans in. The duck squeaks. It’s now part of your collection."
			world.auction.add_collectible(Auction.DUCK)
	var ui = world.technology
	ui.open_panel(title,"Safe opened",words)
	ui.add_choice("Close",ui.close_panel)

func show_document():
	if not nearby(FILE_DESK) or world.auction.state.document!=1: return
	world.auction.state.document = 2
	world.auction.add_collectible(Auction.RELAY_TOKEN)
	var ui = world.technology
	ui.open_panel("The Graywater file","History Hall","The archivist finds an old relay token in the file’s lining. The log says the bog siren was a test signal, and someone left it transmitting after the last ferry.")
	ui.add_choice("Close",ui.close_panel)

func snapshot() -> Dictionary:
	return state.duplicate(true)

func valid_snapshot(data: Variant, day: int, deeds: int) -> bool:
	if not data is Dictionary: return false
	for key in EMPTY:
		if typeof(data.get(key,EMPTY[key]))!=typeof(EMPTY[key]): return false
	var names: Array = data.get("names",EMPTY.names)
	if names.size()!=NAME_SITES.size(): return false
	for name in names:
		if not name is String or clean_name(name)!=name: return false
	var owns: int = data.get("owns",0)
	var selected: int = data.get("selected",-1)
	if owns not in range(1<<FURNITURE.size()) or selected not in range(-1,FURNITURE.size()): return false
	if selected>=0 and not owns&(1<<selected): return false
	if data.get("position",0) not in range(FURNITURE_SPOTS.size()) or data.get("night_day",0) not in range(day+1): return false
	var steps: Array = data.get("property_steps",EMPTY.property_steps)
	if steps.size()!=PROPERTY_SITES.size(): return false
	for i in range(steps.size()):
		if not steps[i] is int or steps[i] not in range(3) or (steps[i]>0 and not deeds&(1<<i)): return false
	return true

func restore(data: Dictionary):
	state = EMPTY.duplicate(true)
	state.merge(data.duplicate(true),true)
	last_day = world.day
	refresh()
