extends RefCounted

const Plaza := preload("res://CommunityPlaza.gd")
const Market := preload("res://WeeklyMarket.gd")
const OPEN := 25.0
const CLOSE := 68.75
const TRAVEL := 2.4
const ENTRY := Vector3(-20.0,0,61.65)
const TURN := Vector3(-15.8,0,63.25)
const STOCK := [
	{"name":"Fishing bait ×4","price":140,"item":-1,"units":4},
	{"name":"Mystery DVD","price":105,"item":0,"units":1},
	{"name":"Watch","price":220,"item":1,"units":1},
	{"name":"Rare collectible","price":385,"item":2,"units":1},
	{"name":"Fishing bait ×8","price":240,"item":-1,"units":8},
]
const ROTATION := [[0,1,2],[1,2,3],[0,3,4],[2,3,4]]

var world: Node3D
var stand: Node3D
var trade_day := 0
var sold := 0

func setup(game: Node3D):
	world = game
	world.technology.add_site("plaza_merchant",Plaza.MERCHANT,"Trade with the traveling merchant")
	stand = Node3D.new()
	stand.name = "TravelingMerchant"
	world.add_child(stand)
	var cart := Node3D.new()
	stand.add_child(cart)
	cart.position = Vector3(.9,0,.65)
	var wood := Color("#987555")
	var purple := Color("#6f658d")
	world.room_piece(cart,Vector3(0,.62,0),Vector3(2.1,.75,1.18),wood)
	world.room_piece(cart,Vector3(0,1.01,0),Vector3(2.22,.15,1.28),Color("#d2ac78"))
	for x in [-.82,.82]:
		world.room_piece(cart,Vector3(x,1.29,.49),Vector3(.12,1.55,.12),wood)
		world.ball(Vector3(x,.29,-.61),Vector3(.68,.68,.17),Color("#45504e"),cart)
		world.ball(Vector3(x,.29,.61),Vector3(.68,.68,.17),Color("#45504e"),cart)
	for i in range(7):
		var stripe: Color = purple if i%2==0 else Color("#e5d6aa")
		world.room_piece(cart,Vector3(-.9+i*.30,2.07,.22),Vector3(.31,.12,1.28),stripe)
	for i in range(3):
		world.room_piece(cart,Vector3(-.65+i*.60,1.20,.16),Vector3(.42,.23,.40),[purple,Color("#50817a"),Color("#ac704a")][i])
	var person := Node3D.new()
	stand.add_child(person)
	person.position = Vector3(-.68,0,.27)
	world.build_cozy_person(person,Color("#79668f"),null,"market")
	person.rotation.y = PI
	var sign := Label3D.new()
	stand.add_child(sign)
	sign.position = Vector3(.38,2.50,0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = .009
	sign.font_size = 39
	sign.modulate = Color("#ffe4b9")
	sign.text = "ROWE • TRAVELING MERCHANT"
	stand.hide()

static func visit_day(day: int) -> bool:
	return day>=2 and (posmod(day-2,3)==0 or Market.market_date(day))

func is_open() -> bool:
	return visit_day(world.day) and world.day_time>=OPEN and world.day_time<CLOSE

func next_visit() -> int:
	var day: int = world.day
	if visit_day(day) and world.day_time<CLOSE: return day
	for offset in range(1,4):
		if visit_day(day+offset): return day+offset
	return day+3

func schedule() -> String:
	if is_open(): return "Trading today until 5 PM"
	if next_visit()==world.day: return "Arrives at 10 AM today"
	return "Next visit • Day %d" % next_visit()

func update():
	if not is_instance_valid(stand): return
	var now: float = world.day_time
	stand.visible = visit_day(world.day) and now>=OPEN-TRAVEL and now<CLOSE+TRAVEL
	if not stand.visible: return
	var route := clampf((now-OPEN+TRAVEL)/TRAVEL,0.0,1.0)-clampf((now-CLOSE)/TRAVEL,0.0,1.0)
	stand.position = ENTRY.lerp(TURN,route*2.0) if route<.5 else TURN.lerp(Plaza.MERCHANT,(route-.5)*2.0)

func near() -> bool:
	return world.technology.outdoor_safe() and world.alien.position.distance_to(Plaza.MERCHANT)<2.18

func show_calendar():
	var assistant = world.technology
	assistant.open_panel("Traveling merchant",schedule(),"Rowe brings fishing bait and resale stock to the west side of Community Plaza. She carries one of each offer and changes stock each visit.")
	assistant.add_choice("Back to PDA",assistant.show_pda)

func show_shop():
	if not near() or not is_open(): return
	var assistant = world.technology
	assistant.open_panel("Rowe’s wagon",schedule(),"One of each offer is available today. Cash $%.2f." % world.recycling_cash)
	var offers: Array = ROTATION[posmod(world.day,ROTATION.size())]
	for slot in range(offers.size()):
		var item: Dictionary = STOCK[offers[slot]]
		var bought: bool = trade_day==world.day and sold&(1<<slot)!=0
		var label: String = "%s • Sold out" % item.name if bought else "%s • $%.2f" % [item.name,item.price/100.0]
		assistant.add_choice(label,buy.bind(slot),bought or world.cash_cents()<item.price)
	assistant.add_choice("Close",assistant.close_panel)

func buy(slot: int):
	if not near() or not is_open() or slot not in range(3): return
	var current := sold if trade_day==world.day else 0
	if current&(1<<slot)!=0: return
	var offers: Array = ROTATION[posmod(world.day,ROTATION.size())]
	var item: Dictionary = STOCK[offers[slot]]
	var cash: int = world.cash_cents()
	if cash<item.price: return
	world.recycling_cash = (cash-item.price)/100.0
	if item.item<0:
		world.fishing_bait += int(item.units)
	else:
		world.add_crate_stock(item.item,item.units,item.price/100.0)
	trade_day = world.day
	sold = current|(1<<slot)
	world.refresh_recycling_hud()
	var assistant = world.technology
	assistant.open_panel("Rowe’s wagon","Purchased",item.name+" added to your "+("fishing bait" if item.item<0 else "resale stock")+".")
	assistant.add_choice("Keep shopping",show_shop)
	assistant.add_choice("Close",assistant.close_panel)

func snapshot() -> Dictionary:
	return {"day":trade_day,"sold":sold}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	var date: Variant = data.get("day")
	var mask: Variant = data.get("sold")
	return date is int and mask is int and date>=0 and date<=day and mask in range(8) 		and (visit_day(date) if date>0 else mask==0)

func restore(data: Dictionary):
	trade_day = data.get("day",0)
	sold = data.get("sold",0)
	update()
