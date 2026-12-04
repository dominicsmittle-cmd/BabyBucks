extends SceneTree

const GAME := preload("res://Main.tscn")
const Adventure := preload("res://AlienAdventure.gd")
const Pod := preload("res://EscapePod.gd")
const Quarry := preload("res://QuarryInvestigation.gd")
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
		if button.text==label:
			if check(not button.disabled,"Disabled story option: "+label): button.pressed.emit()
			return
	check(false,"Missing story option: "+label)

func close_panel():
	town.technology.close_panel()

func inspect(index: int):
	var site := story.sites[index]
	town.teleport_player(site.global_position+Vector3(.6,0,0))
	story.tick()
	if check(story.action.visible and story.closest_site()==index,"Unreachable story site: "+Adventure.SITE_LABELS[index]):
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
	check_quarry_routes()
	check_pda()
	check_optional_stories()
	check_ship_in_any_order()
	check_orbit()
	if failures==0: print("Open investigation, both Quarry routes, witness responses, optional rewards, and orbit passed.")
	quit(0 if failures==0 else 1)

func check_sites():
	for i in range(story.sites.size()):
		if story.underground_site(i): continue
		var site := story.sites[i]
		var at := Vector3(site.global_position.x,town.ground_height(site.global_position),site.global_position.z)
		check(not town.world_blocked(at,Vector3.INF) and not town.OuterAreas.in_district_water(at),
			"Story location is blocked or underwater: %s %s" % [Adventure.SITE_LABELS[i],at])

func restore_game(saved: Dictionary):
	town.reset_for_load()
	town.restore_progress(saved)

func approach_main_mine():
	town.teleport_player(town.WestDistricts.MINE_DOOR+Vector3(0,0,.6))
	town.door_delay = 0.0
	town.check_business_door(.1,Vector3.FORWARD)

func check_quarry_routes():
	var fresh: Dictionary = town.capture_progress()
	check_night_service_route()
	restore_game(fresh)
	check_day_maintenance_route()
	restore_game(fresh)
	check_quarry_decoy()
	restore_game(fresh)

func check_night_service_route():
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

func check_pda():
	town.teleport_player(town.alien_home+Vector3(5,0,0))
	town.technology.show_pda()
	choose("Ship investigation")
	check(town.technology.title.text.contains("0/4 installed"),"The PDA did not open the main investigation")
	for child in town.technology.actions.get_children():
		check(not child.disabled,"The PDA locked a lead before the player chose an order")
	choose("Fuel regulator · Quarry")
	choose("Show area on map")
	check(town.wall_map_open and town.camera_focus==town.WestDistricts.QUARRY_GATE,"Lead map did not open at the Quarry")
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

func check_ship_in_any_order():
	# Take the exposed relay first and complete the other leads out of display order.
	var bystander: Node3D = town.local_residents[0]
	var original: Vector3 = bystander.position
	var target := story.sites[Site.CLIFF_RELAY].global_position
	bystander.position = target+Vector3(0,0,2.25)
	bystander.show()
	inspect(Site.CLIFF_RELAY)
	check(town.technology.description.text.contains("nearby"),"A witness was not shown before recovery")
	choose("High band")
	check(story.recovered==0,"The wrong band recovered an antenna")
	choose("Middle band")
	check(story.recovered==story.bit(Part.ANTENNA) and story.attention==1,"A first lead or witness did not register")
	close_panel()
	bystander.position = original

	inspect(Site.BOG_PILINGS)
	choose("Unstrap radiator")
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
	close_panel()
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
	town.update_alien(5.6)
	check(story.orbit_complete and story.launch.button.visible,"The repaired ship did not reach orbit")
	story.launch.button.pressed.emit()
	check(not story.launch.visible and town.escape_pod.inside and town.town_hud.visible,"Returning from orbit did not restore the pod")
	var launched: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(launched),"The flight record could not be saved")
	town.restore_progress(launched)
	check(story.orbit_complete,"The flight record did not survive reload")
