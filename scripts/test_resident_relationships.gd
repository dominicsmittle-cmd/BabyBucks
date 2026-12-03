extends SceneTree

const GAME := preload("res://Main.tscn")
var failures := 0

func _initialize():
	call_deferred("verify_town")

func check(value: bool, message: String):
	if not value:
		failures += 1
		printerr(message)
	return value

func open_relationship(town: Node3D, id: String) -> bool:
	var social = town.social
	var person: Node3D = social.profiles[id].person
	person.show()
	town.alien.position = person.position + Vector3(0,0,1.1)
	social.start_talk(id)
	if not check(social.stage==social.Stage.CHAT,"Could not talk to "+id): return false
	social.reply(2)
	return check(social.stage==social.Stage.RELATIONSHIP,"Could not open "+id+"'s relationship menu")

func select_action(social, action: String) -> bool:
	var index: int = social.relationship_actions.find(action)
	if not check(index>=0,"Missing relationship choice "+action): return false
	social.reply(index)
	return true

func verify_town():
	var town := GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.escape_pod.crash_time = -1.0
	town.escape_pod.inside = false
	town.starter_home = true
	town.day = 1
	town.day_time = 35
	town.alien.show()
	var social = town.social
	var relationships = social.relationships
	var shop = town.shop_life
	if open_relationship(town,"shop_0"):
		check(not social.relationship_actions.has("discount"),"A stranger was offered Tom's discount")
		social.close_scene()
	shop.flowers = 1
	shop.gifts = 1
	if open_relationship(town,"shop_0") and select_action(social,"gift"):
		social.reply(1)
		check(shop.gifts==0 and shop.flowers==1 and social.opinion("shop_0")==2,"Wrapped gift did not change the correct inventory and friendship")
		social.close_scene()
	if open_relationship(town,"shop_0"):
		check(not social.relationship_actions.has("gift"),"A resident accepted the gift option twice in a day")
		social.close_scene()
	town.day = 2
	if open_relationship(town,"shop_0") and select_action(social,"gift"):
		social.reply(0)
		social.close_scene()
	check(social.is_trusted("shop_0"),"Tom did not remember the two days and gifts")
	shop.active = shop.Venue.GAS
	town.active_business = shop.Venue.GAS
	town.recycling_cash = .96
	shop.visit = shop.Visit.ORDINARY
	shop.panel.show()
	shop.buy("snack",120)
	check(town.cash_cents()==0,"Tom's displayed discount was not charged by checkout")
	shop.close_menu()
	town.active_business = -1

	relationships.meet("shop_1",1)
	social.remember("shop_1","helped",2)
	social.change_opinion("shop_1",2)
	if open_relationship(town,"shop_1") and select_action(social,"errand"):
		social.reply(0)
		check(social.job.get("kind",-1)==social.Job.ERRAND,"Larry did not assign the parcel job")
		town.alien.position = social.ERRAND_SPOT
		social.update_job()
		check(social.job.get("visits",0)==1 and not social.errand_prop.visible,"Parcel pickup did not change the objective")
		var larry: Node3D = social.profiles["shop_1"].person
		town.alien.position = larry.position + Vector3(0,0,1.1)
		social.start_talk("shop_1")
		if check(social.stage==social.Stage.ERRAND,"Larry did not accept the returned parcel"):
			social.reply(0)
			check(social.job.is_empty() and town.cash_cents()==900,"Private errand did not pay once")
		social.close_scene()

	var gate: Vector3 = town.Westwood.FRONT_GATE
	var outside := gate+Vector3(0,0,1)
	var inside := gate+Vector3(0,0,-1)
	check(town.westwood.gate_blocks(outside,inside),"Estate gate admitted an uninvited player")
	relationships.meet("estate_host",1)
	social.remember("estate_host","helped",3)
	if open_relationship(town,"estate_host") and select_action(social,"pass"):
		social.close_scene()
	check(town.westwood.guest_access() and town.can_step_on_land(outside,inside),"Invited guests cannot walk through the front gate")
	town.alien.position = town.Westwood.CACHES[0].position
	town.westwood.collect_cache()
	check(not town.westwood.guest_access(),"Taking estate property did not revoke the guest pass")

	var host: String = social.household_ids[0]
	var resident: Node3D = social.profiles[host].person
	social.intro_id = ""
	social.taken[host] = town.day
	relationships.meet(host,1)
	social.remember(host,"helped",3)
	town.day_time = 67
	var meeting: Vector3 = town.local_routes[social.profiles[host].resident][1]
	resident.position = meeting
	if open_relationship(town,host) and select_action(social,"invite"):
		social.close_scene()
	var saved: Dictionary = social.snapshot()
	check(social.valid_snapshot(saved,town.day),"Relationship save failed validation")
	social.restore(saved)
	town.day += 1
	town.day_time = social.GATHER_START+1.0
	social.update_gathering()
	check(social.party_prop.visible,"Saved get-together did not take place the next afternoon")
	var previous_dvds: int = town.crate_goods[0]
	resident.position = meeting
	if open_relationship(town,host) and select_action(social,"gather"):
		social.close_scene()
	check(relationships.gathering.is_empty() and town.crate_goods[0]==previous_dvds+2,"Get-together did not reward attendance once")
	var prior_build: Dictionary = social.snapshot()
	prior_build.erase("relationships")
	check(social.valid_snapshot(prior_build,town.day),"Previous-build social saves should load")
	print("Living town regression checks finished with ",failures," failures.")
	quit(1 if failures else 0)
