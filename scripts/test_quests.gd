extends SceneTree

const GAME := preload("res://Main.tscn")
const Technology := preload("res://AlienTechnology.gd")
const West := preload("res://WestFieldwork.gd")
const Districts := preload("res://WestDistricts.gd")
const South := preload("res://Southside.gd")
const Pod := preload("res://EscapePod.gd")
const Cliffs := preload("res://NorthsideCliffs.gd")
const Market := preload("res://WeeklyMarket.gd")
const Fish := preload("res://FishingCatch.gd")
const Mirror := preload("res://AppearanceMenu.gd")
const Plaza := preload("res://CommunityPlaza.gd")
const Merchant := preload("res://PlazaMerchant.gd")
const Economy := preload("res://TownEconomy.gd")
const Shop := preload("res://ShopLife.gd")

var failures := 0
var town: Node3D
var notes: RefCounted

func _initialize():
	call_deferred("run")

func check(value: bool, message: String) -> bool:
	if not value:
		failures += 1
		printerr(message)
	return value

func choose(label: String):
	for button in notes.actions.get_children():
		if button.text==label:
			button.pressed.emit()
			return
	check(false,"Missing quest choice: "+label)

func use_site(id: String, offset: Vector3 = Vector3.ZERO):
	var at: Vector3 = notes.points[id].node.position+offset
	at.y = town.ground_height(at)
	check(not town.world_blocked(at,Vector3.INF) and not town.OuterAreas.in_district_water(at),"Unreachable quest interaction: "+id)
	town.teleport_player(at)
	notes.tick(0.0)
	if check(notes.near_action==id and notes.use_button.visible,"Missing quest prompt for "+id):
		notes.use_button.pressed.emit()

func close():
	if notes.panel.visible: notes.close_panel()

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.escape_pod.crash_time = -1.0
	town.escape_pod.inside = false
	town.starter_home = true
	town.day = 2
	town.day_time = 35.0
	town.alien.show()
	notes = town.technology
	notes.tick(0.0)
	check(notes.field_button.visible and notes.field_button.text=="PDA","PDA missing before finding the recorder")
	notes.field_button.pressed.emit()
	check(notes.panel.heading.text=="PDA","Top button did not open the assistant")
	choose("Alien field notes")
	check(notes.description.text.contains("workstation"),"The journal does not explain how to start the crash quest")
	close()

	check_west()
	check_district_upgrade()
	check_southside()
	await check_hatches()
	check_pod()
	town.leave_home_mode()
	await check_wick()
	check_weather()
	check_weekly_market()
	check_plaza_and_pda()
	check_mirror()
	check_slots_and_bus()
	check_cemetery_and_impacts()
	check_town_economy()
	check_first_sale()
	check_bed_sleep()
	if failures==0: print("Quest and save tests passed, including the first sale, market rotations, bed poses, save slots, and prior town regressions.")
	quit(0 if failures==0 else 1)

func check_west():
	use_site("quarry_desk")
	choose("Accept survey")
	close()
	check(notes.west.quarry_step==1 and notes.tracked_quest=="quarry","Quarry survey failed to start or pin")
	check(not notes.field_ready("quarry_sample_1"),"A later sample was active too early")
	var ramp := Districts.spiral_route()
	var path := PackedVector3Array([Vector3(-77,0,92)])
	path.append_array(ramp)
	var pos := path[0]
	for stop in path:
		var reached: Vector3 = town.solid_walk(pos,(stop-pos)*Vector3(1,0,1))
		check(Vector2(reached.x,reached.z).distance_to(Vector2(stop.x,stop.z))<.12,"Quarry ramp blocked going down at "+str(stop))
		pos = Vector3(stop.x,town.ground_height(stop),stop.z)
	path.reverse()
	for stop in path:
		var reached: Vector3 = town.solid_walk(pos,(stop-pos)*Vector3(1,0,1))
		check(Vector2(reached.x,reached.z).distance_to(Vector2(stop.x,stop.z))<.12,"Quarry ramp blocked going up at "+str(stop))
		pos = Vector3(stop.x,town.ground_height(stop),stop.z)
	use_site("quarry_sample_0")
	close()
	var checkpoint: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(checkpoint),"Quarry checkpoint rejected")
	notes.restore({})
	check(notes.west.quarry_step==0,"Fresh quarry progress did not reset")
	town.restore_progress(checkpoint)
	check(notes.west.quarry_step==2 and notes.tracked_quest=="quarry","Quarry samples or pinned objective lost on load")
	town.day += 1
	for i in range(1,3):
		use_site("quarry_sample_%d" % i)
		close()
	var cash: int = town.cash_cents()
	use_site("quarry_desk")
	close()
	check(town.cash_cents()==cash+650,"Quarry payment missing after getting three samples")
	use_site("quarry_desk")
	close()
	check(town.cash_cents()==cash+650 and notes.west.quarry_step==0,"Quarry payout could be repeated on the same day")
	town.day += 1
	use_site("quarry_desk")
	choose("Accept survey")
	close()
	check(notes.west.quarry_step==1,"Quarry survey did not reopen on the next day")

	use_site("ruins_desk")
	choose("Accept investigation")
	close()
	for i in [1,0,2]:
		use_site("ruins_relic_%d" % i)
		close()
	check(notes.west.relics==West.ALL_RELICS,"Ruins did not record all three inscriptions")
	use_site("ruins_cistern")
	choose("Wheel → Bell → Gate")
	close()
	check(not notes.west.cistern_open,"Wrong combination opened the cistern")
	use_site("ruins_cistern")
	choose("Gate → Wheel → Bell")
	close()
	check(notes.west.cistern_open and notes.west.cistern_lid.position.x>1.0,"Correct combination did not open the cistern")
	cash = town.cash_cents()
	use_site("ruins_desk")
	close()
	check(notes.west.ruins_paid and town.cash_cents()==cash+1000 and not notes.field_ready("ruins_desk"),"Ruins payment was missing or repeatable")
	var finished: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(finished),"Completed ruins save was rejected")

func check_district_upgrade():
	var ramp := Districts.spiral_route()
	var anchors := Array(ramp)
	anchors.append_array([Vector3(-75,0,135.2),Vector3(Districts.MINE_EXIT.x,0,Districts.MINE_EXIT.z)])
	for side in [-.65,0.0,.65]:
		for reverse in [false,true]:
			check_walk("Quarry ramp edge and mine approach",Districts.craft_street(anchors),side,reverse)

	town.door_delay = 0.0
	town.teleport_player(Districts.MINE_DOOR+Vector3(0,0,.36))
	town.check_business_door(0.1,Vector3.FORWARD)
	check(town.active_business==town.QUARRY_MINE and town.view_camera.environment==town.quarry_mine.environment,"Walking through the mine entrance did not load the mine")
	var mine: RefCounted = town.quarry_mine
	town.teleport_player(mine.room.position+mine.VEINS[0]+Vector3(1,0,0))
	var cash: int = town.cash_cents()
	town.object_action(0)
	town.object_action(0)
	check(town.cash_cents()==cash+mine.VALUES[0] and mine.ore_mask==1,"Mine vein did not pay once")
	var checkpoint: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(checkpoint) and checkpoint.position==Districts.MINE_EXIT,"Mine save does not restore at the quarry exit")
	town.object_action(2)
	check(town.active_business==-1 and town.alien.position==Districts.MINE_EXIT and town.sunlight.visible,"Leaving the mine did not restore the outdoors")
	var legacy := checkpoint.duplicate(true)
	legacy.erase("quarry_mine")
	for key in ["tour_started","tour_masks","tour_paid"]:
		legacy.alien_technology.west_fieldwork.erase(key)
	check(town.valid_saved_progress(legacy),"A save from before the district update was rejected")

	var mall := preload("res://WestwoodMarket.gd")
	check_walk("Mall entrance",Districts.craft_street([Vector3(-115,0,-101.5),mall.EXIT_AT,mall.DOOR]),0.0,false)
	town.door_delay = 0.0
	town.teleport_player(mall.DOOR+Vector3(0,0,.55))
	town.check_business_door(.03,Vector3.FORWARD)
	check(town.mall_room.visible and town.active_business==town.ShopLife.Venue.HOUSE_CO,"The mall's single entrance did not open")
	for venue: int in mall.DEPARTMENTS:
		town.teleport_player(town.mall_room.position+mall.department_offset(venue)+Vector3(0,0,.08))
		town.shop_life.daily[venue] = town.ShopLife.Visit.ORDINARY
		town.update_business_room(0.0)
		check(town.active_business==venue and town.shop_life.counter_button.visible,"Mall department is not reachable in the shared hall")
	town.leave_business_room()
	check(not town.mall_room.visible and town.alien.position==mall.EXIT_AT,"Mall department did not use the common exit")

	for tour in [0,1]:
		var desk := "history_desk" if tour==0 else "ruins_archive"
		var prefix := "history_stop_" if tour==0 else "ruins_rubbing_"
		use_site(desk)
		choose("Start the trail")
		close()
		for i in range(3):
			use_site(prefix+str(i))
			close()
		cash = town.cash_cents()
		use_site(desk)
		close()
		check(notes.west.tour_paid[tour] and town.cash_cents()==cash+(550 if tour==0 else 750),"District trail reward failed")
	check(town.valid_saved_progress(town.capture_progress()),"Finished district trails failed save validation")

	var wildlife: RefCounted = town.northside.wildlife
	var lion_start: Vector3 = wildlife.lion.position
	town.teleport_player(wildlife.ground(wildlife.TUMBLE_START))
	wildlife.update(.3)
	check(lion_start.distance_to(wildlife.lion.position)>.1,"The mountain lion did not wander")
	wildlife.event_day = town.day
	wildlife.tumble_state = 0
	wildlife.update(.1)
	check(wildlife.hiker.visible and wildlife.tumble_state==1,"The rare hiker event did not start near the trail")
	for i in range(42): wildlife.update(.22)
	check(not wildlife.hiker.visible,"The hiker did not recover and clear the trail")

func check_southside():
	notes.found = true
	town.day_time = Technology.LARRY_START
	town.shop_owners[1].show()
	town.shop_owners[1].position = Technology.LARRY
	use_site("larry")
	close()
	check(notes.stage[Technology.Project.QUANTUM]==1 and not notes.ticket_ready(),"Larry did not schedule the next-night delivery")
	check(not notes.field_ready("washer"),"Laundry hatch accepted a missing ticket")
	town.day_time = 110.0
	notes.tick(0.0)
	check(not town.southside.delivery_truck.visible,"Delivery appeared on the day Larry scheduled it")
	town.day += 1
	town.day_time = town.CIVILIAN_EVENING
	notes.tick(0.0)
	var truck: Node3D = town.southside.delivery_truck
	check(truck.visible and truck.position.distance_to(South.ENTER)<.5 and not notes.ticket_ready(),"Truck did not arrive on the road at dusk")
	town.day_time += South.DELIVERY_TRAVEL*.5
	notes.tick(0.0)
	check(truck.position.distance_to(South.ENTER)>18.0 and truck.position.distance_to(South.DELIVERY_BAY)>18.0,"Truck did not drive toward the swap")
	town.day_time = town.southside.delivery_arrival()+1.0
	notes.tick(0.0)
	check(truck.position.distance_to(South.DELIVERY_BAY)<.22 and notes.ticket_ready(),"Truck failed to unload at the swap")
	var delivery_save: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(delivery_save),"Night delivery could not be saved")
	town.restore_progress(delivery_save)
	check(truck.visible and notes.ticket_ready(),"Reloading the night lost the truck or ticket")
	use_site("ticket")
	close()
	check(truck.visible and not notes.ticket_ready(),"Collecting the ticket instantly removed the parked truck")
	var pickup_save: Dictionary = town.capture_progress()
	town.restore_progress(pickup_save)
	check(truck.visible,"Reloading after pickup removed the parked truck")
	town.restore_progress(delivery_save)
	town.day_time = South.DELIVERY_LEAVES+South.DELIVERY_TRAVEL
	notes.tick(0.0)
	check(not truck.visible and notes.ticket_ready(),"Truck departure removed the unclaimed ticket")
	town.day += 2
	town.day_time = 42
	use_site("ticket")
	close()
	check(notes.stage[Technology.Project.QUANTUM]==2 and notes.quiet_laundry(),"Missed delivery was not recoverable")
	use_site("washer",Vector3(.94,0,0))
	choose("Hot / Fast / Stop")
	close()
	check(notes.stage[Technology.Project.QUANTUM]==2,"Wrong program skipped the service latch puzzle")
	use_site("washer",Vector3(.94,0,0))
	choose("Cold / Gentle / Repeat")
	close()
	check(notes.stage[Technology.Project.QUANTUM]==3 and not notes.field_ready("washer"),"Correct program failed to recover the Quantum Module")

	town.day_time = town.CIVILIAN_EVENING
	town.teleport_player(South.NIGHT_BOARD+Vector3(0,0,1.0))
	town.southside.refresh_action()
	check(town.southside.action.visible,"Night board did not offer a job")
	town.southside.action.pressed.emit()
	choose("Accept night job")
	check(town.southside.job_stage==South.Job.PICKUP,"The board did not start the pickup step")
	var night_save: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(night_save),"New night job phase failed save validation")
	town.restore_progress(night_save)
	var job: Dictionary = town.southside.night_job()
	town.teleport_player(South.JOB_SITES[job.from])
	town.southside.refresh_action()
	town.southside.action.pressed.emit()
	check(town.southside.job_stage==South.Job.ACTIVE,"Night job pickup did not work after reload")
	var cash: int = town.cash_cents()
	town.teleport_player(South.JOB_SITES[job.to])
	town.southside.refresh_action()
	town.southside.action.pressed.emit()
	check(town.southside.job_stage==South.Job.DONE and town.cash_cents()==cash+int(job.pay),"Night job paid incorrectly")

func check_hatches():
	var legacy: Dictionary = notes.snapshot()
	legacy.erase("west_fieldwork")
	legacy.erase("tracked_quest")
	legacy.stage[Technology.Project.GRAVITY] = Technology.FINISH[Technology.Project.GRAVITY]
	legacy.unlocked |= 1<<Technology.Project.GRAVITY
	check(notes.valid_snapshot(legacy,town.day),"Build 188 quest data was rejected")
	notes.restore(legacy)
	for i in range(Technology.STASHES.size()):
		var id := "stash_%d" % i
		use_site(id)
		check(notes.lifted&(1<<i)!=0 and notes.emptied&(1<<i)==0,"Glove did not open "+id+" before searching")
		await create_timer(.37).timeout
		notes.refresh_sites()
		check(notes.lifted_parts[i].position.y>.5,"Refresh interrupted the hatch opening")
		close()
		var opened: Dictionary = town.capture_progress()
		town.restore_progress(opened)
		check(notes.lifted_parts[i].position.is_equal_approx(Technology.OPEN_LID),"Open hatch pose did not restore")
		use_site(id)
		close()
		check(notes.emptied&(1<<i)!=0 and not notes.field_ready(id),"Hatch loot missing or repeatable")

func check_pod():
	town.open_interior()
	town.teleport_player(town.interior_origin+Pod.HOME_HATCH)
	town.update_walkable_home(0.0)
	check(town.object_buttons[0].visible,"Home hatch prompt missing in range")
	town.object_buttons[0].pressed.emit()
	check(town.escape_pod.inside and not town.inside_mode,"The home hatch did not open the pod")
	town.escape_pod.update_room(0.0)
	var hatch := town.view_camera.unproject_position(Pod.ORIGIN+Pod.HATCH) as Vector2
	check(town.escape_pod.tap_hatch(hatch),"The pod hatch did not respond to a tap")
	check(not town.escape_pod.inside and town.inside_mode,"Pod hatch did not return to the home")

func test_mouse(at: Vector2, down: bool):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = down
	root.push_input(event,true)

func check_wick():
	town.day = 13
	town.day_time = town.CIVILIAN_EVENING-1.0
	town.recycling_cash = 2.0
	town.southside_swap_day = 0
	town.teleport_player(South.WICK_STAND+Vector3(0,0,-2.3))
	var south = town.southside
	var initial_stock: int = town.crate_goods[0]+town.crate_goods[1]+town.crate_goods[2]
	south.refresh_action()
	south.action.pressed.emit()
	check(town.cash_cents()==200 and town.recycle_notice.contains("dusk"),"Wick sold stock before dusk")
	town.day_time += 3.0
	south.refresh_action()
	await process_frame
	var at: Vector2 = south.action.get_global_rect().get_center()
	test_mouse(at,true)
	await process_frame
	south.refresh_action()
	await process_frame
	south.refresh_action()
	test_mouse(at,false)
	await process_frame
	check(town.cash_cents()==100 and town.southside_swap_day==town.day,"Wick dropped a held tap when the action refreshed")
	var purchased: int = town.crate_goods[0]+town.crate_goods[1]+town.crate_goods[2]
	check(purchased==initial_stock+1 and town.recycle_notice.contains("resale stock"),"Wick did not award and name the bag’s contents")
	var saved: Dictionary = town.capture_progress()
	town.restore_progress(saved)
	south.refresh_action()
	south.action.pressed.emit()
	check(town.cash_cents()==100 and south.action.text.contains("Sold out"),"Wick’s one-bag limit failed after reload")
	town.day += 1
	town.recycling_cash = .99
	south.refresh_action()
	south.action.pressed.emit()
	check(town.cash_cents()==99 and town.recycle_notice.contains("$1.00"),"Wick charged a short balance")
	town.recycling_cash = 1.0
	south.action.pressed.emit()
	check(town.cash_cents()==0 and town.southside_swap_day==town.day,"Wick did not restock the next evening")

func check_walk(label: String, route: Curve3D, side: float, reverse: bool):
	var length := route.get_baked_length()
	var previous := Vector3.INF
	for i in range(ceili(length/.28)+1):
		var distance := minf(i*.28,length)
		if reverse: distance = length-distance
		var at := route.sample_baked(distance)
		var tangent := route.sample_baked(minf(distance+.3,length))-route.sample_baked(maxf(distance-.3,0.0))
		at += Vector3(-tangent.z,0,tangent.x).normalized()*side
		if previous.is_finite():
			var target := Vector3(at.x,previous.y,at.z)
			var reached: Vector3 = town.solid_walk(previous,target-previous)
			if not check(reached.distance_to(target)<.075,"Walking blocked on "+label+" near "+str(at)):
				return
		previous = Vector3(at.x,town.ground_height(at),at.z)

func check_weather():
	for side in [-.65,0.0,.65]:
		for reverse in [false,true]:
			check_walk("Quarry bus approach",Districts.craft_street(Districts.QUARRY_APPROACH),side,reverse)
			check_walk("Ruins trail",Districts.craft_street(Districts.RUINS_TRAIL),side,reverse)
			check_walk("Cliffs bus trail",Cliffs.trail_curve(Cliffs.BUS_TRAIL),side,reverse)
			check_walk("Eastbank trail",Cliffs.trail_curve(Cliffs.EAST_TRAIL),side,reverse)
			check_walk("Lightning shelf",Cliffs.trail_curve(Cliffs.LIGHTNING_PATH),side,reverse)
	town.day = 13
	town.day_time = 45.0
	town.rain_today = true
	notes.found = true
	town.northside.reset_visitors()
	use_site("kit")
	check(notes.description.text.contains("Day 16"),"Kit gave no usable forecast")
	close()
	check(not notes.field_ready("storm_0"),"A shower incorrectly started the storm trail")
	town.day = 16
	town.choose_weather()
	check(notes.storm() and notes.storm_forecast().contains("today"),"Day 16 did not start the forecast storm")
	for i in range(Cliffs.LIGHTNING_MARKS.size()):
		use_site("storm_%d" % i)
		close()
	check(notes.stage[Technology.Project.WEATHER]==Technology.FINISH[Technology.Project.WEATHER],"Could not finish the storm quest")
	check(town.valid_saved_progress(town.capture_progress()),"The weather objective did not validate in a save")

func check_weekly_market():
	var market = town.weekly_market
	var legacy: Dictionary = town.capture_progress()
	legacy.erase("weekly_market")
	check(town.valid_saved_progress(legacy),"Build 191 saves must load without a market record")
	town.restore_progress(legacy)
	var due: int = market.listed_day()
	check(Market.market_date(Market.FIRST_DAY) and due==18,"Weekly market scheduled the wrong day")
	town.teleport_player(town.alien_home+Vector3(7,0,1))
	notes.show_journal()
	choose("Community Market")
	check(notes.title.text.contains("Day 18"),"The journal did not advertise the next market")
	choose("Pin objective")
	close()
	check(notes.tracked_quest=="market","The market could not be pinned from the journal")
	var offers: Array[Dictionary] = market.orders(due)
	var fish_id: int = offers[0].item
	var first := fish_id*Fish.SPECIES_STRIDE+450
	var large := fish_id*Fish.SPECIES_STRIDE+1500
	town.fish_catch.clear()
	town.fish_catch.append_array([large,first])
	town.crate_goods = [0,0,0]
	town.crate_stock_cost_cents = [0,0,0]
	var item: int = offers[1].item
	town.add_crate_stock(item,3,1.0)
	town.town_economy.stock[offers[2].item] = 1
	var before: int = town.cash_cents()
	town.teleport_player(Market.BOARD)
	market.deliver(0,false)
	check(town.cash_cents()==before and town.fish_catch.size()==2,"An order paid before market day")
	town.day = due
	town.day_time = Market.OPEN-.1
	check(not market.is_open() and not market.booth_open(),"Booth opened before setup")
	town.day_time = Market.OPEN
	market.update(0.0)
	check(market.is_open() and market.stalls.visible,"Market stalls were missing at the start of trading")
	check(town.world_blocked(Market.BOOTH,Vector3.INF),"Market counter had no collision")
	town.teleport_player(town.alien_home)
	market.deliver(0,true)
	check(town.cash_cents()==before,"Journal delivered an order away from the board")
	use_site("market_board",Vector3(0,0,-.42))
	choose(market.label_for_order(offers[0]))
	var fish_pay := Fish.value_cents(first)+Market.FISH_BONUS
	choose("Deliver • $%.2f" % (fish_pay/100.0))
	check(town.fish_catch==[large] and town.cash_cents()==before+fish_pay,"Fish order used the wrong catch or paid the wrong premium")
	close()
	use_site("market_board")
	choose(market.label_for_order(offers[1]))
	choose("Deliver • $%.2f" % (Market.ORDER_PAY[item]/100.0))
	close()
	check(town.crate_goods[item]==2 and market.fulfilled(1),"Stock order did not consume one item or mark delivery")
	var stock_order_pay: int = Market.ORDER_PAY[item]
	var third_item: int = offers[2].item
	use_site("market_board")
	choose(market.label_for_order(offers[2]))
	choose("Deliver • $%.2f" % (offers[2].pay/100.0))
	close()
	check(market.order_mask==Market.ORDER_MASK and town.cash_cents()==before+fish_pay+stock_order_pay+int(offers[2].pay),
		"The three market orders did not close out correctly")
	check(town.town_economy.stock[third_item]==0,"Field order did not consume its rotating good")
	var scheduled: Array[int] = []
	for week in range(Market.FIELD_REQUESTS.size()):
		scheduled.append(market.orders(Market.FIRST_DAY+week*Market.INTERVAL)[2].item)
	check(scheduled==Market.FIELD_REQUESTS,"Weekly field orders did not rotate through all three goods")
	var pre_update: Dictionary = market.snapshot()
	pre_update.erase("legacy_lineup_day")
	pre_update.orders = 3
	market.restore(pre_update)
	check(not market.orders(due)[2].get("field",false) and market.fulfilled(0) and not market.fulfilled(2),
		"An older market-day save changed an order the player could still fill")
	market.legacy_lineup_day = 0
	market.order_mask = Market.ORDER_MASK
	var saved: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(saved),"A market-day save was invalid")
	town.restore_progress(saved)
	check(market.fulfilled(0) and market.fulfilled(1) and market.fulfilled(2),"Reloading reopened a completed order")
	var payout: int = town.cash_cents()
	market.deliver(1,false)
	check(town.cash_cents()==payout,"A completed order paid again after reload")
	market.update(4.0)
	check(market.buyer_ready(),"The first walk-up shopper did not reach the booth")
	use_site("market_booth",Vector3(0,0,-1.4))
	choose("%s (2) • $%.2f" % [town.crate_names[item],Market.BOOTH_PAY[item]/100.0])
	close()
	check(market.sold_today()==1 and town.crate_goods[item]==1 and town.cash_cents()==payout+Market.BOOTH_PAY[item],
		"The booth sale did not consume one item or pay the listed price")
	check(town.crate_stock_cost_cents[item]==100,"The booth sale did not preserve stock cost")
	saved = town.capture_progress()
	town.restore_progress(saved)
	check(market.sold_today()==1 and not market.shoppers[0].visible,"The same shopper could buy again after reload")
	town.add_crate_stock(item,2,1.0)
	for count in [3,2]:
		market.update(4.0)
		use_site("market_booth",Vector3(0,0,-1.4))
		choose("%s (%d) • $%.2f" % [town.crate_names[item],count,Market.BOOTH_PAY[item]/100.0])
		close()
	check(market.sold_today()==3 and town.crate_goods[item]==1,"The booth ran out of buyers or used the wrong stock")
	check(not market.buyer_ready(),"Walk-up buyers exceeded the three-visit market limit")
	town.day_time = Market.CLOSE
	market.update(0.0)
	check(not market.stalls.visible and market.listed_day()==due+Market.INTERVAL,"Market failed to close or list next week")
	check(not town.world_blocked(Market.BOOTH,Vector3.INF),"The closed booth left an invisible obstacle")
	town.day += Market.INTERVAL
	town.day_time = Market.OPEN
	market.update(0.0)
	check(market.orders(town.day)!=offers and not market.fulfilled(0) and market.sold_today()==0,"Market orders or customers failed to rotate")
	town.day = 30
	check(market.listed_day()==32,"A later save lost the predictable weekly schedule")

func check_plaza_and_pda():
	town.alien.position = Vector3(4,0,68.83)
	town.door_delay = 0
	town.check_business_door(0.0,Vector3.BACK)
	check(town.active_business==town.ShopLife.Venue.COMMUNITY,"The expanded community hall entrance was blocked")
	if town.active_business>=0:
		town.update_business_room(0.0)
		check(town.view_camera.size>13.0,"The expanded hall did not fit the room camera")
		town.leave_business_room()
	for x in [-12.0,20.0]:
		var start := Vector3(x,0,60)
		var end := Vector3(x,0,68.75)
		check((town.solid_walk(start,end-start) as Vector3).distance_to(end)<.12,"An old house or fence still blocks the plaza")
	town.day = 33
	town.day_time = Market.OPEN+3.0
	town.weekly_market.update(4.0)
	check(town.weekly_market.booth_open() and not town.weekly_market.is_open(),"The daily booth requires market day")
	check(town.weekly_market.buyer_ready(),"The daily booth has no customers")
	town.crate_goods = [1,0,0]
	town.crate_stock_cost_cents = [100,0,0]
	use_site("market_booth",Vector3(0,0,-1.4))
	choose("Mystery DVD (1) • $1.75")
	close()

	town.day = 35
	town.day_time = Merchant.OPEN-Merchant.TRAVEL*.5
	town.plaza_merchant.update()
	check(town.plaza_merchant.stand.visible and not town.plaza_merchant.is_open(),"Merchant did not approach the plaza before opening")
	town.day_time = Merchant.OPEN+1.0
	town.plaza_merchant.update()
	var cash := 11250
	town.recycling_cash = cash/100.0
	town.refresh_recycling_hud()
	var offers: Array = Merchant.ROTATION[posmod(town.day,Merchant.ROTATION.size())]
	var item: Dictionary = Merchant.STOCK[offers[0]]
	var before: int = town.fishing_bait if item.item<0 else town.crate_goods[item.item]
	use_site("plaza_merchant",Vector3(-1.0,0,-.7))
	choose("%s • $%.2f" % [item.name,item.price/100.0])
	close()
	var after: int = town.fishing_bait if item.item<0 else town.crate_goods[item.item]
	check(town.cash_cents()==cash-int(item.price) and after==before+int(item.units),"Merchant did not charge and stock the right item")
	var saved: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(saved),"Plaza progress could not be saved")
	town.restore_progress(saved)
	var paid: int = town.cash_cents()
	town.plaza_merchant.buy(0)
	check(town.cash_cents()==paid and town.plaza_merchant.sold==1,"Reloading restocked a sold merchant item")
	town.recycling_cash = 0.0
	notes.show_pda()
	choose("Goals")
	check(notes.description.text.contains("✓ Build a $100 balance") and notes.description.text.contains("✓ Make a vendor booth sale"),
		"PDA goals did not preserve progress across reloads and spending")
	choose("PDA home")
	choose("Community reputation")
	check(notes.title.text.contains(" / 100") and town.pda.reputation()>50,"Community reputation did not react to completed trades")
	choose("PDA home")
	choose("Active quests")
	check(notes.panel.heading.text=="Active quests","Active quests did not open from the PDA")
	close()
	var legacy := saved.duplicate(true)
	legacy.erase("pda")
	legacy.erase("plaza_merchant")
	legacy.weekly_market.erase("sales_day")
	legacy.weekly_market.sales = 0
	check(town.valid_saved_progress(legacy),"A build 192 save with the old market record failed validation")

func check_mirror():
	town.open_interior()
	town.teleport_player(town.interior_origin+town.MIRROR_STAND)
	town.hat_owned.assign([0])
	town.equip_hat(0)
	town.open_appearance_menu()
	var menu = town.appearance_menu
	check(menu.visible and Mirror.PRESETS.size()==10,"The new mirror presets were unavailable")
	var models: Array[String] = []
	for i in range(Mirror.PRESETS.size()):
		menu.preset_selected.emit(i)
		var model: String = town.alien.get_meta("gobkit_model")
		check(not models.has(model) and menu.preview_model!=null and menu.shown_preset==i,"A preset duplicated a model or broke its preview")
		models.append(model)
	menu.show_page(1)
	menu.show_color_page(1)
	menu.color_selected.emit(4,7)
	check(town.shoe_color_index==7,"Expanded palette did not apply its new swatch")
	menu.show_page(2)
	check(menu.hat_preview!=null and town.hat_equipped==0,"Owned hat was missing from the live preview")
	menu.hat_selected.emit(-1)
	check(menu.hat_preview==null and town.hat_equipped==-1,"Turning off a hat did not update the preview")
	menu.hide()
	var look: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(look),"Expanded preset or color made a save invalid")
	town.restore_progress(look)
	check(town.appearance_preset==9 and town.shoe_color_index==7,"Expanded look did not survive restoring a save")

func check_slots_and_bus():
	town.reset_for_load()
	var slots := preload("res://SaveSlots.gd").new()
	var fixture: Dictionary = town.capture_progress()
	var history: Array[Dictionary] = []
	for i in range(5):
		var progress := fixture.duplicate(true)
		progress.recycling_cash = float(i)
		history.append({"kind":"Manual save","progress":progress})
	var migrated: Dictionary = slots.migrate(history)
	check(migrated.slots[0].is_empty() and migrated.latest==1,"The first manual save occupied autosave")
	check(migrated.archive.size()==1 and migrated.archive[0].progress.recycling_cash==4.0,"The fifth older manual save was lost")
	slots.path = "user://save_slots_test_%d.cfg" % Time.get_ticks_usec()
	var config := ConfigFile.new()
	config.set_value("saves","slots",migrated.slots)
	config.set_value("saves","archive",migrated.archive)
	config.set_value("saves","latest",migrated.latest)
	check(config.save(slots.path)==OK,"Could not set up the save-slot example")
	for i in range(6):
		var next := fixture.duplicate(true)
		next.recycling_cash = 20.0+float(i)
		check(slots.write(0,next,town.valid_saved_progress),"Autosave write failed")
	var saved: Dictionary = slots.read(town.valid_saved_progress)
	check(slots.newest(saved).progress.recycling_cash==25.0,"The latest autosave did not reload")
	check(saved.slots.slice(1)==migrated.slots.slice(1) and saved.archive==migrated.archive,"Autosaves changed a manual or older save")
	town.load_menu.open_saves(saved,true)
	town.load_menu.select(2,saved.slots[2])
	check(town.load_menu.confirm_view.visible and town.load_menu.pending_slot==2,"Replacing a manual slot did not ask for confirmation")
	town.load_menu.hide()
	var next := fixture.duplicate(true)
	next.recycling_cash = 10.0
	check(slots.write(2,next,town.valid_saved_progress),"Manual save write failed")
	var after_manual: Dictionary = slots.read(town.valid_saved_progress)
	check(after_manual.slots[0]==saved.slots[0] and slots.newest(after_manual).progress.recycling_cash==10.0,"A manual save changed the autosave")
	DirAccess.remove_absolute(slots.path)

	town.cancel_bus_trip()
	town.discovered_bus_stops = town.STARTER_BUS_STOPS
	town.teleport_player(town.BUS_STOPS[0].shelter)
	town.update_bus(0.0)
	check(town.bus_picker.visible and town.bus_picker.stops[0].visible and town.bus_picker.stops[11].visible,"The starter bus stops were not available")
	check(not town.bus_picker.stops[1].visible,"An undiscovered bus stop appeared on the list")
	town.request_bus(1)
	check(town.bus_state==town.BusState.IDLE,"An undiscovered stop could be requested")
	town.teleport_player(town.BUS_STOPS[1].shelter)
	town.update_bus(0.0)
	check(town.bus_picker.stops[1].visible and town.recycle_notice.contains("Bus map updated"),"Physical bus discovery did not update the menu")
	var trip: Dictionary = town.capture_progress()
	town.cancel_bus_trip()
	town.restore_progress(trip)
	check((town.discovered_bus_stops&(1<<1))!=0,"A discovered stop did not survive a save and reload")

	town.teleport_player(Vector3(19,0,8))
	town.follow_player(1.0)
	town.social.show_chatter_card(town.alien,"Jamie","My mailbox lid squeaks. If I get a delivery before breakfast, half the street hears it.")
	check(town.social.pair_bubble.visible and town.social.pair_speaker.text=="Jamie","Nearby chatter was not placed on screen")
	check(town.social.pair_line.get_theme_font_size("font_size")==19,"Nearby chatter did not use readable HUD text")
	town.social.hide_actions()

func check_cemetery_and_impacts():
	town.reset_for_load()
	var cemetery: RefCounted = town.cemetery
	var gate: Vector3 = Districts.GRAVE_GATE
	check_walk("Cemetery front gate",Districts.craft_street([gate+Vector3(0,0,-3),gate,gate+Vector3(0,0,5)]),.7,false)
	check_walk("Cemetery side gate",Districts.craft_street([Districts.CEMETERY_SIDE_GATE-Vector3(5,0,0),Districts.CEMETERY_SIDE_GATE,Districts.CEMETERY_SIDE_GATE+Vector3(3,0,0)]),0.0,true)
	check(town.world_blocked(Vector3(-245.98,0,36),Vector3.INF),"The cemetery side fence did not block walking")
	cemetery.reset()
	town.day_time = 26.0
	town.teleport_player(gate+Vector3(0,0,9))
	var post: Vector3 = cemetery.keeper.position
	for i in range(20): cemetery.tick(.20)
	check(cemetery.keeper.visible and cemetery.warned and cemetery.keeper.position.distance_to(post)>1.0,"The groundskeeper did not chase daytime trespassers")
	town.teleport_player(gate-Vector3(0,0,2))
	cemetery.tick(.2)
	check(not cemetery.player_locked() and cemetery.exposure==0.0,"Leaving the gate did not end the chase")
	town.teleport_player(gate+Vector3(0,0,4.6))
	cemetery.keeper.position = town.alien.position+Vector3(.7,0,0)
	cemetery.exposure = cemetery.KEEPER_CHASE
	cemetery.tick(.05)
	check(cemetery.blackout>=0.0,"The groundskeeper did not knock out a trespasser when caught")
	cemetery.reset()
	town.day_time = town.CIVILIAN_EVENING+4.0
	town.teleport_player(Districts.GHOST_MONUMENT-Vector3(0,0,2.5))
	for i in range(25): cemetery.tick(.20)
	check(not cemetery.ghost.visible and not cemetery.player_locked(),"The ghost came before the player lingered")
	for i in range(40):
		if not cemetery.player_locked(): cemetery.tick(.20)
	check(cemetery.possession>=0.0 and not town.stick_base.visible,"The ghost did not take control after lingering")
	var start_day: int = town.day
	for i in range(32):
		if cemetery.player_locked(): cemetery.step_player(.20)
	check(town.escape_pod.inside and town.day==start_day+1 and not cemetery.veil.visible,"The ghost did not cause a clean blackout and recovery")

	town.reset_for_load()
	var crossing := Vector3(18,0,4.7)
	town.teleport_player(crossing)
	town.shop_life.kit = false
	town.traffic_impact.begin(crossing-Vector3(0,0,1),false)
	town.traffic_impact.step(.27)
	check(town.alien.position.z>crossing.z+1.0 and town.alien.position.y>.4,"Cars did not throw the player backwards")
	for i in range(12):
		if town.traffic_impact.active(): town.traffic_impact.step(.22)
	check(not town.emergency_active and town.stick_base.visible and not town.traffic_impact.active(),"The walk-off outcome did not restore the player")
	town.collision_cooldown = 0.0
	town.teleport_player(crossing)
	town.traffic_impact.begin(crossing-Vector3(0,0,1),true)
	for i in range(14):
		if town.traffic_impact.active(): town.traffic_impact.step(.22)
	check(town.emergency_active and town.emergency_vehicle==town.parked_ambulance,"The other car crash outcome did not dispatch the ambulance")


func choose_counter(label: String):
	for button in town.shop_life.choices.get_children():
		if button.text==label and not button.disabled:
			button.pressed.emit()
			return
	check(false,"Missing or disabled counter option: "+label)

func open_counter(venue: int):
	town.enter_business_room(venue)
	var shop: Shop = town.shop_life
	shop.settle_mood("Counter regression test")
	shop.stage = Shop.Scene.QUIET
	town.teleport_player(town.business_rooms[venue].global_position+Vector3(0,0,-.5))
	town.update_business_room(0.0)
	shop.counter_button.pressed.emit()

func check_town_economy():
	town.reset_for_load()
	town.restore_progress(town.save_defaults)
	town.escape_pod.reset()
	town.alien.show()
	town.starter_home = true
	town.lot.rebuild()
	town.day = 38
	town.day_time = 40.0
	town.rain_today = false
	town.recycling_cash = 400
	var economy: Economy = town.town_economy
	for id in economy.sites:
		if id=="economy_ghost": continue
		var at: Vector3 = economy.sites[id].position
		check(not town.world_blocked(at,Vector3.INF) and not town.OuterAreas.in_district_water(at),
			"Unreachable economy site %s at %s" % [id,at])

	open_counter(Shop.Venue.POST)
	choose_counter("Postal route")
	choose_counter("Accept • $4.50")
	check(economy.step(Economy.Job.POST)==1,"Post Office counter failed to start the route")
	town.leave_business_room()
	for index in range(Economy.POST_STOPS.size()): use_site("economy_post_%d" % index)
	var cash: int = town.cash_cents()
	open_counter(Shop.Venue.POST)
	choose_counter("Postal route")
	choose_counter("Collect $4.50")
	check(town.cash_cents()==cash+450 and economy.step(Economy.Job.POST)==5,"Postal payout failed")
	town.leave_business_room()

	open_counter(Shop.Venue.WORKSHOP)
	choose_counter("Tow calls and tools")
	choose_counter("Accept • $5.75")
	choose_counter("Steel pickaxe • $8.50")
	choose_counter("Buy • $8.50")
	check(economy.has_gear(Economy.Upgrade.PICKAXE),"Auto Shop did not install pickaxe")
	town.leave_business_room()
	var cart_at := economy.cart.position
	use_site("economy_tow",Vector3(-1.25,0,0))
	for frame in range(1000):
		if economy.step(Economy.Job.TOW)==2: break
		var target := Economy.TOW_YARD+Vector3(-1.0,0,0)
		var pace: Vector3 = town.alien.position.move_toward(target,.12)-town.alien.position
		town.alien.position = town.solid_walk(town.alien.position,pace)
		economy.update_tow(1.0/30.0)
	check(economy.step(Economy.Job.TOW)==2, "Cart could not be towed from %s to Auto Shop. Cart %s, player %s" %
		[cart_at,economy.cart.position,town.alien.position])
	cash = town.cash_cents()
	open_counter(Shop.Venue.WORKSHOP)
	choose_counter("Tow calls and tools")
	choose_counter("Collect $5.75")
	town.leave_business_room()
	check(town.cash_cents()==cash+575,"Tow wages failed")

	use_site("economy_estate")
	choose("Accept • $4.25")
	close()
	for index in range(Economy.ESTATE_POTS.size()): use_site("economy_estate_%d" % index)
	cash = town.cash_cents()
	use_site("economy_estate")
	choose("Collect $4.25")
	close()
	check(town.cash_cents()==cash+425,"Estate wages failed")

	use_site("economy_forage_0")
	use_site("economy_salvage_0")
	use_site("economy_bog_0")
	check(economy.stock[Economy.Goods.FORAGE]==1 and economy.stock[Economy.Goods.SALVAGE]==1
		and economy.stock[Economy.Goods.BOG_ARTIFACT]==1,"Field goods were not routed to resale stock")
	town.collected_litter[3] = 1
	use_site("economy_antiques")
	choose("Restore with one scrap metal")
	close()
	check(economy.stock[Economy.Goods.ANTIQUE]==1 and town.collected_litter[3]==0,"Old Town restoration failed")

	economy.seeds = 1
	use_site("economy_garden")
	choose("Plant seeds (1)")
	choose("Water the garden")
	close()
	var saved: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(saved),"Economy checkpoint rejected")
	town.restore_progress(saved)
	cash = town.cash_cents()
	economy.start_or_finish(Economy.Job.POST)
	check(town.cash_cents()==cash and economy.step(Economy.Job.POST)==5,"An already paid shift paid again after loading")
	town.day += 1
	use_site("economy_garden")
	choose("Harvest three produce")
	close()
	check(economy.stock[Economy.Goods.PRODUCE]==3 and economy.planted==0,"Garden did not grow across save and reload")

	town.day_time = 98.0
	use_site("economy_larry")
	choose("Accept • $6.50")
	close()
	use_site("economy_larry_%d" % economy.larry_stop())
	use_site("economy_larry")
	choose("Collect $6.50")
	close()
	check(economy.step(Economy.Job.LARRY)==3,"Larry’s evening job did not pay")

	open_counter(Shop.Venue.OUTFITTER)
	choose_counter("Outfits and field supplies")
	choose_counter("Spirit lantern • $4.00")
	choose_counter("Buy • $4.00")
	choose_counter("Back")
	choose_counter("Outfits")
	choose_counter("Dockworker blues • $4.25")
	check(economy.has_gear(Economy.Upgrade.GHOST_KIT) and economy.outfit==0 and town.appearance_colors()[0]==6,
		"The outfitters could not sell a lantern and equip a purchased outfit")
	town.leave_business_room()
	var ghost: Node3D = town.cemetery.ghost
	ghost.position = Districts.GRAVE_GATE+Vector3(0,.25,2)
	ghost.show()
	town.cemetery.haunted = true
	notes.tick(0.0)
	use_site("economy_ghost",Vector3(0,0,1.1))
	check(economy.stock[Economy.Goods.ECTOPLASM]==1 and not ghost.visible,"The lantern did not collect paranormal evidence")

	open_counter(Shop.Venue.TACKLE)
	town.shop_life.close_menu()
	town.teleport_player(town.business_rooms[Shop.Venue.TACKLE].position+town.BAIT_COUNTER)
	town.update_fishing_shop(0.0)
	town.fishing_buttons[town.FishingAction.BUY_ROD].pressed.emit()
	town.update_fishing_shop(0.0)
	town.fishing_buttons[town.FishingAction.BUY_REINFORCED_ROD].pressed.emit()
	check(town.fishing_pole and economy.has_gear(Economy.Upgrade.ROD),"Tackle shop did not sell the upgraded rod")
	town.leave_business_room()

	notes.found = true
	notes.stage[Technology.Project.SIGNAL] = Technology.FINISH[Technology.Project.SIGNAL]
	notes.unlocked = 1<<Technology.Project.SIGNAL
	town.escape_pod.enter()
	notes.show_workbench()
	choose("Workstation upgrades")
	choose("Pulse regulator • $12.50")
	choose("Install • $12.50")
	close()
	town.escape_pod.close()
	town.teleport_player(town.alien_home)
	notes.use_device(Technology.Project.SIGNAL)
	check(notes.cooldown==Technology.FIELD_TIME*.5,"The workstation upgrade did not shorten gadget recharge")
	close()

	town.day_time = 45.0
	var market: Market = town.weekly_market
	market.update(4.0)
	use_site("market_booth",Vector3(0,0,-1.4))
	choose("Sell harvest and finds")
	cash = town.cash_cents()
	choose("Garden produce (3) • $1.75")
	close()
	check(town.cash_cents()==cash+175 and economy.stock[Economy.Goods.PRODUCE]==2,"The stall did not sell carried produce")
	use_site("market_booth",Vector3(0,0,-1.4))
	choose("Stall upgrades")
	choose("Day rental • $2.25")
	close()
	for sold in range(1,6):
		market.update(4.0)
		check(market.buyer_ready(),"Rental did not seat shopper %d" % (sold+1))
		town.add_crate_stock(0,1,0)
		market.sell(0)
		close()
	check(market.sold_today()==6 and not market.buyer_ready(),"Day rental did not cap at six buyers")
	use_site("market_booth",Vector3(0,0,-1.4))
	choose("Stall upgrades")
	choose("Buy market shop • $95")
	close()
	check(market.owns_store,"Permanent storefront purchase did not register")

	open_counter(Shop.Venue.BANK)
	choose_counter("Rental property desk")
	choose_counter("Riverbend Motel suite")
	choose_counter("Buy • $185.00")
	check(economy.rent_dates[0]==town.day and economy.rent_due(0)==0,"Rental property paid before the first night")
	town.day += 2
	town.shop_life.show_property(0)
	choose_counter("Collect rent • $9.00")
	check(town.bank_cents==900 and economy.rent_due(0)==0,"Property rent did not deposit once into savings")
	town.leave_business_room()

	saved = town.capture_progress()
	check(town.valid_saved_progress(saved),"Property and booth upgrades produced an invalid save")
	town.restore_progress(saved)
	check(market.owns_store and market.sale_limit()==6 and town.bank_cents==900 and economy.rent_due(0)==0,
		"Property, bank or storefront progress did not survive loading")
	var legacy: Dictionary = town.save_defaults.duplicate(true)
	legacy.erase("town_economy")
	legacy.collected_litter[4] = 3
	legacy.collected_litter[5] = 2
	check(town.valid_saved_progress(legacy),"Legacy stock save failed validation")
	town.restore_progress(legacy)
	check(town.collected_litter[4]==0 and town.collected_litter[5]==0 and town.crate_goods[1]==3 and town.crate_goods[2]==2,
		"Legacy watches and collectibles were not carried over to booth stock")


func check_first_sale():
	town.reset_for_load()
	town.restore_progress(town.save_defaults)
	town.escape_pod.reset()
	town.alien.show()
	town.day_time = Market.OPEN+.1
	var pda = town.pda
	var market: Market = town.weekly_market
	var menu = town.home_controls
	var start: int = town.crate_goods[0]
	town.enter_business_room(Shop.Venue.HOUSE_CO)
	town.shop_life.settle_mood("Counter regression test")
	town.open_business_catalog(1)
	menu.claim_starter_package()
	check(pda.first_sale==pda.FirstSale.ACTIVE and town.crate_goods[0]==start+1 and notes.tracked_quest=="first_sale",
		"Ellis did not issue and pin the first-sale quest with a DVD")
	menu.claim_starter_package()
	check(town.crate_goods[0]==start+1,"Claiming the tent twice duplicated the starter DVD")
	town.close_shop_computer()
	town.leave_business_room()
	var pending: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(pending),"First-sale checkpoint was rejected")
	town.restore_progress(pending)
	check(pda.first_sale==pda.FirstSale.ACTIVE and town.crate_goods[0]==start+1,"Reloading changed the starter DVD or quest")
	pda.show_active()
	choose("Your First Sale")
	check(notes.title.text.contains("9 AM–6 PM") and notes.description.text.contains("Community Center"),"PDA omitted booth location or hours")
	close()
	market.update(4.0)
	var cash: int = town.cash_cents()
	use_site("market_booth",Vector3(0,0,-1.4))
	choose("Mystery DVD (%d) • $1.75" % (start+1))
	check(notes.panel.heading.text=="Your First Sale" and notes.description.text.contains("Post Office"),"First buyer did not give the next job lead")
	check(pda.first_sale==pda.FirstSale.COMPLETE and notes.tracked_quest.is_empty() and town.cash_cents()==cash+175 and town.crate_goods[0]==start,
		"The first sale failed to clear tracking, pay, or consume one DVD")
	close()
	var completed: Dictionary = town.capture_progress()
	town.restore_progress(completed)
	check(not pda.complete_first_sale() and town.crate_goods[0]==start,"Completed quest reopened or gifted stock on reload")
	var beta_save := pending.duplicate(true)
	beta_save.pda.erase("first_sale")
	beta_save.alien_technology.tracked_quest = ""
	beta_save.crate_goods[0] = start
	town.restore_progress(beta_save)
	check(pda.first_sale==pda.FirstSale.ACTIVE and town.crate_goods[0]==start+1,"Build 198 save missed the starter quest")


func check_bed_pose(pillow: Vector3, label: String, step: float = 1.9):
	town.update_sleep_transition(step)
	check(absf(town.alien.position.x-pillow.x)<.01 and town.alien.position.y>pillow.y
		and town.alien.position.z-pillow.z>1.0 and is_equal_approx(town.alien.rotation.x,-PI/2),
		"Player pose did not line up with the "+label)
	check(town.sleep_overlay.color.a<.01 and not town.stick_base.visible and not town.inside_button.visible,
		"The sleeping pose was obscured or the player could act during the animation")

func check_bed_sleep():
	town.reset_for_load()
	town.restore_progress(town.save_defaults)
	town.escape_pod.reset()
	town.starter_home = true
	town.lot.rebuild()
	for id in [-1,0,1,2,3,4]:
		if id>=0:
			town.house_owned[id] = true
			town.house_installed[0] = id
			town.lot.rebuild()
		town.open_interior()
		town.teleport_player(town.home_bed_approach())
		town.update_walkable_home(0.0)
		check(town.object_buttons[0].text=="Sleep" and town.object_buttons[0].visible,"Reachable bed has no sleep action: %d" % id)
		var morning: int = town.day+1
		var pillow: Vector3 = town.home_bed_pillow()
		town.object_buttons[0].pressed.emit()
		check_bed_pose(pillow,"home bed %d" % id)
		if id==3: check(not town.lot.room_trim.find_child("BedCanopy",true,false).visible,"Four-poster canopy obscured the sleep pose")
		town.update_sleep_transition(1.3)
		check(town.day==morning and town.day_time==0 and town.sleep_overlay.color.a==1.0,"Home sleep did not advance dawn under the fade")
		town.update_sleep_transition(1.6)
		check(town.alien.position.is_equal_approx(town.home_bed_approach()) and is_zero_approx(town.alien.rotation.x)
			and not town.sleeping_transition and town.stick_base.visible,"Player did not stand beside the selected bed")
		if id==3: check(town.lot.room_trim.find_child("BedCanopy",true,false).visible,"Four-poster canopy did not return in the morning")
		town.leave_home_mode()
	town.recycling_cash = 6.5
	open_counter(Shop.Venue.MOTEL)
	var pillow: Vector3 = town.business_rooms[Shop.Venue.MOTEL].position+town.MOTEL_PILLOW
	var morning: int = town.day+1
	choose_counter("Rent a room until morning · $6.50")
	check_bed_pose(pillow,"motel mattress")
	town.update_sleep_transition(3.0)
	check(town.day==morning and town.cash_cents()==0 and not town.sleeping_transition
		and town.active_business==Shop.Venue.MOTEL,"Motel sleep charged or advanced incorrectly")
	town.leave_business_room()
	town.book_into_jail()
	town.jail_losses = town.jail_room.MAX_LOSSES
	town.teleport_player(town.jail_room.ORIGIN+town.jail_room.BUNK)
	town.jail_room.refresh_actions()
	town.jail_room.wait_button.pressed.emit()
	check_bed_pose(town.jail_room.ORIGIN+town.jail_room.BUNK_PILLOW,"jail bunk")
	town.update_sleep_transition(3.0)
	check(not town.jailed and not town.sleeping_transition and town.alien.position==town.alien_home
		and is_zero_approx(town.alien.rotation.x),"Jail sleep did not release the player at dawn")
