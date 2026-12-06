extends SceneTree

const GAME := preload("res://Main.tscn")
const Life := preload("res://ResidentLife.gd")
const Bonds := preload("res://ResidentBonds.gd")
const Day := preload("res://ResidentDay.gd")
const Trips := preload("res://ResidentTrips.gd")
const Motion := preload("res://ResidentMotion.gd")
const MarketStory := preload("res://PlazaMarketStory.gd")
const Merchant := preload("res://PlazaMerchant.gd")
const StreetScenes := preload("res://TownStreetScenes.gd")

var failures := 0
var town: Node3D

func _initialize():
	call_deferred("run")

func check(value: bool, message: String) -> bool:
	if not value:
		failures += 1
		printerr(message)
	return value

func choose(label: String):
	for button in town.technology.actions.find_children("*","Button",true,false):
		if button is Button and button.text==label:
			button.pressed.emit()
			return
	check(false,"Missing resident dialogue choice: "+label)

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	town.escape_pod.reset()
	town.alien.show()
	town.starter_home = true
	town.lot.rebuild()
	town.day = 3
	town.day_time = 40.0
	var life: Life = town.resident_life
	check(life.residents.size()>30 and life.by_id.size()==life.residents.size(),"Household residents need unique stable IDs")
	check(life.valid_snapshot({},town.day),"Legacy saves need an empty resident state")
	var old_save: Dictionary = town.capture_progress()
	old_save.erase("resident_life")
	old_save.erase("plaza_market_story")
	old_save.erase("street_scenes")
	check(town.valid_saved_progress(old_save),"A previous build's save needs to load")
	await check_greetings(life)
	check_schedules(life)
	check_outings(life)
	check_neighbor_visit(life)
	check_resident_decisions(life)
	check_town_runs_without_player(life)
	check_social_play(life)
	check_weekly_bonds(life)
	check_practical_favors(life)
	check_gestures()
	check_plaza_market(life)
	check_plaza_dispute_followup(life)
	check_street_scenes()
	if failures==0: print("Resident life, reputation, gestures, plaza disputes, street scenes and save checks passed.")
	quit(0 if failures==0 else 1)

func resident_prompt(life: Life):
	var activities = town.town_activities
	activities.begin_prompt_frame()
	life.offer_dialogue()
	activities.finish_prompt_frame()

func tap_resident_prompt(life: Life):
	var activities = town.town_activities
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = activities.button.get_global_rect().get_center()
	click.pressed = true
	root.push_input(click,true)
	check(activities.press_started,"The GUI did not accept the press on the resident prompt")
	resident_prompt(life)
	await process_frame
	click.pressed = false
	root.push_input(click,true)

func check_greetings(life: Life):
	const Reputation := preload("res://ResidentReputation.gd")
	var neighbor := life.residents[0]
	var original := life.snapshot()
	var story: Dictionary = town.town_activities.snapshot()
	var personality := neighbor.personality
	for citizen in life.residents: citizen.actor.hide()
	neighbor.actor.show()
	neighbor.actor.position = Vector3(-8,0,2)
	town.teleport_player(neighbor.actor.position+Vector3(0,0,.8))
	town.adventure.hide_action()
	var activities = town.town_activities
	neighbor.personality = Life.Personality.RESERVED
	resident_prompt(life)
	check(activities.button.text.begins_with("Wave to ") and not life.can_talk(neighbor),"A stranger skipped straight to conversation")
	await process_frame
	await tap_resident_prompt(life)
	check(not town.technology.panel.visible and not life.invited and neighbor.pose==Motion.Pose.AGREE,
		"The reserved neighbor did not acknowledge a tap without opening a conversation")
	neighbor.personality = Life.Personality.WARM
	town.clock += Life.WAVE_COOLDOWN+.1
	resident_prompt(life)
	await tap_resident_prompt(life)
	check(life.invitation.visible and activities.button.text.begins_with("Talk to ") and life.can_talk(neighbor),
		"A welcoming neighbor did not stop and offer to talk")
	check(neighbor.face==town.alien and neighbor.hold_until>town.clock,"The invitation did not turn and hold the resident")
	await tap_resident_prompt(life)
	check(town.technology.panel.visible and town.technology.panel.heading.text==life.display_name(neighbor),
		"The conversation did not open when its second tap spanned two frames")
	choose("Nice to see you")
	check(life.contact(neighbor.id).trust==1,"A friendly reply did not establish familiarity")
	choose("See you around")
	town.clock += Life.WAVE_COOLDOWN+.1
	resident_prompt(life)
	await tap_resident_prompt(life)
	check(life.invitation.text=="Good to see you!","A familiar neighbor did not acknowledge the player before talking")
	await tap_resident_prompt(life)
	check(town.technology.actions.get_child_count()==1,"A second greeting on the same day could farm trust")
	check(town.technology.description.text.begins_with("Good to see you again."),
		"A familiar neighbor repeated their first greeting")
	town.technology.close_panel()

	check(life.credit_recycling() and not life.credit_recycling(),"Recycling should earn reputation only once per day")
	activities.state.borrow = activities.Borrow.RETURN
	activities.finish_borrow(true)
	activities.finish_borrow(true)
	town.technology.close_panel()
	check(life.neighborhood_reputation.awaiting(Reputation.PLAZA)==2 and life.neighborhood_score(Reputation.PLAZA)==0,
		"Mae’s favor did not queue one local reward for tomorrow")
	var saved := life.snapshot()
	life.restore(saved)
	town.technology.robot.show_reputation()
	check(town.technology.panel.visible and town.technology.description.text.contains("+1 tomorrow"),
		"The robot did not show the neighborhood's pending recycling reputation")
	town.technology.close_panel()
	check(life.reputation()==0 and life.contact(neighbor.id).trust==1 and not life.credit_recycling(),
		"Pending reputation, familiarity or the daily limit did not survive reload")
	var far_side := neighbor.actor.position+Vector3(4.2,0,0)
	town.teleport_player(far_side)
	life.look_for_greeting(town.day)
	resident_prompt(life)
	check(life.invited==neighbor and life.invitation.visible and not life.can_talk(neighbor),
		"A friend didn’t wave on approach, or the talk prompt reached too far")
	town.teleport_player(neighbor.actor.position+Vector3(0,0,.8))
	resident_prompt(life)
	check(life.can_talk(neighbor),"Closing the gap didn’t make the friend’s invitation actionable")
	town.day += 1
	life.new_day(town.day)
	check(life.neighborhood_score(Reputation.PLAZA)==2 and life.neighborhood_score(Reputation.STARTER)==1
		and life.neighborhood_score(Reputation.TOWN)==0,"Word of a favor did not spread locally after a night")
	var plaza_neighbor: Life.Resident
	for citizen in life.residents:
		if citizen.neighborhood==Reputation.PLAZA:
			plaza_neighbor = citizen
			break
	check(plaza_neighbor!=null,"No household belongs to the plaza")
	if plaza_neighbor:
		var before := plaza_neighbor.personality
		plaza_neighbor.actor.show()
		plaza_neighbor.actor.position = Vector3(-8,0,2)
		neighbor.actor.hide()
		plaza_neighbor.personality = Life.Personality.CURIOUS
		check(life.contact(plaza_neighbor.id).trust==0 and life.greet_player(plaza_neighbor,town.day),
			"An unfamiliar resident from Mae’s area did not wave first the following day")
		resident_prompt(life)
		check(life.can_talk(plaza_neighbor) and life.invitation.visible,
			"The first greeting did not become a visible conversation")
		plaza_neighbor.personality = before
		plaza_neighbor.actor.hide()
	var legacy := original.duplicate(true)
	legacy.erase("local_reputation")
	legacy.goodwill = 2
	life.restore(legacy)
	check(life.neighborhood_score(Reputation.PLAZA)==4 and life.neighborhood_score(Reputation.STARTER)==2,
		"Older goodwill and completed story favors did not survive migration")
	activities.restore(story)
	town.day = 3
	life.restore(original)
	neighbor.personality = personality
	town.reset_civilian_routes()

func check_schedules(life: Life):
	var personalities := {}
	for citizen in life.residents:
		personalities[citizen.personality] = true
	check(personalities.size()==Life.PROFILE.size(),"The neighborhood is missing a personality")
	var workers := 0
	var rain_shelter := 0
	for citizen in life.residents:
		if life.choose_need(citizen,3,15.0,false)==Life.Need.WORK: workers += 1
		if life.choose_need(citizen,3,15.0,true)==Life.Need.SHELTER: rain_shelter += 1
		check(life.choose_need(citizen,3,39.0,false)==Life.Need.FOOD,"Residents did not schedule a meal")
	check(workers>0 and rain_shelter>0,"Working and weather behavior should vary across personalities")
	var first := life.residents[0]
	var first_index: int = town.local_residents.find(first.actor)
	var start: Vector3 = town.local_routes[first_index][0]
	town.day_time = 0.0
	town.update_local_residents(.8)
	check(not first.actor.visible,"Residents should spend the early morning at home")
	town.day_time = 10.0
	town.rain_today = false
	town.update_local_residents(.8)
	check(first.actor.visible,"The resident never left home")
	first.actor.set_meta("wait",0.0)
	for i in range(20):
		town.clock += .10
		town.update_local_residents(.10)
	check(first.actor.position.distance_to(start)>.4,"The playing scene never moved the household member down its route")
	town.reset_civilian_routes()

func check_outings(life: Life):
	town.day = 4
	town.day_time = 39.0
	town.rain_today = false
	life.new_day(town.day)
	var plaza: Array[Life.Resident] = []
	for citizen in life.residents:
		if citizen.plaza_slot>=0: plaza.append(citizen)
	check(plaza.size()==8,"The four plaza households did not register for outings")
	for citizen in plaza:
		for site in range(Trips.SITES.size()):
			var plan := Trips.plan(citizen.home_route,site,citizen.plaza_slot)
			check(Trips.first_leg_clear(town,plan),"A market-day plaza route enters a solid: %s to %d" % [citizen.id,site])
	var guest := plaza[0]
	var slot: int = town.local_residents.find(guest.actor)
	var anchor := int(guest.home_route.size()/2)
	var at := guest.home_route[anchor]
	town.teleport_player(at+Vector3(0,0,.85))
	town.reset_civilian_routes()
	guest.actor.position = at
	guest.actor.show()
	guest.actor.remove_meta("night_home")
	guest.actor.set_meta("wait",0.0)
	guest.actor.set_meta("waypoint",anchor)
	for i in range(300):
		town.clock += .1
		town.update_local_residents(.1)
		if Trips.at_destination(guest.outing): break
	if check(Trips.at_destination(guest.outing),"The live routine never took a resident to lunch"):
		check(guest.outing.destination==Trips.Destination.LUNCH and guest.actor.position.distance_to(at)>8.0,
			"The resident did not actually walk from the home route to the plaza")
		town.day_time = 93.0
		for i in range(450):
			town.clock += .12
			town.update_local_residents(.12)
			if not guest.actor.visible: break
		check(guest.outing==null and not guest.actor.visible,"An outing prevented the resident from coming home at dusk")
	town.reset_civilian_routes()
	town.day = 3
	town.day_time = 48.0
	life.new_day(town.day)

func check_neighbor_visit(life: Life):
	var visitor: Life.Resident = life.by_id["14/0"]
	var friend: Life.Resident = life.by_id["15/0"]
	visitor.actor.show()
	friend.actor.show()
	var pair := life.relationship_id(visitor.id,friend.id)
	life.relationships[pair] = 2
	town.day_time = 57.0
	visitor.purpose = Life.Need.COMPANY
	var outing := life.choose_visit(visitor)
	if check(outing!=null and outing.destination==Trips.Destination.VISIT,"A resident could not visit a friend on the same sidewalk"):
		var anchor := friend.home_route[int(friend.home_route.size()/2)]
		check(outing.route[-1].distance_to(anchor)<2.0,"The visit did not favor an established friendship")
	town.reset_civilian_routes()
	life.relationships.erase(pair)

func check_resident_decisions(life: Life):
	life.restore({})
	var citizen := life.residents[0]
	var neighbor := life.residents[1]
	var personality := citizen.personality
	var other_personality := neighbor.personality
	citizen.personality = Life.Personality.WARM
	citizen.hunger = .12
	citizen.fatigue = .55
	citizen.mood = 2
	check(life.choose_need(citizen,3,60.0,false)==Life.Need.COMPANY,"A good mood did not favor time with neighbors")
	citizen.mood = -3
	check(life.choose_need(citizen,3,60.0,false)!=Life.Need.COMPANY,"A recent disagreement did not affect the next decision")
	citizen.personality = Life.Personality.ANXIOUS
	citizen.stress = 4
	check(life.choose_need(citizen,4,60.0,true)==Life.Need.SHELTER,"A wary resident pushed through rain and stress")
	citizen.personality = Life.Personality.DISHONEST
	neighbor.personality = Life.Personality.WARM
	life.remember(citizen,Life.Memory.REBUFFED,-1)
	life.share_news(citizen,neighbor,town.day)
	check(life.contact(neighbor.id).get("embellished",false) and not life.open_to_chat(neighbor),
		"A dishonest resident's rumor did not influence an unfamiliar neighbor")
	var acquaintance := life.residents[2]
	life.remember(acquaintance,Life.Memory.MET,1)
	life.share_news(citizen,acquaintance,town.day)
	check(life.contact(acquaintance.id).heard==Life.Memory.NONE,"A resident believed gossip over their own experience")
	var saved := life.snapshot()
	life.restore(saved)
	check(life.contact(neighbor.id).get("embellished",false),"A rumor lost its source's embellishment on reload")
	var market_resident: Life.Resident
	for candidate in life.residents:
		if candidate.plaza_slot>=0 and candidate.job==Day.Job.SHOPPER:
			market_resident = candidate
			break
	if check(market_resident!=null,"No plaza resident can run a shopping errand"):
		town.day = 5
		town.day_time = 55.0
		market_resident.phase = Day.Phase.AFTERNOON
		market_resident.purpose = Life.Need.ERRAND
		check(life.begin_outing(market_resident) and market_resident.outing.destination==Trips.Destination.MERCHANT,
			"An afternoon shopping errand ignored Rowe's open cart")
		market_resident.outing = null
		market_resident.last_outing_phase = -1
		town.day_time = 70.0
		check(life.begin_outing(market_resident) and market_resident.outing.destination!=Trips.Destination.MERCHANT,
			"A resident planned to shop after Rowe left")
		market_resident.outing = null
	var safe := Vector3(-8,0,2)
	for other in life.residents: other.actor.hide()
	citizen.actor.show()
	citizen.actor.remove_meta("night_step")
	citizen.actor.position = safe
	town.teleport_player(safe+Vector3(0,0,.8))
	town.adventure.hide_action()
	town.day = 6
	town.day_time = 52.0
	life.wave_to(citizen)
	choose("I’m sorry")
	check(life.contact(citizen.id).trust==0 and not life.can_apologize(citizen),"An apology did not repair the grudge once per day")
	town.technology.close_panel()
	citizen.personality = personality
	neighbor.personality = other_personality
	town.reset_civilian_routes()
	town.day = 3

func check_town_runs_without_player(life: Life):
	life.restore({})
	var sender := life.residents[0]
	var recipient := life.residents[1]
	var personality := sender.personality
	var safe := Vector3(-8,0,2)
	town.teleport_player(Vector3(43,0,-12))
	town.day_time = 56.0
	town.rain_today = false
	sender.personality = Life.Personality.SHORT_TEMPERED
	for citizen in [sender,recipient]:
		citizen.actor.show()
		citizen.actor.remove_meta("night_home")
		citizen.actor.position = safe+Vector3(citizen.member*1.5,0,0)
		citizen.need_day = town.day
		citizen.needs_time = town.day_time
		citizen.hunger = .12
		citizen.fatigue = .20
	var pair := life.relationship_id(sender.id,recipient.id)
	life.relationships[pair] = -1
	town.update_local_residents(Life.DECISION_INTERVAL)
	if check(life.favor.get("from")==sender.id,"An offscreen disagreement waited for the player"):
		check(sender.mood<0 and life.relationships[pair]<-1,"The offscreen event left no mood or relationship change")
		var state := life.snapshot()
		check(life.valid_snapshot(state,town.day),"The open town event could not be saved")
		var legacy := state.duplicate(true)
		legacy.favor.erase("resolve_at")
		life.restore(legacy)
		check(life.favor.has("resolve_at"),"An offer from an older save could no longer resolve on its own")
		life.restore(state)
		var money: int = town.cash_cents()
		town.day_time = life.favor.resolve_at-.1
		life.update_choices(town.day,town.day_time,false,Life.DECISION_INTERVAL)
		check(not life.favor.is_empty(),"An open town event expired before its deadline")
		town.day_time += .2
		life.update_choices(town.day,town.day_time,false,Life.DECISION_INTERVAL)
		check(life.favor.is_empty() and town.cash_cents()==money,"An unclaimed event did not resolve independently of the player")
		check(life.resolution_line(sender).contains(life.display_name(recipient)),"Residents could not talk about their offscreen decision")
		var outcome := life.snapshot()
		check(life.valid_snapshot(outcome,town.day),"The town event outcome could not be saved")
		life.restore(outcome)
		check(life.resolution_line(sender).contains("giving"),"Loading lost the grudge left by the unclaimed event")
		outcome.resolutions[sender.id].peer = "unknown resident"
		check(not life.valid_snapshot(outcome,town.day),"A town event with an invalid participant survived validation")
	sender.personality = personality
	town.reset_civilian_routes()

func check_social_play(life: Life):
	life.restore({})
	var from := life.residents[0]
	var to := life.residents[1]
	var third := life.residents[2]
	from.personality = Life.Personality.SHORT_TEMPERED
	third.personality = Life.Personality.CURIOUS
	for citizen in life.residents:
		citizen.actor.hide()
		citizen.resume_after = 0.0
		citizen.hold_until = 0.0
	var safe := Vector3(-8,0,2)
	town.teleport_player(safe+Vector3(0,0,.72))
	from.actor.position = safe
	to.actor.position = safe+Vector3(1.5,0,0)
	third.actor.position = safe+Vector3(-2.9,0,0)
	for citizen in [from,to,third]:
		citizen.actor.show()
		citizen.purpose = Life.Need.COMPANY
	town.day_time = 48.0
	life.remember(from,Life.Memory.HELPED,1)
	life.household_rapport[from.household] = -2
	var pair := life.relationship_id(from.id,to.id)
	life.relationships[pair] = -1
	# At this time and day the two nearby residents disagree without a quest trigger.
	town.day = 3
	check(life.consider_company(from,town.day),"Nearby residents did not interact")
	life.update_overheard()
	check(life.overheard.visible and life.overheard.position.x==from.actor.position.x,"No first speaker in the ambient argument")
	town.clock += Life.SOCIAL_DURATION*.55
	life.update_overheard()
	check(life.overheard.visible and life.overheard.position.x==to.actor.position.x,"The second speaker did not answer")
	check(third.pose==Motion.Pose.LISTEN,"The curious neighbor did not join the conversation")
	check(life.contact(third.id).heard==Life.Memory.HELPED,"A nearby listener did not pick up gossip")
	if not check(not life.favor.is_empty(),"The disagreement did not create a favor"): return
	check(life.relationships[pair]<-1,"The pair did not remember their disagreement")
	town.settings_panel.hide()
	town.town_activities.hide_prompt()
	town.adventure.hide_action()
	life.offer_dialogue()
	check(town.town_activities.button.visible,"No touch prompt appeared for the nearby resident")
	var goals = town.technology.goals
	var ship_quest: int = goals.part_quest(town.adventure.Part.ANTENNA)
	goals.discover(ship_quest)
	goals.track_quest(ship_quest)
	town.town_activities.button.pressed.emit()
	choose("I’ll ask")
	check(goals.objective==ship_quest,"Accepting the favor replaced the player's pinned ship quest")
	check(goals.NEIGHBOR_FAVOR in goals.active_quests() and goals.objective_details(goals.NEIGHBOR_FAVOR).label=="Talk to "+life.display_name(to),
		"The accepted favor was missing from the robot's quest routes")
	check(life.favor.stage==Life.Favor.DELIVER,"Accepting the favor did not reach the delivery step")
	var partial: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(partial),"A pending favor did not validate for save")
	life.restore(partial.resident_life)
	check(life.favor.stage==Life.Favor.DELIVER,"Loading the snapshot lost the pending favor")
	var malformed := partial.duplicate(true)
	malformed.resident_life.favor.to = "unknown resident"
	check(not town.valid_saved_progress(malformed),"A corrupt favor was accepted")
	life.talk(to)
	choose("They want to make peace")
	choose("Back to "+life.display_name(from))
	var money: int = town.cash_cents()
	life.talk(from)
	choose("Tell them what happened")
	check(life.favor.is_empty() and town.cash_cents()==money+200,"Resolving the favor did not pay the correct reward")
	life.choose_favor(Life.Favor.RETURN,true)
	check(town.cash_cents()==money+200,"The same favor paid twice")
	town.technology.close_panel()
	check(life.contact(to.id).memory==Life.Memory.HELPED,"Recipient did not remember the successful favor")
	check(life.reunions.get(pair,{}).get("day",0)==4,"Making peace did not plan tomorrow's reunion")
	check(goals.NEIGHBOR_FAVOR not in goals.active_quests(),"The finished favor stayed active in the robot")
	var delay := life.report_delay(to.actor)
	life.witness(to.actor)
	check(to.pose==Motion.Pose.STARTLED and life.report_delay(to.actor)<delay,"Suspicion did not change witness behavior")
	life.clear_identity()
	check(life.contact(to.id).suspicion==0 and life.contact(to.id).trust>0,"Disguise reset lost personal trust or left suspicion behind")
	var after: Dictionary = town.capture_progress()
	town.restore_progress(after)
	check(life.contact(to.id).trust>0 and life.favor.is_empty(),"Normal world restore lost social progress")
	town.day = 4
	life.new_day(town.day)
	check(life.has_reunion(from),"The next-day reunion did not survive the save")
	for citizen in [from,to,third]:
		citizen.actor.show()
		citizen.actor.remove_meta("night_home")
		citizen.purpose = Life.Need.COMPANY
	from.actor.position = safe
	to.actor.position = safe+Vector3(1.5,0,0)
	third.actor.position = safe+Vector3(-1.5,0,0)
	check(life.consider_company(from,town.day) and bool(life.reunions[pair].met),
		"The agreed reunion did not happen when both residents met next day")
	check(to.pose==Motion.Pose.LAUGH,"The reunion didn't use a friendly reaction")
	var fourth := life.residents[3]
	life.share_news(third,fourth,town.day)
	check(life.contact(fourth.id).heard==Life.Memory.HELPED and life.contact(fourth.id).get("heard_hops")==2,
		"The original favor story did not spread through a second neighbor")
	var fifth := life.residents[4]
	life.share_news(fourth,fifth,town.day)
	check(life.contact(fifth.id).heard==Life.Memory.NONE,"Gossip exceeded the two-neighbor propagation limit")
	to.personality = Life.Personality.WARM
	life.remember(to,Life.Memory.HELPED,1)
	check(life.will_keep_quiet(to.actor),"A trusted friendly resident still wanted to report a disguise slip")
	town.technology.close_panel()
	town.teleport_player(Vector3(0,0,25))
	for actor in town.adventure.civilian_witnesses(): actor.hide()
	to.actor.position = town.alien.position+Vector3(0,0,1)
	from.actor.position = town.alien.position+Vector3(0,0,3)
	to.actor.show()
	town.day_time = 95.0
	town.disguise.reset()
	var heat: int = town.area51.task_force.heat
	town.disguise.tick(3.0)
	check(town.disguise.private_warning>0.0 and town.area51.task_force.heat==heat,
		"A trusted witness reported a disguise slip")
	from.actor.show()
	check(town.disguise.nearby_observer(8.5,true)==from.actor,"The closer trusted resident hid another witness")
	town.disguise.tick(3.0)
	check(town.area51.task_force.heat>heat,"The second witness could not report a disguise slip")

func check_weekly_bonds(life: Life):
	var friend := life.relationship_id(life.residents[4].id,life.residents[5].id)
	var rival := life.relationship_id(life.residents[6].id,life.residents[7].id)
	var book := Bonds.new()
	for i in range(8): book.record_encounter(friend,1,2)
	check(book.status(friend,1)==Bonds.Status.ACQUAINTANCE,"One day of repeated conversations manufactured a friendship")
	for day in [1,8,15]:
		book.record_encounter(friend,day,2)
		book.record_encounter(rival,day,-2)
	check(book.status(friend,15)==Bonds.Status.FRIEND and book.status(rival,15)==Bonds.Status.RIVAL,
		"Separate weeks of encounters did not establish distinct long-term relationships")
	check(book.valid_snapshot(book.snapshot(),15,life.valid_pair),"The long-term relationship record would not save")
	var reader := Bonds.new()
	reader.restore(book.snapshot())
	check(reader.status(friend,23)==Bonds.Status.FRIEND and reader.status(rival,23)==Bonds.Status.RIVAL,
		"Loading lost friendships or rivalries already formed")
	reader.record_repair(rival,23)
	check(reader.status(rival,23)==Bonds.Status.ACQUAINTANCE,"Making amends did not soften a rivalry")
	check(reader.status(friend,37)==Bonds.Status.ACQUAINTANCE,"An inactive friendship never faded")
	reader.age(45)
	check(not reader.records.has(friend),"Stale relationship state was never removed")

func check_practical_favors(life: Life):
	town.reset_for_load()
	town.settings_panel.hide()
	town.weekly_market.update()
	var from: Life.Resident = life.by_id["10/0"]
	var to: Life.Resident = life.by_id["10/1"]
	from.actor.position = Vector3(-26,0,57.4)
	to.actor.position = Vector3(-23,0,57.4)
	town.alien.show()
	from.actor.show()
	to.actor.show()
	for kind in [Life.FavorKind.LOST_ITEM,Life.FavorKind.CLEANUP,Life.FavorKind.SUPPLIES]:
		town.day += 1
		town.day_time = 40.0
		life.new_day(town.day)
		town.teleport_player(from.actor.position+Vector3(0,0,.8))
		var cash: int = town.cash_cents()
		if not check(life.create_activity_request(from,to,kind,2),"Could not place a practical favor in the town"): continue
		life.talk(from)
		choose("I’ll ask")
		life.settle_unclaimed_favor(town.day,90.0)
		var goals = town.technology.goals
		check(goals.NEIGHBOR_FAVOR in goals.active_quests(),"The accepted practical favor did not reach the robot")
		var find_count := life.requests.target_count(kind)
		if find_count>0:
			for item in range(find_count):
				var at := life.favor_location()
				check(at.is_finite(),"A world-object favor had no reachable waypoint")
				town.teleport_player(at+Vector3(0,0,.72))
				town.town_activities.hide_prompt()
				town.adventure.hide_action()
				life.offer_dialogue()
				check(town.town_activities.button.visible and town.town_activities.button.text.begins_with("Pick up"),
					"The world-object favor could not be used with the town action")
				town.town_activities.button.pressed.emit()
				if item==0:
					var state := life.snapshot()
					check(life.valid_snapshot(state,town.day),"Partway world-object favor failed save validation")
					var recorded: int = life.favor.found
					life.restore(state)
					check(life.favor.found==recorded,"Loading an in-progress favor duplicated its item")
		else:
			town.teleport_player(to.actor.position+Vector3(0,0,.8))
			life.talk(to)
			choose("Hand over parcel")
			choose("Back to "+life.display_name(from))
		check(life.favor.stage==Life.Favor.RETURN,"Practical favor did not reach its hand-in")
		town.teleport_player(from.actor.position+Vector3(0,0,.8))
		life.talk(from)
		match kind:
			Life.FavorKind.LOST_ITEM: choose("Return "+life.requests.ITEMS[from.job])
			Life.FavorKind.CLEANUP: choose("Finish cleanup")
			Life.FavorKind.SUPPLIES: choose("Confirm delivery")
		check(life.favor.is_empty() and town.cash_cents()==cash+life.requests.reward(kind),"Completing a favor failed to pay exactly once")
		town.technology.close_panel()

func check_gestures():
	var actor: Node3D = town.shop_owners[0]
	var costume = actor.get_meta("gobkit_character")
	if not check(is_instance_valid(costume),"The rigged asset is unavailable"): return
	costume.set_process(false)
	var bone: int = costume.rig.find_bone("RightUpperArm")
	var idle: Quaternion = costume.rig.get_bone_pose_rotation(bone)
	Motion.set_pose(actor,Motion.Pose.WAVE)
	for i in range(18): costume.animate_at_speed(1.0/60.0,0.0)
	var wave: Quaternion = costume.rig.get_bone_pose_rotation(bone)
	check(wave.angle_to(idle)>.55,"The wave did not move the actual arm bone")
	check(is_equal_approx(costume.gesture_blend,1.0),"The gesture did not settle")
	Motion.set_pose(actor,Motion.Pose.IDLE)
	costume.animate_at_speed(1.0/60.0,0.0)
	var transition: Quaternion = costume.rig.get_bone_pose_rotation(bone)
	check(transition.angle_to(wave)<.5 and transition.angle_to(idle)>.35,"Leaving a gesture snapped straight to idle")
	for i in range(25): costume.animate_at_speed(1.0/60.0,0.0)
	check(costume.rig.get_bone_pose_rotation(bone).angle_to(idle)<.22,"The rig did not settle back to idle")

func check_plaza_market(life: Life):
	var market: MarketStory = town.plaza_market_story
	town.technology.close_panel()
	town.escape_pod.reset()
	town.adventure.hide_action()
	town.reset_civilian_routes()
	town.teleport_player(Vector3(43,0,-12))
	life.restore({})
	market.restore({})
	town.day = 3
	town.day_time = 30.0
	town._process(.016)
	check(market.market_day==4 and market.stances.is_empty(),"The plaza market did not schedule itself before its opening")
	var neighbors := market.plaza_neighbors()
	if not check(neighbors.size()==8 and not neighbors.has(null),"The plaza story did not find all eight nearby residents"): return
	check(market.pick_stances(4).count(MarketStory.Side.TOGETHER)==4,"The default neighbors did not leave room for a joint stall")
	for slot in [2,3]:
		var pair := life.relationship_id(neighbors[slot].id,neighbors[4].id)
		for day in range(1,4): life.bonds.record_encounter(pair,day,2)
	town.apply_day_advance()
	town.day_time = MarketStory.DISPUTE_START+.5
	town._process(.016)
	if not check(market.stances.size()==8 and market.vendors[0].visible and market.vendors[1].visible,
		"The vendors did not start the dispute while the player was across town"): return
	check(market.stances[2]==MarketStory.Side.OREN and market.stances[3]==MarketStory.Side.OREN
		and market.opinion(2,4)!=market.opinion(0,4),"A friendship did not change which vendor a neighbor backed")
	var disputed: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(disputed),"The market dispute could not be saved")
	var malformed: Dictionary = disputed.duplicate(true)
	malformed.plaza_market_story.stances[0] = 12
	check(not town.valid_saved_progress(malformed),"A malformed plaza opinion was accepted")
	town.apply_save_menu_choice(disputed)
	check(market.snapshot()==disputed.plaza_market_story,"Loading rerolled the neighbors’ opinions")
	town.teleport_player(MarketStory.BOARD_FRONT)
	town._process(.016)
	check(town.town_activities.button.text=="Read market notice","The plaza notice was missing its button")
	town.town_activities.button.pressed.emit()
	check(town.technology.panel.visible and town.technology.panel.heading.text=="Market notice","The notice did not open")
	choose("What the neighbors said")
	check(town.technology.panel.heading.text=="Neighbors’ notes" and town.technology.description.text.contains("helping Oren"),
		"The board did not show different reactions")
	choose("Close")
	town.teleport_player(town.town_activities.hunt_board())
	town._process(.016)
	check(town.town_activities.button.text=="Weekly photo hunt","The market notice hid the photo hunt")
	town.apply_day_advance()
	town.day_time = MarketStory.MEETING_START+3.0
	town.teleport_player(Vector3(43,0,-12))
	town.rain_today = false
	for slot in range(neighbors.size()):
		var citizen: Life.Resident = neighbors[slot]
		citizen.actor.position = citizen.home_route[int(citizen.home_route.size()/2)]
		citizen.actor.show()
		citizen.purpose = Life.Need.ERRAND
		citizen.phase = Day.Phase.MORNING
		citizen.outing = null
		if not check(life.begin_outing(citizen) and citizen.outing.plaza_meeting,
			"Neighbor %d could not route to their market group" % slot): continue
		for step in range(300):
			town.clock += .1
			life.update_outing(citizen,.1,false)
			if Trips.at_destination(citizen.outing): break
		check(Trips.at_destination(citizen.outing),"Neighbor %d did not arrive at their market group" % slot)
	town.apply_day_advance()
	check(market.plan==MarketStory.Plan.SEPARATE,"The neighbors did not settle the dispute when the player skipped the meeting")
	while town.day<11: town.apply_day_advance()
	town.day_time = 42.0
	town._process(.016)
	check(market.extra_stall.visible and market.vendors[0].position.distance_to(market.vendors[1].position)>15.0,
		"The next market did not physically separate the stalls")
	var west: Vector3 = MarketStory.WEST_STALL
	check(not town.can_step_on_land(west+Vector3(0,0,-.65),west),"Players could walk through the new counter")
	town.teleport_player(market.vendor_approach(1))
	town._process(.016)
	check(town.town_activities.button.text=="Ask Oren about the market","The relocated vendor could not be approached")
	var split_market: Dictionary = town.capture_progress()
	town.apply_save_menu_choice(split_market)
	check(market.extra_stall.visible,"Loading on market day lost the new stall")
	town.apply_day_advance()
	town._process(.016)
	check(not market.extra_stall.visible and not market.vendors[1].visible,"The temporary market layout carried into the next day")

	life.restore({})
	town.day = 4
	town.day_time = 5.0
	market.restore({})
	market.advance(town.day,town.day_time)
	town.apply_day_advance()
	check(market.stances.size()==8,"Sleeping before the dispute stalled the story")
	town.day_time = MarketStory.DECISION_TIME+.1
	town._process(.016)
	check(market.plan==MarketStory.Plan.SHARED,"The neighbors’ volunteers did not lead to a shared pavilion")
	while town.day<11: town.apply_day_advance()
	town.day_time = 42.0
	town._process(.016)
	check(not market.extra_stall.visible and market.vendors[1].visible and market.pavilion_label.text=="MINA & OREN"
		and market.vendors[0].position.distance_to(market.vendors[1].position)<2.0,"The cooperative market did not put both vendors under one awning")

func check_plaza_dispute_followup(life: Life):
	var market: MarketStory = town.plaza_market_story
	town.reset_civilian_routes()
	town.day = 3
	town.rain_today = false
	life.restore({})
	market.restore({})
	var neighbors := market.plaza_neighbors()
	var first: Life.Resident = neighbors[1]
	var second: Life.Resident = neighbors[5]
	var first_personality := first.personality
	var second_personality := second.personality
	first.personality = Life.Personality.SHORT_TEMPERED
	second.personality = Life.Personality.INDEPENDENT
	town.day_time = 12.0*posmod(-first.household-second.household*2-town.day,7)+.5
	town.teleport_player(Vector3(43,0,-12))
	for citizen in [first,second]:
		citizen.actor.show()
		citizen.purpose = Life.Need.COMPANY
	first.actor.position = MarketStory.MEDIATION_AT[0]
	second.actor.position = MarketStory.MEDIATION_AT[1]
	var pair := life.relationship_id(first.id,second.id)
	life.relationships[pair] = -2
	# A different household already asked the player for help today.
	life.last_favor_day = town.day
	check(life.consider_company(first,town.day) and first.pose==Motion.Pose.ARGUE,
		"The live resident simulation did not start a dispute while the player was elsewhere")
	if not check(market.dispute_slots==[1,5],"The market did not remember the live argument"): return
	first.personality = first_personality
	second.personality = second_personality
	for citizen in [first,second]:
		citizen.hold_until = 0.0
		citizen.resume_after = 0.0
	check(life.choose_company(first,town.day)==null,"Two upset residents immediately stopped to chat again")
	while town.day<market.market_day: town.apply_day_advance()
	town.day_time = MarketStory.DISPUTE_START+1.0
	town._process(.016)
	check(market.opinion(1,town.day).contains(life.display_name(second)),"A resident forgot the name of the person they argued with")
	var before_meeting: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(before_meeting),"A live dispute could not be saved before the meeting")
	var corrupt := before_meeting.duplicate(true)
	corrupt.plaza_market_story.dispute.slots = [1,1]
	check(not town.valid_saved_progress(corrupt),"A dispute accepted the same resident as both participants")

	var friend: Life.Resident = neighbors[3]
	for citizen in [first,second]:
		life.relationships[life.relationship_id(friend.id,citizen.id)] = 3
	town.apply_day_advance()
	town.day_time = MarketStory.MEETING_START+1.0
	town.rain_today = false
	market.advance(town.day,town.day_time)
	check(market.mediator==friend.plaza_slot,"A mutual friend did not volunteer to mediate")
	for citizen in [first,second,friend]:
		citizen.actor.position = citizen.home_route[int(citizen.home_route.size()/2)]
		citizen.actor.show()
		citizen.outing = null
		citizen.purpose = Life.Need.COMPANY
		citizen.phase = Day.Phase.MORNING
		if not check(life.begin_outing(citizen) and citizen.outing.plaza_meeting,"A resident could not navigate to the mediation"): continue
		for step in range(300):
			town.clock += .1
			life.update_outing(citizen,.1,false)
			if Trips.at_destination(citizen.outing): break
		check(Trips.at_destination(citizen.outing),"A resident failed to arrive at the mediation")
	check(market.meeting_pose(friend.plaza_slot,town.day)==Motion.Pose.TALK,"The mediator did not appear to lead the conversation")
	town.day_time = MarketStory.MEDIATION_TIME+.1
	market.advance(town.day,town.day_time)
	check(market.dispute_result==MarketStory.Dispute.RECONCILED and life.relationships[pair]>-3
		and not market.giving_space(1,5,town.day),"The conversation did not improve the relationship")
	var reconciled: Dictionary = town.capture_progress()
	check(town.valid_saved_progress(reconciled),"The mediated outcome did not validate before the vote")
	town.apply_save_menu_choice(reconciled)
	town.apply_day_advance()
	check(market.plan==MarketStory.Plan.SHARED and market.opinion(1,town.day).contains("same counter"),
		"Making up did not carry into the next market plan")
	while town.day<market.market_day+7: town.apply_day_advance()
	town.day_time = 42.0
	town._process(.016)
	check(not market.extra_stall.visible and market.vendors[0].position.distance_to(market.vendors[1].position)<2.0,
		"The reconciled group did not share the pavilion on market day")

	town.apply_save_menu_choice(before_meeting)
	check(market.dispute_slots==[1,5] and market.dispute_result==MarketStory.Dispute.OPEN,
		"Reloading an older point in the dispute kept the later mediation")
	town.apply_day_advance()
	town.apply_day_advance()
	check(market.dispute_result==MarketStory.Dispute.UNRESOLVED and market.plan==MarketStory.Plan.SEPARATE,
		"An unresolved feud did not change the layout after sleeping through the meeting")
	while town.day<market.market_day+7: town.apply_day_advance()
	town.day_time = 42.0
	town._process(.016)
	check(market.extra_stall.visible and market.meeting_site(1,town.day,town.day_time).distance_to(
		market.meeting_site(5,town.day,town.day_time))>15.0,"The neighbors did not take their shopping to separate stalls")
	check(market.opinion(5,town.day).contains("giving"),"A resident no longer remembered why the market split")
	town.apply_day_advance()
	market.record_argument(2,6,town.day,40.0)
	check(market.dispute_slots==[2,6] and market.plan==MarketStory.Plan.PENDING and market.market_day==18,
		"A later live argument could not start a new market story")

func check_street_scenes():
	var scenes: StreetScenes = town.street_scenes
	var regular_save: Dictionary = town.capture_progress()
	scenes.restore({})
	town.day = 2
	town.day_time = 43.0
	town.teleport_player(Vector3(43,0,-12))
	var tom: Node3D = town.shop_owners[0]
	tom.show()
	tom.position = StreetScenes.FLIGHT[0]
	scenes.tick(.016)
	if check(scenes.runner.visible and scenes.last_chase_day==2,"The shop chase did not start offscreen on its scheduled day"):
		var recovered := false
		for frame in range(140):
			town.clock += .1
			scenes.tick(.1)
			town.update_shop_owners(.1)
			if scenes.returning and town.clock<scenes.recovery_ends:
				recovered = recovered or scenes.carton.visible and tom.get_meta("resident_pose")==Motion.Pose.REPAIR
		check(recovered,"Tom did not recover the dropped carton")
		check(not scenes.runner.visible and not scenes.carton.visible and scenes.tom_step<0,
			"The chase did not clear its actors and return Tom to his routine")
		scenes.tick(.016)
		check(not scenes.runner.visible,"The chase repeated on the same visit")
	var merchant: Merchant = town.plaza_merchant
	town.day_time = Merchant.OPEN-Merchant.SETUP_TIME*.5
	merchant.update(.016)
	check(merchant.stand.visible and not merchant.is_open() and merchant.awning.scale.z<1.0
		and merchant.merchant.get_meta("resident_pose")==Motion.Pose.WORK,"Rowe did not set up before opening")
	town.day_time = Merchant.OPEN
	merchant.update(.016)
	check(merchant.is_open() and merchant.sign.visible and is_equal_approx(merchant.awning.scale.z,1.0),"Rowe did not open the unpacked cart")
	town.day_time = Merchant.CLOSE+Merchant.SETUP_TIME+Merchant.TRAVEL
	merchant.update(.016)
	check(not merchant.stand.visible and not merchant.is_open(),"The merchant stayed after packing up")
	town.day = 3
	town.day_time = 36.0
	scenes.tick(.016)
	if check(is_instance_valid(scenes.van) and town.traffic.has(scenes.van) and scenes.last_van_day==3,
		"The unmarked van did not join civilian traffic on its scheduled day"):
		var vehicle := scenes.van
		var before := vehicle.position
		town.advance_traffic(vehicle,.5)
		check(vehicle.position.x<before.x and is_equal_approx(vehicle.position.z,town.highway_z(vehicle.position.x)-1.10),"The van failed to follow its highway lane")
		vehicle.position.x = -town.TRAFFIC_EDGE+.2
		town.advance_traffic(vehicle,.5)
		check(not town.traffic.has(vehicle) and vehicle.is_queued_for_deletion(),"The passing van did not leave town")
	var save: Dictionary = town.capture_progress()
	regular_save.street_scenes = save.street_scenes
	check(town.valid_saved_progress(regular_save),"The first Living World save did not validate")
	regular_save.street_scenes = {"van":regular_save.day+1}
	check(not town.valid_saved_progress(regular_save),"A street scene from a future day survived validation")
	scenes.restore(save.street_scenes)
	scenes.tick(.016)
	check(scenes.last_chase_day==2 and scenes.last_van_day==3 and not is_instance_valid(scenes.van),"Restoring replayed a completed street scene")
