extends RefCounted

const Fish := preload("res://FishingCatch.gd")
const FIRST_DAY := 4
const INTERVAL := 7
const OPEN := 18.75
const CLOSE := 75.0
const BOARD := Vector3(4,0,63.9)
const BOOTH := Vector3(9.15,0,66.05)
const ORDER_STALL := Vector3(-1.7,0,66.3)
const COUNTER_HALF_SIZE := Vector2(1.65,.54)
const FISH_BONUS := 125
const FISH_REQUESTS := [0,5,1,3,2,4]
const STOCK_REQUESTS := [[1,2],[0,1],[2,0],[1,0]]
const CUSTOMERS := ["Nell", "Jonah", "Mina"]
const ORDER_PAY := [260,425,625]
const BOOTH_PAY := [175,300,450]
const SHOPPER_START := [Vector3(12,0,62.8),Vector3(13,0,64.6),Vector3(13.6,0,67.9)]
const SHOPPER_EXIT := Vector3(14,0,63.0)
const SALE_SPOT := Vector3(9.15,0,64.62)
const ORDER_MASK := 7
const REACH := 2.18

var world: Node3D
var stalls: Node3D
var board_status: Label3D
var shoppers: Array[Node3D] = []
var market_day := 0
var order_mask := 0
var sales := 0
var crowd_day := 0

func setup(game: Node3D):
	world = game
	var journal = world.technology
	journal.add_site("market_board",BOARD,"Read market board")
	journal.add_site("market_booth",BOOTH,"Run your market booth")
	journal.set_site_marker("market_board",schedule(),1.51)
	board_status = journal.points.market_board.marker
	board_status.position.z = 1.22

	stalls = Node3D.new()
	stalls.name = "CommunityMarket"
	world.add_child(stalls)
	make_stall(BOOTH,Color("#347671"),"YOUR BOOTH")
	make_stall(ORDER_STALL,Color("#b46748"),"COMMUNITY MARKET")
	for i in range(CUSTOMERS.size()):
		var person := Node3D.new()
		person.name = CUSTOMERS[i]
		stalls.add_child(person)
		world.build_cozy_person(person,[Color("#a9744d"),Color("#467a74"),Color("#ad705d")][i])
		shoppers.append(person)
	stalls.hide()

func make_stall(at: Vector3, fabric: Color, words: String):
	var booth := Node3D.new()
	stalls.add_child(booth)
	booth.position = at
	var wood := Color("#896c55")
	var cream := Color("#f1d8ae")
	world.room_piece(booth,Vector3(0,.45,.06),Vector3(2.73,.83,.73),wood)
	world.room_piece(booth,Vector3(0,.883,.06),Vector3(2.9,.12,.91),cream)
	world.room_piece(booth,Vector3(0,.47,-.31),Vector3(2.56,.49,.09),fabric.darkened(.2))
	for side in [-1.0,1.0]:
		world.room_piece(booth,Vector3(side*1.18,1.35,.42),Vector3(.14,2.53,.14),wood)
	for i in range(9):
		var stripe: MeshInstance3D = world.room_piece(booth,Vector3(-1.28+i*.32,2.37,0),Vector3(.33,.14,1.47),fabric if i%2==0 else cream)
		stripe.rotation.x = -.12
		world.room_piece(booth,Vector3(-1.28+i*.32,2.25,-.72),Vector3(.32,.19,.06),fabric if i%2==0 else cream)
	for x in [-.85,.79]:
		world.room_piece(booth,Vector3(x,1.05,.04),Vector3(.49,.25,.37),wood.lightened(.16))
	var label := Label3D.new()
	booth.add_child(label)
	label.position.y = 2.79
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 38
	label.pixel_size = .008
	label.modulate = cream
	label.text = words

static func market_date(day: int) -> bool:
	return day>=FIRST_DAY and posmod(day-FIRST_DAY,INTERVAL)==0

func listed_day() -> int:
	var today: int = world.day
	if today<FIRST_DAY: return FIRST_DAY
	var elapsed := posmod(today-FIRST_DAY,INTERVAL)
	if elapsed==0 and world.day_time<CLOSE: return today
	return today+INTERVAL-elapsed

func is_open() -> bool:
	return market_date(world.day) and world.day_time>=OPEN and world.day_time<CLOSE

func blocks_step(point: Vector2, previous: Vector2) -> bool:
	if world==null or point.y<65.4 or point.y>67.0 or not is_open(): return false
	for at: Vector3 in [BOOTH,ORDER_STALL]:
		var center := Vector2(at.x,at.z+.06)
		var counter := Rect2(center-COUNTER_HALF_SIZE,COUNTER_HALF_SIZE*2.0)
		if counter.has_point(point) and not counter.has_point(previous): return true
	return false

func schedule() -> String:
	if is_open(): return "Open today until 6 PM"
	if listed_day()==world.day: return "Opens today at 9 AM"
	return "Next market • Day %d" % listed_day()

func objective() -> String:
	if not is_open(): return "Community Market • "+schedule()
	var count := 0
	for slot in range(3):
		if fulfilled(slot): count += 1
	return "Community Market • %d/3 orders filled" % count

func orders(day: int) -> Array[Dictionary]:
	var week := (day-FIRST_DAY)/INTERVAL
	var fish: int = FISH_REQUESTS[posmod(week,FISH_REQUESTS.size())]
	var stock: Array = STOCK_REQUESTS[posmod(week,STOCK_REQUESTS.size())]
	return [
		{"item":fish,"fish":true,"name":Fish.SPECIES[fish],"customer":"June"},
		{"item":stock[0],"fish":false,"name":world.crate_names[stock[0]],"customer":"Winnie"},
		{"item":stock[1],"fish":false,"name":world.crate_names[stock[1]],"customer":"Ellis"},
	]

func fulfilled(slot: int) -> bool:
	return market_day==listed_day() and order_mask&(1<<slot)!=0

func fish_index(species: int) -> int:
	var best := -1
	for i in range(world.fish_catch.size()):
		var fish: int = world.fish_catch[i]
		if Fish.species_of(fish)!=species: continue
		if best<0 or Fish.weight_of(fish)<Fish.weight_of(world.fish_catch[best]): best = i
	return best

func near(at: Vector3) -> bool:
	return world.technology.outdoor_safe() and world.alien.position.distance_to(at)<REACH

func show_orders(from_journal: bool):
	var journal = world.technology
	var due := listed_day()
	var words := "Bring one of each requested item to the board outside the Community Center on Day %d, 9 AM to 6 PM. Sell extra resale stock at your free booth." % due
	if is_open() and near(BOARD):
		words = "Choose an order to check what you’re carrying and hand it in. Sell extra DVDs, watches, and collectibles at your booth."
	journal.open_panel("Community Market",schedule(),words)
	var offers := orders(due)
	for slot in range(offers.size()):
		var order: Dictionary = offers[slot]
		var label: String = "✓ "+order.name if fulfilled(slot) else label_for_order(order)
		journal.add_choice(label,show_order.bind(slot,from_journal))
	journal.add_tracking("market",show_orders.bind(from_journal))
	journal.add_choice("Back" if from_journal else "Close",journal.show_journal if from_journal else journal.close_panel)

func label_for_order(order: Dictionary) -> String:
	if order.fish: return "%s • $1.25 bonus" % order.name
	return "%s • $%.2f" % [order.name,ORDER_PAY[order.item]/100.0]

func show_order(slot: int, from_journal: bool):
	var journal = world.technology
	var order := orders(listed_day())[slot]
	var item: int = order.item
	var words: String
	var price: int
	var has_item: bool
	if order.fish:
		var index := fish_index(item)
		has_item = index>=0
		price = FISH_BONUS
		if has_item:
			price += Fish.value_cents(world.fish_catch[index])
			words = "%s wants one %s. Your smallest matching catch is %d g. The market adds $1.25 to its regular value." % [order.customer,order.name,Fish.weight_of(world.fish_catch[index])]
		else:
			var location := "the river docks"
			if item in Fish.LAKE_SPECIES: location = "Maple Lake"
			if item==5: location = "the Eastbank bog boardwalks"
			words = "Catch a %s at %s. %s pays its regular value plus $1.25." % [str(order.name).to_lower(),location,order.customer]
	else:
		has_item = world.crate_goods[item]>0
		price = ORDER_PAY[item]
		words = "%s wants one %s. In resale stock: %d." % [order.customer,str(order.name).to_lower(),world.crate_goods[item]]
	if fulfilled(slot): words = "Delivered to %s this week." % order.customer
	journal.open_panel("Community Market",order.name,words)
	if not fulfilled(slot):
		if is_open() and near(BOARD):
			journal.add_choice("Deliver • $%.2f" % (price/100.0) if has_item else "Item needed",deliver.bind(slot,from_journal),not has_item)
		else:
			journal.description.text += "\n\nDeliver at the Community Center market board when it’s open."
	journal.add_choice("Back to orders",show_orders.bind(from_journal))

func record_today():
	if market_day==world.day: return
	market_day = world.day
	order_mask = 0
	sales = 0

func deliver(slot: int, from_journal: bool):
	if not is_open() or not near(BOARD) or fulfilled(slot): return
	var order := orders(world.day)[slot]
	var item: int = order.item
	var payment: int
	if order.fish:
		var index := fish_index(item)
		if index<0: return
		payment = Fish.value_cents(world.fish_catch[index])+FISH_BONUS
		world.fish_catch.remove_at(index)
		world.recycling_cash = (world.cash_cents()+payment)/100.0
	else:
		if world.crate_goods[item]<1: return
		payment = ORDER_PAY[item]
		world.record_crate_sale(item,1,payment)
	record_today()
	order_mask |= 1<<slot
	world.refresh_recycling_hud()
	var journal = world.technology
	journal.open_panel("Order delivered","+$%.2f" % (payment/100.0),"%s picked up their %s." % [order.customer,str(order.name).to_lower()])
	journal.add_choice("Back to orders",show_orders.bind(from_journal))

func sold_today() -> int:
	return sales if market_day==world.day else 0

func buyer_ready() -> bool:
	var next := sold_today()
	return crowd_day==world.day and next<shoppers.size() and shoppers[next].position.distance_to(SALE_SPOT)<.22

func show_booth():
	if not is_open() or not near(BOOTH): return
	var journal = world.technology
	var next := sold_today()
	if next>=CUSTOMERS.size():
		journal.show_story("Your market booth","All three shoppers bought something. You can still fill posted orders at the board.")
		return
	if not buyer_ready():
		journal.show_story("Your market booth","%s is walking over. Try the booth again when they reach the counter." % CUSTOMERS[next])
		return
	journal.open_panel("Your market booth","%s is shopping" % CUSTOMERS[next],
		"Sell one item from your resale stock. Walk-up sales %d/%d." % [next,CUSTOMERS.size()])
	for item in range(BOOTH_PAY.size()):
		journal.add_choice("%s (%d) • $%.2f" % [world.crate_names[item],world.crate_goods[item],BOOTH_PAY[item]/100.0],
			sell.bind(item),world.crate_goods[item]<1)
	journal.add_choice("Close",journal.close_panel)

func sell(item: int):
	if not is_open() or not near(BOOTH) or not buyer_ready() or world.crate_goods[item]<1: return
	record_today()
	var customer: String = CUSTOMERS[sales]
	world.record_crate_sale(item,1,BOOTH_PAY[item])
	sales += 1
	world.refresh_recycling_hud()
	world.technology.show_story("Booth sale","%s bought a %s for $%.2f." % [customer,world.crate_names[item].to_lower(),BOOTH_PAY[item]/100.0])

func update(delta: float):
	if not is_instance_valid(stalls): return
	var status := schedule()
	if board_status.text!=status: board_status.text = status
	stalls.visible = is_open()
	if not stalls.visible: return
	var sold := sold_today()
	if crowd_day!=world.day:
		crowd_day = world.day
		for i in range(shoppers.size()):
			shoppers[i].position = SHOPPER_START[i]
			shoppers[i].visible = i>=sold
	for i in range(shoppers.size()):
		var person := shoppers[i]
		if not person.visible: continue
		var target := SHOPPER_EXIT if i<sold else SALE_SPOT+Vector3(float(i-sold)*1.27,0,-float(i-sold)*.57)
		if world.walk_crate_customer(person,target,delta,2.27) and i<sold: person.hide()

func snapshot() -> Dictionary:
	return {"date":market_day,"orders":order_mask,"sales":sales}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	var date: Variant = data.get("date")
	var delivered: Variant = data.get("orders")
	var count: Variant = data.get("sales")
	if not date is int or not delivered is int or not count is int: return false
	if date<0 or date>day or delivered<0 or delivered>ORDER_MASK or count<0 or count>CUSTOMERS.size(): return false
	if date==0: return delivered==0 and count==0
	return market_date(date)

func restore(data: Dictionary):
	market_day = data.get("date",0)
	order_mask = data.get("orders",0)
	sales = data.get("sales",0)
	crowd_day = 0
	update(0.0)
