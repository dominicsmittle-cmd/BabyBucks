extends SceneTree

const GAME := preload("res://Main.tscn")
const Auction := preload("res://AuctionHouse.gd")
const Purchases := preload("res://TownPurchases.gd")
const Salvage := preload("res://SalvageKit.gd")

var game: Node3D
var house: Auction
var purchases: Purchases
var failures := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, reason: String):
	if not condition:
		failures += 1
		printerr(reason)

func choose(label: String):
	for button in game.technology.actions.find_children("*","Button",true,false):
		if button.text==label:
			check(not button.disabled,"Disabled button "+label)
			if not button.disabled: button.pressed.emit()
			return
	check(false,"Missing button "+label)

func open_clerk():
	game.teleport_player(Auction.ROOM+Auction.DESK)
	game.update_business_room(0.0)
	check(game.object_buttons[0].visible and game.object_buttons[0].text=="Talk to the auction clerk","Auction desk had no interaction")
	game.object_buttons[0].pressed.emit()

func enter_room():
	game.teleport_player(Auction.FRONT+Vector3(0,0,.4))
	game.door_delay = 0
	game.check_business_door(0.0,Vector3.FORWARD)
	check(game.active_business==game.AUCTION_HOUSE,"The auction's front door did not open")
	open_clerk()

func close_panel():
	game.technology.close_panel()

func restore(saved: Dictionary):
	check(game.valid_saved_progress(saved),"Auction progress failed saved-game validation")
	game.reset_for_load()
	game.restore_progress(saved)

func verify_card(title: String):
	for i in range(7): await process_frame
	var card: Control = game.technology.body.get_parent()
	check(card.get_viewport_rect().encloses(card.get_global_rect()),title+" does not fit without scrolling")

func run():
	root.size = Vector2i(960,540)
	game = GAME.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.save_ready = false
	var old: Dictionary = game.save_defaults.duplicate(true)
	old.erase("auction")
	old.erase("town_purchases")
	old.starter_home = true
	old.recycling_cash = 380.0
	restore(old)
	game.escape_pod.reset()
	house = game.auction
	purchases = game.town_purchases

	for at: Vector3 in [Auction.FRONT, Purchases.NAMING_DESK, Purchases.DEALER, Purchases.FILE_DESK]+Purchases.PROPERTY_SITES:
		check(not game.world_blocked(at,Vector3.INF),"An auction location is blocked: %s" % at)
	check(Auction.floor_clear(Auction.DESK),"The auction counter is behind an obstacle")
	game.day = 6
	house.sync_day()
	enter_room()
	game.yard_sales.pack = [[0,95]]
	game.fish_catch = [1310]
	house.add_collectible(Auction.DUCK)
	var initial: int = game.cash_cents()
	choose("Consign an item")
	choose("Yard-sale finds")
	choose(game.YardSales.GOODS[0][0])
	choose("Hand it to the clerk")
	check(game.yard_sales.pack.is_empty() and house.state.queue.size()==1 and game.cash_cents()==initial,"Consignment moved neither the item nor its payout correctly")
	choose("Consign an item")
	choose("Fish from your catch")
	choose(house.item_name(1,1310))
	choose("Hand it to the clerk")
	choose("Consign an item")
	choose("Collectibles & salvage")
	choose("Rubber duck")
	choose("Hand it to the clerk")
	check(house.state.queue.size()==3 and house.state.stock.is_empty() and game.fish_catch.is_empty(),"Owned fish and collectibles could not be consigned")
	close_panel()
	var pending: Dictionary = game.capture_progress()
	restore(pending)
	check(house.state.queue.size()==3 and house.state.cash==0,"Reloading changed pending consignments")
	game.advance_alien_day()
	enter_room()
	check(house.state.cash==0,"The house paid before auction day was over")
	house.consign(1,0,1310)
	check(house.state.queue.size()==3,"Auction-day consignments were accepted")
	choose("See today’s lots")
	await verify_card("Auction lot")
	choose("Next lot")
	choose("Next lot")
	choose("Next lot")
	var starting_price := house.bid_price(Auction.SAFE,3)
	choose("Bid "+house.money(starting_price))
	check(house.state.bids[3]>starting_price and game.cash_cents()==initial,"An NPC bid was missing or lost bids deducted cash")
	var bid_progress: Dictionary = game.capture_progress()
	close_panel()
	restore(bid_progress)
	enter_room()
	for attempt in range(7):
		if house.state.safe_week>=0: break
		house.bid(3)
	check(house.state.safe_week==0 and game.cash_cents()<initial and house.state.cash==0,"The winning bid did not deliver its safe")
	choose("Next lot")
	for attempt in range(7):
		if house.owns_deed(0): break
		house.bid(4)
	check(house.owns_deed(0) and not purchases.gates[0].visible,"The purchased deed did not unboard the property")
	close_panel()
	game.leave_business_room()
	game.advance_alien_day()
	check(house.state.queue.is_empty() and house.state.cash>0,"The auction did not settle on the next day")
	var proceeds: int = house.state.cash
	var settled: Dictionary = game.capture_progress()
	restore(settled)
	enter_room()
	var before_collect: int = game.cash_cents()
	choose("Collect "+house.money(proceeds))
	house.collect()
	check(game.cash_cents()==before_collect+proceeds and house.state.cash==0,"Payout did not transfer exactly once")
	close_panel()
	game.leave_business_room()

	game.teleport_player(Purchases.PROPERTY_SITES[0])
	purchases.show_property(0)
	choose("Read the note")
	check(purchases.clocks[0].visible,"The deed's note did not uncover its next clue")
	close_panel()
	game.teleport_player(Purchases.PROPERTY_SITES[0]+Purchases.PROPERTY_CLUES[0])
	purchases.show_lockbox(0)
	check(house.state.stock.get(Auction.SHED_TROPHY,0)==1 and not purchases.clocks[0].visible,"The deed's lockbox did not grant its collectible")
	close_panel()

	game.enter_business_room(Purchases.MECHANIC)
	game.teleport_player(game.business_rooms[Purchases.MECHANIC].position+Purchases.SAFE_COUNTER)
	game.town_activities.tick(0.0)
	check(game.town_activities.button.text=="Open the locked safe","The auto shop did not offer to open a purchased safe")
	purchases.show_safe()
	choose("Open the safe • $1")
	check(house.state.document==1 and house.state.safe_week==-1,"Opening the auction safe did not reveal the file")
	close_panel()
	game.leave_business_room()
	game.teleport_player(Purchases.FILE_DESK)
	purchases.show_document()
	check(house.state.document==2 and house.state.stock.get(Auction.RELAY_TOKEN,0)==1,"The Graywater file did not resolve at History Hall")
	close_panel()

	game.teleport_player(Purchases.NAMING_DESK)
	purchases.show_naming()
	choose("Park Bench  •  $12.00")
	await verify_card("Naming rights entry")
	var entry: LineEdit = game.technology.actions.find_children("*","LineEdit",false,false)[0]
	entry.text = "  Dome  "
	choose("Buy naming rights")
	check(purchases.state.names[0]=="Dome" and purchases.signs[0][0].text=="Dome Bench","The park sign did not display the chosen name")
	close_panel()
	game.teleport_player(Purchases.DEALER)
	purchases.show_furniture()
	choose("Wandering side table  •  $2.25")
	choose("Buy and display")
	check(purchases.furniture[0].visible and purchases.furniture[0].position==Purchases.FURNITURE_SPOTS[0],"Furniture did not appear in the tent")
	close_panel()
	for i in range(20):
		if purchases.state.position!=0: break
		game.advance_alien_day()
	check(purchases.state.position!=0,"The cursed furniture never moved overnight")
	var end: Dictionary = game.capture_progress()
	var position: Vector3 = purchases.furniture[0].position
	restore(end)
	check(purchases.furniture[0].position==position and purchases.signs[0][0].text=="Dome Bench","Reloading lost a renamed sign or the new furniture position")
	for cycle in [1,2]:
		house.state.safe_week = cycle
		game.enter_business_room(Purchases.MECHANIC)
		game.teleport_player(game.business_rooms[Purchases.MECHANIC].position+Purchases.SAFE_COUNTER)
		var before_safe: int = game.cash_cents()
		purchases.show_safe()
		choose("Open the safe • $1")
		var after: int = game.cash_cents()
		if cycle==1:
			check(after==before_safe+7900,"The cash safe did not pay out")
		else:
			check(after==before_safe-100 and house.state.stock.get(Auction.DUCK,0)==1,"The duck safe did not deliver the duck")
		purchases.open_safe()
		check(game.cash_cents()==after,"The same auction safe opened twice")
		close_panel()
		game.leave_business_room()
	await check_salvage(old)
	if failures==0: print("Auction bidding, escrow, payouts, deeds, safe outcomes, signage, furniture, and the salvage route passed.")
	quit(0 if failures==0 else 1)

func check_salvage(old: Dictionary):
	old = old.duplicate(true)
	old.erase("salvage_kit")
	old.recycling_cash = 5.99
	restore(old)
	game.escape_pod.reset()
	var kit: Salvage = game.salvage_kit
	check(not kit.owned and kit.recovered==0,"An older save started with salvage already unlocked")
	check(not kit.valid_snapshot({"recovered":1}),"A save could claim salvage finds without buying the kit")
	for site: Vector3 in Salvage.SITES:
		check(not game.world_blocked(site,Vector3.INF) and game.can_step_on_land(site+Vector3(0,0,1),site),
			"A salvage marker is off the walking path: %s" % site)
	game.teleport_player(Salvage.SITES[0])
	game.town_activities.tick(0.0)
	check(not kit.markers[0].visible and game.town_activities.button.text!="Sweep with the salvage kit",
		"The locked route exposed a salvage marker")
	kit.recover(0)
	check(house.state.stock.is_empty(),"Salvage could be collected without the kit")

	game.teleport_player(game.business_doors[Purchases.MECHANIC]+Vector3(0,0,.4))
	game.door_delay = 0
	game.check_business_door(0.0,Vector3.FORWARD)
	check(game.active_business==Purchases.MECHANIC,"The auto shop door did not open")
	if game.active_business!=Purchases.MECHANIC:
		game.enter_business_room(Purchases.MECHANIC)
	game.teleport_player(game.business_rooms[Purchases.MECHANIC].position+Purchases.SAFE_COUNTER)
	game.town_activities.tick(0.0)
	check(game.town_activities.button.text=="Ask about the salvage kit","The auto shop did not offer the salvage kit")
	game.town_activities.button.pressed.emit()
	kit.buy()
	check(not kit.owned and game.cash_cents()==599,"An unaffordable purchase changed the save or cash")
	close_panel()
	game.recycling_cash = 6.0
	game.town_activities.tick(0.0)
	game.town_activities.button.pressed.emit()
	choose("Buy salvage kit • $6.00")
	await verify_card("Salvage route")
	kit.buy()
	check(kit.owned and game.cash_cents()==0 and kit.markers[0].visible,"The first purchase did not unlock the route once")
	close_panel()
	game.leave_business_room()
	kit.recover(0)
	check(kit.recovered==0,"Salvage could be collected from across town")

	for index in range(Salvage.SITES.size()):
		game.teleport_player(Salvage.SITES[index])
		game.town_activities.begin_prompt_frame()
		game.town_activities.tick(0.0)
		game.town_activities.finish_prompt_frame()
		check(game.town_activities.button.visible and game.town_activities.button.text=="Sweep with the salvage kit",
			"Salvage had no reachable interaction at stop %d" % index)
		game.town_activities.button.pressed.emit()
		kit.recover(index)
		check(house.state.stock.get(Auction.FIRST_SALVAGE+index,0)==1 and not kit.markers[index].visible,
			"A find was missing or could be duplicated")
		close_panel()
	check(kit.recovered==Salvage.ALL_FINDS,"The three-stop route could not be completed")

	var progress: Dictionary = game.capture_progress()
	restore(progress)
	check(kit.owned and kit.recovered==Salvage.ALL_FINDS and game.cash_cents()==0,
		"Reloading lost the kit, its finds, or the purchase charge")
	enter_room()
	choose("Consign an item")
	choose("Collectibles & salvage")
	choose(Auction.LOTS[Auction.FIRST_SALVAGE][0])
	choose("Hand it to the clerk")
	check(not house.state.stock.has(Auction.FIRST_SALVAGE) and house.state.queue.size()==1,
		"Salvage could not be handed to the auction clerk")
	close_panel()
	restore(game.capture_progress())
	game.teleport_player(Salvage.SITES[0])
	kit.recover(0)
	check(not kit.markers[0].visible and not house.state.stock.has(Auction.FIRST_SALVAGE),
		"A sold item reappeared at its original marker")
