extends RefCounted

const Auction := preload("res://AuctionHouse.gd")
const Purchases := preload("res://TownPurchases.gd")
const Hall := preload("res://HistoryHall.gd")
const Park := preload("res://OuterAreas.gd")
const Activities := preload("res://TownActivities.gd")
const PRICE := 600
const SITES := [
	Activities.OVERLOOK+Vector3(-2.0,0,.5),
	Vector3(34,0,73.5),
	Park.PARK_DESK+Vector3(0,0,3.1),
]
const LOCATIONS := ["Old bus shelter", "Path east of Community Plaza", "Maple Lake park keepers"]
const ALL_FINDS := 0b111

var world: Node3D
var owned := false
var recovered := 0
var markers: Array[Node3D] = []

func setup(game: Node3D):
	world = game
	for site: Vector3 in SITES:
		var stake := Node3D.new()
		world.add_child(stake)
		stake.position = site
		world.room_piece(stake,Vector3(0,.23,0),Vector3(.12,.46,.12),Color("#76613e"))
		world.room_piece(stake,Vector3(0,.42,0),Vector3(.32,.18,.18),Color("#eeb346"))
		Hall.add_sign(stake,Vector3(0,.86,0),"SALVAGE",24)
		markers.append(stake)
	refresh_markers()

func refresh_markers():
	for index in range(markers.size()):
		markers[index].visible = owned and (recovered & (1<<index))==0

func offer_activity(activities) -> bool:
	if world.town_purchases.safe_reachable():
		activities.offer("Salvage route" if owned else "Ask about the salvage kit",show_route)
		return true
	if not owned or not world.technology.outdoor_safe(): return false
	for index in range(SITES.size()):
		if markers[index].visible and activities.near(SITES[index],1.5):
			activities.offer("Sweep with the salvage kit",recover.bind(index))
			return true
	return false

func show_route():
	if not world.town_purchases.safe_reachable(): return
	var ui = world.technology
	if owned:
		var stops: PackedStringArray = []
		var found := 0
		for index in range(SITES.size()):
			var checked := (recovered & (1<<index))!=0
			found += int(checked)
			stops.append("%s · %s" % ["Found" if checked else "Search",LOCATIONS[index]])
		ui.open_panel("Salvage route","%d of %d found" % [found,SITES.size()],"\n".join(stops))
	else:
		ui.open_panel("Salvage kit",world.auction.money(PRICE),"Sweep three marked spots around town. Keep the finds or have the Plaza Auction House sell them.")
		ui.add_choice("Buy salvage kit • "+world.auction.money(PRICE),buy,world.cash_cents()<PRICE)
	ui.add_choice("Close",ui.close_panel)

func buy():
	if owned or not world.town_purchases.safe_reachable(): return
	if not world.town_economy.spend(PRICE): return
	owned = true
	refresh_markers()
	show_route()

func recover(index: int):
	if index not in range(SITES.size()) or not owned or (recovered & (1<<index))!=0 or not world.technology.outdoor_safe(): return
	if not world.town_activities.near(SITES[index],1.5): return
	var item := Auction.FIRST_SALVAGE+index
	recovered |= 1<<index
	world.auction.add_collectible(item)
	refresh_markers()
	var ui = world.technology
	ui.open_panel(Auction.LOTS[item][0],LOCATIONS[index],Auction.LOTS[item][1]+" Added to your collection.")
	ui.add_choice("Close",ui.close_panel)

func snapshot() -> Dictionary:
	return {"owned":owned,"recovered":recovered}

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	var kit: Variant = data.get("owned",false)
	var found: Variant = data.get("recovered",0)
	return kit is bool and found is int and found>=0 and found<=ALL_FINDS and (kit or found==0)

func restore(data: Dictionary):
	owned = data.get("owned",false)
	recovered = data.get("recovered",0)
	refresh_markers()
