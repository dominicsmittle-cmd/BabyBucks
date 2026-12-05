extends RefCounted
## Offline choices for permanent households. The existing town routes own movement.

const Motion := preload("res://ResidentMotion.gd")
enum Personality { WARM, RESERVED, CURIOUS, SHORT_TEMPERED, HARDWORKING, EASYGOING, ANXIOUS, INDEPENDENT }
enum Need { ERRAND, WORK, FOOD, REST, COMPANY, SHELTER }
enum Memory { NONE, MET, HELPED, REBUFFED, SIGHTING }
enum Favor { OFFER, DELIVER, RETURN }
enum FavorKind { NOISE, CLEAR_PATH, CHECK_IN }
const DECISION_INTERVAL := .65
const INTERACTION_RANGE := 3.0
const SOCIAL_RANGE := 3.5
const SOCIAL_DURATION := 4.5
const MAX_MEMORY := 180
const MAX_RELATIONSHIPS := 96

const PROFILE := [
	[1.00,1.28,.87,1.00,"Come say hello if you see me out later."],
	[.86,.72,1.18,.92,"I like this street best when it's quiet."],
	[1.08,1.16,.93,.77,"There’s always something new if you look closely."],
	[1.10,.83,.99,.86,"I hope the rest of the day goes a little smoother."],
	[1.16,.95,.76,.96,"I’m trying to get a few things done before supper."],
	[.91,1.02,1.32,1.27,"I’ll get around to it. There’s still daylight."],
	[1.03,.93,1.13,.72,"I like to know who’s around before I go too far."],
	[1.07,.85,.91,1.12,"I’m used to doing things my own way."],
]
const ACTIVITIES := [
	"I’m taking a walk before I finish my errands.",
	"I’m getting some work done before I head home.",
	"I stopped for a bite. I almost forgot lunch.",
	"My feet needed a break for a minute.",
	"I came out to see if anyone was around.",
	"I’m staying close to home until the rain eases.",
]

class Resident:
	var id: String
	var actor: Node3D
	var household: int
	var member: int
	var personality: int
	var shift: float
	var purpose := Need.ERRAND
	var stress := 0
	var hunger := 0.0
	var fatigue := 0.0
	var need_day := 0
	var needs_time := 0.0
	var hold_until := 0.0
	var resume_after := 0.0
	var face: Node3D
	var pose := Motion.Pose.IDLE

var world: Node3D
var residents: Array[Resident] = []
var by_id: Dictionary = {}
var contacts: Dictionary = {}
var household_rapport: Dictionary = {}
var favor: Dictionary = {}
var relationships: Dictionary = {}
var last_favor_day := 0
var next_update := 0.0
var social_cursor := 0

func register(actor: Node3D, house: int, member: int):
	var citizen := Resident.new()
	# The housing builder preserves household order even when a lot is moved.
	citizen.id = "%d/%d" % [house,member]
	citizen.household = house
	citizen.member = member
	citizen.actor = actor
	citizen.personality = posmod(house*5+member*3,PROFILE.size())
	citizen.shift = float(posmod(house*7+member*3,11))*.43
	residents.append(citizen)
	by_id[citizen.id] = citizen
	actor.set_meta("resident_id",citizen.id)
	var rig: Node3D = actor.get_meta("gobkit_character",null)
	if is_instance_valid(rig): rig.set_temperament(citizen.personality)

func setup(game: Node3D):
	world = game

func display_name(citizen: Resident) -> String:
	return citizen.actor.get_meta("resident_name","Neighbor")

func pace(citizen: Resident) -> float:
	return 2.2*float(PROFILE[citizen.personality][0])

func departure(citizen: Resident) -> float:
	return 1.0+citizen.shift

func evening(citizen: Resident) -> float:
	return 88.0+citizen.shift

func update_choices(day: int, time: float, raining: bool, delta: float):
	next_update -= delta
	if next_update>0.0: return
	next_update = DECISION_INTERVAL
	for citizen in residents:
		update_needs(citizen,day,time)
		citizen.purpose = choose_need(citizen,day,time,raining)
		var rapport: int = household_rapport.get(citizen.household,0)
		citizen.stress = maxi(0,-rapport)+(1 if raining else 0)+(1 if citizen.purpose==Need.FOOD else 0)
	if time<12.0 or time>=79.0: return
	# Inspect a few residents on each pass, rather than comparing every pair every frame.
	for i in range(mini(8,residents.size())):
		var citizen := residents[social_cursor]
		social_cursor = (social_cursor+1)%residents.size()
		if consider_company(citizen,day): break

func update_needs(citizen: Resident, day: int, time: float):
	if citizen.need_day!=day or time<citizen.needs_time:
		citizen.need_day = day
		citizen.hunger = .2+citizen.shift*.035
		citizen.fatigue = .14+citizen.shift*.025
		citizen.needs_time = 0.0
	var passed := maxf(0.0,time-citizen.needs_time)
	citizen.needs_time = time
	citizen.hunger = minf(1.0,citizen.hunger+passed*.014)
	citizen.fatigue = minf(1.0,citizen.fatigue+passed*(.009 if citizen.actor.visible else .004))

func choose_need(citizen: Resident, day: int, time: float, raining: bool) -> int:
	var profile: Array = PROFILE[citizen.personality]
	if raining and citizen.personality in [Personality.RESERVED,Personality.ANXIOUS,Personality.EASYGOING] 		and (int(time/18.0)+day+citizen.household)%3!=0:
		return Need.SHELTER
	var hour := time+citizen.shift
	if hour<32.0 and citizen.personality==Personality.HARDWORKING: return Need.WORK
	if citizen.hunger>=.76 or (hour>=33.0 and hour<48.0+float(profile[2])*5.0): return Need.FOOD
	if citizen.fatigue>=.72 or hour>=67.0 or (citizen.personality==Personality.EASYGOING and hour>=23.0 and hour<32.0): return Need.REST
	if hour>45.0 and (float(profile[1])>1.0 or (day+citizen.household)%3==0): return Need.COMPANY
	return Need.ERRAND

func pause_at(citizen: Resident, route: PackedVector3Array, step: int):
	if step==0: return
	if step==int(route.size()/2):
		var duration: float = [1.5,6.0,5.0,7.0,2.0,4.0][citizen.purpose]
		var pose: int = [Motion.Pose.IDLE,Motion.Pose.WORK,Motion.Pose.EAT,Motion.Pose.REST,Motion.Pose.LISTEN,Motion.Pose.HUDDLE][citizen.purpose]
		hold(citizen,duration+citizen.shift*.28,pose)
		if citizen.purpose==Need.FOOD: citizen.hunger = .12
		if citizen.purpose==Need.REST: citizen.fatigue = .22

func hold(citizen: Resident, seconds: float, pose: int, face: Node3D = null):
	citizen.hold_until = world.clock+seconds
	citizen.pose = pose
	citizen.face = face

func paused(citizen: Resident, delta: float) -> bool:
	if world.clock>=citizen.hold_until:
		if citizen.pose!=Motion.Pose.IDLE:
			citizen.pose = Motion.Pose.IDLE
			Motion.set_pose(citizen.actor,Motion.Pose.IDLE)
			world.sync_cozy_arms(citizen.actor)
			Motion.animate_mesh(citizen.actor,world.clock,0.0)
		return false
	var actor := citizen.actor
	if is_instance_valid(citizen.face):
		var dir := citizen.face.position-actor.position
		if dir.length_squared()>.06:
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(dir.x,dir.z),minf(delta*8.0,1.0))
	for name in ["LeftLeg","RightLeg"]:
		actor.get_node(name).rotation.x = 0.0
	world.sync_cozy_arms(actor)
	Motion.set_pose(actor,citizen.pose)
	if actor.position.distance_squared_to(world.alien.position)<35.0*35.0:
		Motion.animate_mesh(actor,world.clock,1.0)
	return true

func reset_motion(actor: Node3D):
	var citizen := resident_for(actor)
	if citizen==null: return
	citizen.hold_until = 0.0
	citizen.face = null
	citizen.pose = Motion.Pose.IDLE
	world.sync_cozy_arms(actor)
	Motion.set_pose(actor,Motion.Pose.IDLE)
	Motion.animate_mesh(actor,world.clock,0.0)

func resident_for(actor: Node3D) -> Resident:
	return by_id.get(actor.get_meta("resident_id","")) if is_instance_valid(actor) else null

func can_meet(citizen: Resident) -> bool:
	var actor := citizen.actor
	return actor.visible and not actor.has_meta("night_step") and world.clock>=citizen.resume_after 		and world.clock>=citizen.hold_until and actor.get_meta("flee_until",0.0)<=world.clock

func consider_company(first: Resident, day: int) -> bool:
	if not can_meet(first) or first.actor.position.distance_squared_to(world.alien.position)>32.0*32.0: return false
	if first.purpose not in [Need.ERRAND,Need.COMPANY,Need.REST]: return false
	var second: Resident = by_id.get("%d/%d" % [first.household,1-first.member])
	var pair := true
	if not second or not can_meet(second) or second.actor.position.distance_squared_to(first.actor.position)>SOCIAL_RANGE*SOCIAL_RANGE:
		pair = false
		second = null
		for neighbor in residents:
			if neighbor==first or not can_meet(neighbor): continue
			var distance := first.actor.position.distance_squared_to(neighbor.actor.position)
			if distance>.45*.45 and distance<=SOCIAL_RANGE*SOCIAL_RANGE:
				second = neighbor
				break
	if not second or not world.police_has_sight(first.actor.position,second.actor.position): return false
	if first.actor.position.distance_squared_to(second.actor.position)<.45*.45: return false
	var relation_id := relationship_id(first.id,second.id)
	var affinity: int = relationships.get(relation_id,0)
	var event := posmod(first.household+second.household*2+day+int(world.day_time/12.0),7)
	var stressed := first.personality in [Personality.SHORT_TEMPERED,Personality.ANXIOUS] or second.personality==Personality.SHORT_TEMPERED
	var argument := stressed and (event<=1 or (affinity<0 and event<=2) or (first.stress>=3 and event==3))
	hold(first,SOCIAL_DURATION,Motion.Pose.ARGUE if argument else Motion.Pose.TALK,second.actor)
	hold(second,SOCIAL_DURATION,Motion.Pose.ARGUE if argument else Motion.Pose.LISTEN,first.actor)
	first.resume_after = world.clock+18.0+first.shift
	second.resume_after = world.clock+18.0+second.shift
	if relationships.has(relation_id) or relationships.size()<MAX_RELATIONSHIPS:
		relationships[relation_id] = clampi(affinity+(-1 if argument else 1),-3,3)
	if pair: household_rapport[first.household] = relationships.get(relation_id,0)
	if argument or first.purpose==Need.COMPANY:
		for neighbor in residents:
			if neighbor==first or neighbor==second or neighbor.personality!=Personality.CURIOUS or not can_meet(neighbor): continue
			if neighbor.actor.position.distance_squared_to(first.actor.position)>SOCIAL_RANGE*SOCIAL_RANGE: continue
			if not world.police_has_sight(neighbor.actor.position,first.actor.position): continue
			hold(neighbor,2.5,Motion.Pose.LISTEN,first.actor)
			neighbor.resume_after = world.clock+14.0
			share_news(first,neighbor,day)
			break
	share_news(first,second,day)
	share_news(second,first,day)
	var checking_in := not argument and event==5 and (affinity>=1 or second.fatigue>.55) and first.personality==Personality.WARM
	if (argument or checking_in) and favor.is_empty() and last_favor_day<day:
		var kind := FavorKind.CHECK_IN if checking_in else (FavorKind.NOISE if event%2==0 else FavorKind.CLEAR_PATH)
		favor = {"from":first.id,"to":second.id,"day":day,"stage":Favor.OFFER,"kind":kind,"agreed":false}
		last_favor_day = day
	return true

func relationship_id(first: String, second: String) -> String:
	return first+"|"+second if first<second else second+"|"+first

func contact(id: String) -> Dictionary:
	return contacts.get(id,{"trust":0,"memory":Memory.NONE,"last":0,"heard":0,"heard_day":0,"suspicion":0})

func remember(citizen: Resident, kind: int, change: int):
	if not contacts.has(citizen.id) and contacts.size()>=MAX_MEMORY: return
	var entry := contact(citizen.id)
	entry.memory = kind
	entry.last = world.day
	entry.trust = clampi(int(entry.trust)+change,-3,3)
	if kind==Memory.SIGHTING: entry.suspicion = mini(int(entry.suspicion)+1,3)
	contacts[citizen.id] = entry

func share_news(source: Resident, listener: Resident, day: int):
	if not contacts.has(source.id) or (not contacts.has(listener.id) and contacts.size()>=MAX_MEMORY): return
	var origin := contact(source.id)
	if int(origin.last)<=0 or day-int(origin.last)>2: return
	if origin.memory not in [Memory.HELPED,Memory.REBUFFED,Memory.SIGHTING]: return
	var entry := contact(listener.id)
	if int(entry.last)>=int(origin.last) or int(entry.heard_day)>=int(origin.last): return
	entry.heard = int(origin.memory)
	entry.heard_day = int(origin.last)
	contacts[listener.id] = entry

func report_delay(actor: Node3D) -> float:
	var citizen := resident_for(actor)
	if not citizen: return 1.35
	var entry := contact(citizen.id)
	var profile: Array = PROFILE[citizen.personality]
	return clampf(1.35*float(profile[3])+float(entry.trust)*.19-float(entry.suspicion)*.16 		-(.19 if entry.heard==Memory.SIGHTING else .0),.65,2.5)

func witness(actor: Node3D):
	var citizen := resident_for(actor)
	if not citizen: return
	remember(citizen,Memory.SIGHTING,0)
	hold(citizen,2.6,Motion.Pose.STARTLED,world.alien)

func clear_identity():
	for entry: Dictionary in contacts.values():
		entry.suspicion = 0
		if entry.memory==Memory.SIGHTING: entry.memory = Memory.MET
		if entry.heard==Memory.SIGHTING:
			entry.heard = Memory.NONE
			entry.heard_day = 0

func new_day(day: int):
	for citizen in residents:
		citizen.resume_after = 0.0
		citizen.hold_until = 0.0
		citizen.need_day = 0
	if not favor.is_empty() and day-int(favor.day)>2: favor.clear()
	next_update = 0.0

func can_talk(citizen: Resident) -> bool:
	return citizen!=null and citizen.actor.visible and world.town_activities.town_ready() 		and world.technology.outdoor_safe() and not world.lan_coop.controls_game() 		and citizen.actor.get_meta("flee_until",0.0)<=world.clock 		and citizen.actor.position.distance_squared_to(world.alien.position)<=INTERACTION_RANGE*INTERACTION_RANGE 		and world.police_has_sight(citizen.actor.position,world.alien.position)

func offer_dialogue():
	if world.town_activities.button.visible or not world.town_activities.town_ready() 		or not world.technology.outdoor_safe() or world.adventure.action.visible: return
	var selected: Resident
	var nearest := INTERACTION_RANGE*INTERACTION_RANGE
	for citizen in residents:
		if not citizen.actor.visible: continue
		var distance := citizen.actor.position.distance_squared_to(world.alien.position)
		if distance<=nearest and can_talk(citizen):
			selected = citizen
			nearest = distance
	if selected: world.town_activities.offer("Talk to "+display_name(selected),talk.bind(selected))

func talk(citizen: Resident):
	if not can_talk(citizen): return
	var entry := contact(citizen.id)
	var text: String = ACTIVITIES[citizen.purpose]
	var greeting: String = PROFILE[citizen.personality][4]
	if entry.memory==Memory.NONE:
		remember(citizen,Memory.MET,0)
		if entry.heard==Memory.HELPED: greeting = "A neighbor told me you helped them out. It’s nice to finally meet you."
		elif entry.heard==Memory.REBUFFED: greeting = "I think one of my neighbors mentioned you."
		elif entry.heard==Memory.SIGHTING: greeting = "Someone saw strange lights last night. Did you see anything?"
	elif entry.memory==Memory.HELPED:
		greeting = "Thanks for helping us sort things out the other day."
	elif entry.memory==Memory.REBUFFED:
		greeting = "I’d rather leave that disagreement where it is."
	elif entry.memory==Memory.SIGHTING:
		greeting = "You were around when I saw those lights. I’m still thinking about that."
	hold(citizen,3.0,Motion.Pose.TALK,world.alien)
	# The simulation pauses during dialogue, but the face and arms are still visible.
	var offset: Vector3 = world.alien.position-citizen.actor.position
	if offset.length_squared()>.06: citizen.actor.rotation.y = atan2(offset.x,offset.z)
	Motion.set_pose(citizen.actor,Motion.Pose.TALK)
	world.sync_cozy_arms(citizen.actor)
	Motion.animate_mesh(citizen.actor,world.clock,1.0)
	var ui = world.technology
	if not favor.is_empty():
		var recipient: Resident = by_id[favor.to]
		var sender: Resident = by_id[favor.from]
		var checking_in: bool = favor.kind==FavorKind.CHECK_IN
		if citizen==sender and favor.stage==Favor.OFFER:
			var subject := "the noise outside" if favor.kind==FavorKind.NOISE else "the things left on the walkway"
			var request := "We argued over "+subject+". Could you ask "+display_name(recipient)+" if we can start over?"
			if checking_in: request = display_name(recipient)+" seemed worn out when we talked. Could you check if they’re all right?"
			ui.open_panel(display_name(citizen),"A word with a neighbor",request)
			ui.add_choice("I’ll ask",choose_favor.bind(Favor.OFFER,true))
			ui.add_choice("Maybe later",ui.close_panel)
			return
		if citizen==recipient and favor.stage==Favor.DELIVER:
			ui.open_panel(display_name(citizen),"A word with a neighbor",display_name(sender)+" sent you? What did they want to say?")
			ui.add_choice("They wanted to check on you" if checking_in else "They want to make peace",choose_favor.bind(Favor.DELIVER,true))
			ui.add_choice("Just passing by" if checking_in else "Tell them to drop it",choose_favor.bind(Favor.DELIVER,false))
			return
		if citizen==sender and favor.stage==Favor.RETURN:
			ui.open_panel(display_name(citizen),"A word with a neighbor","Did you get a chance to talk to "+display_name(recipient)+"?")
			ui.add_choice("Tell them what happened",choose_favor.bind(Favor.RETURN,true))
			return
	ui.open_panel(display_name(citizen),"Neighborhood",greeting+" "+text)
	ui.add_choice("See you around",ui.close_panel)

func choose_favor(expected: int, friendly: bool):
	if favor.is_empty() or favor.stage!=expected or not world.technology.panel.visible: return
	var sender: Resident = by_id[favor.from]
	var recipient: Resident = by_id[favor.to]
	var ui = world.technology
	match expected:
		Favor.OFFER:
			favor.stage = Favor.DELIVER
			ui.close_panel()
			ui.robot.remind("Find "+display_name(recipient)+" near where you met during daylight.")
		Favor.DELIVER:
			favor.agreed = friendly
			favor.stage = Favor.RETURN
			var answer := "All right. Let’s put it behind us." if friendly else "Fine. I’ll leave it there."
			if favor.kind==FavorKind.CHECK_IN: answer = "That’s kind of them. I just needed a minute to get off my feet." if friendly else "See you around, then."
			ui.open_panel(display_name(recipient),"A word with a neighbor",answer)
			ui.add_choice("Back to "+display_name(sender),ui.close_panel)
		Favor.RETURN:
			var agreed: bool = favor.agreed
			var checking_in: bool = favor.kind==FavorKind.CHECK_IN
			favor.clear()
			for citizen in [sender,recipient]:
				if agreed: remember(citizen,Memory.HELPED,1)
				elif not checking_in: remember(citizen,Memory.REBUFFED,-1)
			var pair := relationship_id(sender.id,recipient.id)
			if agreed and (relationships.has(pair) or relationships.size()<MAX_RELATIONSHIPS):
				relationships[pair] = clampi(int(relationships.get(pair,0))+2,-3,3)
				if sender.household==recipient.household: household_rapport[sender.household] = relationships[pair]
			if agreed: world.recycling_cash += 2.0
			var reply := "I’m glad we talked it through. Here’s two bucks for your trouble." if agreed else "I hear you. I’ll give them some room."
			if checking_in: reply = "Glad they’re okay. Here’s two bucks for checking in." if agreed else "I’ll stop by myself when I get a chance."
			ui.open_panel(display_name(sender),"Favor complete",reply)
			ui.add_choice("See you around",ui.close_panel)

func snapshot() -> Dictionary:
	return {"contacts":contacts.duplicate(true),"rapport":household_rapport.duplicate(),
		"favor":favor.duplicate(),"last_favor_day":last_favor_day,"relationships":relationships.duplicate()}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	var saved: Variant = data.get("contacts",{})
	var rapport: Variant = data.get("rapport",{})
	var task: Variant = data.get("favor",{})
	var last: Variant = data.get("last_favor_day",0)
	var ties: Variant = data.get("relationships",{})
	if not ties is Dictionary or ties.size()>MAX_RELATIONSHIPS: return false
	for pair in ties:
		if not pair is String or not bounded(ties[pair],-3,3): return false
		var ids: PackedStringArray = pair.split("|")
		if ids.size()!=2 or ids[0]>=ids[1] or not by_id.has(ids[0]) or not by_id.has(ids[1]): return false
	if not saved is Dictionary or not rapport is Dictionary or not task is Dictionary: return false
	if saved.size()>MAX_MEMORY or rapport.size()>residents.size()/2 or not bounded(last,0,day): return false
	for id in saved:
		if not by_id.has(id) or not saved[id] is Dictionary: return false
		var entry: Dictionary = saved[id]
		if not bounded(entry.get("trust"),-3,3) or not bounded(entry.get("suspicion"),0,3) 			or not bounded(entry.get("memory"),Memory.NONE,Memory.SIGHTING) or not bounded(entry.get("heard"),Memory.NONE,Memory.SIGHTING) 			or not bounded(entry.get("last"),0,day) or not bounded(entry.get("heard_day"),0,day): return false
	for home in rapport:
		if not bounded(home,0,residents.size()/2-1) or not bounded(rapport[home],-3,3): return false
	return task.is_empty() or (by_id.has(task.get("from")) and by_id.has(task.get("to")) and task.from!=task.to 		and task.get("day")==last and last>0 and bounded(task.get("stage"),Favor.OFFER,Favor.RETURN) 		and bounded(task.get("kind"),FavorKind.NOISE,FavorKind.CHECK_IN) and task.get("agreed") is bool)

func bounded(value: Variant, low: int, high: int) -> bool:
	return value is int and value>=low and value<=high

func restore(data: Dictionary):
	contacts = data.get("contacts",{}).duplicate(true)
	household_rapport = data.get("rapport",{}).duplicate()
	favor = data.get("favor",{}).duplicate()
	relationships = data.get("relationships",{}).duplicate()
	last_favor_day = data.get("last_favor_day",0)
	social_cursor = 0
	for citizen in residents: reset_motion(citizen.actor)
	new_day(world.day)
