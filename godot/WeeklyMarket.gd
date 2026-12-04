extends RefCounted

const Fish := preload("res://FishingCatch.gd")
const Plaza := preload("res://CommunityPlaza.gd")
const Economy := preload("res://TownEconomy.gd")
const FIRST_DAY := 4
const INTERVAL := 7
const OPEN := 18.75
const CLOSE := 75.0
const BOARD := Plaza.BOARD
const BOOTH := Plaza.BOOTH
const ORDER_STALL := Plaza.ORDER_STALL
const COUNTER_HALF_SIZE := Vector2(1.65,.54)
const FISH_BONUS := 125
const FISH_REQUESTS := [0,5,1,3,2,4]
const STOCK_REQUESTS := [[1,2],[0,1],[2,0],[1,0]]
const CUSTOMERS := ["Nell", "Jonah", "Mina"]
const ORDER_PAY := [260,425,625]
const BOOTH_PAY := [175,300,450]
const FIELD_REQUESTS := [Economy.Goods.PRODUCE,Economy.Goods.ANTIQUE,Economy.Goods.BOG_ARTIFACT]
const FIELD_ORDER_PAY := [310,625,725]
const FIELD_DIRECTIONS := [
	"Buy seeds at Trail Outfitters and grow produce in the garden beside your lot.",
	"Restore a piece at the Old Town restoration bench with one scrap metal, or buy an antique at the Flea Market.",
	"Look for relics along the boardwalks in Eastbank Forgotten Town.",
]
const RENTAL_FEE := 225
const STORE_FEE := 9500
const SHOPPER_START := [Vector3(17,0,62.8),Vector3(18,0,64.6),Vector3(19.4,0,66.1)]
const SHOPPER_EXIT := Vector3(20.2,0,62.6)
const SALE_SPOT := BOOTH+Vector3(0,0,-1.42)
const ORDER_MASK := 7
const REACH := 2.18

var world: Node3D
var stalls: Node3D
var order_stall: Node3D
var board_status: Label3D
var vendor_sign: Label3D
var shoppers: Array[Node3D] = []
var market_day := 0
var legacy_lineup_day := 0
var order_mask := 0
var sales := 0
var sales_day := 0
var rental_day := 0
var owns_store := false
var crowd_round := 0
var crowd_day := 0
var coop_display := false

func setup(game: Node3D):
	world = game
	var journal = world.technology
	journal.add_site("market_board",BOARD,"Read market board")
	journal.add_site("market_booth",BOOTH,"Run your market booth")
	journal.set_site_marker("market_board",schedule(),1.51)
	board_status = journal.points.market_board.marker
	board_status.position.z = .76

	stalls = Node3D.new()
	stalls.name = "CommunityMarket"
	world.add_child(stalls)
	var vendor := make_stall(BOOTH,Color("#347671"),"YOUR VENDOR BOOTH")
	vendor_sign = vendor.get_node("StallSign")
	order_stall = make_stall(ORDER_STALL,Color("#b46748"),"MARKET ORDERS")
	for i in range(CUSTOMERS.size()):
		var person := Node3D.new()
		person.name = CUSTOMERS[i]
		stalls.add_child(person)
		world.build_cozy_person(person,[Color("#a9744d"),Color("#467a74"),Color("#ad705d")][i])
		shoppers.append(person)
	stalls.hide()

func make_stall(at: Vector3, fabric: Color, words: String) -> Node3D:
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
	label.name = "StallSign"
	booth.add_child(label)
	label.position.y = 2.79
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 38
	label.pixel_size = .008
	label.modulate = cream
	label.text = words
	return booth

static func market_date(day: int) -> bool:
	return day>=FIRST_DAY and posmod(day-FIRST_DAY,INTERVAL)==0

func listed_day() -> int:
	return listed_day_at(world.day,world.day_time)

static func listed_day_at(day: int, time: float) -> int:
	if day<FIRST_DAY: return FIRST_DAY
	var elapsed := posmod(day-FIRST_DAY,INTERVAL)
	if elapsed==0 and time<CLOSE: return day
	return day+INTERVAL-elapsed

static func market_open_at(day: int, time: float) -> bool:
	return market_date(day) and time>=OPEN and time<CLOSE

func is_open() -> bool:
	return market_open_at(world.day,world.day_time)

func booth_open() -> bool:
	return world.day_time>=OPEN and world.day_time<CLOSE

func blocks_step(point: Vector2, previous: Vector2) -> bool:
	if world==null or point.y<65.05 or point.y>66.65: return false
	if not (stalls.visible if coop_display else booth_open()): return false
	var has_order_stall := order_stall.visible if coop_display else is_open()
	for at: Vector3 in [BOOTH,ORDER_STALL]:
		if at==ORDER_STALL and not has_order_stall: continue
		var center := Vector2(at.x,at.z+.06)
		var counter := Rect2(center-COUNTER_HALF_SIZE,COUNTER_HALF_SIZE*2.0)
		if counter.has_point(point) and not counter.has_point(previous): return true
	return false

func schedule() -> String:
	return schedule_at(world.day,world.day_time)

static func schedule_at(day: int, time: float) -> String:
	if market_open_at(day,time): return "Open today until 6 PM"
	var next_day := listed_day_at(day,time)
	if next_day==day: return "Opens today at 9 AM"
	return "Next market • Day %d" % next_day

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
	var requested := posmod(week,FIELD_REQUESTS.size())
	var field_item: int = FIELD_REQUESTS[requested]
	var last_order := {"item":field_item,"name":Economy.GOODS[field_item],"field":true,
		"pay":FIELD_ORDER_PAY[requested],"directions":FIELD_DIRECTIONS[requested],"customer":"Ellis"}
	if day==legacy_lineup_day:
		last_order = {"item":stock[1],"name":world.crate_names[stock[1]],"pay":ORDER_PAY[stock[1]],"customer":"Ellis"}
	return [
		{"item":fish,"fish":true,"name":Fish.SPECIES[fish],"customer":"June"},
		{"item":stock[0],"name":world.crate_names[stock[0]],"pay":ORDER_PAY[stock[0]],"customer":"Winnie"},
		last_order,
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
	var words := "Bring one of each requested item to the board outside the Community Center on Day %d, 9 AM to 6 PM. Your free vendor booth opens every day." % due
	if is_open() and near(BOARD):
		words = "Choose an order to check what you’re carrying and hand it in. Sell extra resale stock and finds at your booth."
	journal.open_panel("Community Market",schedule(),words)
	var offers := orders(due)
	for slot in range(offers.size()):
		var order: Dictionary = offers[slot]
		var label: String = "✓ "+order.name if fulfilled(slot) else label_for_order(order)
		journal.add_choice(label,show_order.bind(slot,from_journal))
	journal.add_tracking("market",show_orders.bind(from_journal))
	journal.add_choice("Back" if from_journal else "Close",journal.show_journal if from_journal else journal.close_panel)

func label_for_order(order: Dictionary) -> String:
	if order.get("fish",false): return "%s • $1.25 bonus" % order.name
	return "%s • $%.2f" % [order.name,order.pay/100.0]

func show_order(slot: int, from_journal: bool):
	var journal = world.technology
	var order := orders(listed_day())[slot]
	var item: int = order.item
	var words: String
	var price: int
	var has_item: bool
	if order.get("fish",false):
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
		var field: bool = order.get("field",false)
		var owned: int = world.town_economy.stock[item] if field else world.crate_goods[item]
		has_item = owned>0
		price = order.pay
		words = "%s wants one %s. In resale stock: %d." % [order.customer,str(order.name).to_lower(),owned]
		if field and not has_item: words += "\n"+order.directions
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

func deliver(slot: int, from_journal: bool):
	if not is_open() or not near(BOARD) or slot not in range(3) or fulfilled(slot): return
	var order := orders(world.day)[slot]
	var item: int = order.item
	var payment: int
	if order.get("fish",false):
		var index := fish_index(item)
		if index<0: return
		payment = Fish.value_cents(world.fish_catch[index])+FISH_BONUS
		world.fish_catch.remove_at(index)
		world.recycling_cash = (world.cash_cents()+payment)/100.0
	elif order.get("field",false):
		if world.town_economy.stock[item]<1: return
		world.town_economy.stock[item] -= 1
		payment = order.pay
		world.recycling_cash = (world.cash_cents()+payment)/100.0
	else:
		if world.crate_goods[item]<1: return
		payment = order.pay
		world.record_crate_sale(item,1,payment)
	record_today()
	order_mask |= 1<<slot
	world.pda.record_trade(true)
	world.refresh_recycling_hud()
	var journal = world.technology
	journal.open_panel("Order delivered","+$%.2f" % (payment/100.0),"%s picked up their %s." % [order.customer,str(order.name).to_lower()])
	journal.add_choice("Back to orders",show_orders.bind(from_journal))

func sold_today() -> int:
	return sales if sales_day==world.day else 0

func sale_limit() -> int:
	return CUSTOMERS.size()*(2 if owns_store or rental_day==world.day else 1)

func buyer_ready() -> bool:
	var sold := sold_today()
	return crowd_day==world.day and sold<sale_limit() and crowd_round==sold/CUSTOMERS.size() \
		and shoppers[sold%CUSTOMERS.size()].position.distance_to(SALE_SPOT)<.22

func show_booth():
	if not near(BOOTH): return
	var journal = world.technology
	if not booth_open():
		journal.show_story("Your vendor booth","The booth opens daily from 9 AM to 6 PM. Bring your resale stock to Community Plaza.")
		return
	var sold := sold_today()
	var words := "Sell one item from your resale stock. Walk-up sales %d/%d." % [sold,sale_limit()]
	var ready := buyer_ready()
	if not ready:
		words = "A shopper is on the way. Try again when they reach the counter."
		if sold>=sale_limit():
			words = "All scheduled shoppers have visited. A guest stall brings three more." if rental_day!=world.day and not owns_store else "All scheduled shoppers have visited. The next shoppers arrive tomorrow."
	var subtitle := "%s is shopping" % CUSTOMERS[sold%CUSTOMERS.size()] if ready else "Walk-up sales"
	journal.open_panel("Your market shop" if owns_store else "Your market booth",subtitle,words)
	if ready:
		for item in range(BOOTH_PAY.size()):
			journal.add_choice("%s (%d) • $%.2f" % [world.crate_names[item],world.crate_goods[item],BOOTH_PAY[item]/100.0],
				sell.bind(item),world.crate_goods[item]<1)
		journal.add_choice("Sell harvest and finds",show_field_goods)
	if not owns_store:
		journal.add_choice("Stall upgrades",show_rental)
	journal.add_choice("Close",journal.close_panel)

func show_rental():
	if not near(BOOTH) or not booth_open(): return
	var journal = world.technology
	journal.open_panel("Stall upgrades","Outside the Community Center","The free booth gets three shoppers a day. Rent extra space for today or buy the permanent market shop to serve six shoppers every day at this location.")
	journal.add_choice("Day rental • $2.25",rent,rental_day==world.day or owns_store or world.cash_cents()<RENTAL_FEE)
	journal.add_choice("Buy market shop • $95",buy_store,owns_store or world.cash_cents()<STORE_FEE)
	journal.add_choice("Back to booth",show_booth)

func rent():
	if not near(BOOTH) or not booth_open() or rental_day==world.day or owns_store or world.cash_cents()<RENTAL_FEE: return
	world.recycling_cash = (world.cash_cents()-RENTAL_FEE)/100.0
	rental_day = world.day
	world.refresh_recycling_hud()
	show_booth()

func buy_store():
	if not near(BOOTH) or not booth_open() or owns_store or world.cash_cents()<STORE_FEE: return
	world.recycling_cash = (world.cash_cents()-STORE_FEE)/100.0
	owns_store = true
	refresh_vendor_sign()
	world.refresh_recycling_hud()
	show_booth()

func show_field_goods():
	if not near(BOOTH) or not booth_open() or not buyer_ready(): return
	var journal = world.technology
	var economy = world.town_economy
	journal.open_panel("Your market booth","Harvest and finds","Offer one item to the next shopper.")
	for item in range(economy.GOODS.size()):
		journal.add_choice("%s (%d) • $%.2f" % [economy.GOODS[item],economy.stock[item],economy.PRICES[item]/100.0],
			sell_field_good.bind(item),economy.stock[item]<1)
	journal.add_choice("Back to booth",show_booth)

func sell_field_good(item: int):
	var economy = world.town_economy
	if not near(BOOTH) or not booth_open() or not buyer_ready() or item not in range(economy.GOODS.size()) or economy.stock[item]<1: return
	economy.stock[item] -= 1
	var payment: int = economy.PRICES[item]
	world.recycling_cash = (world.cash_cents()+payment)/100.0
	finish_sale(economy.GOODS[item],payment)

func sell(item: int):
	if not booth_open() or not near(BOOTH) or not buyer_ready() or item not in range(BOOTH_PAY.size()) or world.crate_goods[item]<1: return
	world.record_crate_sale(item,1,BOOTH_PAY[item])
	finish_sale(world.crate_names[item],BOOTH_PAY[item])

func finish_sale(item: String, payment: int):
	var sold := sold_today()
	sales_day = world.day
	sales = sold+1
	world.pda.record_trade(false)
	world.refresh_recycling_hud()
	var buyer: String = CUSTOMERS[sold%CUSTOMERS.size()]
	var receipt := "%s bought %s for $%.2f." % [buyer,item.to_lower(),payment/100.0]
	if world.pda.complete_first_sale():
		receipt += "\n\n%s: If you’re looking for more work, the Post Office pays for a three-stop delivery route." % buyer
		world.technology.show_story("Your First Sale",receipt)
	else:
		world.technology.show_story("Booth sale",receipt)

func refresh_vendor_sign():
	vendor_sign.text = "YOUR MARKET SHOP" if owns_store and not coop_display else "YOUR VENDOR BOOTH"

func update(delta: float):
	if not is_instance_valid(stalls): return
	var status := schedule()
	if board_status.text!=status: board_status.text = status
	stalls.visible = booth_open()
	order_stall.visible = is_open()
	if not stalls.visible: return
	var sold := sold_today()
	var next_round := mini(sold/CUSTOMERS.size(),(sale_limit()-1)/CUSTOMERS.size())
	var round_sales := sold-next_round*CUSTOMERS.size()
	if crowd_day!=world.day or crowd_round!=next_round:
		crowd_day = world.day
		crowd_round = next_round
		for i in range(shoppers.size()):
			shoppers[i].position = SHOPPER_START[i]
			shoppers[i].visible = i>=round_sales
	for i in range(shoppers.size()):
		var person := shoppers[i]
		if not person.visible: continue
		var target := SHOPPER_EXIT if i<round_sales else SALE_SPOT+Vector3(float(i-round_sales)*1.27,0,-float(i-round_sales)*.57)
		if world.walk_crate_customer(person,target,delta,2.27) and i<round_sales: person.hide()

func snapshot() -> Dictionary:
	return {"date":market_day,"legacy_lineup_day":legacy_lineup_day,"orders":order_mask,"sales":sales,"sales_day":sales_day,"rental_day":rental_day,"owns_store":owns_store}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	var date: Variant = data.get("date")
	var delivered: Variant = data.get("orders")
	var count: Variant = data.get("sales")
	var last_sale: Variant = data.get("sales_day",date)
	if not date is int or not delivered is int or not count is int or not last_sale is int: return false
	if date<0 or date>day or delivered<0 or delivered>ORDER_MASK or count<0 or count>CUSTOMERS.size()*2: return false
	if last_sale<0 or last_sale>day or (last_sale==0 and count!=0): return false
	var rented: Variant = data.get("rental_day",0)
	var store: Variant = data.get("owns_store",false)
	var legacy: Variant = data.get("legacy_lineup_day",0)
	if not legacy is int or legacy<0 or legacy>day or (legacy!=0 and not market_date(legacy)): return false
	if not store is bool or not rented is int or rented<0 or rented>day: return false
	if count>CUSTOMERS.size() and rented!=last_sale and not store: return false
	return market_date(date) if date>0 else delivered==0

func restore(data: Dictionary):
	market_day = data.get("date",0)
	legacy_lineup_day = data.get("legacy_lineup_day",market_day)
	order_mask = data.get("orders",0)
	sales = data.get("sales",0)
	sales_day = data.get("sales_day",market_day)
	rental_day = data.get("rental_day",0)
	owns_store = data.get("owns_store",false)
	refresh_vendor_sign()
	crowd_day = 0
	update(0.0)
