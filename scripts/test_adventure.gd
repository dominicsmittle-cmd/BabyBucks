extends SceneTree

const GAME := preload("res://Main.tscn")
const Adventure := preload("res://AlienAdventure.gd")
const Pod := preload("res://EscapePod.gd")
const Hall := preload("res://HistoryHall.gd")
const Quarry := preload("res://QuarryInvestigation.gd")
const Ruins := preload("res://RuinsInvestigation.gd")
const Orbit := preload("res://AlienOrbit.gd")
const Signals := preload("res://SignalInvestigations.gd")
const Cases := preload("res://FieldCases.gd")
const Encounters := preload("res://QuestEncounters.gd")
const Activities := preload("res://TownActivities.gd")
const Calendar := preload("res://TownCalendar.gd")
const Legacy := preload("res://TownLegacy.gd")
const OddJobs := preload("res://OddJobs.gd")
const WorldScenes := preload("res://WorldCutscenes.gd")
const YardSales := preload("res://YardSales.gd")
const Site := Adventure.Site
const Part := Adventure.Part
const Chapters := Adventure.Chapters

var failures := 0
var town: Node3D
var story: Adventure

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		printerr(message)
	return condition

func choose(label: String):
	for button in town.technology.actions.find_children("*","Button",true,false):
		if button is Button and button.text==label:
			if check(not button.disabled,"Disabled story option: "+label): button.pressed.emit()
			return
	check(false,"Missing story option: "+label)

func recover_with_scene(label: String, let_play: bool = false):
	var camera_before: Transform3D = town.view_camera.transform
	var zoom_before: float = town.view_camera.size
	choose(label)
	var scene: WorldScenes = town.world_cutscenes
	if not check(scene.active() and scene.prop!=null,"Recovery did not stage a ship part: "+label): return
	var at := scene.prop.position
	town._process(.92)
	check(scene.prop.position.distance_to(at)>.1 and town.view_camera.size<zoom_before,
		"Recovery did not lift the part and move the camera")
	if let_play:
		town._process(4.0)
	else:
		scene.skip.pressed.emit()
	check(not scene.active() and town.alien_hud.visible and town.view_camera.transform.is_equal_approx(camera_before)
		and is_equal_approx(town.view_camera.size,zoom_before),"Recovery did not restore gameplay framing")

func close_panel():
	town.technology.close_panel()

func inspect(index: int):
	var site := story.sites[index]
	town.teleport_player(site.global_position+Vector3(.6,0,0))
	story.tick()
	if check(story.action.visible and story.closest_site()==index,"Unreachable story site: "+story.site_name(index)):
		story.action.pressed.emit()

func enter_workstation():
	town.escape_pod.enter()
	town.teleport_player(Pod.ORIGIN+Pod.WORKSTATION)
	town.escape_pod.update_room(0.0)
	if check(town.escape_pod.station.visible,"The workstation has no prompt"): town.escape_pod.station.pressed.emit()

func enter_pod_radio():
	town.escape_pod.enter()
	town.teleport_player(Pod.ORIGIN+Pod.RADIO+Vector3(-.98,0,0))
	town.escape_pod.update_room(0.0)
	if check(town.escape_pod.station.text=="Tune Neith radio" and town.escape_pod.station.visible,"Neith radio was unreachable"):
		town.escape_pod.station.pressed.emit()

func leave_workstation():
	close_panel()
	town.escape_pod.close()

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.escape_pod.reset()
	town.alien.show()
	town.starter_home = true
	town.lot.rebuild()
	town.day_time = 30.0
	story = town.adventure

	check_sites()
	check_story_chapters()
	check_event_cutscenes()
	check_encounter_availability()
	check_field_cases()
	check_quarry_routes()
	check_ruins_routes()
	check_signals_routes()
	check_pda()
	await check_quest_tracking()
	await check_robot_layout()
	check_neith_network()
	check_firmware()
	check_town_activities()
	check_optional_stories()
	check_ship_in_any_order()
	check_extra_ship_parts()
	check_orbit()
	check_ship_endings()
	check_town_legacy()
	check_odd_jobs()
	check_yard_sales()
	if failures==0: print("Ship event cutscenes, six components, launch, save migration, and town quests passed.")
	quit(0 if failures==0 else 1)

func check_sites():
	for i in range(story.sites.size()):
		if story.underground_site(i): continue
		var site := story.sites[i]
		var at := Vector3(site.global_position.x,town.ground_height(site.global_position),site.global_position.z)
		check(not town.world_blocked(at,Vector3.INF) and not town.OuterAreas.in_district_water(at),
			"Story location is blocked or underwater: %s %s" % [story.site_name(i),at])

func use_town_activity(at: Vector3, expected: String):
	town.teleport_player(at)
	var activities = town.town_activities
	activities.tick(0.0)
	if check(activities.button.visible and activities.button.text==expected,"Town activity unavailable: "+expected):
		activities.button.pressed.emit()

func check_town_activities():
	var original: Dictionary = town.capture_progress()
	var activities = town.town_activities
	var goals = town.technology.goals
	town.day = 1
	town.day_time = 45.0
	town.recycling_cash = 20.0
	var old_progress: Dictionary = town.capture_progress()
	old_progress.erase("town_activities")
	check(town.valid_saved_progress(old_progress),"An older save without activities was rejected")
	for at in [Activities.OWNER,Activities.DOG_BANK,Activities.GRATE,Activities.BORROW_START,Activities.BORROWER,
		Activities.OLD_PLATFORM,Activities.OVERLOOK,Activities.RACK,activities.hunt_board(),activities.porch_position()]:
		check(town.item_ground_is_clear(at),"A town activity is blocked: "+str(at))
	for set_cards: Array in Activities.PHOTO_SETS:
		for card: Array in set_cards:
			check(town.item_ground_is_clear(card[1]),"A photo landmark is blocked: "+str(card[1]))

	town.teleport_player(Activities.OWNER+Vector3(0,0,5))
	activities.tick(0.0)
	check(activities.wave_target.visible,"Nora did not call out to the player")
	use_town_activity(Activities.OWNER,"Talk to Nora")
	choose("I’ll find Biscuit")
	check(goals.is_active_quest(goals.DOG_CASE),"Biscuit did not appear in the robot quest list")
	use_town_activity(Activities.DOG_BANK,"Call Biscuit")
	town.teleport_player(Activities.DOG_BANK+Vector3(3,0,0))
	activities.tick(.35)
	check(activities.dog.visible and activities.dog.position.distance_to(Activities.DOG_BANK)>.5,"Biscuit did not follow the player")
	use_town_activity(Activities.GRATE,"Listen at the drain")
	close_panel()
	use_town_activity(Activities.OWNER,"Bring Biscuit home")
	var scene: WorldScenes = town.world_cutscenes
	check(scene.active() and not town.alien_hud.visible and not town.technology.panel.visible,
		"Returning Biscuit skipped the reunion or left controls over the scene")
	town._process(.85)
	check(activities.dog.visible and scene.barked,"The reunion did not show Biscuit and play the bark")
	scene.skip.pressed.emit()
	scene.skip.pressed.emit()
	choose("Check the drain after dusk")
	check(town.recycling_cash==24.0 and not scene.active(),"Skipping the reunion lost or duplicated Nora’s reward")
	use_town_activity(Activities.GRATE,"Inspect the drain")
	check(town.technology.title.text=="Come back after dusk","The echo was available before dusk")
	close_panel()
	town.day_time = 105.0
	use_town_activity(Activities.GRATE,"Inspect the drain")
	choose("One long bark")
	check(not goals.finished(goals.DOG_CASE),"The wrong bark pattern repaired the relay")
	choose("Two short barks")
	check(goals.finished(goals.DOG_CASE) and town.technology.description.text.contains("north ridge"),"The alien transmission was not unlocked")
	close_panel()

	use_town_activity(activities.porch_position(),"Porch lantern")
	choose("Install porch lantern")
	check(town.lot.porch_light.visible,"Installing the porch lantern did not light it")
	choose("Turn off lantern")
	activities.tick(0.0)
	check(not town.lot.porch_light.visible and not activities.friend.visible,"The unlit porch still drew a visitor")
	use_town_activity(activities.porch_position(),"Porch lantern")
	choose("Light the lantern")
	var bait: int = town.fishing_bait
	use_town_activity(activities.friend.position,"Talk to Mara")
	close_panel()
	activities.tick(0.0)
	check(town.fishing_bait==bait+2 and not activities.friend.visible,"The porch visit didn’t grant its one-time gift")

	town.house_owned[25] = true
	use_town_activity(Activities.MARKET_AT[1]+Vector3(0,0,1.35),"Wick’s Night Trades")
	choose("Trade Herb Pots")
	check(town.house_owned.has(55) and not town.house_owned.has(25),"Wick did not exchange the spare decoration")
	close_panel()
	town.day = 2
	town.hat_owned.assign([0])
	town.hat_equipped = -1
	use_town_activity(Activities.MARKET_AT[1]+Vector3(0,0,1.35),"Wick’s Night Trades")
	choose("Trade "+town.hat_names[0])
	check(town.house_owned.has(60) and town.hat_owned.is_empty(),"Wick did not rotate to hats")
	close_panel()
	town.fish_catch.append(1920)
	use_town_activity(Activities.MARKET_AT[0]+Vector3(0,0,1.35),"Bree’s Fish Swap")
	choose("Trade Trophy Bluegill (1920g)")
	check(town.house_owned.has(26) and town.fish_catch.is_empty(),"Bree did not exchange the trophy fish")
	close_panel()

	town.day_time = 35.0
	use_town_activity(Activities.BORROW_START,"Talk to Mae")
	choose("Find Casey")
	use_town_activity(Activities.BORROWER,"Ask Casey about the compass")
	choose("Take the compass")
	use_town_activity(Activities.BORROW_START,"Talk to Mae")
	choose("Explain the mix-up")
	check(scene.active() and scene.prop!=null,"Returning the compass did not stage a handoff")
	town._process(4.0)
	check(goals.finished(goals.BORROWED_FACE) and activities.state.borrow_truth and not town.technology.panel.visible,
		"Mae forgot the honest handoff or opened an extra confirmation")
	close_panel()

	use_town_activity(activities.hunt_board(),"Weekly photo hunt")
	choose("Take this week’s photos")
	check(not goals.objective_details(goals.PHOTO_HUNT).has("at"),"The photo hunt gave away its location")
	close_panel()
	for i in range(3):
		use_town_activity(activities.hunt_target(),"Check photo with robot")
		close_panel()
	check(activities.state.hunt_prizes==1 and goals.finished(goals.PHOTO_HUNT),"Completing the photo set did not grant a souvenir")
	town.day = 8
	use_town_activity(activities.hunt_board(),"Weekly photo hunt")
	choose("Take this week’s photos")
	check(activities.hunt_target()==Activities.PHOTO_SETS[1][0][1],"The weekly photo clues did not rotate")
	close_panel()

	var fuel: int = town.ShopLife.Venue.GAS
	town.enter_business_room(fuel)
	var counter: Vector3 = town.business_rooms[fuel].position+Activities.COUNTER_STAND
	use_town_activity(counter,"Ask Tom about a shift")
	choose("Cover the counter")
	use_town_activity(counter,"Serve Ada")
	choose("Serve plain coffee")
	check(scene.active() and scene.prop!=null,"Serving coffee did not stage a handoff")
	var saved_shift: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(saved_shift),"The in-progress shift could not be saved")
	restore_game(saved_shift)
	check(not scene.active() and scene.prop==null and town.alien_hud.visible,
		"Loading during the coffee handoff left the scene running")
	town.enter_business_room(fuel)
	use_town_activity(counter,"Serve Cal")
	choose("Look by the seat")
	use_town_activity(town.business_rooms[fuel].position+Activities.KEYS,"Pick up Cal’s keys")
	close_panel()
	use_town_activity(counter,"Serve June")
	var before: float = town.recycling_cash
	choose("Put it on a tab")
	check(town.recycling_cash==before+5.75 and goals.finished(goals.TOM_SHIFT),"The shift did not pay wages and the coffee tip")
	close_panel()
	town.day += 1
	activities.tick(2.0)
	use_town_activity(activities.customers[2].global_position,"Talk to June")
	check(town.technology.description.text.contains("paid Tom back"),"June forgot the coffee tab")
	close_panel()
	town.leave_business_room()

	town.discovered_bus_stops = town.STARTER_BUS_STOPS
	var platform: Vector3 = town.BUS_STOPS[3].shelter
	town.teleport_player(platform+Vector3(5,0,-2))
	town.follow_player(0.0)
	check(town.nearest_bus_stop()==-1,"The discovery test started too close to the bus stop")
	town.discover_visible_bus_stops()
	check(town.discovered_bus_stops&(1<<3) and not town.discovered_bus_stops&(1<<7),"The bus list missed a visible stop or added an offscreen one")
	town.teleport_player(town.BUS_STOPS[0].shelter)
	town.request_bus(3)
	town.bus_detour = true
	town.finish_bus_boarding()
	town.update_bus(200.0)
	check(activities.shelter_waiting and town.technology.panel.heading.text=="Old Overlook","The scenic bus did not offer the old shelter")
	choose("Stay on the bus")
	town.update_bus(200.0)
	check(town.alien.visible and town.alien.position==platform,"Continuing the detour skipped the selected destination")
	town.cancel_bus_trip()
	town.teleport_player(town.BUS_STOPS[0].shelter)
	town.request_bus(3)
	town.bus_detour = true
	town.finish_bus_boarding()
	town.update_bus(200.0)
	choose("Get off at Old Overlook")
	check(town.alien.visible and town.alien.position.distance_to(Activities.OLD_PLATFORM)<1.0,"Getting off did not bring the player to the old shelter")
	activities.tick(0.0)
	use_town_activity(activities.traveler.position,"Talk to Leena")
	close_panel()
	use_town_activity(Activities.RACK,"Browse old postcards")
	choose("Keep the postcard")
	check(activities.state.postcard,"The postcard was not saved")
	var completed: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(completed),"Activity rewards could not be saved")
	restore_game(completed)
	check(activities.state.postcard and activities.state.hunt_prizes==1 and activities.state.tab==1
		and goals.finished(goals.DOG_CASE),"Reloading lost a town reward or a quest decision")
	restore_game(original)

func check_neith_network():
	var fresh: Dictionary = town.capture_progress()
	var network = town.neith
	var hatch := Hall.DOOR
	town.day = 1
	town.teleport_player(town.NeithMarket.LEGACY_HATCH)
	network.tick(0.0)
	check(town.item_ground_is_clear(hatch) and not network.prompt.visible,"History Hall was blocked or the old hatch was active")
	for route: Array in network.site_positions:
		for stop: Vector3 in route:
			check(town.item_ground_is_clear(stop),"Lost & Found stop was blocked: %s" % [stop])

	enter_pod_radio()
	check(town.technology.description.text.contains("Venus pulled Neith in"),"Neith’s evacuation was missing from the pod")
	choose("Send convoy greeting")
	choose("Map History Hall")
	check(town.wall_map_open and town.camera_focus==hatch,"History Hall could not be pinned from the radio")
	town.close_wall_map()
	enter_pod_radio()
	choose("Borrowed compressor")
	choose("Accept assignment")
	choose("Show on map")
	town.close_wall_map()
	check(town.technology.goals.current_objective()==town.technology.goals.LOST_FOUND,
		"Mapping a Lost & Found assignment did not select it for tracking")
	leave_workstation()
	use_neith_stop()
	town._process(.016)
	check(story.casebook.waypoint_target==network.target(),"The compressor pickup did not route to the relay")
	var checkpoint: Dictionary = town.capture_progress()
	check(network.step==1 and town.valid_saved_progress(checkpoint),"The repair job did not save after collecting its part")
	restore_game(checkpoint)
	check(network.step==1 and network.shards==0,"The saved repair skipped a stop or paid early")
	use_neith_stop()
	enter_pod_radio()
	choose("Active • Borrowed compressor")
	choose("Collect 5 Pyrite Shards")
	check(network.job<0 and network.shards==5,"Finishing a repair did not pay once in Pyrite Shards")
	leave_workstation()

	enter_neith_market()
	var market = town.NeithMarket
	var local: Vector3 = market.ARRIVAL
	for tick in range(24):
		local = network.market.walk(local,Vector3(-.19,0,0))
	for tick in range(25):
		local = network.market.walk(local,Vector3(0,0,-.18))
	check(local.distance_to(market.STALLS[0])<.2,"The trader could not be reached from the lift")
	town.recycling_cash = 20.0
	open_neith_stall(0)
	for i in range(4): choose("Buy 1 shard for $2.00")
	check(network.shards==9 and town.cash_cents()==1200 and network.trade_left()==0,"The trader charged the wrong rate or missed the daily trade cap")
	network.exchange(false)
	check(network.shards==9 and town.cash_cents()==1200,"The trader let a fifth exchange through")
	close_panel()
	open_neith_stall(1)
	choose("Recall coil")
	choose("Buy and install")
	check(network.shards==1 and town.cash_cents()==900 and is_equal_approx(network.recall_seconds(),3.2),"The recall coil purchase did not apply both costs and its shorter charge")
	close_panel()
	town.day = 2
	open_neith_stall(0)
	choose("Sell 1 shard for $1.00")
	check(network.shards==0 and town.cash_cents()==1000 and network.trade_left()==3,"The trader failed to reopen next day")
	close_panel()
	leave_neith_market()

	play_neith_job(1,"The brass lens",5)
	town.day = 3
	play_neith_job(2,"A parcel for Iven",4,true)
	town.day = 4
	start_neith_job("An open door")
	use_neith_stop()
	var shelter: Vector3 = network.target()
	check(network.follower.visible and network.surface_action().is_empty(),"Venn’s rescue did not start at the meeting point")
	town.teleport_player(shelter)
	check(network.surface_action().is_empty(),"The rescue ended without bringing Venn to the shelter")
	for tick in range(16): network.tick(.25)
	check(network.follower.position.distance_to(shelter)<2.7,"Venn could not walk to the shelter")
	use_neith_stop()
	finish_neith_job("An open door",6)
	town.day = 5
	play_neith_job(4,"Objects that sing",4)
	town.day = 6
	start_neith_job("Unclaimed pod core")
	var before: int = network.shards
	use_neith_stop()
	check(network.job<0 and network.shards==before and town.area51.task_force.heat>=5,"The unsigned decoy paid out or failed to call the Men in Black")
	town.area51.clear_identity()

	enter_neith_market()
	open_neith_stall(1)
	choose("Holo veil")
	choose("Buy and install")
	choose("Back to outfitter")
	choose("Relay alcove")
	choose("Buy and install")
	check(network.shards==1 and town.escape_pod.alcove.visible,"Alien purchases did not spend shards or unlock the pod annex")
	close_panel()
	var wallet_save: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(wallet_save),"Bought alien gear could not be saved")
	restore_game(wallet_save)
	check(network.connected and network.shards==1 and network.gear==7 and town.escape_pod.alcove.visible,"Reloading lost the market invite, shards, or pod annex")
	town.technology.show_pda_home()
	town.technology.robot.firmware_button.pressed.emit()
	choose("Use holo veil")
	check(network.veil_day==town.day and town.disguise.calibration>30.0,"The purchased veil did not steady the disguise")
	town.escape_pod.enter()
	var pod: Vector3 = Pod.ORIGIN
	var local_alcove: Vector3 = town.escape_pod.walk_in_room(Vector3(0,0,Pod.ALCOVE_TERMINAL.z),Vector3(Pod.ALCOVE_TERMINAL.x,0,0))
	town.teleport_player(pod+local_alcove)
	town.escape_pod.update_room(0.0)
	town.escape_pod.station.pressed.emit()
	check(town.technology.description.text.contains("Ossa still weighs"),"The pod annex or its convoy archive was unreachable")
	leave_workstation()
	fresh.erase("neith_network")
	check(town.valid_saved_progress(fresh),"The new economy rejected a Build 213 save")
	restore_game(fresh)
	check(not network.connected and network.shards==0 and not town.escape_pod.alcove.visible,"Loading a legacy save kept another save’s alien equipment")

func check_firmware():
	var fresh: Dictionary = town.capture_progress()
	var ui = town.technology
	var network = town.neith
	town.recycling_cash = 20.0
	var baseline: float = 0.0
	ui.robot.remind("Radio test.")
	baseline = ui.robot.speech_time
	ui.robot.clear()
	network.shards = 3
	enter_neith_market()
	open_neith_stall(1)
	choose("Robot firmware")
	choose("v1.1 Signal Buffer")
	network.buy_firmware(network.SIGNAL_BUFFER)
	check(network.firmware==network.BASE_FIRMWARE and network.shards==3,"The shop sold firmware without enough shards")
	network.shards = 8
	network.show_firmware_version(network.SIGNAL_BUFFER)
	choose("Buy firmware")
	check(network.firmware==network.SIGNAL_BUFFER and network.shards==4,"Signal Buffer did not spend four shards")
	network.buy_firmware(network.SIGNAL_BUFFER)
	check(network.shards==4,"A second firmware purchase charged for the same version")
	ui.robot.remind("Radio test.")
	check(is_equal_approx(ui.robot.speech_time,baseline*1.5),"Signal Buffer did not extend messages")
	choose("Back to firmware")
	choose("v1.2 Trail Guide")
	check(ui.title.text.contains("4 Pyrite Shards"),"The Trail Guide price did not credit the installed firmware")
	choose("Buy firmware")
	check(network.firmware==network.TRAIL_GUIDE and network.shards==0 and town.cash_cents()==2000,"The upgrade charged the wrong currency or amount")
	close_panel()
	leave_neith_market()

	var profile: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(profile),"Purchased firmware could not be saved")
	restore_game(profile)
	check(network.firmware==network.TRAIL_GUIDE,"The installed firmware was lost on load")
	var target: Vector3 = town.alien.position+Vector3(35.0,0,0)
	story.casebook.set_waypoint(target,"Test beacon",-1)
	check(story.casebook.waypoint.visible,"Trail Guide did not extend the waypoint marker range")
	town.teleport_player(target-Vector3(15.0,0,0))
	story.casebook.refresh_waypoint()
	check(ui.robot.hint.text.contains("close to test beacon"),"Trail Guide did not announce the nearby waypoint")
	ui.show_firmware()
	choose("Replay last message")
	check(not ui.panel.visible and ui.robot.speech_card.visible and ui.robot.hint.text.contains("test beacon"),
		"Firmware did not replay the last robot message")
	var invalid := profile.duplicate(true)
	invalid.neith_network.firmware = -1
	check(not town.valid_saved_progress(invalid),"The save accepted an invalid firmware version")
	profile.neith_network.erase("firmware")
	restore_game(profile)
	check(network.firmware==network.BASE_FIRMWARE,"An older save did not get the factory firmware")
	restore_game(fresh)

func check_quest_tracking():
	var saved: Dictionary = town.capture_progress()
	var ui = town.technology
	var goals = ui.goals
	var robot = ui.robot
	var cases = story.casebook
	start_field_case(Part.REGULATOR)
	close_panel()
	var quarry_route: Vector3 = cases.waypoint_target
	check(quarry_route.is_finite() and goals.current_objective()==Part.REGULATOR,"The first quest did not get a waypoint")
	story.show_lead(Part.REGULATOR)
	choose("Other routes")
	choose("Map area")
	town.close_wall_map()
	check(cases.waypoint_target==quarry_route,"Viewing the quarry area erased the tracked route")
	start_field_case(Encounters.POSTAL)
	close_panel()
	check(goals.current_objective()==Part.REGULATOR and cases.waypoint_target==quarry_route,
		"Accepting a second quest replaced the tracked route")
	cases.clear_waypoint()
	start_field_case(Encounters.SURVEY)
	close_panel()
	check(goals.current_objective()==Part.REGULATOR,"A missing waypoint let a new quest replace the tracked quest")
	ui.field_button.pressed.emit()
	await process_frame
	await process_frame
	check(robot.waypoint_button.is_visible_in_tree() and robot.quests_button.is_visible_in_tree(),
		"The robot did not offer waypoint recovery and quest selection")
	check(robot.card.get_global_rect().size.x<=353.0,"The quest controls widened into the notifications")
	robot.waypoint_button.pressed.emit()
	check(cases.waypoint_target==quarry_route and not town.wall_map_open and not town.escape_pod.inside,
		"The player could not recover their waypoint in the field")
	robot.quests_button.pressed.emit()
	check(ui.panel.heading.text=="Quest routes","The robot did not offer active quests")
	var post: int = goals.case_objective(Encounters.POSTAL)
	var post_route: Vector3 = goals.objective_details(post).at
	choose(goals.quest_name(post))
	check(goals.current_objective()==post and cases.waypoint_target==post_route and not ui.panel.visible,
		"Choosing another quest through the robot did not update the route")
	var progress: Dictionary = town.capture_progress()
	restore_game(progress)
	check(goals.current_objective()==post and cases.waypoint_target==post_route,
		"Reloading did not restore the selected quest’s route")
	restore_game(saved)

func check_robot_layout():
	var ui = town.technology
	var robot = ui.robot
	var old_size := root.size
	town.recycle_notice_time = 0.0
	var old_position: Vector3 = town.alien.position
	town.teleport_player(town.alien_home)
	town.follow_player(0.0)
	var line := "Recall is charging. Keep walking to the service trail and watch for someone approaching from the road."
	for aspect in [Vector2i(960,540),Vector2i(1600,720)]:
		root.size = aspect
		robot.clear()
		robot.remind(line)
		robot.set_route("Use the reading room letterbox  ·  199 m E")
		await process_frame
		await process_frame
		await process_frame
		var bubble: Rect2 = robot.speech_card.get_global_rect()
		var route: Rect2 = robot.route_card.get_global_rect()
		var hud: Rect2 = town.town_hud.get_global_rect()
		var recall: Rect2 = town.recall_button.get_global_rect()
		var face: Rect2 = robot.toggle_button.get_global_rect()
		var head: Vector2 = town.view_camera.unproject_position(town.alien.position+Vector3.UP*1.55)
		var feet: Vector2 = town.view_camera.unproject_position(town.alien.position)
		check(robot.speech_card.is_visible_in_tree() and robot.hint.text==line and not robot.card.visible,
			"Live speech opened the quest panel or failed to show")
		check(bubble.size.x>=260.0 and bubble.size.y<180.0 and robot.hint.size.x>=240.0,
			"The speech panel collapsed into a column")
		check(recall.has_point(Vector2(bubble.get_center().x,recall.get_center().y))
			and bubble.position.y>=recall.end.y and bubble.position.y-recall.end.y<14.0,
			"Live speech did not sit below Return to Escape Pod")
		check(robot.route_card.visible and is_equal_approx(route.position.x,hud.position.x)
			and is_equal_approx(route.size.x,hud.size.x) and is_equal_approx(route.position.y,hud.end.y+robot.WAYPOINT_GAP),
			"The waypoint text did not align below the day and location panel")
		check(head.x<bubble.position.x-30.0 and feet.y>root.get_visible_rect().size.y*.54,
			"The follow camera did not leave room for the player")
		robot.toggle_button.pressed.emit()
		await process_frame
		await process_frame
		check(robot.card.visible and robot.firmware_button.text=="Firmware" and not ui.panel.visible,
			"Tapping the robot did not open its own quest controls")
		var quest: Rect2 = robot.card.get_global_rect()
		check(absf(quest.get_center().x-face.get_center().x)<1.0 and quest.end.x<bubble.position.x and route.end.x<quest.position.x
			and quest.position.y>=face.end.y and not quest.has_point(head),"The quest panel overlapped the player or live speech")
		robot.toggle_button.pressed.emit()
		robot.tick(30.0)
		check(not robot.speech_card.visible and not robot.card.visible,"Expired speech or the closed quest panel stayed open")
	robot.set_route("")
	town.teleport_player(old_position)
	town.follow_player(0.0)
	root.size = old_size

func enter_neith_market():
	town.door_delay = 0.0
	town.teleport_player(Hall.DOOR+Vector3(0,0,.4))
	town.check_business_door(.1,Vector3.FORWARD)
	if not check(town.active_business==town.HISTORY_HALL,"The public History Hall door did not open"): return
	town.teleport_player(Hall.ROOM+Hall.DISPLAYS[0]+Vector3(0,0,1.1))
	town.update_business_room(0.0)
	if check(town.object_buttons[0].visible,"History Hall has no readable exhibit"):
		town.object_buttons[0].pressed.emit()
		check(town.technology.description.text.contains("rang the bell"),"The ferry keeper’s plaque did not open")
		close_panel()
	town.teleport_player(Hall.ROOM+Hall.HATCH+Vector3(0,0,.6))
	town.update_business_room(0.0)
	if check(town.object_buttons[0].visible,"The rear hatch has no prompt"):
		town.object_buttons[0].pressed.emit()
	check(town.active_business==town.NEITH_MARKET,"The rear hatch did not lead to the market")

func leave_neith_market():
	town.teleport_player(town.NeithMarket.ROOM+town.NeithMarket.ARRIVAL)
	town.update_business_room(0.0)
	town.object_buttons[2].pressed.emit()
	check(town.active_business==town.HISTORY_HALL and town.alien.position.distance_to(Hall.ROOM+Hall.HATCH)<1.6,
		"The lift did not return the player to the History Hall hatch")
	town.leave_business_room()

func open_neith_stall(stall: int):
	town.teleport_player(town.NeithMarket.ROOM+town.NeithMarket.STALLS[stall])
	town.update_business_room(0.0)
	if check(town.object_buttons[0].visible,"Undermarket stall was unreachable"):
		town.object_buttons[0].pressed.emit()

func start_neith_job(label: String):
	enter_pod_radio()
	choose(label)
	choose("Accept assignment")
	leave_workstation()

func finish_neith_job(label: String, pay: int):
	enter_pod_radio()
	choose("Active • "+label)
	choose("Collect %d Pyrite Shards" % pay)
	leave_workstation()

func play_neith_job(index: int, label: String, pay: int, delivery: bool = false):
	var starting_shards: int = town.neith.shards
	start_neith_job(label)
	if not check(town.neith.job==index,"The wrong Lost & Found offer was accepted"): return
	for stage in range(town.neith.JOBS[index].steps.size()): use_neith_stop()
	if delivery:
		enter_neith_market()
		open_neith_stall(2)
		choose("Active • "+label)
		choose("Collect %d Pyrite Shards" % pay)
		close_panel()
		leave_neith_market()
	else:
		finish_neith_job(label,pay)
	check(town.neith.shards==starting_shards+pay,"Lost & Found gave the wrong payout for "+label)

func use_neith_stop():
	if not check(town.neith.job>=0 and not town.neith.finished(),"No Lost & Found stop was active"): return
	town.teleport_player(town.neith.target())
	town.neith.tick(0.0)
	if check(town.neith.prompt.visible,"Lost & Found stop was not interactable"):
		town.neith.prompt.pressed.emit()

func restore_game(saved: Dictionary):
	town.reset_for_load()
	town.restore_progress(saved)

func approach_main_mine():
	town.teleport_player(town.WestDistricts.MINE_DOOR+Vector3(0,0,.6))
	town.door_delay = 0.0
	town.check_business_door(.1,Vector3.FORWARD)

func start_field_case(index: int):
	var scenes := story.casebook.encounters
	if scenes.accepted(index): return
	var time: float = town.day_time
	var rain: bool = town.rain_today
	# Individual route tests enter after the corresponding event was witnessed.
	if Adventure.LEAD_EVENTS.has(index) and not story.lead_available(index):
		story.event_scenes.seen |= 1<<index
	if index in [Encounters.BELL,Encounters.PAINTER]: town.day_time = 111.0
	if index==Encounters.PICNIC: town.rain_today = true
	if index==Encounters.RUNNER:
		for i in range(100):
			town.teleport_player(scenes.endpoint(index)+Vector3(.53,0,0))
			story.tick(.15)
			if scenes.offered==index: break
	else:
		town.teleport_player(scenes.endpoint(index)+Vector3(.53,0,0))
		story.tick(3.0 if index==Encounters.FOG else .016)
	if check(scenes.offered==index and story.action.visible,"Case opening was unreachable: "+str(index)):
		story.action.pressed.emit()
		story.tick(.05)
		check(not scenes.accepted(index),"Viewing the opener started the quest before acceptance")
		choose("I’ll help" if Encounters.STARTS[index].kind in ["person","runner"] else "Follow this lead")
		check(scenes.accepted(index) and story.casebook.state(index).evidence==1,"The opening did not record the quest and its first clue")
	town.day_time = time
	town.rain_today = rain

func check_story_chapters():
	var fresh: Dictionary = town.capture_progress()
	var scenes := story.casebook.encounters
	var chapters := story.chapters
	var support = town.resident_life
	var env: Environment = town.day_environment.environment
	check(scenes.available(Encounters.MARA) and chapters.current()==Chapters.Chapter.ARRIVAL, "The first quarry lead or arrival chapter is missing")
	town.day = 90
	town.apply_day_advance()
	check(chapters.current()==Chapters.Chapter.ARRIVAL and not env.fog_enabled, "Time alone advanced the story")
	for part: int in Adventure.LEAD_EVENTS:
		check(not story.lead_available(part),"The calendar opened "+Adventure.PARTS[part])
	town.teleport_player(town.PlazaMarketStory.BOARD_FRONT)
	town._process(.016)
	town.town_activities.button.pressed.emit()
	check(town.technology.description.text.contains("Reach Becoming Human"),"The town board omitted the relay prerequisite")
	choose("More town events")
	check(town.technology.description.text.contains("Maple Lake"),"The town board omitted the later events")
	close_panel()
	town.first_day.progress = town.FirstDay.ALL_BOXES
	town.technology.show_quests()
	choose("Chapter")
	choose("Begin Becoming Human")
	check(chapters.current()==Chapters.Chapter.HUMAN and story.lead_available(Part.ANTENNA),"Settling in did not open the relay lead")
	close_panel()
	story.recovered |= story.bit(Part.ANTENNA)
	check(not chapters.can_start_graywater(),"The antenna alone opened Graywater without town support")
	support.earn_in(support.Reputation.PLAZA,2)
	town.apply_day_advance()
	check(chapters.can_start_graywater() and not story.lead_available(Part.RADIATOR),"The investigation did not stay optional after earning town support")
	town.teleport_player(town.area51.FOG_REPORT)
	town.area51.use_surface_access()
	choose("Come back later")
	check(chapters.current()==Chapters.Chapter.HUMAN and not env.fog_enabled,"Declining the log released the fog")
	town.area51.use_surface_access()
	choose("Start the Graywater investigation")
	check(town.world_cutscenes.active() and env.fog_enabled,"Investigating the log did not start the townwide fog cutscene")
	if town.world_cutscenes.active(): town.world_cutscenes.skip.pressed.emit()
	close_panel()
	var fogged: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(fogged),"A save during the fog failed validation")
	restore_game(fogged)
	town.teleport_player(Vector3.ZERO)
	town.day_time = 25.0
	town.update_story_fog()
	check(chapters.current()==Chapters.Chapter.MYSTERY and env.fog_enabled
		and story.lead_available(Part.RADIATOR) and not story.lead_available(Part.COMPUTER),
		"Restoring the fog did not restore its chapter, weather or ship leads")
	var sheltering := 0
	for citizen in support.residents:
		if support.choose_need(citizen,town.day,town.day_time,false)==support.Need.SHELTER: sheltering += 1
	check(sheltering>support.residents.size()/2,"Most residents did not take shelter during the fog")
	town.open_interior()
	town.update_story_fog()
	check(not env.fog_enabled,"The street fog leaked inside the tent")
	town.close_interior()
	town.at_home_mode = false
	var cases := story.casebook
	var graywater := cases.graywater_case
	for clue in range(Cases.CASES[graywater].evidence.size()):
		inspect(cases.station_index(graywater,clue))
		close_panel()
	inspect(cases.station_index(graywater,-1))
	choose("W-2, then Recirculate")
	check(chapters.fog_active(),"The wrong setting cleared the town fog")
	choose("W-2, then Drain")
	town.update_story_fog()
	check(not env.fog_enabled and chapters.fog_cleared(),"Turning off the pump did not clear the whole town")
	close_panel()
	check(not town.bog_town.porch_open(),"Hollis appeared before morning")
	town.apply_day_advance()
	town.teleport_player(town.bog_town.PORCH)
	town.area51.use_surface_access()
	check(chapters.current()==Chapters.Chapter.CONSPIRACY and not story.lead_available(Part.COMPUTER),
		"Hollis’s testimony did not open the investigation into Area 51")
	close_panel()
	var unsettled := 0
	for citizen in support.residents:
		if support.graywater_unsettled(citizen,town.day,54.0): unsettled += 1
	check(unsettled>0 and unsettled<support.residents.size(),"Residents did not respond differently to the aftermath")
	chapters.copy_file()
	check(not chapters.file_copied(),"The experiment file was available away from the case console")
	town.enter_business_room(town.AREA_51)
	town.teleport_player(town.business_rooms[town.AREA_51].position+town.area51.CONSOLE)
	town.area51.room_action(0)
	choose("Copy experiment file")
	check(chapters.file_copied() and story.lead_available(Part.COMPUTER) and not story.lead_available(Part.STABILIZER),
		"The archive did not open after copying the Area 51 evidence")
	close_panel()
	town.leave_business_room()
	story.recovered = Adventure.PART_MASK
	story.installed = Adventure.PART_MASK
	check(chapters.current()==Chapters.Chapter.DECISION,"Repairing the ship did not open the final chapter")
	enter_workstation()
	choose("Choose an ending")
	choose("Expose the conspiracy")
	choose("Back")
	check(story.ending==Adventure.Ending.NONE,"Previewing the broadcast committed the decision")
	choose("Expose the conspiracy")
	choose("Choose this ending")
	choose("Continue in town")
	leave_workstation()
	var finished: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(finished),"The expose ending failed save validation")
	restore_game(finished)
	check(story.ending==Adventure.Ending.EXPOSE and chapters.file_copied() and not env.fog_enabled,
		"The finale or clear weather did not survive reloading")
	var shared = town.lan_coop.Progress
	var chapter_quests: Dictionary = shared.capture(town)
	var old: Dictionary = fresh.duplicate(true)
	old.adventure.erase("chapter_flags")
	old.pda_goals.discovered = 1<<Part.COMPUTER
	old.adventure.recovered = 1<<Part.ANTENNA
	old.adventure.installed = 1<<Part.ANTENNA
	old.adventure.clues = 1<<Site.BOG_FIRST_TAG
	check(town.valid_saved_progress(old),"Earlier saves with part progress became invalid")
	restore_game(old)
	check(story.lead_available(Part.COMPUTER) and story.lead_available(Part.RADIATOR)
		and story.installed==1<<Part.ANTENNA,"An existing lead, clue, or installation was lost")
	restore_game(fresh)
	check(shared.valid(town,chapter_quests,finished.day),"The new chapter flags failed co-op validation")
	shared.apply(town,chapter_quests)
	check(chapters.file_copied() and chapters.fog_cleared() and story.ending==Adventure.Ending.EXPOSE,"Co-op did not restore shared chapter milestones")
	restore_game(fresh)

func open_event_for_test(part: int):
	var chapters := story.chapters
	chapters.flags = Chapters.SETTLED
	match part:
		Part.RADIATOR:
			chapters.flags |= Chapters.FOG_RELEASED
			town.area51.fog_known = true
		Part.COMPUTER, Part.STABILIZER, Part.COUPLER:
			var cases := story.casebook
			cases.write_state(cases.graywater_case,{"evidence":3,"step":1,"choice":-1})
			chapters.flags |= Chapters.FILE_COPIED
			if part in [Part.STABILIZER,Part.COUPLER]: story.recovered |= story.bit(Part.COMPUTER)
			if part==Part.COUPLER: story.recovered |= story.bit(Part.STABILIZER)

func check_event_cutscenes():
	var fresh: Dictionary = town.capture_progress()
	var events := story.event_scenes
	var camera := town.view_camera as Camera3D
	var scene: WorldScenes = town.world_cutscenes
	for part: int in Adventure.LEAD_EVENTS:
		var event: Dictionary = Adventure.LEAD_EVENTS[part]
		town.teleport_player(events.event_position(part,false))
		town._process(.016)
		check(not scene.active(),"A town event cutscene played before it opened")
		open_event_for_test(part)
		for previous: int in Adventure.LEAD_EVENTS:
			if previous==part: break
			events.seen |= story.bit(previous)
		town._process(.016)
		if not check(scene.active() and scene.kind==WorldScenes.Scene.EVENT and scene.caption.text==event.name,
			"Approaching an open event did not play its cutscene: "+event.name):
			restore_game(fresh)
			continue
		var prior: Transform3D = scene.camera_start
		var position: Vector3 = town.alien.position
		var item_start := events.item.position
		town._process(1.4)
		check(not camera.transform.is_equal_approx(prior) and events.item.position.distance_to(item_start)>.2,
			"The event did not animate its prop and stage a camera shot")
		if part==Part.ANTENNA:
			town._process(4.2)
		else:
			scene.skip.pressed.emit()
		check(not scene.active() and events.stage_root==null and camera.transform.is_equal_approx(prior)
			and town.alien.position==position,"The event did not restore gameplay after finishing")
		var watched: Dictionary = town.capture_progress()
		check(town.valid_saved_progress(watched),"A watched event failed save validation")
		restore_game(watched)
		check(events.seen&story.bit(part) and not events.try_play(false),"Reloading allowed a watched event to replay")
		check(story.casebook.state(part).evidence==0 if part<Cases.SHIP_CASES else not story.has_ship_clue(part),
			"Watching an event started a quest without inspecting the lead")
		restore_game(fresh)
	open_event_for_test(Part.ANTENNA)
	town.open_interior()
	town.rest_at_home()
	for i in range(60):
		town._process(.1)
		if scene.active(): break
	check(scene.active() and not town.sleeping_transition and not town.sleep_overlay.visible
		and scene.caption.text.begins_with("Town bulletin"),"Sleeping past the relay test did not play the fallback cutaway")
	if scene.active(): scene.skip.pressed.emit()
	check(events.seen&story.bit(Part.ANTENNA) and town.inside_mode,"The sleep cutaway moved the player or lost the watched event")
	restore_game(fresh)

func check_encounter_availability():
	var fresh: Dictionary = town.capture_progress()
	var scenes := story.casebook.encounters
	var dry_cases := [Encounters.BELL,Encounters.PICNIC,Encounters.PAINTER,Encounters.LANTERN]
	town.day_time = 32.0
	town.rain_today = false
	for index: int in dry_cases:
		town.teleport_player(scenes.endpoint(index)+Vector3(.53,0,0))
		story.tick(.02)
		check(scenes.offered!=index and not scenes.accepted(index),"A conditional encounter appeared early: "+str(index))
	var case_index := Encounters.FOG
	story.event_scenes.seen |= story.bit(Part.RADIATOR)
	town.teleport_player(scenes.endpoint(case_index)+Vector3(.53,0,0))
	story.tick(.2)
	check(scenes.offered!=case_index and not scenes.accepted(case_index),"The ferry lamp appeared before entering the mist")
	start_field_case(case_index)
	close_panel()
	restore_game(fresh)
	start_field_case(Encounters.POSTAL)
	close_panel()
	restore_game(fresh)
	start_field_case(Encounters.SURVEY)
	close_panel()
	restore_game(fresh)

func finish_field_case(case_index: int):
	var entry: Dictionary = Cases.CASES[case_index]
	start_field_case(case_index)
	close_panel()
	for clue in range(entry.evidence.size()-1,0,-1):
		inspect(story.casebook.station_index(case_index,clue))
		close_panel()
	inspect(story.casebook.station_index(case_index,-1))
	for task in entry.tasks:
		var correct: int = task.get("answer",1)
		choose(task.choices[correct])
	check(story.casebook.done(case_index),"The case could not be solved: "+entry.title)
	close_panel()

func check_field_cases():
	var fresh: Dictionary = town.capture_progress()
	var legacy := fresh.duplicate(true)
	legacy.adventure.erase("cases")
	legacy.adventure.recovered = story.bit(Part.ANTENNA)
	check(town.valid_saved_progress(legacy),"Build 206 save lost compatibility")
	restore_game(legacy)
	check(story.recovered==story.bit(Part.ANTENNA) and not story.casebook.done(Part.ANTENNA),"Previously recovered part was relocked")
	restore_game(fresh)
	story.event_scenes.seen |= story.bit(Part.ANTENNA)
	inspect(Site.CLIFF_RELAY)
	check(town.technology.panel.heading.text=="Recovery interlock","The easy relay skipped the new field investigation")
	check(town.technology.description.text.contains("running near the cliffs"),"The interlock did not hint at the in-world encounter")
	check(not town.technology.goals.known(Part.ANTENNA),"Touching a control panel started the quest")
	close_panel()
	start_field_case(Part.ANTENNA)
	choose("Quest details")
	check(town.technology.title.text=="Next step" and town.technology.description.text.contains("wind ribbon log"),
		"The cliffside encounter did not lead to the next clue")
	choose("Show next step on map")
	check(town.wall_map_open and town.camera_focus==story.sites[story.casebook.station_index(Part.ANTENNA,1)].global_position,
		"The new investigation map target was incorrect")
	town.close_wall_map()
	var quarry: Dictionary = Cases.CASES[Part.REGULATOR]
	var chart := story.casebook.station_index(Part.REGULATOR,1)
	var foundry: Vector3 = story.sites[chart].global_position
	var verge := Vector3(foundry.x,0,103.9+town.WorldExpansion.SOUTHSIDE_SHIFT.z)
	var approached: Vector3 = town.solid_walk(verge,foundry-verge)
	check(approached.distance_to(foundry)<.2,"Foundry chart is blocked from the Warehouse Road verge")
	start_field_case(Part.REGULATOR)
	choose("Quest details")
	check(town.technology.description.text.contains("Warehouse Road"),"The next clue has no street directions")
	choose("Show next step on map")
	check(town.wall_map_open and town.camera_focus==foundry and story.casebook.waypoint.visible,
		"The PDA did not visibly pin the pressure test chart on the town map")
	town.close_wall_map()
	town.teleport_player(verge)
	story.casebook.refresh_waypoint()
	check(town.technology.robot.route_text.visible and town.technology.robot.route.contains("Pressure test chart"),
		"The chart waypoint disappeared on closing the map")
	town.teleport_player(approached)
	story.tick()
	check(story.closest_site()==chart and story.action.visible,"The chart was not interactable after walking in")
	story.action.pressed.emit()
	check(story.casebook.waypoint_site==story.casebook.next_station(Part.REGULATOR) and town.technology.description.text.contains("two bars"),
		"Inspecting the foundry chart did not record the clue and advance the robot’s route")
	close_panel()
	inspect(story.casebook.station_index(Part.REGULATOR,-1))
	story.casebook.answer(Part.REGULATOR,0,1)
	check(not story.casebook.done(Part.REGULATOR),"The clamp console accepted a guessed solution before the field work")
	close_panel()
	for clue in [2,1]:
		inspect(story.casebook.station_index(Part.REGULATOR,clue))
		close_panel()
	inspect(story.casebook.station_index(Part.REGULATOR,-1))
	choose(quarry.tasks[0].choices[1])
	var partial: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(partial),"Partial field calibration could not be saved")
	restore_game(partial)
	inspect(story.casebook.station_index(Part.REGULATOR,-1))
	check(town.technology.title.text=="Calibration 2/2","The field calibration did not resume on load")
	choose(quarry.tasks[1].choices[1])
	check(story.casebook.state(Part.REGULATOR).step==0,"An incorrect calibration released the lock")
	choose(quarry.tasks[0].choices[1])
	choose(quarry.tasks[1].choices[0])
	check(story.casebook.done(Part.REGULATOR),"The clamp case failed after correcting the calibration")
	close_panel()
	var cash: int = town.cash_cents()
	story.show_side_stories()
	choose("Town quests")
	choose("More town quests")
	check(town.technology.actions.find_children("*","Button",true,false).size()==2,"The quest browser showed unstarted town quests")
	story.ferry_ending = 1
	close_panel()
	start_field_case(Encounters.LANTERN)
	story.casebook.show_town(1)
	choose("The Lantern Keeper")
	check(town.technology.panel.heading.text=="The Lantern Keeper","The second quest page could not be opened")
	close_panel()
	var bypass := story.casebook.station_index(story.casebook.graywater_case,0)
	town.teleport_player(story.sites[bypass].global_position)
	story.tick()
	check(not story.action.visible and not story.labels[bypass].visible,"Graywater was visible before its discovery")
	for c in range(Cases.SHIP_CASES,story.casebook.graywater_case): finish_field_case(c)
	check(story.casebook.keepsakes().size()==6 and town.cash_cents()==cash and story.recovered==0,
		"Town quests changed the ship progression or paid cash instead of keepsakes")
	var finished: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(finished),"Field case completions failed save validation")
	restore_game(finished)
	check(story.casebook.keepsakes().size()==6 and story.casebook.state(6).choice==1 and story.casebook.state(7).choice==1,
		"Loading lost the town keepsakes or their endings")
	restore_game(fresh)

func check_quarry_routes():
	var fresh: Dictionary = town.capture_progress()
	check_night_service_route()
	restore_game(fresh)
	check_day_maintenance_route()
	restore_game(fresh)
	check_quarry_decoy()
	restore_game(fresh)

func check_night_service_route():
	finish_field_case(Part.REGULATOR)
	var quarry := story.quarry
	inspect(Site.MINE_HATCH)
	check(town.technology.title.text=="Opens at 9 PM","The daytime service hatch showed the wrong hours")
	check(town.technology.actions.get_child_count()==1,"The night route opened during the day")
	close_panel()
	inspect(Site.MINE_SCHEDULE)
	choose("Wait here until 9 PM")
	check(quarry.after_hours() and quarry.mine_gate.visible,"The wait did not close the main portal")
	close_panel()
	approach_main_mine()
	check(town.active_business<0,"The main mine entrance did not close at night")
	var portal: Vector3 = town.WestDistricts.MINE_DOOR
	check(not town.can_step_on_land(portal+Vector3(0,0,-.14),portal+Vector3(0,0,-.40)),"The closed gate did not block walking")
	var landing := quarry.hatch_exit()
	var start := Vector3(-44,0,105.6)
	var arrival: Vector3 = town.solid_walk(start,landing-start)
	check(arrival.distance_to(landing)<.4,"The east spur is blocked on foot")
	inspect(Site.MINE_HATCH)
	choose("Climb down the service ladder")
	check(town.active_business==town.QUARRY_MINE and not quarry.mara.visible,"The night route did not reach the quiet mine")
	check(town.capture_progress().position.is_equal_approx(landing),"Saving in the service route used the wrong exit")
	story.tick()
	check(story.closest_site()==Site.MINE_BYPASS,"The service ladder did not land at the bypass")
	story.action.pressed.emit()
	choose("Bypass feed")
	check(not story.regulator_ready(),"The feed opened before the vent")
	choose("Vent pressure")
	choose("Bypass feed")
	close_panel()
	inspect(Site.MINE_CORE)
	recover_with_scene("Slide out fuel regulator")
	close_panel()
	check((story.recovered&story.bit(Part.REGULATOR))!=0 and story.installed==0 and story.attention==0 and not story.saw(Site.MINE_FEED) and not story.saw(Site.MINE_COOLANT),
		"The service route used the maintenance valves or raised suspicion")
	inspect(Site.MINE_BYPASS)
	choose("Climb out the service ladder")
	check(town.active_business<0 and town.alien.position.is_equal_approx(landing),"The service ladder did not return to the east rim")

func check_day_maintenance_route():
	finish_field_case(Part.REGULATOR)
	var quarry := story.quarry
	check(quarry.mara.get_meta("gobkit_model","")==quarry.outside_mara.get_meta("gobkit_model",""),"Mara changed outfits between the mine and its entrance")
	approach_main_mine()
	check(town.active_business==town.QUARRY_MINE,"The daytime main entrance was blocked")
	inspect(Site.MINE_BYPASS)
	check(town.technology.actions.get_child_count()==1,"The bypass worked before closing")
	close_panel()
	quarry.mara.position = Vector3(-5.0,0,-6.1)
	quarry.mara.rotation.y = 0.0
	inspect(Site.MINE_FEED)
	choose("Shut off feed")
	close_panel()
	check(quarry.report==Quarry.Report.CLEAR,"Mara saw tools behind her")
	inspect(Site.MINE_COOLANT)
	choose("Open vent")
	close_panel()
	quarry.mara.position = Vector3(2.5,0,-14.8)
	quarry.mara.rotation.y = -PI/2.0
	inspect(Site.MINE_CORE)
	recover_with_scene("Slide out fuel regulator")
	check(quarry.report==Quarry.Report.SEARCHING and story.attention==1,"The visible regulator recovery did not start Mara’s search")
	check(town.technology.description.text.contains("repair console") and not town.technology.description.text.contains("lockbox"),
		"The regulator recovery still directed players to the retired lockbox")
	quarry.tick(Quarry.SEARCH_SECONDS+1.0)
	check(quarry.report==Quarry.Report.SEARCHING,"The witness timer ran while the dialogue was open")
	close_panel()
	var searching: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(searching),"The active search could not be saved")
	restore_game(searching)
	check(quarry.report==Quarry.Report.SEARCHING and quarry.last_station==Site.MINE_CORE,"Loading lost the witness or last seen station")
	quarry.tick(Quarry.SEARCH_SECONDS+1.0)
	quarry.tick(0.0)
	check(quarry.report==Quarry.Report.FILED and story.attention==2 and quarry.outside_mara.visible,"Mara failed to report the sighting or watch the entrance")
	enter_workstation()
	choose("Fuel regulator · Ready")
	choose("Install fuel regulator")
	check(story.installed==story.bit(Part.REGULATOR) and quarry.report==Quarry.Report.STOWED and story.attention==0,
		"The repair console failed to fit and shield the regulator")
	leave_workstation()
	var stowed := searching.duplicate(true)
	stowed.adventure.quarry.report = Quarry.Report.STOWED
	stowed.adventure.quarry.search_left = 0.0
	stowed.adventure.quarry.attention = 0
	stowed.adventure.quarry.stowed = true
	check(town.valid_saved_progress(stowed),"Legacy regulator storage could not be loaded")
	restore_game(stowed)
	enter_workstation()
	choose("Fuel regulator · Ready")
	choose("Install fuel regulator")
	check(story.installed==story.bit(Part.REGULATOR),"The regulator from a retired lockbox could not be installed")
	leave_workstation()

func check_quarry_decoy():
	var quarry := story.quarry
	approach_main_mine()
	quarry.mara.position = Vector3(-4.05,0,-6.3)
	quarry.mara.rotation.y = PI
	inspect(Site.MINE_FEED)
	choose("Shut off feed")
	close_panel()
	check(quarry.report==Quarry.Report.SEARCHING,"The foreperson did not see the day controls used")
	inspect(Site.MINE_BYPASS)
	choose("Send decoy signal")
	check(quarry.report==Quarry.Report.DIVERTED and story.attention==0,"The signal failed to divert Mara or remove the incident’s attention")
	close_panel()
	for i in range(180): quarry.tick(.1)
	check(quarry.mara.position.distance_to(town.QuarryMine.SERVICE_SPAWN)<1.4,"Mara did not reach the shaft after the decoy")

func check_ruins_routes():
	var fresh: Dictionary = town.capture_progress()
	var legacy := fresh.duplicate(true)
	legacy.adventure.erase("ruins")
	check(town.valid_saved_progress(legacy),"Build 204 saves require nonexistent ruins history")
	finish_field_case(Part.COMPUTER)
	inspect(Site.RUINS_VAULT)
	check(town.technology.actions.get_child_count()==1,"The surface lock opened without the two clues")
	close_panel()
	inspect(Site.RUINS_CISTERN)
	check(town.technology.actions.get_child(0).text=="Wait here until 9 PM","The footprint scanner worked before nightfall")
	choose("Wait here until 9 PM")
	check(town.day_time==Ruins.DUSK,"The wait didn't advance to the scanner window")
	choose("Scan for footprints")
	story.tick()
	check(story.ruins.tracks[0].visible and not story.site_context(Site.RUINS_HATCH),"The scanner did not reveal a trail before the hatch")
	for i in range(story.ruins.tracks.size()):
		var marker: Node3D = story.ruins.tracks[i]
		check(not town.world_blocked(marker.position,Vector3.INF),"A footprint is inside an obstacle")
		town.teleport_player(marker.position)
		story.tick()
		if i==1:
			var partial: Dictionary = town.capture_progress()
			check(town.valid_saved_progress(partial),"The active footprint trail could not be saved")
			restore_game(partial)
			check(story.ruins.scan_step==2,"Loading lost the footprint trail")
	inspect(Site.RUINS_HATCH)
	choose("Climb down into the vault")
	check(town.active_business==town.RUINS_VAULT and story.ruins.via_hatch,"The cistern trail did not reach the vault ladder")
	check(story.ruins.routes==Ruins.NIGHT_PATH and not story.saw(Site.RUINS_PUMP),"The night route depended on the daylight carvings")
	var exit_from_hatch := story.vault_surface_exit()
	check(town.capture_progress().position==exit_from_hatch,"Saving in the vault did not use the correct surface exit")
	inspect(Site.RUINS_COMPUTER)
	recover_with_scene("Recover computer and play recording",true)
	check(town.technology.title.text.contains("two days before impact") and story.ruins.playback.playing,"The recovered computer did not play its dated voice recording")
	close_panel()
	story.tick()
	check(not story.ruins.playback.playing,"The transmission continued after closing its panel")
	town.object_action(2)
	check(town.active_business<0 and town.alien.position==exit_from_hatch,"The night route did not return to the cistern hatch")
	town.day_time = 40.0
	inspect(Site.RUINS_PUMP)
	close_panel()
	inspect(Site.RUINS_GARDEN)
	close_panel()
	inspect(Site.RUINS_VAULT)
	choose("Star, then wave")
	check(town.active_business<0,"The wrong dials opened the vault")
	choose("Wave, then star")
	check(town.active_business==town.RUINS_VAULT and story.ruins.routes==(Ruins.DAY_PATH|Ruins.NIGHT_PATH),"The surface route could not be visited after recovering the part")
	inspect(Site.RUINS_COMPUTER)
	check(town.technology.panel.heading.text=="Flight computer recording","The second visit lost the recovered recording")
	close_panel()
	var both: Dictionary = town.capture_progress()
	restore_game(both)
	story.show_lead(Part.COMPUTER)
	choose("Other routes")
	choose("Flight computer recording")
	check(town.technology.title.text.contains("two days before impact") and story.ruins.routes==3,"Reloading lost the recording or a Ruins route")
	close_panel()
	restore_game(fresh)

func check_pda():
	var before_pin: Dictionary = town.capture_progress()
	var ui = town.technology
	var chart = ui.chart
	var robot = ui.robot
	var goals = ui.goals
	var cases = story.casebook
	open_pod_chart()
	check(chart.active and chart.entry_buttons.is_empty() and chart.quest_entries().is_empty(),"A fresh chart gave away undiscovered quests")
	chart.clue_button.pressed.emit()
	check(chart.entry_buttons.is_empty(),"The chart gave away an unread clue")
	town.close_wall_map()
	town.escape_pod.close()

	var chart_station: int = cases.station_index(Part.REGULATOR,0)
	var target: Vector3 = story.sites[chart_station].global_position
	start_field_case(Part.REGULATOR)
	close_panel()
	var next: int = cases.next_station(Part.REGULATOR)
	var next_target: Vector3 = story.sites[next].global_position
	open_pod_chart()
	var entries: Array[Dictionary] = chart.quest_entries()
	if check(entries.size()==1 and entries[0].id==Part.REGULATOR and entries[0].at==next_target,"The chart did not reveal just the quest you started"):
		var pin: Button = chart.entry_buttons[0]
		var start := pin.position
		town.pan_camera(Vector2(16,8))
		chart.update_projection()
		check(pin.visible and start.distance_to(pin.position)>1.0,"The quest pin did not move with the table map")
		pin.pressed.emit()
		chart.track_button.pressed.emit()
		check(not chart.active and cases.waypoint_target==next_target,"Following from the table did not set the next route")
	else:
		town.close_wall_map()
	open_pod_chart()
	chart.clue_button.pressed.emit()
	var clues: Array[Dictionary] = chart.clue_entries()
	if check(clues.size()==1 and clues[0].at==target,"The table did not store just the clue you read"):
		chart.entry_buttons[0].pressed.emit()
		check(chart.detail.text.contains("LOWER RETURN"),"The recorded chart clue lost its text")
	town.close_wall_map()
	town.escape_pod.close()

	town.open_interior()
	town.open_wall_map()
	cases.refresh_waypoint()
	check(town.wall_map_open and not chart.active and not cases.waypoint.visible,"The upstairs map showed the downstairs quest pins")
	town.close_wall_map()
	town.close_interior()
	ui.show_firmware()
	check(ui.panel.heading.text=="Firmware" and ui.firmware_icon.visible
		and ui.firmware_resources.text.contains("Cash") and ui.firmware_resources.text.contains("Trash"),
		"Firmware did not show the robot and the stats from the corner HUD")
	for label in town.town_hud.find_children("*","Label",true,false):
		check(not label.text.contains("Cash") and not label.text.contains("Trash"),"The corner HUD retained resource counters")
	choose("Pack")
	check(ui.panel.heading.text=="Pack" and ui.description.text.contains("Bait") and not ui.firmware_resources.visible,
		"The supplies display and Firmware stats were not separate")
	close_panel()
	var remembered: Dictionary = town.capture_progress()
	remembered.pda_goals.savings = 1
	check(town.valid_saved_progress(remembered),"A save with an old savings goal was rejected")
	restore_game(remembered)
	check(not goals.snapshot().has("savings") and chart.quest_entries().size()==1 and chart.clue_entries().size()==1,
		"Reloading lost a discovered quest or retained retired savings")
	town.teleport_player(town.alien_home+Vector3(5,0,0))
	ui.field_button.pressed.emit()
	check(robot.card.visible and not ui.panel.visible and town.stick_base.visible
		and robot.objective.text.contains("pressure test chart"),"The robot did not show one hint with movement still enabled")
	robot.waypoint_button.pressed.emit()
	check(robot.map_button.visible,"The robot did not offer the map once the waypoint was restored")
	robot.map_button.pressed.emit()
	check(town.wall_map_open and not chart.active and town.camera_focus==next_target,"The robot did not open one route directly")
	town.close_wall_map()
	restore_game(before_pin)

func open_pod_chart():
	town.escape_pod.enter()
	var camera_at: Vector3 = town.view_camera.position
	var zoom: float = town.view_camera.size
	var from := Vector3(0,0,.18)
	var across: Vector3 = town.escape_pod.walk_in_room(from,Vector3(-3.70,0,0))
	check(across.distance_to(Vector3(-3.70,0,.18))<.10,"The old wall still blocked the middle of the deck")
	var end: Vector3 = town.escape_pod.walk_in_room(Vector3(0,0,1.61),Vector3(Pod.CHART_TABLE.x,0,0))
	town.teleport_player(Pod.ORIGIN+end)
	town.escape_pod.update_room(0.0)
	check(town.view_camera.position.is_equal_approx(camera_at) and is_equal_approx(zoom,town.view_camera.size),
		"The pod camera moved when crossing the deck")
	check(town.escape_pod.station.visible and town.escape_pod.station.text=="Open quest table","The round table was not reachable")
	town.escape_pod.station.pressed.emit()

func check_optional_stories():
	var cash: int = town.cash_cents()
	var goals = town.technology.goals
	inspect(Site.RANGER_STATION)
	choose("I’ll help")
	close_panel()
	town._process(.016)
	check(goals.current_objective()==goals.RANGER and story.casebook.waypoint_target==story.sites[Site.RANGER_POST].global_position,
		"Accepting the ranger’s quest did not route to the trail marker")
	inspect(Site.RANGER_POST)
	close_panel()
	town._process(.016)
	check(story.casebook.waypoint_target==story.sites[Site.RANGER_RELAY].global_position,
		"Reading the trail marker did not update the ranger’s waypoint")
	inspect(Site.RANGER_RELAY)
	choose("Orange wire")
	check(not story.ranger_done,"A wrong repair completed the side story")
	choose("Red wire")
	close_panel()
	town._process(.016)
	check(not story.casebook.waypoint_target.is_finite(),"Completing the ranger’s quest left a stale waypoint")
	check(story.ranger_done and story.recovered==0,"The forest story changed ship progression")
	inspect(Site.GRAVE_RECORDER)
	check(town.technology.actions.get_child(0).disabled,"The recorder accepted a decision before clues were found")
	close_panel()
	inspect(Site.GRAVE_LEDGER)
	choose("I’ll help")
	close_panel()
	inspect(Site.GRAVE_STONE)
	close_panel()
	inspect(Site.GRAVE_RECORDER)
	choose("Keep the recording private")
	close_panel()
	check(story.ferry_ending==2 and town.town_economy.outfits&story.bit(Adventure.FERRY_OUTFIT)!=0,"The alternate ending did not award its outfit")
	check(town.cash_cents()==cash and story.recovered==0,"Side stories changed cash or supplied ship parts")

func check_signals_routes():
	var fresh: Dictionary = town.capture_progress()
	var legacy := fresh.duplicate(true)
	legacy.adventure.erase("signals")
	check(town.valid_saved_progress(legacy),"Build 205 saves required nonexistent signal progress")
	finish_field_case(Part.RADIATOR)
	inspect(Site.BOG_LANDING)
	choose("Listen for the knocks")
	story.tick(.1)
	check(story.signals.listening() and not story.site_context(Site.BOG_MAINTENANCE),"Listening skipped straight to the dock")
	check(story.signals.hear_knock.playing and story.signals.rings[0].visible,"The first knock lacked audio or its visible pulse")
	for i in range(Signals.KNOCKS.size()):
		var target: Vector3 = Signals.KNOCKS[i]
		if i==4: walk_to(Vector3(target.x,0,-153.55))
		if i==5: walk_to(Vector3(Signals.KNOCKS[4].x,0,target.z))
		walk_to(target)
		story.tick(.2)
		if i==2:
			var on_boards: Dictionary = town.capture_progress()
			check(town.valid_saved_progress(on_boards),"The active knock trail could not be saved")
			restore_game(on_boards)
			check(story.signals.knock_step==3,"Loading lost the active knock trail")
	check(story.signals.dock_found(),"The walkable knock route did not uncover the maintenance dock")
	inspect(Site.BOG_MAINTENANCE)
	recover_with_scene("Open the service compartment")
	check(story.recovered==story.bit(Part.RADIATOR) and not story.saw(Site.BOG_FIRST_TAG),"The maintenance route depended on cargo tags")
	check(town.technology.description.text.contains("before your crash"),"Radiator recovery omitted the repair stamp")
	close_panel()
	restore_game(fresh)
	finish_field_case(Part.ANTENNA)
	inspect(Site.CLIFF_WINCH)
	check(town.technology.actions.get_child_count()==1,"The sheltered winch worked without matching readings")
	close_panel()
	inspect(Site.CLIFF_VALLEY)
	choose("Sample with handheld receiver")
	check(story.signals.radio.playing,"The receiver didn't play the sampled carrier")
	close_panel()
	inspect(Site.CLIFF_SURVEY)
	choose("Sample with handheld receiver")
	close_panel()
	inspect(Site.CLIFF_WINCH)
	recover_with_scene("Tune relay and reel in antenna")
	check(story.both_cliff_readings() and story.recovered==story.bit(Part.ANTENNA),"The two-overlook route could not recover the antenna from the winch")
	close_panel()
	restore_game(fresh)

func walk_to(target: Vector3):
	var from: Vector3 = town.alien.position
	var segment := Vector3(target.x-from.x,0,target.z-from.z)
	var reached: Vector3 = town.solid_walk(from,segment)
	check(Vector2(reached.x-target.x,reached.z-target.z).length()<.5,"Knock route was blocked before %s" % [target])
	reached.y = town.ground_height(reached)
	town.teleport_player(reached)

func check_ship_in_any_order():
	for part in [Part.ANTENNA,Part.RADIATOR,Part.REGULATOR,Part.COMPUTER]: finish_field_case(part)
	# Take the exposed relay first and complete the other leads out of display order.
	var bystander: Node3D = town.local_residents[0]
	var original: Vector3 = bystander.position
	var target := story.sites[Site.CLIFF_RELAY].global_position
	bystander.position = target+Vector3(0,0,2.25)
	bystander.show()
	inspect(Site.CLIFF_RELAY)
	check(town.technology.description.text.contains("nearby"),"A witness was not shown before recovery")
	choose("Test high band")
	check(story.recovered==0,"The wrong band recovered an antenna")
	check(town.technology.description.text.contains("● ● ●"),"The direct relay did not show the audible pulse count")
	choose("Choose a different band")
	choose("Test middle band")
	recover_with_scene("Lock signal and detach antenna")
	check(story.recovered==story.bit(Part.ANTENNA) and story.attention==1,"A first lead or witness did not register")
	close_panel()
	bystander.position = original

	inspect(Site.BOG_PILINGS)
	check(town.technology.actions.get_child_count()==1,"An unread cargo rack released the radiator")
	close_panel()
	inspect(Site.BOG_SECOND_TAG)
	close_panel()
	inspect(Site.BOG_FIRST_TAG)
	close_panel()
	inspect(Site.BOG_PILINGS)
	recover_with_scene("Lift the false front")
	close_panel()
	check(story.recovered&story.bit(Part.RADIATOR)!=0,"The bog recovery depended on another part")
	town.collected_litter[3] = 3
	enter_workstation()
	choose("Radiator · Ready")
	choose("Install radiator")
	choose("Craft signal shroud · 2 scrap metal")
	check(town.collected_litter[3]==1 and story.shroud and story.installed==story.bit(Part.RADIATOR),
		"Workbench crafting or partial installation failed")
	leave_workstation()

	town.enter_business_room(town.QUARRY_MINE)
	inspect(Site.MINE_COOLANT)
	choose("Open vent")
	close_panel()
	inspect(Site.MINE_CORE)
	check(story.recovered&story.bit(Part.REGULATOR)==0,"The regulator was removed before both valves were set")
	close_panel()
	inspect(Site.MINE_FEED)
	choose("Shut off feed")
	close_panel()
	inspect(Site.MINE_CORE)
	recover_with_scene("Slide out fuel regulator")
	close_panel()
	town.leave_business_room()
	inspect(Site.RUINS_GARDEN)
	close_panel()
	inspect(Site.RUINS_PUMP)
	close_panel()
	inspect(Site.RUINS_VAULT)
	choose("Wave, then star")
	inspect(Site.RUINS_COMPUTER)
	recover_with_scene("Recover computer and play recording")
	close_panel()
	town.leave_business_room()
	check(story.recovered==Adventure.ORIGINAL_PART_MASK,"The original four investigations no longer supplied their parts")

func check_extra_ship_parts():
	var goals = town.technology.goals
	var original: Dictionary = town.capture_progress()
	var legacy := original.duplicate(true)
	legacy.adventure.installed = Adventure.ORIGINAL_PART_MASK
	legacy.adventure.orbit = true
	legacy.adventure.erase("event_scenes")
	check(town.valid_saved_progress(legacy),"A four-system save that reached orbit could not load")
	restore_game(legacy)
	check(story.flight_ready() and story.orbit_complete and story.installed==Adventure.ORIGINAL_PART_MASK,
		"Adding new systems relocked an existing flight")
	restore_game(original)
	for part: int in Adventure.FIELD_ROUTES:
		var route: Array = Adventure.FIELD_ROUTES[part]
		var id: int = goals.part_quest(part)
		check(not story.site_context(route[0]) and not goals.known(id),"A new component appeared before its event")
		story.event_scenes.seen |= story.bit(part)
		check(not story.site_context(route[1]) and not story.site_context(route[2]),"The log could be skipped")
		inspect(route[0])
		close_panel()
		check(goals.known(id) and goals.track_quest(id) and story.casebook.waypoint_target==story.sites[route[1]].global_position,
			"The extra lead could not be tracked to its first clue")
		inspect(route[2])
		story.recover_part(route[2],part)
		check(not story.recovered&story.bit(part),"A component could be recovered before its marker")
		close_panel()
		inspect(route[1])
		close_panel()
		goals.update_tracked_route()
		check(story.casebook.waypoint_target==story.sites[route[2]].global_position,"Reading the marker did not advance the route")
		var half_done: Dictionary = town.capture_progress()
		check(town.valid_saved_progress(half_done),"The new route could not be saved in progress")
		restore_game(half_done)
		inspect(route[2])
		recover_with_scene("Open the crate" if part==Part.STABILIZER else "Release the coupler")
		close_panel()
		var next: Dictionary = goals.objective_details(id)
		check(story.recovered&story.bit(part) and next.at==town.escape_pod.hole(),"The new part did not route back to the ship")
	check(story.recovered==Adventure.PART_MASK,"The pod cannot recover all six parts")

func check_orbit():
	var saved: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(saved),"The nonlinear progression failed save validation")
	town.restore_progress(saved)
	check(story.recovered==Adventure.PART_MASK and story.ranger_done and story.ferry_ending==2 and story.shroud,
		"Reloading lost a part, side outcome, or tool")
	enter_workstation()
	choose("Flight computer · Ready")
	choose("Install flight computer")
	choose("High-gain antenna · Ready")
	choose("Install high-gain antenna")
	choose("Fuel regulator · Ready")
	choose("Install fuel regulator")
	check(story.installed==Adventure.ORIGINAL_PART_MASK and not story.flight_ready(),"The original four systems launched a new flight")
	choose("Power coupler · Ready")
	choose("Install power coupler")
	check(not story.flight_ready(),"Five systems enabled the launch")
	choose("Inertial stabilizer · Ready")
	choose("Install inertial stabilizer")
	check(story.installed==Adventure.PART_MASK and story.flight_ready(),"Installing all six systems did not unlock flight")
	story.attention = 2
	town.day_time = 108.0
	check(town.night_patrol_active(),"High attention did not bring the patrol out earlier")
	choose("Launch controls")
	check(town.technology.actions.get_child(0).disabled,"The ship could launch while neighbors were watching")
	town.advance_alien_day()
	choose("Back to ship repair")
	choose("Launch controls")
	choose("Launch for orbit")
	check(story.launch.visible and not town.can_start_coop() and not town.town_hud.visible,"Launch did not isolate the orbit sequence")
	var flight := story.launch
	flight.abort_button.pressed.emit()
	check(not flight.visible and not story.orbit_complete and story.installed==Adventure.PART_MASK,"Aborting a launch recorded orbit or lost installed parts")
	enter_workstation()
	choose("Launch controls")
	choose("Launch for orbit")
	town.update_alien(Orbit.LIFTOFF_TIME+.1)
	town.update_alien(Orbit.GATE_TIME+2.0)
	check(flight.phase==Orbit.Phase.CLOUDS and flight.gate==0 and not story.orbit_complete,"The flight advanced without steering through the first cloud gate")
	for i in range(Orbit.GATES.size()):
		var down := InputEventScreenTouch.new()
		down.position = flight.screen_point(flight.target())
		down.index = 2
		down.pressed = true
		flight._gui_input(down)
		for frame in range(100):
			if flight.gate>i: break
			town.update_alien(.05)
		down.pressed = false
		flight._gui_input(down)
		check(flight.gate==i+1,"Touch steering did not clear cloud gate %d" % (i+1))
	check(flight.phase==Orbit.Phase.SIGNAL and not story.orbit_complete,"Clearing the cloud corridor skipped signal acquisition")
	for i in range(60):
		if story.orbit_complete: break
		flight.steer_to(flight.screen_point(flight.target()))
		town.update_alien(.05)
	check(story.orbit_complete and flight.button.visible,"Steering onto the beacon did not establish contact in orbit")
	story.launch.button.pressed.emit()
	check(not story.launch.visible and town.escape_pod.inside and town.town_hud.visible,"Returning from orbit did not restore the pod")
	check(town.recycle_notice.contains("Relay Nine"),"Returning from orbit did not announce the new message")
	var launched: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(launched),"The flight record could not be saved")
	town.restore_progress(launched)
	check(story.orbit_complete,"The flight record did not survive reload")
	var legacy_landing := launched.duplicate(true)
	legacy_landing.adventure.erase("signals")
	restore_game(legacy_landing)
	town.technology.show_quests()
	choose("New message from Relay Nine")
	check(town.technology.description.text.contains("Old Pump Court"),"An existing orbit save missed the new lead")
	close_panel()
	town.escape_pod.close()
	inspect(Site.RUINS_PUMP)
	choose("Open the surveyor’s log")
	check(story.signals.answer_found and town.technology.description.text.contains("Elin Rook"),"The pump court did not reveal the surveyor’s identity")
	close_panel()
	var answered: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(answered),"The finished follow-up could not be saved")
	restore_game(answered)
	check(story.signals.answer_found and story.signals.message_read,"Loading lost the finished follow-up")


func check_ship_endings():
	var original: Dictionary = town.capture_progress()
	var repaired := original.duplicate(true)
	repaired.adventure.orbit = false
	repaired.adventure.erase("signals")
	repaired.adventure.erase("ending")
	check(town.valid_saved_progress(repaired),"A repaired ship from an older save failed validation")
	for finale in [Adventure.Ending.EARTH,Adventure.Ending.HOMECOMING,Adventure.Ending.BRIDGE]:
		var prior := repaired if finale==Adventure.Ending.EARTH else original
		restore_game(prior)
		enter_workstation()
		choose("Choose an ending")
		choose(Adventure.ENDINGS[finale][0])
		choose("Back")
		check(story.ending==Adventure.Ending.NONE,"Previewing an ending wrote it to the save")
		choose(Adventure.ENDINGS[finale][0])
		choose("Choose this ending")
		check(story.ending==finale and not story.launch.visible,"The ship ending choice did not enter the epilogue")
		choose("Continue in town")
		leave_workstation()
		var saved: Dictionary = town.capture_progress()
		check(town.valid_saved_progress(saved),"The completed story produced an invalid save")
		restore_game(saved)
		var previous_day: int = town.day
		town.advance_alien_day()
		check(story.ending==finale and town.day==previous_day+1 and not town.escape_pod.inside,"The ending failed to persist through another day of town play")
	restore_game(repaired)
	enter_workstation()
	choose("Choose an ending")
	choose("Stay on Earth")
	choose("Choose this ending")
	choose("Continue in town")
	leave_workstation()

func check_town_legacy():
	var fallback: Dictionary = town.save_defaults.duplicate(true)
	fallback.erase("town_legacy")
	check(town.valid_saved_progress(fallback),"An old town save could not load the new systems")
	var legacy: Legacy = town.town_legacy
	var goals = town.technology.goals
	var baseline: Dictionary = town.capture_progress()
	var seasons_save := baseline.duplicate(true)
	seasons_save.erase("resident_life")
	seasons_save.town_legacy.legend_steps[0] = 1
	seasons_save.town_legacy.legend_due[0] = seasons_save.day
	seasons_save.pda_goals.objective = goals.NEIGHBOR_FAVOR
	seasons_save.pda_goals.discovered = 1<<goals.NEIGHBOR_FAVOR
	check(town.valid_saved_progress(seasons_save),"A standalone seasons save failed validation")
	restore_game(seasons_save)
	check(goals.objective==goals.LEGEND_START and goals.discovered==1<<goals.LEGEND_START
		and goals.known(goals.LEGEND_START),"A standalone seasons save lost its tracked legendary quest")
	restore_game(baseline)
	var first_day: int = town.day
	town.day = 12
	town.plaza_market_story.restore({}) # This fixture jumps backwards from the late-game story tests.
	legacy.refresh_world()
	check(Calendar.season(1)==0 and Calendar.season(29)==1 and Calendar.season(57)==2 and Calendar.season(85)==3 and Calendar.year(113)==2,
		"The calendar failed to step through all four seasons or wrap to a new year")
	for i in range(town.dock_positions.size()):
		var odds: Array = town.FishingCatch.daily_odds(85,i)
		Calendar.adjust_fishing(odds,85,i==town.FishingCatch.RIVER_DOCKS)
		check(odds.reduce(func(a,b): return a+b,0)==100 and odds.min()>0,"Seasonal fishing changed the total odds or removed an outcome")
	check(not Calendar.derby_open(11) and Calendar.derby_open(12) and not Calendar.derby_open(15),"The monthly derby opened on the wrong days")
	for at: Vector3 in [Legacy.COMMUNITY_DESK,Legacy.DERBY_DESK]:
		check(not town.world_blocked(at,Vector3.INF),"A new town desk was blocked: %s" % at)
	town.fishing_pole = true
	use_town_activity(Legacy.DERBY_DESK,"Maple Lake fishing derby")
	choose("Enter competition")
	close_panel()
	check(not legacy.record_fish(3500,0),"A catch outside Maple Lake was entered in the derby")
	town.cast_dock = town.FishingCatch.RIVER_DOCKS
	town.refresh_dock_odds()
	town.dock_odds[town.cast_dock] = [0,0,0,0,0,0,100]
	check(town.land_fishing_catch().begins_with("New derby best") and legacy.state.derby_best>0,"A Maple catch never reached the derby scoreboard")
	legacy.record_fish(3800,town.cast_dock)
	var entered: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(entered),"An entered derby save was invalid")
	restore_game(entered)
	for i in range(3): town.advance_alien_day()
	check(legacy.state.derby_wins==1 and legacy.state.derby_prize==900,"The monthly derby did not settle when the month rolled over")
	town.advance_alien_day()
	check(legacy.state.derby_prize==900,"A monthly prize was paid twice")
	var cash: int = town.cash_cents()
	use_town_activity(Legacy.DERBY_DESK,"Maple Lake fishing derby")
	choose("Collect  $9.00")
	check(town.cash_cents()==cash+900 and legacy.state.derby_prize==0,"Collecting derby winnings did not update cash")
	close_panel()
	town.day = 112
	legacy.refresh_world()
	town.refresh_season()
	check(town.rain_streak.size.x==town.rain_streak.size.y and town.landscape.last_season==3,"Winter did not change ground and snowfall")
	use_town_activity(Legacy.DERBY_DESK,"Maple Lake fishing derby")
	check(town.technology.panel.heading.text=="Maple Lake Championship","The annual competition was unavailable")
	choose("Enter competition")
	legacy.record_fish(3800,town.FishingCatch.RIVER_DOCKS)
	close_panel()
	town.advance_alien_day()
	check(legacy.state.championships==1 and legacy.state.derby_prize==1800 and town.landscape.last_season==0,
		"The annual event or spring reset failed across the year boundary")

	town.recycling_cash = 100.0
	use_town_activity(Legacy.COMMUNITY_DESK,"Town projects & legends")
	choose("Fund town projects")
	choose("Maple Lake pier upgrades")
	choose("Fund project  •  $45")
	check(town.cash_cents()==5500 and not legacy.project_props[1].visible,"Funding charged incorrectly or skipped construction")
	close_panel()
	town.advance_alien_day()
	check(not legacy.project_finished(1),"A funded project finished early")
	var construction: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(construction),"A pending town project failed save validation")
	restore_game(construction)
	town.advance_alien_day()
	check(legacy.project_finished(1) and legacy.project_props[1].visible,"A funded project did not finish after reloading")

	for i in range(Legacy.ARTIFACTS.size()):
		var marker: Node3D = legacy.artifact_sites[i]
		check(town.item_ground_is_clear(marker.position),"A museum artifact was blocked: %s" % marker.position)
		use_town_activity(marker.position,"Inspect a rare find")
		close_panel()
	town.enter_business_room(town.HISTORY_HALL)
	town.teleport_player(Hall.ROOM+Legacy.MUSEUM_DESK)
	town.update_business_room(0.0)
	check(town.object_buttons[0].visible and town.object_buttons[0].text=="Museum donations","History Hall has no donation desk prompt")
	town.object_buttons[0].pressed.emit()
	for i in range(Legacy.ARTIFACTS.size()):
		choose("Donate "+str(Legacy.ARTIFACTS[i][0]))
		check(legacy.exhibits[i].visible and not legacy.artifact_sites[i].visible,"The donated discovery did not move to its museum exhibit")
	close_panel()
	town.leave_business_room()
	var donated: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(donated),"Museum progress produced an invalid save")
	restore_game(donated)
	check(legacy.state.donated==7 and legacy.exhibits[0].visible,"Reloading erased an exhibit")

	for legend_id in range(Legacy.LEGENDS.size()):
		var quest: int = goals.LEGEND_START+legend_id
		check(not goals.known(quest),"A legendary quest appeared before it was accepted")
		use_town_activity(Legacy.COMMUNITY_DESK,"Town projects & legends")
		choose("Legendary quests")
		choose(Legacy.LEGENDS[legend_id].name)
		choose("Start quest")
		close_panel()
		check(goals.known(quest),"The accepted legend never appeared on the quest chart")
		var accepted: int = town.day
		for step in range(3):
			var marker: Node3D = legacy.legend_sites[legend_id][step]
			check(town.item_ground_is_clear(marker.position),"A legendary quest marker was blocked: %s" % marker.position)
			if step>0:
				legacy.finish_chapter(legend_id)
				check(not marker.visible and not goals.objective_details(quest).has("at"),"A weekly chapter became available too early")
				var waiting: Dictionary = town.capture_progress()
				check(town.valid_saved_progress(waiting),"A legendary quest cooldown failed save validation")
				restore_game(waiting)
				for i in range(Legacy.CHAPTER_WAIT): town.advance_alien_day()
			use_town_activity(marker.position,Legacy.LEGENDS[legend_id].sites[step][0])
			close_panel()
		check(goals.finished(quest) and legacy.legend_rewards[legend_id].visible and town.day==accepted+14,"The legendary quest did not finish in its third week")
	var completed: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(completed),"The post-story town progress could not be saved")
	restore_game(completed)
	check(story.ending==Adventure.Ending.EARTH and legacy.legend_finished(0) and legacy.legend_finished(1) and town.day>first_day,"Post-story town progress did not survive reloading")


func check_odd_jobs():
	var clean: Dictionary = town.save_defaults.duplicate(true)
	clean.erase("odd_jobs")
	clean.erase("yard_sales")
	clean.day = 2
	clean.day_time = 30.0
	clean.starter_home = true
	clean.recycling_cash = 20.0
	clean.fishing_pole = true
	check(town.valid_saved_progress(clean),"A save without the odd jobs failed validation")
	restore_game(clean)
	var jobs: OddJobs = town.odd_jobs
	for at: Vector3 in [OddJobs.FUNERAL,OddJobs.RIVAL,OddJobs.GARAGE,OddJobs.COLLECTOR]:
		check(town.item_ground_is_clear(at),"An odd job entrance is blocked: %s" % at)
	use_town_activity(OddJobs.FUNERAL,"The wrong fish funeral")
	choose("Take the job")
	choose("Keep reading")
	var in_service: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(in_service),"A funeral in progress was not valid on its save")
	restore_game(in_service)
	use_town_activity(OddJobs.FUNERAL,"The wrong fish funeral")
	choose("Save the fish")
	var cash: int = town.cash_cents()
	check(jobs.funeral_result==1 and cash==2500 and not jobs.funeral_fish.visible,"The funeral outcome did not resolve")
	jobs.finish_funeral(0)
	check(town.cash_cents()==cash,"Replaying the funeral duplicated a payment")
	close_panel()

	use_town_activity(OddJobs.GARAGE,"Car alarm choir")
	var tune := jobs.choir_pattern(town.day)
	jobs.honk((tune[0]+1)%3)
	check(jobs.choir_input.is_empty() and town.cash_cents()==cash,"An incorrect horn advanced the job")
	for note in tune: choose(jobs.HORN_NAMES[note])
	check(jobs.choir_day==town.day and town.cash_cents()==cash+375,"Playing the correct ringtone did not pay")
	jobs.honk(tune[0])
	check(town.cash_cents()==cash+375,"The mechanic paid twice in one day")
	close_panel()

	town.wet_boots = 1
	town.cast_dock = 0
	town.refresh_dock_odds()
	town.dock_odds[0] = [100,0,0,0,0,0,0]
	check(town.land_fishing_catch().contains("boot") and jobs.boot_tags.size()==1 and town.wet_boots==2,"Fishing did not record the boot’s tag")
	# Left river boot, right Maple boot, plus one unmarked boot from an older save.
	town.wet_boots = 3
	jobs.boot_tags = [0,4]
	use_town_activity(OddJobs.COLLECTOR,"Trade fishing boots")
	choose("Sell best pair  •  $2.25")
	check(town.wet_boots==1 and jobs.boot_tags.is_empty() and town.cash_cents()==cash+600,"The cross-district boot trade did not consume the correct pair")
	choose("Choose a single boot")
	choose("Unmarked boot")
	check(town.wet_boots==0 and town.cash_cents()==cash+650,"An older unmarked boot could not be traded")
	close_panel()
	town.wet_boots = 1
	jobs.boot_tags = [0]
	town.cash_out_recycling()
	check(town.wet_boots==0 and jobs.boot_tags.is_empty(),"Recycling left behind a tradable boot tag")

	use_town_activity(OddJobs.RIVAL,"Talk to the fishing rival")
	choose("Follow the fishing line")
	close_panel()
	town.day = 12
	var legacy: Legacy = town.town_legacy
	legacy.refresh_world()
	use_town_activity(Legacy.DERBY_DESK,"Maple Lake fishing derby")
	choose("Enter competition")
	close_panel()
	town.cast_dock = town.FishingCatch.RIVER_DOCKS
	town.refresh_dock_odds()
	check(town.land_fishing_catch().contains("Line clue"),"The first trophy clue did not appear while fishing in the derby")
	town.land_fishing_catch()
	check(jobs.trophy_stage==2,"A second clue appeared in the same derby")
	for i in range(14): town.advance_alien_day()
	use_town_activity(Legacy.DERBY_DESK,"Maple Lake fishing derby")
	choose("Enter competition")
	close_panel()
	town.cast_dock = town.FishingCatch.RIVER_DOCKS
	town.refresh_dock_odds()
	check(town.land_fishing_catch().contains("East pier") and jobs.trophy_stage==3,"The second trophy clue did not reveal the window")
	var on_trail: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(on_trail),"Trophy clue progress could not be saved")
	restore_game(on_trail)
	for i in range(14): town.advance_alien_day()
	use_town_activity(Legacy.DERBY_DESK,"Maple Lake fishing derby")
	choose("Enter competition")
	close_panel()
	check(not jobs.trophy_hook(OddJobs.TROPHY_DOCK),"Trophy pike appeared before its time window")
	town.day_time = 72.0
	check(not jobs.trophy_hook(OddJobs.TROPHY_DOCK-1),"Trophy pike appeared at the wrong pier")
	town.cast_dock = OddJobs.TROPHY_DOCK
	check(town.land_fishing_catch().contains("trophy pike") and legacy.state.derby_best==3800,"The trophy catch did not count at the derby")
	cash = town.cash_cents()
	use_town_activity(OddJobs.RIVAL,"Talk to the fishing rival")
	choose("Report your catch  •  $8.50")
	check(jobs.trophy_stage==5 and town.cash_cents()==cash+850,"The rival did not pay for the trophy catch")
	close_panel()

func check_yard_sales():
	var yard: YardSales = town.yard_sales
	for at: Vector3 in YardSales.SALE_SITES+[YardSales.DEALER,YardSales.GOOSE_OWNER,YardSales.GOOSE_BUYER,YardSales.GOOSE_YARD]:
		check(town.item_ground_is_clear(at),"A yard sale location is blocked: %s" % at)
	for item in range(YardSales.GOODS.size()):
		var category: int = YardSales.GOODS[item][3]
		check(yard.offer_price(item,category+1)>yard.offer_price(item,(category+1)%3+1),"Dealer demand had no effect on the item’s resale value")
	town.day = 41
	yard.refresh()
	town.day_time = 0.0
	var site: Vector3 = YardSales.SALE_SITES[yard.sale_site(town.day)]
	use_town_activity(site,"Browse yard sale")
	check(not yard.is_open() and yard.pack.is_empty(),"The sale let someone shop through a closed stall")
	close_panel()
	town.day_time = 30.0
	town.recycling_cash = 20.0
	use_town_activity(site,"Browse yard sale")
	var stock := yard.stock(town.day)
	var price := yard.asking_price(stock[0],0,town.day)
	check(stock[0]>=9 and stock.size()==3,"Weekly yard sale stock did not include a rare item")
	choose("%s  •  $%.2f" % [YardSales.GOODS[stock[0]][0],price/100.0])
	yard.buy(0)
	check(yard.pack.size()==1 and yard.sale_taken(0) and town.cash_cents()==2000-price,"The yard sale didn't consume its stock or charged twice")
	close_panel()
	var stocked: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(stocked),"A purchased yard sale item could not be saved")
	restore_game(stocked)
	check(yard.sale_taken(0) and yard.pack.size()==1,"Reloading lost yard sale stock or inventory")
	use_town_activity(YardSales.DEALER,"Sell yard-sale finds")
	var offer := yard.offer_price(stock[0],town.day)
	choose("%s  •  $%.2f (paid $%.2f)" % [YardSales.GOODS[stock[0]][0],offer/100.0,price/100.0])
	check(town.cash_cents()==2000-price+offer and yard.pack.is_empty(),"The dealer did not buy the item at the stated price")
	close_panel()

	var cash: int = town.cash_cents()
	use_town_activity(YardSales.GOOSE_OWNER,"Reverse yard sale")
	choose("Take the goose  •  +$5")
	check(yard.geese[YardSales.Goose.HOME].visible and town.cash_cents()==cash+500,"The reverse sale didn't display the goose at home")
	close_panel()
	var goose_save: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(goose_save),"Taking the goose produced an invalid save")
	restore_game(goose_save)
	use_town_activity(YardSales.GOOSE_BUYER,"Offer Milo the goose")
	choose("Keep it")
	check(yard.goose==YardSales.Goose.HOME and town.cash_cents()==cash+500,"Declining the goose offer sold it anyway")
	use_town_activity(YardSales.GOOSE_BUYER,"Offer Milo the goose")
	choose("Sell the goose  •  $6.50")
	check(yard.goose==YardSales.Goose.SOLD and town.cash_cents()==cash+1150 and not yard.geese[YardSales.Goose.HOME].visible,"The goose did not move to Milo after the second sale")
