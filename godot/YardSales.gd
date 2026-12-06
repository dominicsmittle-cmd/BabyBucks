extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const Hall := preload("res://HistoryHall.gd")
const Estate := preload("res://Westwood.gd")
const SALE_SITES := [Vector3(26,0,10.9),Vector3(-34,0,10.9),(Vector3(-197,0,-54)+WorldExpansion.OLD_TOWN_SHIFT)]
const SELLERS := ["Nora’s Yard Sale","Eli’s Yard Sale","Old Town Yard Sale"]
const DEALER := Vector3(-70,0,17.95)
const GOOSE_OWNER := Estate.FRONT_GATE+Vector3(-4.5,0,2.5)
const GOOSE_BUYER := Vector3(-82,0,17.95)
const GOOSE_YARD := Vector3(4.1,0,-8.8)
const PACK_LIMIT := 6
const DEALER_LIMIT := 3
const OPEN := 18.75
const CLOSE := 87.5
# Name, normal purchase base in cents, normal resale base in cents, category.
const GOODS := [
	["Space Rangers DVD",95,120,0],["The Last Ferry DVD",125,160,0],["Mystery matinee DVD",75,95,0],
	["Plastic wristwatch",90,115,1],["Pocket watch",245,310,1],["Glow watch",185,230,1],
	["Ceramic frog",70,95,2],["Tin rocket",145,170,2],["Lopsided birdhouse",110,140,2],
	["Signed stunt DVD",390,560,0],["Meteor-dial watch",480,670,1],["Porcelain moon goose",340,470,2],
]
const CATEGORIES := ["DVDs","watches","collectibles"]
enum Goose { WAITING, HOME, SOLD }

var world: Node3D
var sites: Array[Node3D] = []
var displays: Array[Node3D] = []
var labels: Array[Label3D] = []
var geese: Array[Node3D] = []
var goose := Goose.WAITING
var purchases_day := 0
var bought := 0
var dealer_day := 0
var sold := 0
var pack: Array = []
var display_day := 0

func setup(game: Node3D):
	world = game
	for i in range(SALE_SITES.size()):
		var stand := prop(world,SALE_SITES[i]+Vector3(0,0,-1.05))
		sites.append(stand)
		world.room_piece(stand,Vector3(0,.65,0),Vector3(2.55,.17,1.15),Color("#8d6b52"))
		for x in [-.98,.98]:
			world.room_piece(stand,Vector3(x,.32,0),Vector3(.11,.64,.72),Color("#7e674c"))
		world.room_piece(stand,Vector3(0,.746,0),Vector3(1.55,.032,1.17),[Color("#b56665"),Color("#55867e"),Color("#a98552")][i])
		Hall.add_sign(stand,Vector3(0,1.68,.07),SELLERS[i],28)
		Hall.add_sign(stand,Vector3(0,1.27,.40),"",20)
		labels.append(stand.get_child(-1))
		displays.append(prop(stand,Vector3.ZERO))
	for at in [GOOSE_OWNER+Vector3(0,0,-1.2),GOOSE_YARD,GOOSE_BUYER+Vector3(-1.5,0,-.4)]:
		geese.append(make_goose(at))
	Hall.add_sign(world,DEALER+Vector3(0,1.6,-.4),"SECONDHAND DEALER",27)
	Hall.add_sign(world,GOOSE_BUYER+Vector3(0,1.56,-.83),"MILO • LAWN ORNAMENTS",23)
	refresh()

func prop(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func make_goose(at: Vector3) -> Node3D:
	var node := prop(world,at)
	var white := Color("#f0dfbf")
	var orange := Color("#e4934c")
	world.room_piece(node,Vector3(0,.14,0),Vector3(1.13,.28,.94),Color("#827b6b"))
	world.ball(Vector3(0,.7,0),Vector3(.85,.86,1.44),white,node)
	world.ball(Vector3(0,1.11,.42),Vector3(.36,1.16,.34),white,node)
	world.ball(Vector3(0,1.72,.52),Vector3(.41,.40,.57),white,node)
	world.ball(Vector3(0,1.65,.86),Vector3(.24,.15,.42),orange,node)
	for x in [-.165,.165]:
		world.ball(Vector3(x,1.76,.66),Vector3(.09,.10,.08),Color("#322b27"),node)
	return node

func sale_site(day: int) -> int:
	var weekday := (day-1)%7
	return ((day-1)/7+weekday/2)%SALE_SITES.size() if weekday in [1,3,5] else -1

func is_open() -> bool:
	return sale_site(world.day)>=0 and world.day_time>=OPEN and world.day_time<CLOSE

func stock(day: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = day*47017+953
	var items: Array[int] = []
	for category in range(CATEGORIES.size()):
		items.append(category*3+rng.randi_range(0,2))
	if (day-1)%7==5: items[0] = 9+rng.randi_range(0,2)
	return items

func asking_price(item: int, slot: int, day: int) -> int:
	var variation := ((day*17+item*7+slot*11)%7-3)*8
	return maxi(35,int(GOODS[item][1])+variation)

func demand(day: int) -> int:
	return (day-1)%CATEGORIES.size()

func offer_price(item: int, day: int) -> int:
	var base: int = GOODS[item][2]
	if GOODS[item][3]==demand(day): return roundi(base*1.17)
	return roundi(base*.78)

func sale_taken(slot: int) -> bool:
	return purchases_day==world.day and bool(bought&(1<<slot))

func buyer_count() -> int:
	return sold if dealer_day==world.day else 0

func refresh():
	var today := sale_site(world.day)
	for i in range(sites.size()):
		sites[i].visible = i==today
	for i in range(geese.size()):
		geese[i].visible = i==goose
	if today<0: return
	var parent := displays[today]
	if display_day!=world.day:
		for child in parent.get_children():
			parent.remove_child(child)
			child.queue_free()
		for item in stock(world.day):
			var slot := parent.get_child_count()
			var tray := prop(parent,Vector3((slot-1)*.65,.84,0))
			var color: Color = [Color("#af5e54"),Color("#cbb270"),Color("#8ba488")][GOODS[item][3]]
			world.room_piece(tray,Vector3.ZERO,Vector3(.38,.12,.29),color)
			world.ball(Vector3(0,.105,.02),Vector3(.20,.12,.20),color.lightened(.24),tray)
		display_day = world.day
	for slot in range(parent.get_child_count()):
		parent.get_child(slot).visible = not sale_taken(slot)
	update_sign()

func update_sign():
	var today := sale_site(world.day)
	if today<0: return
	var words := "OPEN" if is_open() else "9 AM – 8 PM"
	if labels[today].text!=words: labels[today].text = words

func nearby(at: Vector3) -> bool:
	return world.technology.outdoor_safe() and world.town_activities.near(at,1.78)

func offer_activity(activities) -> bool:
	var today := sale_site(world.day)
	if today>=0 and activities.near(SALE_SITES[today],1.78):
		activities.offer("Browse yard sale",show_sale)
	elif activities.near(DEALER,1.78):
		activities.offer("Sell yard-sale finds",show_dealer)
	elif goose==Goose.WAITING and activities.near(GOOSE_OWNER,1.78):
		activities.offer("Reverse yard sale",show_goose_owner)
	elif goose==Goose.HOME and activities.near(GOOSE_BUYER,1.78):
		activities.offer("Offer Milo the goose",show_goose_buyer)
	else:
		return false
	return true

func show_sale():
	var today := sale_site(world.day)
	if today<0 or not nearby(SALE_SITES[today]): return
	var ui = world.technology
	var words := "Cash $%.2f  •  Bag %d/%d" % [world.recycling_cash, pack.size(),PACK_LIMIT]
	if not is_open(): words = "Open 9 AM to 8 PM."
	var preferred: String = CATEGORIES[demand(world.day)]
	ui.open_panel(SELLERS[today],"Flea market wants "+preferred+" today",words)
	if is_open():
		var items := stock(world.day)
		for slot in range(items.size()):
			var item := items[slot]
			var price := asking_price(item,slot,world.day)
			var label := "%s  •  $%.2f" % [GOODS[item][0],price/100.0]
			if sale_taken(slot): label = "%s  •  Sold" % GOODS[item][0]
			ui.add_choice(label,buy.bind(slot),sale_taken(slot) or pack.size()>=PACK_LIMIT or world.cash_cents()<price)
	ui.add_choice("Close",ui.close_panel)

func buy(slot: int):
	var today := sale_site(world.day)
	if today<0 or slot not in range(3) or not nearby(SALE_SITES[today]) or not is_open() or sale_taken(slot) or pack.size()>=PACK_LIMIT: return
	var item := stock(world.day)[slot]
	var price := asking_price(item,slot,world.day)
	if not world.town_economy.spend(price): return
	if purchases_day!=world.day:
		purchases_day = world.day
		bought = 0
	bought |= 1<<slot
	pack.append([item,price])
	refresh()
	show_sale()

func show_dealer(page: int = 0):
	if not nearby(DEALER): return
	var ui = world.technology
	page = clampi(page,0,maxi(0,(pack.size()-1)/2))
	var words := "Today I’m paying extra for %s. I’ll buy %d more items today." % [CATEGORIES[demand(world.day)],DEALER_LIMIT-buyer_count()]
	if pack.is_empty(): words += "\nYard sales run three days a week. Look for tables in town and Old Town."
	ui.open_panel("Secondhand dealer","Cash $%.2f" % world.recycling_cash,words)
	for index in range(page*2,mini(page*2+2,pack.size())):
		var entry: Array = pack[index]
		var price := offer_price(entry[0],world.day)
		ui.add_choice("%s  •  $%.2f (paid $%.2f)" % [GOODS[entry[0]][0],price/100.0,entry[1]/100.0],sell.bind(index,page),buyer_count()>=DEALER_LIMIT)
	var row: HBoxContainer = ui.add_row()
	if page>0: ui.add_choice("Previous",show_dealer.bind(page-1),false,row)
	if page*2+2<pack.size(): ui.add_choice("Next",show_dealer.bind(page+1),false,row)
	ui.add_choice("Close",ui.close_panel,false,row)

func sell(index: int, page: int):
	if not nearby(DEALER) or index not in range(pack.size()) or buyer_count()>=DEALER_LIMIT: return
	if dealer_day!=world.day:
		dealer_day = world.day
		sold = 0
	var item: Array = pack.pop_at(index)
	sold += 1
	world.recycling_cash = (world.cash_cents()+offer_price(item[0],world.day))/100.0
	world.refresh_recycling_hud()
	show_dealer(page)

func show_goose_owner():
	if goose!=Goose.WAITING or not nearby(GOOSE_OWNER): return
	var ui = world.technology
	ui.open_panel("Reverse yard sale","Westwood","Vivian will pay you $5 to take her six-foot ceramic goose. She says the neighborhood voted.")
	ui.add_choice("Take the goose  •  +$5",take_goose)
	ui.add_choice("Close",ui.close_panel)

func take_goose():
	if goose!=Goose.WAITING or not nearby(GOOSE_OWNER): return
	goose = Goose.HOME
	world.recycling_cash = (world.cash_cents()+500)/100.0
	world.refresh_recycling_hud()
	refresh()
	var ui = world.technology
	ui.open_panel("You own a goose","Delivered to your lot","Keep it there, or ask Milo at the flea market what it’s worth.")
	ui.add_choice("Close",ui.close_panel)

func show_goose_buyer():
	if goose!=Goose.HOME or not nearby(GOOSE_BUYER): return
	var ui = world.technology
	ui.open_panel("Milo wants the goose","Flea market","“Six feet tall? Finally, something to put beside my tiny pond.”")
	ui.add_choice("Sell the goose  •  $6.50",sell_goose)
	ui.add_choice("Keep it",ui.close_panel)

func sell_goose():
	if goose!=Goose.HOME or not nearby(GOOSE_BUYER): return
	goose = Goose.SOLD
	world.recycling_cash = (world.cash_cents()+650)/100.0
	world.refresh_recycling_hud()
	refresh()
	world.technology.close_panel()
	world.show_notice("Milo bought the goose  •  +$6.50")

func snapshot() -> Dictionary:
	return {"goose":goose,"purchases_day":purchases_day,"bought":bought,"dealer_day":dealer_day,"sold":sold,"pack":pack.duplicate(true)}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	for key in ["goose","purchases_day","bought","dealer_day","sold"]:
		if not data.get(key,0) is int: return false
	var goods: Variant = data.get("pack",[])
	if not goods is Array or goods.size()>PACK_LIMIT: return false
	for entry in goods:
		if not entry is Array or entry.size()!=2 or not entry[0] is int or not entry[1] is int: return false
		if entry[0] not in range(GOODS.size()) or entry[1] not in range(35,505): return false
	var purchase: int = data.get("purchases_day",0)
	var dealer: int = data.get("dealer_day",0)
	var bought_mask: int = data.get("bought",0)
	var sales: int = data.get("sold",0)
	return data.get("goose",0) in Goose.values() and purchase in range(day+1) and dealer in range(day+1) \
		and bought_mask in range(8) and sales in range(DEALER_LIMIT+1) \
		and (bought_mask==0 or (purchase>0 and sale_site(purchase)>=0)) and (sales==0 or dealer>0)

func restore(data: Dictionary):
	goose = data.get("goose",Goose.WAITING)
	purchases_day = data.get("purchases_day",0)
	bought = data.get("bought",0)
	dealer_day = data.get("dealer_day",0)
	sold = data.get("sold",0)
	pack = data.get("pack",[]).duplicate(true)
	refresh()
