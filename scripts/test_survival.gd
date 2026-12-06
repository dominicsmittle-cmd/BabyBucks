extends SceneTree

const GAME := preload("res://Main.tscn")
const Districts := preload("res://WestDistricts.gd")
const Pod := preload("res://EscapePod.gd")
const TaskForce := preload("res://TaskForce.gd")
const Mirror := preload("res://AppearanceMenu.gd")
const Shop := preload("res://ShopLife.gd")
const Catalog := preload("res://HouseCatalog.gd")

var failures := 0
var town: Node3D

func _initialize():
	call_deferred("run")

func check(value: bool, message: String) -> bool:
	if not value:
		failures += 1
		printerr(message)
	return value

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	check_house_co_intro()
	check_income()
	check_legacy_progress()
	check_district_upgrade()
	check_visible_entrances()
	check_pod()
	town.leave_home_mode()
	check_skin_morpher()
	check_slots_and_bus()
	check_cemetery_and_impacts()
	check_bed_sleep()
	check_alien_disguise_and_bunker()
	if failures==0: print("Survival reset, income, House Co, and town regression checks passed.")
	quit(0 if failures==0 else 1)

func check_house_co_intro():
	town.escape_pod.finish_crash()
	check(town.escape_pod.inside,"Crash did not end inside the pod")
	town.escape_pod.use_door()
	check(town.house_co_owner.panel.visible and town.house_co_owner.greeting.text.contains("free tent"),"Ellis did not greet the player")
	check(not town.house_co_owner.greeting.text.contains("bank"),"Ellis still gives directions via the retired bank")
	town.house_co_owner.close_greeting()
	var mall = town.WestwoodMarket
	town.door_delay = 0.0
	town.teleport_player(mall.DOOR+Vector3(0,0,.55))
	town.check_business_door(.03,Vector3.FORWARD)
	town.teleport_player(town.business_rooms[Shop.Venue.HOUSE_CO].global_position+Vector3(0,0,-.5))
	town.update_business_room(0.0)
	town.shop_life.counter_button.pressed.emit()
	check(town.home_computer_open and town.home_controls.visible,"The House Co counter did not open its catalog")
	town.home_controls.claim_starter_package()
	check(town.starter_home and town.tent.visible and town.cash_cents()==0,"Ellis did not provide the free tent and computer")
	check_first_job()
	town.recycling_cash = 25.0
	check(town.buy_house_product(1) and town.house_installed[0]==1,"Furniture purchase did not install the item")
	check(town.tent.visible and town.cash_cents()==1100,"House Co did not use the revised cot price")
	town.home_controls.section(2)
	check(town.home_controls.active_section==2 and town.home_controls.group==10,"House Co did not open the new tent catalog")
	town.recycling_cash = 300.0
	for id in range(50,75):
		check(town.buy_house_product(id),"New tent item could not be bought and placed: %d" % id)
	check(town.house_owned.size()==26,"A new product reused an existing save key")
	var wallet: int = town.cash_cents()
	check(town.buy_house_product(51) and town.cash_cents()==wallet,"Owned tent gear cost money to reinstall")
	town.close_shop_computer()
	town.leave_business_room()

func check_first_job():
	var starter_save: Dictionary = town.capture_progress()
	var task = town.first_day
	check(task.available() and task.nearby_box()<0,"House Co did not offer the optional starter job")
	var job_button: Button
	for entry in town.home_controls.page_content.get_children():
		if entry is Button and entry.text.begins_with("Help Ellis"):
			job_button = entry
	if not check(is_instance_valid(job_button),"The starter job was missing from the counter"): return
	job_button.pressed.emit()
	check(task.active() and not town.home_computer_open,"Accepting the job did not start it and close the catalog")
	town.teleport_player(task.boxes[0].global_position)
	town.update_business_room(0.0)
	check(town.object_buttons[0].visible,"The first box had no touch action")
	town.object_buttons[0].pressed.emit()
	town.object_buttons[0].pressed.emit()
	check(task.boxes_stacked()==1 and town.cash_cents()==0,"A repeated tap stacked or paid for a box twice")
	var in_progress: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(in_progress),"A partially finished House Co job could not be saved")
	town.apply_save_menu_choice(in_progress)
	town.enter_business_room(Shop.Venue.HOUSE_CO)
	check(task.boxes_stacked()==1 and not task.boxes[0].visible,"Reloading reset the stacked box")
	for i in range(1,task.boxes.size()):
		town.teleport_player(task.boxes[i].global_position)
		town.update_business_room(0.0)
		town.object_buttons[0].pressed.emit()
	var life = town.resident_life
	var home_area: int = life.Reputation.area_at(town.alien_home)
	check(town.cash_cents()==task.PAY_CENTS and life.neighborhood_reputation.awaiting(home_area)==2,
		"Completing the starter job did not pay cash and queue local reputation")
	var paid: Dictionary = town.capture_progress()
	town.apply_save_menu_choice(paid)
	town.enter_business_room(Shop.Venue.HOUSE_CO)
	task.stack_box()
	check(town.cash_cents()==task.PAY_CENTS and not task.active(),"The starter job paid twice after a reload")
	town.open_business_catalog()
	var mat_button: Button
	for entry in town.home_controls.page_content.get_children():
		if entry is Button and entry.text.begins_with("Buy striped doormat"):
			mat_button = entry
	if check(is_instance_valid(mat_button) and not mat_button.disabled,"The job did not make its first suggested upgrade affordable"):
		mat_button.pressed.emit()
		check(town.house_owned.has(task.DOORMAT) and town.cash_cents()==100,"The suggested doormat purchase did not install or charge correctly")
		check_first_night(task.DOORMAT)
	var legacy_save := starter_save.duplicate(true)
	legacy_save.erase("first_day_boxes")
	check(town.valid_saved_progress(legacy_save),"The starter job invalidated an older save")
	town.apply_save_menu_choice(legacy_save)
	check(not task.available() and not task.active(),"An established save was enrolled in the starter job")
	town.apply_save_menu_choice(starter_save)
	town.enter_business_room(Shop.Venue.HOUSE_CO)
	town.open_business_catalog()

func check_first_night(doormat: int):
	const NIGHT_SAVE := "user://first_night_test.cfg"
	DirAccess.remove_absolute(NIGHT_SAVE)
	var normal_path: String = town.save_slots.path
	town.save_slots.path = NIGHT_SAVE
	town.close_shop_computer()
	town.leave_business_room()
	town.day_time = town.CIVILIAN_EVENING+1.0
	town.teleport_player(town.alien_home)
	town.open_interior()
	town.teleport_player(town.home_bed_approach())
	town.update_walkable_home(0.0)
	town.save_ready = true
	check(town.object_buttons[0].visible and town.object_buttons[0].text=="Sleep","The first tent had no reachable sleep action")
	town.object_buttons[0].pressed.emit()
	town.update_sleep_transition(1.3)
	town.update_sleep_transition(town.SLEEP_END)
	check(town.day==2 and not town.sleeping_transition,"The first night at the tent did not advance to day two")
	var entry: Dictionary = town.save_slots.newest(town.save_slots.read(town.valid_saved_progress))
	if check(not entry.is_empty(),"The first night did not produce an autosave"):
		town.apply_save_menu_choice(entry.progress)
		check(town.day==2 and town.house_installed.get(Catalog.slot(doormat),-1)==doormat and town.cash_cents()==100,
			"The first night’s autosave lost the purchased doormat or the remaining cash")
		var life = town.resident_life
		check(life.neighborhood_score(life.Reputation.area_at(town.alien_home))==2,
			"The first night's autosave did not carry the House Co job's reputation into day two")
	town.save_ready = false
	town.save_slots.path = normal_path
	DirAccess.remove_absolute(NIGHT_SAVE)

func check_income():
	town.day_time = 28.0
	town.teleport_player(Vector3(-24,0,1.72))
	town.technology.show_pack()
	check(town.technology.description.text.contains("Fish") and town.technology.description.text.contains("Bait")
		and not town.technology.description.text.contains("Cash"),"The pack did not show its own inventory")
	town.technology.close_panel()

	if town.litter.is_empty(): town.spawn_litter()
	if not check(not town.litter.is_empty(),"No litter spawned"): return
	var ground_pickup: Node3D = town.litter[0]
	var kind: int = ground_pickup.get_meta("kind")
	town.teleport_player(ground_pickup.position)
	town.update_recycling(0.0)
	check(town.pickup_button.visible,"Litter did not appear in pickup range")
	town.pickup_button.pressed.emit()
	var cash: int = town.cash_cents()
	town.teleport_player(town.recycler_location)
	town.update_recycling(0.0)
	town.recycle_button.pressed.emit()
	check(town.cash_cents()==cash+roundi(float(town.litter_prices[kind])*100) and town.litter_count()==0,
		"The Recycling Center did not pay for litter picked up in town")

	town.recycling_cash = 10.0
	town.enter_business_room(Shop.Venue.TACKLE)
	town.teleport_player(town.business_rooms[Shop.Venue.TACKLE].position+town.BAIT_COUNTER)
	town.update_fishing_shop(0.0)
	town.fishing_buttons[town.FishingAction.BUY_ROD].pressed.emit()
	town.fishing_buttons[town.FishingAction.BUY_BAIT].pressed.emit()
	check(town.fishing_pole and town.fishing_bait==1 and town.cash_cents()==450,"The tackle shop did not sell a rod and bait")
	town.leave_business_room()
	town.teleport_player(town.dock_positions[0])
	town.start_fishing_cast(false)
	check(town.cast_phase==town.CastPhase.CASTING and town.fishing_bait==0,"Casting at a dock did not consume the bait")
	town.dock_odds[town.cast_dock] = [0,0,100,0,0,0,0,0]
	town.set_cast_phase(town.CastPhase.BITE,2.0)
	town.fishing_action(town.FishingAction.CAST)
	check(town.fish_catch.size()==1,"The timed fishing input did not land the catch")
	town.enter_business_room(Shop.Venue.TACKLE)
	town.teleport_player(town.business_rooms[Shop.Venue.TACKLE].position+town.SCALE_COUNTER)
	var expected: int = town.fish_offer_cents(town.fish_catch[0])
	town.fishing_action(town.FishingAction.WEIGH)
	town.animate_fish_scale(10.0)
	town.fishing_action(town.FishingAction.WEIGH)
	check(town.cash_cents()==450+expected and town.fish_catch.is_empty(),"Selling a catch did not pay its listed value")
	town.leave_business_room()
	var wallet: float = town.recycling_cash
	var bait: int = town.peanut_butter_bait
	town.recycling_cash = 2.55
	town.enter_business_room(Shop.Venue.BOG)
	town.teleport_player(town.business_rooms[Shop.Venue.BOG].position+town.BAIT_COUNTER)
	for i in range(3):
		town.update_fishing_shop(0.0)
		var peanut: Button = town.fishing_buttons[town.FishingAction.BUY_PEANUT]
		if check(not peanut.disabled,"Tackle shop rejected an exact-price peanut butter bait purchase"):
			peanut.pressed.emit()
	check(town.cash_cents()==0 and town.peanut_butter_bait==bait+3,"Repeated bait purchases did not charge 85 cents each")
	town.leave_business_room()
	town.recycling_cash = wallet
	town.peanut_butter_bait = bait
	for offers in Shop.GOODS:
		for row in offers:
			if row[2] in ["scrap","cardboard"]:
				var kind_index := 3 if row[2]=="scrap" else 2
				check(int(row[1])>=roundi(300*float(town.litter_prices[kind_index])),"Shop supplies can be flipped for a recycling profit")

func check_legacy_progress():
	var old: Dictionary = town.capture_progress()
	old.town_social = {"job":{"kind":2,"pay":800}}
	old.alien_technology = {"tracked_quest":"washer"}
	old.weekly_market = {"orders":3,"sales":2}
	old.pda = {"first_sale":1}
	old.southside_job_day = town.day
	old.southside_job_stage = 1
	old.town_economy.rent_dates = [1,1]
	old.dvd_owned = true
	old.crate_orders = [7,0,0]
	old.collected_litter = [1,2,3,4,5,6]
	old.pod_storage = {"items":[3,2,1,9],"costs":[0,0,0]}
	old.bank_cents = 625
	old.lot_level = 1
	check(town.valid_saved_progress(old),"An older quest-bearing save was rejected")
	var wallet: int = town.cash_cents()
	var old_bait: int = old.fishing_bait
	town.restore_progress(old)
	var restored: Dictionary = town.capture_progress()
	check(town.cash_cents()==wallet+1325 and town.tent.visible and town.house_installed[0]==1 and town.house_owned.has(74),
		"Loading did not pay out savings and the retired tier or preserve tent purchases")
	check(town.collected_litter==[1,2,3,4] and town.fishing_bait==old_bait+9,
		"The reset did not preserve ordinary litter and stored bait")
	for field in ["town_social","alien_technology","weekly_market","pda","southside_job_stage","crate_goods","bank_cents","pod_storage","lot_level"]:
		check(not restored.has(field),"Old progression was saved again: "+field)
	check(not restored.town_economy.has("rent_dates"),"Former properties retained a rent payout")
	check(town.valid_saved_progress(restored),"The migrated snapshot did not validate")
	restored.pod_storage = {"supplies":[1,2,3,4]}
	town.restore_progress(restored)
	check(town.collected_litter==[1,2,4,6] and town.fishing_bait==old_bait+12 and town.peanut_butter_bait==4,
		"Current lockbox supplies did not all transfer to the bag")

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
	check(town.cash_cents()==cash and not town.object_buttons[0].visible,"The cave still exposes a mining reward")
	var checkpoint: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(checkpoint) and checkpoint.position==Districts.MINE_EXIT,"Mine save does not restore at the quarry exit")
	town.object_action(2)
	check(town.active_business==-1 and town.alien.position==Districts.MINE_EXIT and town.sunlight.visible,"Leaving the mine did not restore the outdoors")
	var mall := preload("res://WestwoodMarket.gd")
	check_walk("Mall entrance",Districts.craft_street([Vector3(-115,0,-101.5),mall.EXIT_AT,mall.DOOR]),0.0,false)
	town.door_delay = 0.0
	town.teleport_player(mall.DOOR+Vector3(0,0,.55))
	town.check_business_door(.03,Vector3.FORWARD)
	check(town.mall_room.visible and town.active_business==town.ShopLife.Venue.HOUSE_CO,"The mall's single entrance did not open")
	for venue: int in mall.DEPARTMENTS:
		town.teleport_player(town.mall_room.position+mall.department_offset(venue)+Vector3(0,0,.08))
		town.update_business_room(0.0)
		check(town.active_business==venue and town.shop_life.counter_button.visible,"Mall department is not reachable in the shared hall")
	town.leave_business_room()
	check(not town.mall_room.visible and town.alien.position==mall.EXIT_AT,"Mall department did not use the common exit")

	var wildlife: RefCounted = town.northside.wildlife
	var lion_start: Vector3 = wildlife.lion.position
	town.teleport_player(wildlife.ground(wildlife.TUMBLE_START))
	town.update_wildlife(.3,lion_start,true)
	check(lion_start.distance_to(wildlife.lion.position)>.1,"The mountain lion did not wander")
	wildlife.event_day = town.day
	wildlife.tumble_state = 0
	wildlife.update(.1)
	check(wildlife.hiker.visible and wildlife.tumble_state==1,"The rare hiker event did not start near the trail")
	for i in range(42): wildlife.update(.22)
	check(not wildlife.hiker.visible,"The hiker did not recover and clear the trail")

func check_visible_entrances():
	var fixture: Dictionary = town.capture_progress()
	var camera_side := Vector3(36,0,132).normalized()
	for child in town.find_children("*","Node3D",true,false):
		var piece := child as Node3D
		if piece.has_meta("exterior_door"):
			var normal := piece.global_basis.z.normalized()
			check(normal.z>=0.0 and camera_side.dot(normal)>0.0,"Exterior door faces away from the gameplay camera")
		if piece.has_meta("solid_house"):
			check(piece.global_basis.z.normalized().is_equal_approx(Vector3.FORWARD),
				"An imported house points its main facade away from the gameplay camera")
	town.day_time = 38.0
	for venue: int in town.PREVIOUS_NORTH_DOORS:
		var doorstep: Vector3 = town.business_doorstep(venue)
		var door: Vector3 = town.business_doors[venue]
		var label: String = town.business_names[venue]
		var reached: Vector3 = town.solid_walk(doorstep,Vector3(0,0,-1.25))
		town.teleport_player(reached)
		town.door_delay = 0.0
		town.check_business_door(.03,Vector3.BACK)
		check(town.active_business<0,"Walking away from the entrance opened "+label)
		if venue>=Shop.Venue.BACKLOT:
			town.southside.refresh_action()
			check(town.southside.action.visible and town.southside.action.text=="Enter "+label,
				"The Southside prompt did not move with the entrance at "+label)
		town.check_business_door(.03,Vector3.FORWARD)
		check(town.active_business==venue,"The south entrance could not be reached on foot at "+label)
		town.leave_business_room()
		check(town.alien.position==doorstep and doorstep.z>door.z,"Indoor exit still uses the old entrance at "+label)
		var previous: Vector3 = town.PREVIOUS_NORTH_DOORS[venue]
		town.teleport_player(previous-Vector3(0,0,.55))
		town.door_delay = 0.0
		town.check_business_door(.03,Vector3.BACK)
		check(town.active_business<0,"The old north door still opens "+label)
	var legacy := fixture.duplicate(true)
	legacy.land_layout = 6
	legacy.position = town.PREVIOUS_NORTH_DOORS[Shop.Venue.POST]-Vector3(0,0,1.8)
	town.restore_progress(legacy)
	check(town.alien.position==town.business_doorstep(Shop.Venue.POST),"An older shop save did not move to the visible entrance")
	check(town.postal_path[0]==town.business_doorstep(Shop.Venue.POST),"The postal route still starts at the north door")
	town.reset_for_load()
	town.restore_progress(fixture)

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

func check_skin_morpher():
	town.open_interior()
	town.teleport_player(town.interior_origin+town.SKIN_MORPHER_STAND)
	town.hat_owned.assign([0])
	town.equip_hat(0)
	town.open_appearance_menu()
	var menu = town.appearance_menu
	check(menu.visible and town.disguise.calibration>0.0 and Mirror.PRESETS.size()==10,"The skin morpher presets were unavailable")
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
	var invalid := fixture.duplicate(true)
	invalid.land_layout = []
	check(not town.valid_saved_progress(invalid),"Save validation accepted an invalid map layout version")
	town.enter_business_room(Shop.Venue.POST)
	var post_office: Dictionary = town.capture_progress()
	town.leave_business_room()
	var doorstep: Vector3 = town.alien.position
	town.reset_for_load()
	town.restore_progress(post_office)
	check(town.active_business<0 and town.alien.position==doorstep,"Loading an indoor save moved the player away from the post office")
	town.reset_for_load()
	town.restore_progress(fixture)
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
	var many_saves := saved.duplicate(true)
	for i in range(7): many_saves.archive.append(history[0])
	town.load_menu.open_saves(many_saves,false)
	town.load_menu.archive_button.pressed.emit()
	check(town.load_menu.entries.get_child_count()==5 and town.load_menu.next_button.visible,"The archive did not show five saves at a time")
	town.load_menu.next_button.pressed.emit()
	check(town.load_menu.entries.get_child_count()==3 and town.load_menu.previous_button.visible and not town.load_menu.next_button.visible,
		"The last three older saves were unreachable without scrolling")
	town.load_menu.archive_button.pressed.emit()
	check(town.load_menu.entries.get_child_count()==slots.COUNT,"Leaving the older saves did not restore the main slots")
	town.load_menu.hide()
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
	town.teleport_player(town.business_rooms[venue].global_position+Vector3(0,0,-.5))
	town.update_business_room(0.0)
	town.shop_life.counter_button.pressed.emit()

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
	town.house_owned[Catalog.TACKLE_TIN] = true
	town.house_installed[Catalog.slot(Catalog.TACKLE_TIN)] = Catalog.TACKLE_TIN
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
		var bait: int = town.fishing_bait
		var pillow: Vector3 = town.home_bed_pillow()
		town.object_buttons[0].pressed.emit()
		check_bed_pose(pillow,"home bed %d" % id)
		if id==3: check(not town.lot.room_trim.find_child("BedCanopy",true,false).visible,"Four-poster canopy obscured the sleep pose")
		town.update_sleep_transition(1.3)
		check(town.day==morning and town.day_time==0 and town.sleep_overlay.color.a==1.0,"Home sleep did not advance dawn under the fade")
		check(town.fishing_bait==bait+2,"The tackle tin did not restock after sleeping at home")
		town.update_sleep_transition(1.6)
		check(town.alien.position.is_equal_approx(town.home_bed_approach()) and is_zero_approx(town.alien.rotation.x)
			and not town.sleeping_transition and town.stick_base.visible,"Player did not stand beside the selected bed")
		if id==3: check(town.lot.room_trim.find_child("BedCanopy",true,false).visible,"Four-poster canopy did not return in the morning")
		check(town.fishing_bait==bait+2,"The tackle tin restocked again while waking up")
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


func check_alien_disguise_and_bunker():
	town.reset_for_load()
	town.day_time = 30.0
	town.adventure.attention = 0
	var cover_site := Vector3(0,0,25)
	var team: TaskForce = town.area51.task_force
	town.teleport_player(cover_site)
	for person in town.adventure.civilian_witnesses(): person.hide()
	var observer: Node3D = town.local_residents.front()
	observer.position = cover_site+Vector3(0,0,4)
	observer.show()
	town.disguise.tick(2.0)
	check(town.adventure.attention==0 and team.heat==0,"Civilian saw through the daytime disguise")
	town.day_time = 95.0
	var wall := Rect2(-2,26.5,4,1.0)
	town.sight_solids.append(wall)
	town.disguise.tick(2.0)
	check(town.adventure.attention==0 and team.heat==0,"Civilian reported the player through a wall")
	town.sight_solids.erase(wall)
	town.disguise.tick(1.5)
	check(town.adventure.attention==1 and team.heat==1 and town.night_patrol_active(),"Night witness failed to report the player or alert police")

	town.return_to_escape_pod()
	check(town.disguise.charging() and town.disguise.ring_effect.visible and not town.escape_pod.inside,"Recall did not start with a visible charge")
	town.disguise.tick(.8)
	check(not town.disguise.charging() and not town.escape_pod.inside and town.stick_base.visible,"Visible witness did not interrupt recall")
	check(team.heat==3 and team.deployment()==2,"A witnessed recall did not leave a second mark on the hidden case")
	observer.hide()
	town.disguise.tick(5.1)
	town.return_to_escape_pod()
	town.disguise.tick(2.0)
	check(town.disguise.charging() and not town.escape_pod.inside,"Recall completed before the charge finished")
	town.disguise.tick(3.0)
	check(town.escape_pod.inside and not town.disguise.ring_effect.visible and team.heat==3,"Unseen recall failed or added heat to the case")
	town.escape_pod.close()

	var access = town.Area51
	town.day_time = 46.0
	town.door_delay = 0.0
	town.teleport_player(Vector3(-78.35,0,-106.8))
	town.area51.tick(0.0)
	check(not town.area51.hatch_button.visible,"The old roadside bunker entrance still has a prompt")
	town.teleport_player(access.HATCH)
	town.area51.tick(0.0)
	check(not town.area51.hatch_button.visible,"The drain cover revealed the entrance before the maintenance clue")
	town.teleport_player(access.WORK_ORDER)
	town.area51.tick(0.0)
	check(town.area51.hatch_button.visible and town.area51.hatch_button.text=="Read maintenance slip","The concealed access clue is missing")
	town.area51.hatch_button.pressed.emit()
	check(town.area51.hatch_discovered and town.active_business<0,"Reading the slip did not discover the hatch on the surface")
	var candidate: Vector3 = town.solid_walk(access.Compound.GATE+Vector3(3,0,0),Vector3(-6,0,0))
	check(candidate.x>access.Compound.GATE.x,"The compound's closed gate has no collision")
	town.teleport_player(access.Compound.GATE+Vector3(3,0,0))
	town.area51.tick(.4)
	check(town.recycle_notice.contains("Stay back"),"The posted guards did not warn a visitor at the gate")
	town.teleport_player(access.HATCH)
	town.area51.tick(0.0)
	check(town.area51.hatch_button.visible and town.area51.hatch_button.text=="Lift drain cover","The discovered hatch did not offer entry")
	town.area51.hatch_button.pressed.emit()
	if not check(town.active_business==town.AREA_51,"Drain cover did not open the bunker"): return
	var room_spawn: Vector3 = town.area51.local_position()
	var guard_spawn: Vector3 = town.area51.guard.position
	var shelter := Vector3(-3.55,0,1.5)
	check(not town.area51.staff_sees(town.area51.analyst,shelter,8.0),"The analyst spotted the player through the lockers")
	for tick in range(17):
		town.update_business_room(.1)
	check(town.area51.alarm_left>0.0 and town.area51.alarm_light.visible,"Bunker staff ignored a player standing at the entrance")
	check(town.area51.guard.position.distance_to(room_spawn)<guard_spawn.distance_to(room_spawn),
		"Vale did not move toward the detected trespasser")
	town.return_to_escape_pod()
	check(not town.disguise.charging(),"The active bunker alarm allowed immediate recall")
	town.object_buttons[2].pressed.emit()
	check(town.active_business<0 and town.item_ground_is_clear(town.alien.position),"Retreating up the ladder did not leave the bunker safely")
	check(town.adventure.attention>=2 and town.area51.task_force.radio_target==access.LADDER_EXIT,"Staff did not radio the escaped intruder to the field team")

	town.enter_business_room(town.AREA_51)
	for tick in range(70):
		town.update_business_room(.1)
		if town.area51.cutscene.active(): break
	check(town.area51.cutscene.active(),"Vale did not physically reach and start capturing a stationary intruder")
	town.reset_for_load()
	town.teleport_player(cover_site)
	town.adventure.attention = 1
	team.report(cover_site)
	team.dispatch_delay = 0.0
	town.area51.tick(.03)
	var investigator := team.unit_at(0)
	if not check(team.units.size()==1 and investigator!=null,"The first report did not dispatch only an investigator"): return
	investigator.actor.position = cover_site+Vector3(0,0,3.0)
	town.sight_solids.append(wall)
	town.area51.tick(1.7)
	check(town.adventure.attention==1,"The investigator confirmed the disguise through a wall")
	town.sight_solids.erase(wall)
	town.area51.tick(1.7)
	check(town.adventure.attention==2 and team.pursuing(),"An uninterrupted scan did not confirm the player's disguise")
	team.dispatch_delay = 0.0
	town.area51.tick(.03)
	var field_agent := team.unit_at(1)
	if not check(team.units.size()==2 and field_agent!=null,"A confirmed disguise did not dispatch a field agent"): return
	town.adventure.attention = 3
	team.dispatch_delay = 0.0
	town.area51.tick(.03)
	var specialist := team.unit_at(2)
	if not check(team.units.size()==3 and specialist!=null,"High suspicion did not dispatch the containment specialist"): return

	investigator.actor.position = cover_site+Vector3(25,0,0)
	field_agent.actor.position = cover_site+Vector3(-26,0,0)
	specialist.actor.position = cover_site+Vector3(0,0,3.8)
	town.sight_solids.append(wall)
	town.disguise.start()
	town.area51.tick(.65)
	check(town.disguise.charging(),"The specialist jammed recall through a wall")
	town.sight_solids.erase(wall)
	town.area51.tick(.65)
	check(not town.disguise.charging() and town.recycle_notice.contains("jammed"),"A specialist with clear sight failed to interrupt recall")

	field_agent.actor.position = cover_site+Vector3(.75,0,0)
	town.area51.tick(.3)
	check(not town.area51.detained and field_agent.hold>0.0,"The field agent did not give a warning before capture")
	town.area51.tick(.36)
	var captured_day: int = town.day
	if not check(town.area51.cutscene.active() and town.active_business<0 and not town.stick_base.visible,
		"The field agent did not begin a capture scene at the point of contact"): return
	town.return_to_escape_pod()
	check(not town.disguise.charging(),"Recall could start during the capture cutscene")
	town.area51.cutscene.advance(.95)
	check(town.area51.cutscene.veil.visible and town.view_camera.size<8.0,"The capture cutscene did not move the camera")
	town.area51.cutscene.advance(3.0)
	if not check(town.area51.detained and town.active_business==town.AREA_51 and not town.recall_button.visible,
		"The field agent did not take the player to containment after the cutscene"): return
	var bunker: Vector3 = town.business_rooms[town.AREA_51].position
	town.teleport_player(bunker+town.Area51.VENT)
	town.object_action(2)
	check(town.area51.detained,"Containment vent opened on the day of capture")
	var wing = town.area51.wing
	var middle := Vector3(-2.61,0,-1.32)
	town.teleport_player(bunker+town.Area51.BUZZER)
	town.update_business_room(0)
	town.object_buttons[0].pressed.emit()
	check(town.area51.intake_done,"The containment intercom did not complete intake")
	town.update_business_room(1.45)
	check(wing.gate_open(),"Vale did not open the cell for lab testing")
	walk_custody(bunker,[middle,Vector3(-2.61,0,.2),Vector3(-.48,0,.31),Vector3(.12,0,3.44),Vector3(5.66,0,3.44)])
	for step in range(3):
		var station: Vector3 = town.Area51.Wing.LAB_STATIONS[wing.order(step)]
		walk_custody(bunker,[station])
		town.object_buttons[2].pressed.emit()
	check(wing.lab_step==3,"The three pulse stations did not accept the correct sequence")
	walk_custody(bunker,[Vector3(5.64,0,3.44),Vector3(.12,0,3.44),Vector3(-.38,0,.26),Vector3(-2.61,0,.2),middle])
	town.object_buttons[2].pressed.emit()
	town.teleport_player(bunker+town.Area51.BUNK)
	town.update_business_room(0)
	town.object_buttons[1].pressed.emit()
	check(town.sleeping_transition,"The first night did not start after the lab")
	town.update_sleep_transition(20.0)
	check(town.day==captured_day+1 and town.area51.detained and not town.recall_button.visible,"The detention did not continue into the second day")
	town.update_business_room(2.8)
	walk_custody(bunker,[middle,Vector3(-2.61,0,.2),Vector3(-.48,0,.31),Vector3(.12,0,3.44),Vector3(5.66,0,3.44),Vector3(15.58,0,2.70)])
	for station: Vector3 in town.Area51.Wing.YARD_STATIONS:
		walk_custody(bunker,[station])
		town.object_buttons[2].pressed.emit()
	check(wing.yard_step==3 and not town.adventure.chapters.fog_active(),"Yard rounds did not uncover the drain, or released the town fog")
	var held_save: Dictionary = town.capture_progress()
	var saved_heat := team.heat
	check(town.valid_saved_progress(held_save),"Containment and the hidden case could not be saved")
	town.reset_for_load()
	town.restore_progress(held_save)
	check(town.area51.detained and town.area51.captured_day==captured_day and wing.yard_step==3 and team.heat==saved_heat,
		"Loading a save skipped a day of custody or cleared the task force case")
	town.teleport_player(bunker+town.Area51.BUNK)
	town.update_business_room(0)
	town.object_buttons[1].pressed.emit()
	town.update_sleep_transition(20.0)
	check(town.day==captured_day+2 and town.area51.detained and team.heat==saved_heat-1,
		"The second night did not advance town schedules and cool the case by one quiet day")
	town.teleport_player(bunker+town.Area51.VENT)
	town.object_action(2)
	check(town.area51.detained,"Player slipped out while the guard faced the hatch")
	town.teleport_player(bunker+town.Area51.BUZZER)
	town.update_business_room(0.0)
	town.object_buttons[0].pressed.emit()
	check(town.area51.technician_call>0.0,"The cell buzzer did not call the technician")
	town.update_business_room(2.8)
	town.teleport_player(bunker+town.Area51.VENT)
	town.update_business_room(.1)
	town.object_buttons[2].pressed.emit()
	check(not town.area51.detained and town.active_business<0 and team.grace>0.0 and town.area51.emergence>0.0,
		"The service hatch did not begin the bog escape")
	town.area51.step_emergence(1.3)
	check(town.alien.position==town.Area51.VENT_EXIT and town.OuterAreas.area_at(town.alien.position)==1
		and town.item_ground_is_clear(town.alien.position),"The bog outfall placed the player somewhere unsafe")
	check_graywater_bypass()

	town.enter_business_room(town.AREA_51)
	town.teleport_player(bunker+town.Area51.CONSOLE)
	town.update_business_room(0.0)
	town.object_buttons[0].pressed.emit()
	check(town.technology.panel.visible and town.technology.description.text.contains("Assigned team"),"The terminal did not open the task force case file")
	town.technology.close_panel()
	town.update_business_room(0.0)
	town.object_buttons[1].pressed.emit()
	check(town.area51.diversion_day==town.day and is_equal_approx(team.grace,40.0),"The terminal did not redirect the task force")
	town.update_business_room(0.0)
	check(not town.object_buttons[1].visible,"The diversion was available again on the same day")
	town.area51.hatch_discovered = true
	var saved: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(saved),"The diversion produced an invalid save")
	town.reset_for_load()
	town.restore_progress(saved)
	check(town.area51.diversion_day==town.day and is_equal_approx(team.grace,40.0),"The diversion did not survive restoring a save")
	check(town.area51.hatch_discovered,"The discovered hatch did not survive restoring a save")
	check(town.adventure.casebook.done(town.adventure.casebook.graywater_case)
		and town.outer_areas.bog_mist.get_shader_parameter("bypass_stopped"),"Loading restarted the shut-down Graywater pump")
	town.teleport_player(cover_site)
	team.back_off(0.0)
	team.report(cover_site)
	team.search_left = .1
	town.area51.tick(.2)
	check(team.units.is_empty() and not team.pursuing() and team.grace>0.0,"A cold case did not stand down")

	team.back_off(0.0)
	town.adventure.attention = 0
	var quiet_window := team.search_seconds()
	town.area51.record_sighting(cover_site,10)
	check(team.deployment()==5 and team.search_seconds()>quiet_window,"The hidden case did not increase the response size and search duration")
	for slot in range(5):
		team.dispatch_delay = 0.0
		town.area51.tick(.03)
		check(team.unit_at(slot)!=null,"The high-alert team did not deploy slot %d" % slot)
	check(team.units.size()==5,"The highest response did not dispatch a full team")
	town.adventure.attention = 2
	town.set_appearance_preset(town.appearance_preset)
	check(team.heat>0 and town.adventure.attention==2,"Reselecting the same preset cleared the case")
	town.set_appearance_preset((town.appearance_preset+1)%town.AppearanceMenu.PRESETS.size())
	check(team.heat==0 and team.units.is_empty() and town.adventure.attention==0,"A different preset did not clear the wanted level")

func check_graywater_bypass():
	var story = town.adventure
	var cases = story.casebook
	var bypass: int = cases.graywater_case
	story.chapters.flags |= story.Chapters.SETTLED
	story.recovered |= story.bit(story.Part.ANTENNA)
	town.resident_life.goodwill = 2
	walk_bog(town.Area51.FOG_REPORT)
	town.area51.tick(0.0)
	town.area51.hatch_button.pressed.emit()
	press_story_option("Start the Graywater investigation")
	if town.world_cutscenes.active(): town.world_cutscenes.skip.pressed.emit()
	town.technology.close_panel()
	town.area51.use_surface_access()
	var robot = town.technology.robot
	check(robot.hint.text.contains("fog") and not town.technology.panel.visible
		and town.technology.goals.sewer_log_read,"The outfall log did not start Graywater through the robot")
	var station: int = cases.next_station(bypass)
	var destination: Vector3 = story.sites[station].global_position
	robot.map_button.pressed.emit()
	check(town.wall_map_open and town.camera_focus==destination and cases.waypoint.visible,"The outfall log did not mark the service tag")
	town.close_wall_map()
	inspect_bog_clue(station)
	check(robot.hint.text.contains("W-2") and not town.technology.panel.visible,"The robot missed the west outlet clue")
	check(cases.waypoint_target==story.sites[cases.next_station(bypass)].global_position
		and robot.route.to_lower().contains("pump note"),"Reading a clue did not advance the route while walking")

	walk_bog(Vector3(138.35,0,-112.6)+town.WorldExpansion.EASTBANK_SHIFT)
	inspect_bog_clue(cases.next_station(bypass))
	check(robot.hint.text.contains("DRAIN"),"The handover note did not identify the pump mode")
	town.technology.close_panel()
	walk_bog(Vector3(175.15,0,-112.6)+town.WorldExpansion.EASTBANK_SHIFT)
	inspect_bog_clue(cases.next_station(bypass))
	press_story_option("Main pump, then Drain")
	check(not cases.done(bypass) and not town.outer_areas.bog_mist.get_shader_parameter("bypass_stopped"),"A wrong setting stopped the west pump")
	press_story_option("W-2, then Drain")
	check(cases.done(bypass) and town.outer_areas.bog_mist.get_shader_parameter("bypass_stopped"),"The correct setting did not shut off the west pump")
	town.technology.close_panel()
	var bog = town.bog_town
	var porch: Vector3 = bog.PORCH
	check(town.item_ground_is_clear(porch) and not bog.porch_open() and town.outer_areas.hollis_boards[0].visible,
		"Hollis’s porch reopened before the next morning or had no clear approach")
	var night_save: Dictionary = town.capture_progress()
	town.reset_for_load()
	town.restore_progress(night_save)
	check(not bog.porch_open(),"Loading the same day opened Hollis’s porch early")
	town.advance_alien_day()
	check(bog.porch_open() and not town.outer_areas.hollis_boards[0].visible and bog.residents[bog.HOLLIS].person.visible,
		"Hollis did not remove the boards and come out the next morning")
	town.teleport_player(town.Area51.VENT_EXIT)
	walk_bog(Vector3(156,0,-137.89))
	walk_bog(Vector3(134.2,0,-137.89)+town.WorldExpansion.EASTBANK_SHIFT)
	walk_bog(Vector3(134.2,0,-144.4)+town.WorldExpansion.EASTBANK_SHIFT)
	walk_bog(porch)
	town.area51.tick(0.0)
	check(town.area51.hatch_button.text=="Talk to Hollis","Hollis’s porch did not offer a conversation")
	town.area51.hatch_button.pressed.emit()
	check(bog.hollis_heard and town.technology.description.text.contains("Two men in black coats"),"Hollis did not tell you what they saw")
	town.technology.close_panel()
	var interviewed: Dictionary = town.capture_progress()
	town.reset_for_load()
	town.restore_progress(interviewed)
	check(bog.hollis_heard and bog.porch_open(),"The reopened porch or testimony was lost on reload")

func press_story_option(label: String):
	for button: Button in town.technology.actions.find_children("*","Button",true,false):
		if button.text==label:
			button.pressed.emit()
			return
	check(false,"Missing story option: "+label)

func inspect_bog_clue(station: int):
	walk_bog(town.adventure.sites[station].global_position)
	town.adventure.tick()
	if check(town.adventure.closest_site()==station and town.adventure.action.visible,"Graywater station was not interactable"):
		town.adventure.action.pressed.emit()

func walk_bog(point: Vector3):
	var start: Vector3 = town.alien.position
	var end: Vector3 = town.solid_walk(start,point-start)
	check(end.distance_to(point)<.16,"Graywater path blocked between %s and %s at %s" % [start,point,end])
	town.teleport_player(end)

func walk_custody(origin: Vector3, stops: Array):
	for point: Vector3 in stops:
		for i in range(170):
			var before: Vector3 = town.alien.position-origin
			var step := (point-before).limit_length(.20)
			if step.length()<.025: break
			var after: Vector3 = town.area51.room_step(before,before+Vector3(step.x,0,0))
			after = town.area51.room_step(after,after+Vector3(0,0,step.z))
			town.alien.position = origin+after
		check(town.alien.position.distance_to(origin+point)<.21,"Custody walk to %s blocked at %s (shift %d, gate %s)" % [point,town.area51.local_position(),town.area51.wing.active_shift,town.area51.wing.gate_open()])
		town.update_business_room(0)
