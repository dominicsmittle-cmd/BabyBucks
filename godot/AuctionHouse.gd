extends RefCounted

const Hall := preload("res://HistoryHall.gd")
const Fish := preload("res://FishingCatch.gd")
const Yard := preload("res://YardSales.gd")
const FRONT := Vector3(-9,0,80.1)
const ROOM := Vector3(75,0,347)
const DESK := Vector3(0,0,-1.45)
const SAFE := 0
const FIRST_DEED := 1
const LAST_DEED := 2
const FIRST_COLLECTIBLE := 3
const DUCK := 12
const RELAY_TOKEN := 13
const SHED_TROPHY := 14
const FERRY_TROPHY := 15
const FIRST_SALVAGE := 16
const FEE_PERCENT := 10
const CONSIGN_LIMIT := 3
const LOTS := [
	["Locked safe","Heavy for its size. The seller says there’s something inside.",2200,4000],
	["Deed to the Old Pump Shed","An abandoned lot in Old Town. The pegboard still has a note from its last owner.",3800,6500],
	["Deed to the Ferry Waiting Room","A boarded shelter beside the river. The deed includes everything the keeper left.",5500,8200],
	["Moon Dial","A watch showing phases of a moon nobody in town recognizes.",1600,3100],
	["First Derby Pennant","The only surviving pennant from Maple Lake’s first derby.",1250,2450],
	["Hand-Painted Film Reel","A one-of-a-kind loop from the old local cinema.",1400,2800],
	["Invisible collector’s edition","Complete set. Originally came in a box.",200,440],
	["Antique wireless wire","Definitely antique. Absolutely made of wire.",275,510],
	["Royal soup stone","Authenticated by a seller wearing a paper crown.",320,620],
	["Box of old film posters","A small collection of prints from local movies.",500,890],
	["Copper tackle tin","A fishing tin with the original badge.",580,960],
	["Oversized bus token","A commemorative token from the depot’s opening day.",450,800],
	["Rubber duck","It squeaks. The safe was stronger than the duck needed.",25,40],
	["Graywater relay token","A keepsake stamped with the archive's original call sign.",1300,1800],
	["Pump shed pressure badge","The former pumping crew’s badge, recovered with its log.",850,1100],
	["Brass ferry key","The ferry keeper kept this hidden below the old timetable.",900,1200],
	["Bus conductor’s clip","The magnet pulls an old steel ticket clip out of the dirt.",220,435],
	["Plaza market stamp","A steel stamp bears the mark of the plaza’s first market.",280,550],
	["Derby tackle badge","A steel badge commemorates a fishing derby from years ago.",360,695],
]
const BIDDERS := ["Bea","Milo","Wick","Ellis","Reese"]
const EMPTY := {"week":-1,"sold":0,"bids":[0,0,0,0,0],"queue":[],"cash":0,"stock":{},
	"safe_week":-1,"deeds":0,"document":0}

var world: Node3D
var state := EMPTY.duplicate(true)
var exterior_sign: Label3D
var audience: Node3D
var auction_clock_day := 0

static func build_exterior(game: Node3D):
	var origin := FRONT+Vector3(0,0,-3.18)
	game.box(origin+Vector3(0,1.35,0),Vector3(8.25,2.7,5.1),Color("#ba946b"))
	var roof := game.room_piece(game,origin+Vector3(0,2.85,0),Vector3(8.7,.26,5.54),Color("#5b5267")) as MeshInstance3D
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-2.42,2.42]:
		game.box(origin+Vector3(x,1.56,2.59),Vector3(1.37,.89,.13),Color("#729792"))
		game.box(origin+Vector3(x,1.56,2.68),Vector3(.06,.91,.045),Color("#f5ddad"))
	game.district_art.door(game,game,origin+Vector3(0,1.08,2.61),Color("#6a596b"))
	game.box(FRONT+Vector3(0,.09,.53),Vector3(2.8,.18,1.65),Color("#c2b29f"))
	game.destination_sign("AUCTION HOUSE",origin+Vector3(0,2.47,2.64),36)

static func build_room(game: Node3D, room: Node3D):
	room.position = ROOM
	game.room_piece(room,Vector3(0,-.06,0),Vector3(10,.12,9),Color("#c0a88d"))
	game.room_piece(room,Vector3(0,1.05,-4.46),Vector3(10,2.1,.15),Color("#d5b5a1"))
	game.room_piece(room,Vector3(-4.95,1.05,0),Vector3(.15,2.1,9),Color("#b39992"))
	game.room_piece(room,Vector3(0,.18,-3.07),Vector3(6.0,.34,2.12),Color("#846250"))
	game.room_piece(room,Vector3(0,.69,-2.48),Vector3(1.75,.75,.75),Color("#624c6d"))
	for x in [-2.55,2.55]:
		for z in [-.2,1.6]:
			game.room_piece(room,Vector3(x,.34,z),Vector3(2.18,.16,.54),Color("#856852"))
			game.room_piece(room,Vector3(x,.57,z+.25),Vector3(2.18,.44,.09),Color("#987762"))
	game.room_piece(room,Vector3(0,.015,1.27),Vector3(1.56,.025,5.9),Color("#8d565b"))
	Hall.add_sign(room,Vector3(0,2.24,-4.31),"PLAZA AUCTION HOUSE",32)
	Hall.add_sign(room,Vector3(0,.4,4.44),"EXIT",23)
	var broker := Node3D.new()
	room.add_child(broker)
	broker.position = Vector3(0,.35,-3.37)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14831
	game.build_cozy_person(broker,Color("#736187"),rng)
	var light := OmniLight3D.new()
	room.add_child(light)
	light.position = Vector3(0,3.1,-1.75)
	light.omni_range = 8.0
	light.light_energy = .9

static func walk(local: Vector3, step: Vector3) -> Vector3:
	var next := Vector3(clampf(local.x+step.x,-4.6,4.6),0,local.z)
	if floor_clear(next): local = next
	next = Vector3(local.x,0,clampf(local.z+step.z,-4.15,4.46))
	return next if floor_clear(next) else local

static func floor_clear(local: Vector3) -> bool:
	if local.z< -2.03 and absf(local.x)<3.13: return false
	if absf(absf(local.x)-2.55)<1.15 and (absf(local.z+.2)<.40 or absf(local.z-1.6)<.40): return false
	return true

func setup(game: Node3D):
	world = game
	Hall.add_sign(world,FRONT+Vector3(2.5,1.47,.25),"",25)
	exterior_sign = world.get_child(-1)
	var room: Node3D = world.business_rooms[world.AUCTION_HOUSE]
	audience = Node3D.new()
	room.add_child(audience)
	var rng := RandomNumberGenerator.new()
	rng.seed = 55122
	for i in range(2):
		var bidder := Node3D.new()
		audience.add_child(bidder)
		bidder.position = Vector3(-2.55 if i==0 else 2.55,0,.62)
		world.build_cozy_person(bidder,[Color("#6b886f"),Color("#a26962")][i],rng)
	sync_day()

func week(day: int) -> int:
	return (day-1)/7

func auction_day(day: int) -> bool:
	return day%7==0

func schedule(day: int) -> String:
	return "Auction today" if auction_day(day) else "Next auction • Day %d" % ((week(day)+1)*7)

func catalog(cycle: int) -> Array[int]:
	return [6+cycle%3,9+cycle%3,3+cycle%3,SAFE,FIRST_DEED+cycle%2]

func money(cents: int) -> String:
	return "$%.2f" % (cents/100.0)

func at_desk() -> bool:
	return world.active_business==world.AUCTION_HOUSE and world.technology.field_safe() \
		and (world.alien.position-ROOM).distance_to(DESK)<1.35

func reward(cents: int):
	world.recycling_cash = (world.cash_cents()+cents)/100.0
	world.refresh_recycling_hud()

func sync_day():
	var day: int = world.day
	if day==auction_clock_day: return
	auction_clock_day = day
	exterior_sign.text = schedule(day)
	audience.visible = auction_day(day)
	var cycle := week(day)
	var queued: Array = []
	for entry: Array in state.queue:
		if entry[0]>=cycle:
			queued.append(entry)
		else:
			# NPCs buy the consigned goods while the auction runs, even if the seller stays home.
			var base: int = consignment_value(entry[1],entry[2])
			var hammer_price := roundi(base*(.95+((entry[0]+entry[2])%5)*.085))
			state.cash += roundi(hammer_price*(100-FEE_PERCENT)/100.0)
	state.queue = queued
	if state.week!=cycle:
		state.week = cycle
		state.sold = 0
		state.bids = [0,0,0,0,0]

func show_counter():
	if not at_desk(): return
	sync_day()
	var ui = world.technology
	var words := "Bid against townspeople. Today’s consignments will settle tomorrow."
	if not auction_day(world.day):
		words = "%d of %d consignment slots used. Pick up your proceeds here after auction day." % [state.queue.size(),CONSIGN_LIMIT]
	ui.open_panel("Auction house",schedule(world.day),words)
	if auction_day(world.day):
		ui.add_choice("See today’s lots",show_lot.bind(0))
	else:
		ui.add_choice("Consign an item",show_sources,state.queue.size()>=CONSIGN_LIMIT)
		if state.cash>0: ui.add_choice("Collect "+money(state.cash),collect)
	ui.add_choice("Collection & deeds",show_collection.bind(0))
	ui.add_choice("Close",ui.close_panel)

func unavailable(lot: int, slot: int) -> bool:
	if state.sold&(1<<slot): return true
	if lot==SAFE: return state.safe_week>=0
	if lot in range(3,6): return state.stock.has(lot)
	return lot in range(FIRST_DEED,LAST_DEED+1) and owns_deed(lot-FIRST_DEED)

func owns_deed(index: int) -> bool:
	return bool(state.deeds&(1<<index))

func rival_for(slot: int) -> String:
	return BIDDERS[(state.week+slot)%BIDDERS.size()]

func bid_price(lot: int, slot: int) -> int:
	var opening: int = LOTS[lot][2]
	return opening if state.bids[slot]==0 else int(state.bids[slot])+roundi(opening*.1)

func show_lot(slot: int, result: String = ""):
	if not at_desk() or not auction_day(world.day) or slot not in range(5): return
	sync_day()
	var lot: int = catalog(state.week)[slot]
	var ui = world.technology
	var unavailable_now := unavailable(lot,slot)
	var words: String = LOTS[lot][1]
	if not result.is_empty(): words += "\n"+result
	elif state.sold&(1<<slot): words += "\nSold."
	elif unavailable_now: words += "\nYou already have one."
	elif state.bids[slot]>0: words += "\n%s leads at %s." % [rival_for(slot),money(state.bids[slot])]
	ui.open_panel(LOTS[lot][0],"Lot %d of 5  •  Cash %s" % [slot+1,money(world.cash_cents())],words)
	if not unavailable_now:
		var price := bid_price(lot,slot)
		ui.add_choice("Bid "+money(price),bid.bind(slot),world.cash_cents()<price)
	var row: HBoxContainer = ui.add_row()
	if slot>0: ui.add_choice("Previous",show_lot.bind(slot-1),false,row)
	if slot<4: ui.add_choice("Next lot",show_lot.bind(slot+1),false,row)
	ui.add_choice("Back",show_counter,false,row)

func bid(slot: int):
	if not at_desk() or not auction_day(world.day) or slot not in range(5): return
	sync_day()
	var lot: int = catalog(state.week)[slot]
	if unavailable(lot,slot): return
	var price := bid_price(lot,slot)
	if world.cash_cents()<price: return
	var ceiling := int(LOTS[lot][2])+roundi((LOTS[lot][3]-LOTS[lot][2])*(.25+((state.week*3+slot)%5)*.16))
	var counter := price+roundi(LOTS[lot][2]*.1)
	if counter<=ceiling:
		state.bids[slot] = counter
		show_lot(slot,"%s outbid you at %s." % [rival_for(slot),money(counter)])
		return
	if not world.town_economy.spend(price): return
	state.sold |= 1<<slot
	if lot==SAFE:
		state.safe_week = state.week
		show_lot(slot,"You won for %s. Bring the safe to the auto shop." % money(price))
	elif lot in range(FIRST_DEED,LAST_DEED+1):
		state.deeds |= 1<<(lot-FIRST_DEED)
		world.town_purchases.refresh_properties()
		var place: String = world.town_purchases.PROPERTY_AREAS[lot-FIRST_DEED]
		show_lot(slot,"Deed recorded. Visit "+place+" to explore the lot.")
	else:
		add_collectible(lot)
		show_lot(slot,"You won for %s. Find it in your collection." % money(price))

func add_collectible(item: int):
	state.stock[item] = state.stock.get(item,0)+1

func collectible_ids() -> Array:
	var ids: Array = state.stock.keys()
	ids.sort()
	return ids

func show_collection(page: int):
	if not at_desk(): return
	var ui = world.technology
	var ids := collectible_ids()
	page = clampi(page,0,maxi(0,(ids.size()-1)/4))
	var lines: PackedStringArray = []
	if state.safe_week>=0: lines.append("Locked safe • Take it to the auto shop")
	if owns_deed(0): lines.append("Old Pump Shed deed")
	if owns_deed(1): lines.append("Ferry Waiting Room deed")
	for id in ids.slice(page*4,page*4+4):
		lines.append("%s ×%d" % [LOTS[id][0],state.stock[id]])
	if lines.is_empty(): lines.append("Your collection is empty.")
	ui.open_panel("Collection & deeds","","\n".join(lines))
	var row: HBoxContainer = ui.add_row()
	if page>0: ui.add_choice("Previous",show_collection.bind(page-1),false,row)
	if page*4+4<ids.size(): ui.add_choice("Next",show_collection.bind(page+1),false,row)
	ui.add_choice("Back",show_counter,false,row)

func show_sources():
	if not at_desk() or auction_day(world.day) or state.queue.size()>=CONSIGN_LIMIT: return
	var ui = world.technology
	ui.open_panel("Consign an item","%d of %d slots used" % [state.queue.size(),CONSIGN_LIMIT],"The house keeps 10% of each sale. Collect the balance here after auction day.")
	ui.add_choice("Yard-sale finds",show_items.bind(0,0),world.yard_sales.pack.is_empty())
	ui.add_choice("Fish from your catch",show_items.bind(1,0),world.fish_catch.is_empty())
	ui.add_choice("Collectibles & salvage",show_items.bind(2,0),state.stock.is_empty())
	ui.add_choice("Back",show_counter)

func items_from(source: int) -> Array:
	match source:
		0:
			var items: Array = []
			for row: Array in world.yard_sales.pack: items.append(row[0])
			return items
		1: return world.fish_catch
	return collectible_ids()

func item_name(source: int, id: int) -> String:
	match source:
		0: return Yard.GOODS[id][0]
		1: return "%s • %.2f kg" % [Fish.SPECIES[Fish.species_of(id)],Fish.weight_of(id)/1000.0]
	return LOTS[id][0]

func consignment_value(source: int, id: int) -> int:
	match source:
		0: return Yard.GOODS[id][2]
		1: return Fish.value_cents(id)
	return roundi(LOTS[id][2]*.82)

func show_items(source: int, page: int):
	if not at_desk() or auction_day(world.day) or state.queue.size()>=CONSIGN_LIMIT: return
	var items := items_from(source)
	page = clampi(page,0,maxi(0,(items.size()-1)/2))
	var ui = world.technology
	ui.open_panel("Choose an item","","Consigned items leave your bag when you hand them to the clerk.")
	for index in range(page*2,mini(page*2+2,items.size())):
		ui.add_choice(item_name(source,items[index]),confirm_consign.bind(source,index,page))
	var row: HBoxContainer = ui.add_row()
	if page>0: ui.add_choice("Previous",show_items.bind(source,page-1),false,row)
	if page*2+2<items.size(): ui.add_choice("Next",show_items.bind(source,page+1),false,row)
	ui.add_choice("Back",show_sources,false,row)

func confirm_consign(source: int, index: int, page: int):
	if not at_desk() or auction_day(world.day) or state.queue.size()>=CONSIGN_LIMIT: return
	var items := items_from(source)
	if index not in range(items.size()): return
	var id: int = items[index]
	var ui = world.technology
	ui.open_panel(item_name(source,id),schedule(world.day),"This item will sell at the next auction. The final price depends on the bidders.")
	ui.add_choice("Hand it to the clerk",consign.bind(source,index,id))
	ui.add_choice("Back",show_items.bind(source,page))

func consign(source: int, index: int, id: int):
	if not at_desk() or auction_day(world.day) or state.queue.size()>=CONSIGN_LIMIT: return
	sync_day()
	var items := items_from(source)
	if index not in range(items.size()) or items[index]!=id: return
	match source:
		0: world.yard_sales.pack.remove_at(index)
		1: world.fish_catch.remove_at(index)
		2:
			state.stock[id] -= 1
			if state.stock[id]==0: state.stock.erase(id)
		_: return
	state.queue.append([week(world.day),source,id])
	show_counter()

func collect():
	if not at_desk() or auction_day(world.day): return
	sync_day()
	var amount: int = state.cash
	if amount<=0: return
	state.cash = 0
	reward(amount)
	var ui = world.technology
	ui.open_panel("Proceeds collected",money(amount),"The auction clerk has paid you for your sold consignments.")
	ui.add_choice("Back",show_counter)

func snapshot() -> Dictionary:
	sync_day()
	return state.duplicate(true)

func valid_item(source: int, id: int) -> bool:
	match source:
		0: return id in range(Yard.GOODS.size())
		1: return Fish.valid_fish(id)
		2: return id in range(FIRST_COLLECTIBLE,LOTS.size())
	return false

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	for key in EMPTY:
		if typeof(data.get(key,EMPTY[key]))!=typeof(EMPTY[key]): return false
	var cycle: int = data.get("week",-1)
	var safe: int = data.get("safe_week",-1)
	if cycle < -1 or cycle>week(day) or safe < -1 or safe>week(day): return false
	if data.get("cash",0)<0 or data.get("sold",0) not in range(32) or data.get("deeds",0) not in range(4) or data.get("document",0) not in range(3): return false
	var bids: Array = data.get("bids",EMPTY.bids)
	if bids.size()!=5: return false
	for bid_value in bids:
		if not bid_value is int or bid_value not in range(8301): return false
	var queue: Array = data.get("queue",[])
	if queue.size()>CONSIGN_LIMIT: return false
	for entry in queue:
		if not entry is Array or entry.size()!=3 or not entry.all(func(value): return value is int): return false
		if entry[0]<0 or entry[0]>week(day) or not valid_item(entry[1],entry[2]): return false
	var stock: Dictionary = data.get("stock",{})
	for id in stock:
		if not id is int or not valid_item(2,id) or not stock[id] is int or stock[id]<1: return false
	return true

func restore(data: Dictionary):
	state = EMPTY.duplicate(true)
	state.merge(data.duplicate(true),true)
	auction_clock_day = 0
	sync_day()
