extends SceneTree

const District := preload("res://Southside.gd")
const CoopProgress := preload("res://LanCoopProgress.gd")
var failed := 0

func _initialize():
	call_deferred("run")

func check(result: bool, message: String):
	if result: return
	push_error(message)
	failed += 1

func run():
	var town := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(town)
	await process_frame
	town.set_process(false)
	town.reset_for_load()
	town.restore_progress(town.save_defaults)
	town.escape_pod.reset()
	town.day_time = 54.0
	var district: District = town.southside
	var clean: Dictionary = town.capture_progress()

	for venue in range(18,District.FIRST_VENUE+District.EXTRA_NAMES.size()):
		if District.venue_site(venue)<0: continue
		var doorstep: Vector3 = town.business_doorstep(venue)
		var reached: Vector3 = town.solid_walk(doorstep,Vector3(0,0,-1.25))
		town.teleport_player(reached)
		check(town.near_business_door(venue),"Cannot reach the Southside door at "+town.business_names[venue])
		if not district.visit_allowed(venue,false): continue
		town.door_delay = 0
		town.check_business_door(0.0,Vector3.FORWARD)
		check(town.active_business==venue,"Walking into the door failed at "+town.business_names[venue])
		if town.active_business!=venue: continue
		town.teleport_player(town.business_rooms[venue].position+Vector3(0,0,-.52))
		town.shop_life.indoors_update()
		check(town.shop_life.counter_button.visible,"No action at the counter of "+town.business_names[venue])
		town.shop_life.open_counter()
		check(town.shop_life.panel.visible and town.shop_life.choices.get_child_count()>0,"Empty counter at "+town.business_names[venue])
		town.leave_business_room()

	for site in range(District.SITE_NAMES.size()):
		for actor in range(District.NAMES.size()):
			var point := district.actor_at(site,actor)
			var target := district.nav.get_closest_point(point)
			var from := district.nav.get_closest_point(Vector3(-202,0,109.1))
			var route := district.nav.get_point_path(from,target)
			check(route.size()>1 and route[-1].is_equal_approx(point),"Resident route missing at %s for %s" % [District.SITE_NAMES[site],District.NAMES[actor]])
	var start: int = town.road_graph.get_closest_point(District.POLICE_START)
	var finish: int = town.road_graph.get_closest_point(District.DELIVERY_BAY)
	check(town.road_graph.get_point_path(start,finish).size()>5,"Southside service roads cannot be reached from town")

	var events := {}
	for day in range(1,41):
		town.day = day
		for slot in range(4):
			events[district.pick_event(slot,5)] = true
	check(events.size()==District.Stories.EVENTS.size(),"Some Southside events never enter rotation")
	town.day = 1
	town.day_time = 12.0
	town.teleport_player(Vector3(0,0,0))
	district.update(.1)
	var before_pos: Vector3 = district.crew[2].position
	town.day_time = 62.0
	district.update(.1)
	check(district.crew[2].position!=before_pos and not district.crew[2].visible,"Residents did not change shifts offscreen")

	town.recycling_cash = 20.0
	town.enter_business_room(18)
	town.teleport_player(town.business_rooms[18].position+Vector3(0,0,-.52))
	town.shop_life.indoors_update()
	town.shop_life.open_counter()
	district.rent_locker()
	town.collected_litter[3] = 3
	district.store_scrap(true)
	check(district.stored_scrap==3 and town.cash_cents()==1825 and town.collected_litter[3]==0,"Backlot locker rental or storage failed")
	var saved: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(saved),"Southside’s state made a valid save unreadable")
	district.restore(saved.southside)
	district.store_scrap(false)
	check(district.stored_scrap==0 and town.collected_litter[3]==3,"Stored scrap did not survive a save round trip")
	town.leave_business_room()

	# Follow the quest through every counter and check that the final action pays once.
	var cash: int = town.cash_cents()
	for step in range(District.Stories.QUESTS[0][5].size()):
		var site: int = District.Stories.QUESTS[0][5][step][0]
		var venue: int = {0:District.FIRST_VENUE+5,1:18,5:District.FIRST_VENUE,7:District.FIRST_VENUE+2}[site]
		town.enter_business_room(venue)
		town.teleport_player(town.business_rooms[venue].position+Vector3(0,0,-.52))
		town.shop_life.indoors_update()
		town.shop_life.open_counter()
		district.advance_job(0,step,site,0)
		check(district.steps[0]==step+1,"Nico’s quest failed step %d" % step)
		town.leave_business_room()
	check(town.cash_cents()==cash+900 and district.paid==1 and town.town_economy.outfits&16!=0,"Nico’s quest reward was missing")
	district.apply_rewards(1)
	check(town.cash_cents()==cash+900,"A receipt paid out twice")

	town.day_time = 35.0
	check(not district.visit_allowed(District.FIRST_VENUE+1,false),"Nightclub admits daytime visitors")
	town.day_time = 110.0
	town.day = 8
	check(district.visit_allowed(District.FIRST_VENUE+1,false),"Nightclub did not open after the chapter gate")

	var base := CoopProgress.capture(town)
	var host := base.duplicate(true)
	var guest := base.duplicate(true)
	host.southside[3] = 4
	host.southside_choice = 1
	guest.southside[3] = 4
	guest.southside_choice = 2
	guest.southside[4] = 3
	var merged := CoopProgress.merge(host,base,guest)
	check(merged.southside_choice==1 and merged.southside[4]==3,"Co-op discarded an independent quest or overwrote Larry’s choice")
	check(CoopProgress.valid(town,merged,town.day),"Merged Southside progress failed validation")
	var profile: Dictionary = town.capture_progress()
	var balance: float = profile.recycling_cash
	var mask := District.Stories.newly_done(host.southside,merged.southside)
	district.settle_profile(profile,mask)
	district.settle_profile(profile,mask)
	check(is_equal_approx(profile.recycling_cash,balance+3.0),"The connected profile did not receive exactly one quest payment")
	clean.erase("southside")
	check(town.valid_saved_progress(clean),"Old saves without Southside data were rejected")
	district.restore(clean.get("southside",{}))
	check(district.paid==0 and district.steps.count(0)==District.Stories.QUESTS.size(),"Legacy save defaults did not clear Southside")
	print("Southside checks finished with %d failure(s)" % failed)
	town.queue_free()
	await process_frame
	quit(1 if failed else 0)
