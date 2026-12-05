extends SceneTree

const GAME := preload("res://Main.tscn")
const Adventure := preload("res://AlienAdventure.gd")
const Pod := preload("res://EscapePod.gd")
const Quarry := preload("res://QuarryInvestigation.gd")
const Ruins := preload("res://RuinsInvestigation.gd")
const Orbit := preload("res://AlienOrbit.gd")
const Signals := preload("res://SignalInvestigations.gd")
const Cases := preload("res://FieldCases.gd")
const Site := Adventure.Site
const Part := Adventure.Part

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
	for button in town.technology.actions.get_children():
		if button is Button and button.text==label:
			if check(not button.disabled,"Disabled story option: "+label): button.pressed.emit()
			return
	check(false,"Missing story option: "+label)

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

func leave_workstation():
	close_panel()
	town.escape_pod.close()

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.escape_pod.reset()
	town.starter_home = true
	town.lot.rebuild()
	town.day_time = 30.0
	story = town.adventure

	check_sites()
	check_field_cases()
	check_quarry_routes()
	check_ruins_routes()
	check_signals_routes()
	check_pda()
	check_optional_stories()
	check_ship_in_any_order()
	check_orbit()
	if failures==0: print("All ship investigations, six town quests, legacy saves, and the playable orbit passed.")
	quit(0 if failures==0 else 1)

func check_sites():
	for i in range(story.sites.size()):
		if story.underground_site(i): continue
		var site := story.sites[i]
		var at := Vector3(site.global_position.x,town.ground_height(site.global_position),site.global_position.z)
		check(not town.world_blocked(at,Vector3.INF) and not town.OuterAreas.in_district_water(at),
			"Story location is blocked or underwater: %s %s" % [story.site_name(i),at])

func restore_game(saved: Dictionary):
	town.reset_for_load()
	town.restore_progress(saved)

func approach_main_mine():
	town.teleport_player(town.WestDistricts.MINE_DOOR+Vector3(0,0,.6))
	town.door_delay = 0.0
	town.check_business_door(.1,Vector3.FORWARD)

func finish_field_case(case_index: int):
	var entry: Dictionary = Cases.CASES[case_index]
	for clue in range(entry.evidence.size()-1,-1,-1):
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
	inspect(Site.CLIFF_RELAY)
	check(town.technology.panel.heading.text=="Recovery interlock","The easy relay skipped the new field investigation")
	choose("The Third Echo")
	check(town.technology.title.text=="0/3 clues","The interlock did not link to its own clues")
	choose("Repeater service slip")
	check(town.technology.description.text.contains("Visit this location"),"The PDA spilled a clue before the player visited it")
	choose("Show on map")
	check(town.wall_map_open and town.camera_focus==story.sites[story.casebook.station_index(Part.ANTENNA,0)].global_position,
		"The new investigation map target was incorrect")
	town.close_wall_map()
	var quarry: Dictionary = Cases.CASES[Part.REGULATOR]
	var chart := story.casebook.station_index(Part.REGULATOR,1)
	var foundry: Vector3 = story.sites[chart].global_position
	var verge := Vector3(foundry.x,0,103.9)
	var approached: Vector3 = town.solid_walk(verge,foundry-verge)
	check(approached.distance_to(foundry)<.2,"Foundry chart is blocked from the Warehouse Road verge")
	story.casebook.show_file(Part.REGULATOR)
	choose("Pressure test chart")
	check(town.technology.description.text.contains("Warehouse Road"),"The chart has no street directions")
	choose("Show on map")
	check(town.wall_map_open and town.camera_focus==foundry and story.casebook.waypoint.visible,
		"The PDA did not visibly pin the pressure test chart on the town map")
	town.close_wall_map()
	town.teleport_player(verge)
	story.casebook.refresh_waypoint()
	check(town.town_hud.waypoint.visible and town.town_hud.waypoint.text.contains("Pressure test chart"),
		"The chart waypoint disappeared on closing the map")
	town.teleport_player(approached)
	story.tick()
	check(story.closest_site()==chart and story.action.visible,"The chart was not interactable after walking in")
	story.action.pressed.emit()
	check(story.casebook.waypoint_site==-1 and town.technology.description.text.contains("two bars"),
		"Inspecting the marked foundry chart did not record the clue")
	close_panel()
	inspect(story.casebook.station_index(Part.REGULATOR,-1))
	story.casebook.answer(Part.REGULATOR,0,1)
	check(not story.casebook.done(Part.REGULATOR),"The clamp console accepted a guessed solution before the field work")
	close_panel()
	for clue in [2,0,1]:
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
	choose("Slide out fuel regulator")
	close_panel()
	check(story.has_uninstalled_regulator() and story.attention==0 and not story.saw(Site.MINE_FEED) and not story.saw(Site.MINE_COOLANT),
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
	choose("Slide out fuel regulator")
	check(quarry.report==Quarry.Report.SEARCHING and story.attention==1,"The visible regulator recovery did not start Mara’s search")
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
	town.escape_pod.enter()
	town.teleport_player(Pod.ORIGIN+Pod.LOCKBOX)
	town.escape_pod.update_room(0.0)
	town.escape_pod.station.pressed.emit()
	var stash_button: Button = town.escape_pod.stock_rows.get_child(-1)
	check(stash_button.text=="Hide fuel regulator","The recovered regulator was missing from the lockbox")
	stash_button.pressed.emit()
	check(quarry.regulator_stowed and quarry.report==Quarry.Report.STOWED and story.attention==0,"The lockbox failed to cool the Quarry report")
	var stowed: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(stowed),"The hidden regulator could not be saved")
	restore_game(stowed)
	enter_workstation()
	story.install(Part.REGULATOR)
	check(story.installed==0,"The workstation installed a part still in the lockbox")
	close_panel()
	town.teleport_player(Pod.ORIGIN+Pod.LOCKBOX)
	town.escape_pod.update_room(0.0)
	town.escape_pod.station.pressed.emit()
	var take_button: Button = town.escape_pod.stock_rows.get_child(-1)
	check(take_button.text=="Take fuel regulator","The lockbox did not retain the regulator after reloading")
	take_button.pressed.emit()
	town.escape_pod.close_storage()
	enter_workstation()
	choose("Install fuel regulator")
	check(story.installed==story.bit(Part.REGULATOR),"The recovered regulator could not be installed after retrieving it")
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
	choose("Recover computer and play recording")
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
	choose("Flight computer recording")
	check(town.technology.title.text.contains("two days before impact") and story.ruins.routes==3,"Reloading lost the recording or a Ruins route")
	close_panel()
	restore_game(fresh)

func check_pda():
	town.teleport_player(town.alien_home+Vector3(5,0,0))
	town.technology.show_pda()
	check(town.technology.title.text.contains("0/4 installed"),"The PDA did not open directly on ship progress")
	var row: HBoxContainer = town.technology.actions.get_child(0)
	check(row.get_child(0).text=="Fuel regulator","The regulator details were missing from the home screen")
	var station := story.casebook.next_station(Part.REGULATOR)
	row.get_child(1).pressed.emit()
	var target: Vector3 = town.WestDistricts.QUARRY_GATE if station<0 else story.sites[station].global_position
	check(town.wall_map_open and town.camera_focus==target,"The PDA did not map the next objective directly")
	town.close_wall_map()

func check_optional_stories():
	var cash: int = town.cash_cents()
	inspect(Site.RANGER_STATION)
	close_panel()
	inspect(Site.RANGER_POST)
	close_panel()
	inspect(Site.RANGER_RELAY)
	choose("Orange wire")
	check(not story.ranger_done,"A wrong repair completed the side story")
	choose("Red wire")
	close_panel()
	check(story.ranger_done and story.recovered==0,"The forest story changed ship progression")
	inspect(Site.GRAVE_RECORDER)
	check(town.technology.actions.get_child(0).disabled,"The recorder accepted a decision before clues were found")
	close_panel()
	inspect(Site.GRAVE_STONE)
	close_panel()
	inspect(Site.GRAVE_LEDGER)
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
		if i==5: walk_to(Vector3(213.55,0,target.z))
		walk_to(target)
		story.tick(.2)
		if i==2:
			var on_boards: Dictionary = town.capture_progress()
			check(town.valid_saved_progress(on_boards),"The active knock trail could not be saved")
			restore_game(on_boards)
			check(story.signals.knock_step==3,"Loading lost the active knock trail")
	check(story.signals.dock_found(),"The walkable knock route did not uncover the maintenance dock")
	inspect(Site.BOG_MAINTENANCE)
	choose("Open the service compartment")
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
	choose("Tune relay and reel in antenna")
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
	choose("Lock signal and detach antenna")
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
	choose("Lift the false front")
	close_panel()
	check(story.recovered&story.bit(Part.RADIATOR)!=0,"The bog recovery depended on another part")
	town.collected_litter[3] = 3
	enter_workstation()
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
	choose("Slide out fuel regulator")
	close_panel()
	town.leave_business_room()
	inspect(Site.RUINS_GARDEN)
	close_panel()
	inspect(Site.RUINS_PUMP)
	close_panel()
	inspect(Site.RUINS_VAULT)
	choose("Wave, then star")
	inspect(Site.RUINS_COMPUTER)
	choose("Recover computer and play recording")
	close_panel()
	town.leave_business_room()
	check(story.recovered==Adventure.PART_MASK,"The four paths did not converge on a full set of components")

func check_orbit():
	var saved: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(saved),"The nonlinear progression failed save validation")
	town.restore_progress(saved)
	check(story.recovered==Adventure.PART_MASK and story.ranger_done and story.ferry_ending==2 and story.shroud,
		"Reloading lost a part, side outcome, or tool")
	enter_workstation()
	choose("Install flight computer")
	choose("Install high-gain antenna")
	choose("Install fuel regulator")
	check(story.installed==Adventure.PART_MASK,"The ship did not accept parts in a different order")
	story.attention = 2
	town.day_time = 108.0
	check(town.night_patrol_active(),"High attention did not bring the patrol out earlier")
	choose("Launch controls")
	check(town.technology.actions.get_child(0).disabled,"The ship could launch while neighbors were watching")
	town.advance_alien_day()
	choose("Back to workstation")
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
	town.technology.show_pda()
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
