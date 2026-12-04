extends SceneTree

const GAME := preload("res://Main.tscn")
const Adventure := preload("res://AlienAdventure.gd")
const Pod := preload("res://EscapePod.gd")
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
	check_pda()
	check_optional_stories()
	check_ship_in_any_order()
	check_orbit()
	if failures==0: print("Open investigation, optional rewards, witness behavior, installation, and the orbital ending passed.")
	quit(0 if failures==0 else 1)

func check_sites():
	for i in range(story.sites.size()):
		if i<=Site.MINE_CORE: continue
		var site := story.sites[i]
		var at := Vector3(site.global_position.x,town.ground_height(site.global_position),site.global_position.z)
		check(not town.world_blocked(at,Vector3.INF) and not town.OuterAreas.in_district_water(at),
			"Story location is blocked or underwater: %s %s" % [Adventure.SITE_LABELS[i],at])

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
