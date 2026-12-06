extends SceneTree

const Game := preload("res://Main.tscn")
const Session := preload("res://LanCoopSession.gd")
const Coop := preload("res://LanCoop.gd")
const GameScript := preload("res://Main.gd")
const Activities := preload("res://TownActivities.gd")
const Appearance := preload("res://AppearanceMenu.gd")
const Economy := preload("res://TownEconomy.gd")
const Pod := preload("res://EscapePod.gd")
const Lot := preload("res://HomeLot.gd")
const PodQuest := preload("res://PartnerPodQuest.gd")
const Trips := preload("res://ResidentTrips.gd")
const HOST_SAVE := "user://local_coop_test_host.cfg"
const GUEST_SAVE := "user://local_coop_test_guest.cfg"

var failures := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, explanation: String):
	if not condition:
		failures += 1
		printerr(explanation)

func make_world(solo_position: Vector3, path: String) -> Node3D:
	var game := Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.save_slots.path = path
	game.apply_save_menu_choice(game.save_defaults)
	game.alien.show()
	game.teleport_player(solo_position)
	game.follow_player(1.0)
	return game

func cycle(host: Node3D, guest: Node3D, frames: int):
	for i in range(frames):
		host._process(.02)
		if i%2==0: guest._process(.04)
		await create_timer(.012).timeout

func touch_joystick(game: Node3D, pressed: bool, offset: Vector2 = Vector2.ZERO):
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = pressed
	touch.position = game.stick_base.get_global_rect().get_center()+offset
	game._input(touch)

func choose(game: Node3D, label: String):
	for button: Button in game.technology.actions.find_children("*","Button",true,false):
		if button.text==label:
			button.pressed.emit()
			return
	check(false,"Missing choice: "+label)

func check_yard(game: Node3D, site: Vector3, footprint: Rect2, fences: Array[Rect2]):
	check(fences.size()==5 and game.cleared_yards.has(site),"The claimed lot did not get its cleared, fenced yard")
	var gate := Vector3(footprint.get_center().x,0,Lot.yard_bounds(site).end.y)
	for offset in [-2.5,2.5]:
		var rail := gate+Vector3(offset,0,0)
		check(game.world_blocked(rail,rail+Vector3(0,0,1.0)),"The player can walk through the fence")
	var entrance := gate+Vector3(0,0,.8)
	var doorway := Vector3(gate.x,0,footprint.end.y+.4)
	var reached: Vector3 = game.solid_walk(entrance,doorway-entrance)
	check(reached.distance_to(doorway)<.1,"The front gate did not lead to the tent entrance")

func place_yard_test_trees(game: Node3D, site: Vector3) -> Array[Vector3]:
	var trees: Array[Vector3] = [site+Vector3(4.6,0,3.6),site+Vector3(7.6,0,3.6)]
	var heights: Array[float] = [.24,.24]
	game.build_tree_grove(trees,heights)
	for tree in trees:
		check(game.world_blocked(tree,Vector3.INF) and not game.cover_is_clear(tree,.10),"A test tree did not start with cover and collision")
	return trees

func check_clearing(game: Node3D, trees: Array[Vector3]):
	var yard: Vector3 = Coop.Lots.yard_at(trees[0])
	for tree_batch: Dictionary in game.yard_trees.get(yard,[]):
		for node: Node3D in tree_batch.nodes:
			check(not node.visible,"A tree still renders inside a claimed yard")
	check(not game.world_blocked(trees[0],Vector3.INF) and game.cover_is_clear(trees[0],.10),
		"The cleared tree still has collision or blocks ground items")
	check(game.world_blocked(trees[1],Vector3.INF) and not game.cover_is_clear(trees[1],.10),
		"Claiming a tent removed a tree outside the property")

func check_partner_pod_quest(host: Node3D, guest: Node3D):
	var quest: PodQuest = host.pod_link
	var pod: Pod = host.escape_pod
	var lot: int = host.coop_player_two.lot
	var id: int = host.technology.goals.pod_link_quest()
	host.starter_home = true
	host.lot.rebuild()
	pod.sync_surface()
	while not quest.rare_morning(host.day+1,lot): host.apply_day_advance()
	host.day_time = PodQuest.CALL_TIME+.1
	check(not quest.advance_visit(.02) and not host.technology.goals.known(id),"The rare quest triggered on an ordinary day")
	host.apply_day_advance()
	host.day_time = PodQuest.CALL_TIME+.1
	check(quest.advance_visit(.02) and quest.visit!=null,"Player 2 didn't leave their lot on the rare quest morning")
	if quest.visit==null: return
	var from: Vector3 = quest.visitor.position
	check(from.distance_to(quest.host_front())>80.0,"The quest giver appeared at the host's tent without walking")
	for i in range(600):
		host.clock += .1
		quest.advance_visit(.1)
		if Trips.at_destination(quest.visit): break
	check(Trips.at_destination(quest.visit) and quest.visitor.position.distance_to(quest.host_front())<.2,
		"The offline friend got stuck on the way to the host's tent")
	check(not host.technology.goals.known(id),"The quest was discovered before talking to the visitor")
	host.teleport_player(quest.host_front()+Vector3(0,0,.8))
	host._process(.016)
	check(quest.invitation.visible and host.town_activities.button.text=="Talk to Player 2","Player 2 didn't call over the host")
	host.town_activities.button.pressed.emit()
	choose(host,"Follow the signal")
	check(host.technology.goals.known(id) and host.technology.goals.objective_details(id).at==PodQuest.SHELTER_AT,
		"The accepted quest didn't appear at the old bus shelter in the log")
	host.technology.close_panel()
	host.teleport_player(PodQuest.SHELTER_AT)
	host._process(.016)
	host.town_activities.button.pressed.emit()
	check(quest.step==PodQuest.Step.PIER,"The bus receipt didn't reveal the pier")
	host.technology.close_panel()
	var underway: Dictionary = host.capture_progress()
	check(host.valid_saved_progress(underway),"The quest couldn't be saved in progress")
	host.apply_save_menu_choice(underway)
	check(quest.step==PodQuest.Step.PIER,"Reloading lost the accepted quest")
	host.teleport_player(PodQuest.PIER_AT+Vector3(0,0,-.7))
	host._process(.016)
	host.town_activities.button.pressed.emit()
	choose(host,"Long beep")
	check(quest.step==PodQuest.Step.PIER and quest.tones_played==0,"A wrong code opened the receiver")
	choose(host,"Short beep")
	choose(host,"Short beep")
	choose(host,"Long beep")
	check(quest.step==PodQuest.Step.PARCEL,"Correct tones didn't reveal the parcel")
	host.technology.close_panel()
	var access := quest.partner_access()
	host.teleport_player(access+Vector3(0,0,.65))
	host._process(.016)
	host.town_activities.button.pressed.emit()
	check(quest.step==PodQuest.Step.WORKBENCH and not quest.linked(),"Picking up the parcel skipped the console or failed to move the quest forward")
	host.technology.close_panel()
	pod.enter()
	var approach := Pod.TELEPORT_TUBE+Vector3(0,0,1.04)
	check(not pod.room_floor_open(Pod.TELEPORT_TUBE),"The locked tube was available before building the key")
	var console := Pod.WORKSTATION+Vector3(0,0,.3)
	host.teleport_player(Pod.ORIGIN+console)
	pod.update_room(0.0)
	check(pod.station.text=="Open ship repair","The quest interfered with access to standard ship repair")
	pod.station.pressed.emit()
	choose(host,"Assemble Pod Link Key")
	check(quest.linked() and host.hat_owned.count(PodQuest.HAT)==1,"The quest didn't award its cap and unique key")
	quest.assemble()
	check(host.hat_owned.count(PodQuest.HAT)==1,"Reactivating the console duplicated the cap")
	host.technology.close_panel()
	host.technology.show_pack()
	check(host.technology.description.text.contains(PodQuest.KEY_NAME),"The key didn't appear in the pack")
	host.technology.close_panel()
	host.finish_pod_recall()
	pod.update_room(0.0)
	check(not pod.visiting_partner and not pod.station.visible,"A normal recall immediately prompted a second teleport")
	host.teleport_player(Pod.ORIGIN+approach)
	pod.update_room(0.0)
	check(not pod.station.visible,"Standing outside the tube offered travel")
	host.teleport_player(Pod.ORIGIN+pod.walk_in_room(approach,Vector3(0,0,-1.04)))
	pod.update_room(0.0)
	check(pod.station.visible and pod.station.text=="Travel to Player 2’s pod","Walking into the tube didn't offer Player 2's pod")
	pod.station.pressed.emit()
	pod.update_room(0.0)
	check(pod.visiting_partner and not pod.station.visible,"Travel landed in the wrong pod or immediately offered a return")
	host.teleport_player(Pod.ORIGIN+approach)
	pod.update_room(0.0)
	host.teleport_player(Pod.ORIGIN+Pod.TELEPORT_TUBE)
	pod.update_room(0.0)
	check(pod.station.text=="Travel to your pod" and pod.station.visible,"The visiting tube wasn't linked back home")
	pod.station.pressed.emit()
	check(not pod.visiting_partner,"The return tube didn't lead to the host's pod")
	host.teleport_player(Pod.ORIGIN+approach)
	pod.update_room(0.0)
	host.teleport_player(Pod.ORIGIN+Pod.TELEPORT_TUBE)
	pod.update_room(0.0)
	pod.station.pressed.emit()
	var linked_save: Dictionary = host.capture_progress()
	check(host.valid_saved_progress(linked_save),"Saving inside Player 2's pod failed validation")
	host.apply_save_menu_choice(linked_save)
	check(pod.visiting_partner and quest.linked() and host.hat_owned.has(PodQuest.HAT),"The link, visiting pod or cap was lost on reload")
	pod.use_door()
	check(host.alien.position.distance_to(access)<.1,"Leaving the other pod teleported the host away from Player 2's lot")
	pod.update_outside()
	pod.door.pressed.emit()
	check(pod.visiting_partner,"The surface hatch didn't reopen Player 2's pod")
	pod.use_door()
	check(host.lan_coop.host_room("127.0.0.1"),"Couldn't reopen the room to verify shared pod travel")
	guest.lan_coop.session.join("127.0.0.1",host.lan_coop.session.code)
	await cycle(host,guest,32)
	check(guest.lan_coop.is_guest() and guest.pod_link.linked(),"The unlocked link didn't reach the returning guest")
	var guest_pod: Pod = guest.escape_pod
	guest.finish_pod_recall()
	guest.teleport_player(Pod.ORIGIN+approach)
	guest_pod.update_room(0.0)
	guest.teleport_player(Pod.ORIGIN+Pod.TELEPORT_TUBE)
	guest_pod.update_room(0.0)
	check(guest_pod.station.visible and guest_pod.station.text=="Travel to Player 1’s pod","The guest tube didn't offer the host's pod")
	guest_pod.station.pressed.emit()
	guest_pod.use_door()
	check(guest.alien.position.distance_to(guest.pod_link.partner_access())<.1,"The guest pod link didn't land at the host's lot")
	guest.lan_coop.finish_leave()

func check_offline_visit(host: Node3D):
	var buddy: Coop.OfflineResident = host.lan_coop.offline_resident
	if not is_instance_valid(buddy.actor):
		check(false,"Player 2 did not become a resident after disconnecting")
		return
	var original_time: float = host.day_time
	var original_position: Vector3 = host.alien.position
	var profile: Dictionary = host.coop_player_two.character.duplicate(true)
	check(buddy.has_tent and buddy.porch.distance_to(Coop.Lots.SITES[0])<7.0,"The offline resident did not live at the saved east lot")
	var rig: Node3D = buddy.actor.get_meta("gobkit_character",null)
	if is_instance_valid(rig):
		var tint: Color = rig.wardrobe.get_shader_parameter("color_1")
		check(rig.get_meta("preset_index")==profile.appearance_preset and rig.hat_mount.get_child_count()==1
			and tint.is_equal_approx(Appearance.COLORS[0][Economy.OUTFITS[0][2]]),"The offline avatar lost its saved preset, outfit or hat")
	host.day_time = 20.0
	host.teleport_player(buddy.porch+Vector3(0,0,1.9))
	host._process(.02)
	check(host.town_activities.button.visible and host.town_activities.button.text=="Hang out with Player 2",
		"Approaching the offline friend did not offer a visit")
	host.town_activities.button.pressed.emit()
	check(host.technology.panel.visible and host.technology.panel.heading.text=="Player 2","The offline visit did not open")
	for button: Button in host.technology.actions.get_children():
		if button.text=="Take a walk":
			button.pressed.emit()
			break
	check(buddy.walk_until>host.clock,"The offline friend did not agree to take a walk")
	var at := buddy.actor.position
	host.teleport_player(buddy.porch+Vector3(0,0,6.0))
	for step in range(14): host._process(.05)
	check(buddy.actor.position.z>at.z+1.0,"The offline friend did not walk with the player")
	host.teleport_player(buddy.porch+Vector3(0,0,30.0))
	host._process(.02)
	check(buddy.walk_until==0.0,"The offline friend followed beyond their neighborhood")
	host.day_time = host.CIVILIAN_EVENING+1.0
	for step in range(55): buddy.advance(.07)
	check(not buddy.actor.visible and buddy.actor.position.distance_to(buddy.porch)<.25,"The offline friend did not return home by night")
	check(host.coop_player_two.character==profile,"Hanging out changed the guest’s saved profile")
	host.day_time = original_time
	host.teleport_player(original_position)

func run():
	DirAccess.remove_absolute(HOST_SAVE)
	DirAccess.remove_absolute(GUEST_SAVE)
	var host := make_world(Vector3(130,0,28),HOST_SAVE)
	var guest := make_world(Vector3(9,0,-4),GUEST_SAVE)
	host.day = 4
	host.day_time = 37.5
	host.rain_today = true
	host.starter_home = true
	host.lot.rebuild()
	host.escape_pod.sync_surface()
	host.recycling_cash = 39.0
	host.fishing_bait = 3
	host.town_activities.state.dog = Activities.Dog.SEARCH
	host.technology.goals.discover(host.technology.goals.DOG_CASE)
	host.plaza_market_story.advance(host.day,host.day_time)
	guest.day = 23
	guest.town_activities.state.porch_day = 22
	guest.neith.trade_day = 22
	guest.recycling_cash = 71.5
	guest.hat_owned.append(3)
	guest.equip_hat(3)
	guest.plaza_market_story.advance(guest.day,guest.day_time)
	var guest_solo: Dictionary = guest.capture_progress()
	check(guest.save_progress(true),"Guest solo save could not be written")
	var host_lan: Coop = host.lan_coop
	var guest_lan: Coop = guest.lan_coop
	check(host.can_start_coop() and guest.can_start_coop(),"Outdoor co-op must be accessible")
	host_lan.open(host.can_start_coop())
	guest_lan.open(guest.can_start_coop())
	host_lan.lot_picker.select(0)
	check(host_lan.host_room("127.0.0.1"),"Host did not bind")
	var code := host_lan.session.code
	var local_search := PacketPeerUDP.new()
	check(local_search.bind(0,"127.0.0.1") == OK,"Test could not bind discovery probe")
	local_search.set_dest_address("127.0.0.1",Session.DISCOVERY_PORT)
	local_search.put_packet(Session.DISCOVERY_QUERY.to_ascii_buffer())
	await cycle(host,guest,8)
	check(local_search.get_available_packet_count() > 0,"Host discovery did not reply")
	local_search.close()
	guest_lan.address_field.text = "127.0.0.1"
	guest_lan.code_field.text = "000000" if code != "000000" else "000001"
	guest_lan.join_button.pressed.emit()
	await cycle(host,guest,16)
	check(guest_lan.session.state == Session.State.IDLE and guest_lan.session.notice.contains("code"),"Wrong room code was not rejected")
	check(host_lan.session.state == Session.State.HOSTING,"Wrong code interrupted the lobby")
	await create_timer(.8).timeout
	await cycle(host,guest,8)
	guest_lan.code_field.text = code
	guest_lan.join_button.pressed.emit()
	await cycle(host,guest,32)
	if not host_lan.playing() or not guest_lan.playing():
		check(false,"The two game worlds did not connect: "+guest_lan.session.notice)
		quit(1)
		return
	check(guest.escape_pod.crash_time>=0.0 and guest.escape_pod.hole()==Coop.Lots.SITES[0],"Player 2 did not crash at the selected east lot")
	check(host.alien.position.distance_to(Vector3(130,0,28))<.1,"Hosting moved Player 1")
	check(guest.cash_cents()==0 and guest.fishing_bait==0 and guest.hat_owned.is_empty(),"Player 2 inherited money or items")
	check(not is_instance_valid(host_lan.offline_resident.actor),"A second copy of the live guest appeared")
	check(not guest.starter_home and guest.appearance_preset==1,"Player 2 did not start as a fresh character")
	check(guest.day==host.day and guest.rain_today==host.rain_today,"Guest did not join the host's calendar and weather")
	check(not host.plaza_market_story.stances.is_empty() and guest.plaza_market_story.snapshot()==host.plaza_market_story.snapshot(),
		"The existing town dispute did not reach Player 2")
	check(guest.technology.goals.known(guest.technology.goals.DOG_CASE),"Existing quest discovery did not reach Player 2")
	var host_resident: Node3D = host.local_residents[0]
	var guest_resident: Node3D = guest.local_residents[0]
	host_resident.position = Vector3(-6,0,62)
	guest_resident.position = Vector3(18,0,68)
	host_resident.show()
	guest_resident.show()
	await cycle(host,guest,4)
	check(not host_resident.visible and not guest_resident.visible,"Solo residents appeared in the shared plaza")
	guest.escape_pod.skip.pressed.emit()
	check(guest.escape_pod.inside,"Skipping the new crash did not open the guest pod")
	guest.escape_pod.use_door()
	check(guest.alien.position.distance_to(guest.escape_pod.surface_exit())<.05,"Guest hatch exited at the wrong lot")
	check(not guest.world_blocked(guest.alien.position,Vector3.INF),"The crash exit intersects an obstacle")
	guest.house_co_owner.close_greeting()
	await cycle(host,guest,24)
	check(host_lan.remote.visible and guest_lan.remote.visible,"The two avatars did not appear outdoors")
	var guest_start: Vector3 = guest.alien.position
	touch_joystick(guest,true,Vector2(0,55))
	await cycle(host,guest,18)
	check(host_lan.remote.position.distance_to(guest_start)>.35,"The host did not see the guest move while the joystick was held")
	touch_joystick(guest,false)
	await cycle(host,guest,20)
	check(host_lan.remote.position.distance_to(guest.alien.position)<.1,"The guest did not stop on the host's screen")

	var east: Vector3 = Coop.Lots.SITES[0]
	var guest_trees := place_yard_test_trees(guest,east)
	var host_trees := place_yard_test_trees(host,east)
	check(guest.lot.fences.is_empty() and host_lan.lots.other_fences.is_empty(),"The unclaimed crash lot had a fence")
	check_yard(host,Pod.HOLE,host.lot.footprint(),host.lot.fences)
	var guest_scale: Vector3 = guest.alien.scale
	guest.enter_business_room(GameScript.ShopLife.Venue.HOUSE_CO)
	guest.open_business_catalog()
	check(guest.claim_starter_home(),"Player 2 could not claim their tent at House Co")
	check_yard(guest,east,guest.lot.footprint(),guest.lot.fences)
	check_clearing(guest,guest_trees)
	check(guest.alien.scale==guest_scale and guest.appearance_preset==1,"Claiming a property changed Player 2’s skin or scale")
	check(not guest.buy_house_product(0),"Player 2 bought a house upgrade on Player 1's balance")
	var area: int = guest.resident_life.Reputation.area_at(guest.alien.position)
	var host_before_recycling: Dictionary = host.resident_life.neighborhood_reputation.snapshot()
	guest.collected_litter = [0,0,0,30]
	guest.cash_out_recycling()
	var starting_money: int = guest.cash_cents()
	check(starting_money>0 and host.cash_cents()==3900,"Recycling did not pay just the guest")
	check(guest.resident_life.neighborhood_reputation.awaiting(area)==1
		and host.resident_life.neighborhood_reputation.snapshot()==host_before_recycling,
		"Player 2 recycling reputation was missing or credited to the host")
	check(not guest.resident_life.credit_recycling(),"Player 2 could earn recycling reputation twice on the same day")
	check(guest.buy_house_product(0),"Player 2 could not purchase a tent upgrade")
	check(guest.cash_cents()<starting_money and not host.house_owned.has(0),"A tent upgrade affected the other player")
	check(guest.buy_house_product(30),"Player 2 could not install a porch upgrade")
	guest.collected_litter = [0,0,3,2]
	guest.lot.add_path()
	guest.lot.add_lamp()
	guest.town_activities.state.lantern_on = false
	check(guest.lot.fixtures==(Lot.PATH|Lot.LANTERN) and guest.lot.porch_light!=null,"Player 2 could not upgrade the path and lantern")
	guest.close_shop_computer()
	guest.leave_business_room()
	guest.teleport_player(guest.alien_home)
	check(guest.lot.footprint().get_center().distance_to(Vector2(126,22))<1.0,"The guest tent is not on the selected lot")
	check(guest.world_blocked(Coop.Lots.SITES[0],Vector3.INF),"The guest tent is missing its solid footprint")

	host.town_activities.state.borrow = Activities.Borrow.RETURN
	guest.fishing_bait = 8
	await cycle(host,guest,32)
	check(guest.town_activities.state.borrow==Activities.Borrow.RETURN,"Host quest progress did not reach Player 2")
	var before: int = guest.cash_cents()
	guest.teleport_player(Activities.BORROW_START+Vector3(0,0,1.2))
	guest.town_activities.finish_borrow(true)
	check(guest.world_cutscenes.active() and not host.world_cutscenes.active(),
		"The compass handoff did not stay on the turn-in player’s screen")
	await cycle(host,guest,32)
	check(guest.world_cutscenes.active(),"The co-op sync interrupted the guest’s handoff")
	guest.world_cutscenes.skip.pressed.emit()
	check(host.town_activities.state.borrow==Activities.Borrow.DONE and host.town_activities.state.borrow_truth,"Guest quest completion did not reach the host")
	check(guest.cash_cents()==before+200 and host.cash_cents()==3900,"Quest cash was missing, duplicated or shared")
	check(guest.fishing_bait==8 and host.fishing_bait==3,"Items crossed profiles")
	check(host_lan.lots.other_state.tent,"The host did not see Player 2’s tent")
	check_yard(host,east,host_lan.lots.other_bounds,host_lan.lots.other_fences)
	check_clearing(host,host_trees)
	var remote_yard: Node3D = host_lan.lots.other
	var guest_lights := remote_yard.find_children("*","OmniLight3D",true,false)
	check(guest_lights.size()==1 and not guest_lights[0].visible and host_lan.lots.other_state.installed.get(6)==30,
		"The host did not see Player 2’s outdoor upgrades and lantern setting")
	check(host.world_blocked(Coop.Lots.SITES[0],Vector3.INF),"The partner tent does not block walking")

	host.town_activities.state.shift = Activities.Shift.TAB
	await cycle(host,guest,30)
	var host_before: int = host.cash_cents()
	var guest_before: int = guest.cash_cents()
	host.town_activities.finish_shift(true)
	guest.town_activities.finish_shift(false)
	await cycle(host,guest,32)
	check(host.cash_cents()==host_before+500 and guest.cash_cents()==guest_before,"Concurrent quest turn-ins paid twice")
	check(host.town_activities.state.tab==1 and guest.town_activities.state.tab==1,"Concurrent quest choices disagreed")

	host.adventure.clues |= host.adventure.bit(host.adventure.Site.RANGER_STATION)
	guest.adventure.clues |= guest.adventure.bit(guest.adventure.Site.BOG_FIRST_TAG)
	await cycle(host,guest,32)
	check(host.adventure.clues==guest.adventure.clues and host.adventure.saw(host.adventure.Site.BOG_FIRST_TAG)
		and guest.adventure.saw(guest.adventure.Site.RANGER_STATION),"Concurrent story discoveries were lost")

	host.teleport_player(host.TownLegacy.COMMUNITY_DESK)
	host.town_legacy.accept_legend(0)
	host.technology.close_panel()
	await cycle(host,guest,30)
	var legend: int = guest.technology.goals.LEGEND_START
	check(guest.technology.goals.known(legend),"A legendary quest accepted by the host did not reach Player 2")
	host.town_legacy.state.legend_steps[0] = host.TownLegacy.LEGENDS[0].sites.size()
	await cycle(host,guest,30)
	var guest_before_legend: int = guest.cash_cents()
	var host_before_legend: int = host.cash_cents()
	guest.teleport_player(guest.town_legacy.legend_sites[0][-1].position)
	guest.town_legacy.finish_chapter(0)
	guest.technology.close_panel()
	await cycle(host,guest,30)
	check(guest.technology.goals.finished(legend) and host.technology.goals.finished(legend),"Legend completion did not reach both players")
	check(guest.cash_cents()==guest_before_legend+int(host.TownLegacy.LEGENDS[0].reward)
		and host.cash_cents()==host_before_legend,"The legendary quest reward went to the wrong player")

	host.adventure.recovered = host.adventure.PART_MASK
	host.adventure.installed = host.adventure.PART_MASK
	host.adventure.ending = host.adventure.Ending.EARTH
	await cycle(host,guest,30)
	check(guest.adventure.ending==host.adventure.Ending.EARTH,"The host's story ending did not reach Player 2")

	# Southside shares job rewards with everyone in the room at completion.
	host.southside.steps[4] = 2
	await cycle(host,guest,30)
	var district_host: int = host.cash_cents()
	var district_guest: int = guest.cash_cents()
	guest.enter_business_room(GameScript.ShopLife.Venue.NO_REFUNDS)
	guest.teleport_player(guest.business_rooms[guest.active_business].position+Vector3(0,0,-.52))
	guest.shop_life.indoors_update()
	guest.shop_life.open_counter()
	guest.southside.advance_job(4,2,2,0)
	guest.leave_business_room()
	await cycle(host,guest,32)
	check(host.southside.steps[4]==3 and guest.southside.steps[4]==3
		and host.cash_cents()==district_host+300 and guest.cash_cents()==district_guest+300,
		"Guest’s Southside job did not pay both players once")
	district_host = host.cash_cents()
	district_guest = guest.cash_cents()
	host.southside.steps[5] = 1
	host.enter_business_room(GameScript.Southside.FIRST_VENUE+5)
	host.teleport_player(host.business_rooms[host.active_business].position+Vector3(0,0,-.52))
	host.shop_life.indoors_update()
	host.shop_life.open_counter()
	host.southside.advance_job(5,1,0,0)
	host.leave_business_room()
	await cycle(host,guest,32)
	check(guest.southside.steps[5]==2 and host.cash_cents()==district_host+350 and guest.cash_cents()==district_guest+350,
		"Host’s Southside job did not pay both players once")

	var extra := Session.new()
	extra.join("127.0.0.1",code)
	for i in range(18):
		extra.tick()
		await cycle(host,guest,1)
	check(extra.state != Session.State.PLAYING and host_lan.session.state == Session.State.PLAYING,"A third player could join")
	extra.stop()

	var played_day: int = host.day
	guest.advance_alien_day()
	await cycle(host,guest,28)
	check(host.day==played_day+1 and guest.day==host.day,"Guest sleep did not advance the shared world once")
	host.day_time = host.plaza_market_story.DECISION_TIME+.1
	await cycle(host,guest,30)
	check(host.plaza_market_story.plan!=host.plaza_market_story.Plan.PENDING
		and guest.plaza_market_story.snapshot()==host.plaza_market_story.snapshot(),"The market decision did not reach Player 2")
	var guest_cash: int = guest.cash_cents()
	guest.set_appearance_preset(4)
	guest.hat_owned.append(3)
	guest.equip_hat(3)
	guest.town_economy.outfits |= 1
	guest.town_economy.equip(0)
	await cycle(host,guest,30)
	guest_lan.leave_room()
	await cycle(host,guest,50)
	check(host_lan.session.state==Session.State.HOSTING and not guest_lan.playing(),"Leaving did not reopen the host’s room")
	check_offline_visit(host)
	var offline_cash: float = host.coop_player_two.character.recycling_cash
	host.southside.steps[6] = 2
	host.teleport_player(GameScript.Southside.site_at(10))
	host.technology.open_panel("Swap stalls","","")
	host.southside.advance_job(6,2,10,0)
	host.technology.close_panel()
	check(host.southside.steps[6]==3 and host.coop_player_two.character.recycling_cash==offline_cash,
		"A Southside job paid the disconnected profile")
	# The guest’s outdoor clock can tick after returning to solo mode.
	var solo_after: Dictionary = guest.capture_progress()
	solo_after.day_time = guest_solo.day_time
	check(solo_after==guest_solo,"Co-op leaked into the guest’s solo character")
	var guest_disk: Dictionary = guest.save_slots.newest(guest.save_slots.read(guest.valid_saved_progress))
	check(not guest_disk.is_empty() and guest_disk.progress==guest_solo,"Co-op overwrote the guest’s solo save on disk")
	var host_disk: Dictionary = host.save_slots.newest(host.save_slots.read(host.valid_saved_progress))
	check(not host_disk.is_empty(),"The host’s co-op checkpoint was not written")
	if host_disk.is_empty():
		quit(1)
		return
	check(host_disk.progress.coop_player_two.character.fishing_bait==8,"The host save did not contain Player 2’s items")
	# Old saves record the tent and upgrades with no separate yard marker.
	host.apply_save_menu_choice(host_disk.progress)
	check_yard(host,east,host_lan.lots.other_bounds,host_lan.lots.other_fences)
	check_clearing(host,host_trees)
	check(host.coop_player_two.lot==0 and host.coop_player_two.landed,"Reloading lost the original crash lot")
	check(is_instance_valid(host_lan.offline_resident.actor),"Loading the host's save didn't bring the offline friend back")
	check(host_lan.host_room("127.0.0.1"),"Host could not reopen the saved room")
	guest_lan.session.join("127.0.0.1",host_lan.session.code)
	await cycle(host,guest,36)
	check(guest_lan.playing() and guest.escape_pod.crash_time<0.0 and guest.starter_home,"Resuming replayed the crash or reset Player 2")
	check(not is_instance_valid(host_lan.offline_resident.actor),"Rejoining left an offline copy of Player 2")
	check(guest.cash_cents()==guest_cash and guest.fishing_bait==8 and guest.house_owned.has(0),"Guest progress did not survive reloading the host save")
	check_yard(guest,east,guest.lot.footprint(),guest.lot.fences)
	check_clearing(guest,guest_trees)
	check(guest.house_installed.get(6)==30 and guest.lot.fixtures==(Lot.PATH|Lot.LANTERN)
		and not guest.lot.porch_light.visible and guest.appearance_preset==4,
		"Player 2 lost outdoor upgrades, the lantern setting or their appearance after rejoining")
	check(guest.resident_life.neighborhood_score(area)==1 and guest.resident_life.last_recycle_day==played_day,
		"Player 2 recycling reputation or its daily limit was lost on rejoining")
	check(guest.town_activities.state.borrow==Activities.Borrow.DONE,"Shared quest progress was lost on reload")
	check(guest.technology.goals.finished(legend) and guest.adventure.ending==host.adventure.Ending.EARTH,
		"Legend progress or the shared ending was lost on reload")
	host_resident.position = Vector3(-6,0,62)
	host_resident.show()
	host_lan.hide_solo_plaza_residents()
	check(not host_resident.visible,"The plaza resident was visible before leaving co-op")
	host_lan.leave_room()
	await cycle(host,guest,50)
	check(not host_lan.playing() and not guest_lan.playing() and host_lan.session.state==Session.State.IDLE,"Closing the room did not disconnect both players")
	check(host_resident.visible,"The plaza resident stayed hidden after co-op ended")

	host.apply_save_menu_choice(host.save_defaults)
	check(not is_instance_valid(host_lan.offline_resident.actor),"An offline friend followed the host into an unrelated save")
	check(host_lan.lots.other_fences.is_empty() and host.world_blocked(host_trees[0],Vector3.INF),
		"The old guest yard or its clearing leaked into a different save")
	host.escape_pod.reset()
	host.alien.show()
	host_lan.lot_picker.select(1)
	check(host_lan.host_room("127.0.0.1"),"Host could not start a fresh west-lot room")
	guest.escape_pod.start_crash()
	guest_lan.open(guest.can_join_coop())
	check(guest_lan.host_button.disabled and guest_lan.join_button.is_visible_in_tree(),"A new player could not open Join during the solo intro")
	guest_lan.session.join("127.0.0.1",host_lan.session.code)
	await cycle(host,guest,28)
	check(guest.escape_pod.crash_time>=0.0 and guest.escape_pod.hole()==Coop.Lots.SITES[1],"The west-lot option did not place a new guest at the other lot")
	guest.escape_pod.skip.pressed.emit()
	guest.escape_pod.use_door()
	check(not guest.world_blocked(guest.alien.position,Vector3.INF),"The west-lot exit intersects an obstacle")
	guest.house_co_owner.close_greeting()
	guest.enter_business_room(GameScript.ShopLife.Venue.HOUSE_CO)
	guest.open_business_catalog()
	check(guest.claim_starter_home(),"Player 2 could not claim the west starter lot")
	check_yard(guest,Coop.Lots.SITES[1],guest.lot.footprint(),guest.lot.fences)
	guest.close_shop_computer()
	guest.leave_business_room()
	var antenna: int = host.adventure.Part.ANTENNA
	for day in range(3): host.apply_day_advance()
	await cycle(host,guest,30)
	check(guest.day==host.day and not guest.adventure.lead_available(antenna),"Joining co-op opened a later ship quest before the host event")
	host.adventure.chapters.flags |= host.adventure.Chapters.SETTLED
	await cycle(host,guest,30)
	check(guest.adventure.lead_available(antenna) and not guest.technology.goals.known(antenna),
		"Player 2 missed the host’s relay test or discovered its quest automatically")
	guest.teleport_player(guest.adventure.event_scenes.event_position(antenna,false))
	await cycle(host,guest,6)
	check(guest.world_cutscenes.active() and not host.world_cutscenes.active(),"The event did not play only for the guest who approached it")
	if guest.world_cutscenes.active(): guest.world_cutscenes.skip.pressed.emit()
	check(guest.adventure.event_scenes.seen&(1<<antenna) and not host.adventure.event_scenes.seen&(1<<antenna),
		"The guest’s watched event changed the host’s event history")
	var stabilizer: int = host.adventure.Part.STABILIZER
	var chapters = host.adventure.chapters
	chapters.flags |= host.adventure.Chapters.FOG_RELEASED
	host.area51.fog_known = true
	await cycle(host,guest,30)
	check(guest.adventure.chapters.fog_active(),"The host’s town fog did not sync to the guest")
	var cases = host.adventure.casebook
	cases.write_state(cases.graywater_case,{"evidence":3,"step":1,"choice":-1})
	chapters.flags |= host.adventure.Chapters.FILE_COPIED
	host.adventure.recovered |= 1<<host.adventure.Part.COMPUTER
	await cycle(host,guest,30)
	check(not guest.adventure.chapters.fog_active() and guest.adventure.lead_available(stabilizer),
		"Clearing the fog and unlocking salvage did not sync to the guest")
	var route: Array = guest.adventure.FIELD_ROUTES[stabilizer]
	for site: int in route.slice(0,2):
		guest.teleport_player(guest.adventure.sites[site].global_position)
		guest.adventure.show_site(site)
		guest.technology.close_panel()
	guest.teleport_player(guest.adventure.sites[route[2]].global_position)
	guest.adventure.recover_part(route[2],stabilizer)
	if guest.world_cutscenes.active(): guest.world_cutscenes.skip.pressed.emit()
	guest.technology.close_panel()
	await cycle(host,guest,30)
	var ship_quest: int = host.technology.goals.part_quest(stabilizer)
	check(host.adventure.recovered&(1<<stabilizer) and host.technology.goals.known(ship_quest),
		"The guest’s new component and lead did not sync to the host")
	guest_lan.session.stop("Simulated Wi-Fi loss")
	host_lan.session.deadline = 0
	await cycle(host,guest,14)
	check(not host_lan.playing() and not guest_lan.playing(),"The LAN session did not recover from Wi-Fi loss")
	var west_buddy: Coop.OfflineResident = host_lan.offline_resident
	check(is_instance_valid(west_buddy.actor) and west_buddy.porch.distance_to(Coop.Lots.SITES[1])<7.0,
		"After Wi-Fi loss, the friend did not return to the west lot")
	check(guest.escape_pod.crash_time>=0.0,"Leaving did not restore the guest’s unfinished solo intro")
	await check_partner_pod_quest(host,guest)
	host_lan.finish_leave()
	DirAccess.remove_absolute(HOST_SAVE)
	DirAccess.remove_absolute(GUEST_SAVE)
	if failures==0:
		print("PASS: LAN discovery, starter yards, property upgrades, save reloads, shared quests, offline visits, pod travel, and rejoining.")
	quit(0 if failures==0 else 1)
