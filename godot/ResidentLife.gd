extends RefCounted
## Offline routines, social encounters, and conversations for permanent households.

const Trips := preload("res://ResidentTrips.gd")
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
const MAX_REUNIONS := 12
const NEWS_AGE := 2
const NEWS_HOPS := 2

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
	var home_route: PackedVector3Array
	var plaza_slot := -1
	var outing: Trips.Outing
	var last_outing_phase := -1
	var greeted_day := 0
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
var reunions: Dictionary = {}
var last_favor_day := 0
var next_update := 0.0
var social_cursor := 0
var favor_cue := ""

func register(actor: Node3D, house: int, member: int, route: PackedVector3Array):
	var citizen := Resident.new()
	# The housing builder preserves household order even when a lot is moved.
	citizen.id = "%d/%d" % [house,member]
	citizen.household = house
	citizen.member = member
	citizen.actor = actor
	citizen.home_route = route
	if Trips.has_plaza_access(route):
		citizen.plaza_slot = plaza_resident_count()
	citizen.personality = posmod(house*5+member*3,PROFILE.size())
	citizen.shift = float(posmod(house*7+member*3,11))*.43
	residents.append(citizen)
	by_id[citizen.id] = citizen
	actor.set_meta("resident_id",citizen.id)
	var rig: Node3D = actor.get_meta("gobkit_character",null)
	if is_instance_valid(rig): rig.set_temperament(citizen.personality)

func plaza_resident_count() -> int:
	var count := 0
	for citizen in residents:
		if citizen.plaza_slot>=0: count += 1
	return count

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
		var near_player := citizen.actor.position.distance_squared_to(world.alien.position)<=32.0*32.0
		if not near_player and posmod(int(time*3.0)+citizen.household,6)!=0: continue
		if near_player and greet_player(citizen,day): continue
		if consider_company(citizen,day,near_player): break

func greet_player(citizen: Resident, day: int) -> bool:
	if citizen.greeted_day==day or citizen.personality not in [Personality.WARM,Personality.EASYGOING]: return false
	if citizen.actor.position.distance_squared_to(world.alien.position)>4.5*4.5 or not can_meet(citizen): return false
	var entry := contact(citizen.id)
	if int(entry.trust)<1 or not world.technology.outdoor_safe() or not world.alien.visible: return false
	if not world.police_has_sight(citizen.actor.position,world.alien.position): return false
	citizen.greeted_day = day
	hold(citizen,1.6,Motion.Pose.WAVE,world.alien)
	return true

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
	if step==int(route.size()/2):
		if begin_outing(citizen): return
		var duration: float = [1.5,6.0,5.0,7.0,2.0,4.0][citizen.purpose]
		var pose: int = [Motion.Pose.IDLE,Motion.Pose.WORK,Motion.Pose.EAT,Motion.Pose.REST,Motion.Pose.LISTEN,Motion.Pose.HUDDLE][citizen.purpose]
		hold(citizen,duration+citizen.shift*.28,pose)
		if citizen.purpose==Need.FOOD: citizen.hunger = .12
		if citizen.purpose==Need.REST: citizen.fatigue = .22

func has_reunion(citizen: Resident) -> bool:
	for pair: String in reunions:
		if int(reunions[pair].day)!=world.day: continue
		if citizen.id in pair.split("|"): return true
	return false

func begin_outing(citizen: Resident) -> bool:
	if citizen.outing or citizen.purpose==Need.SHELTER: return false
	var time: float = world.day_time
	if time<16.0 or time>=75.0: return false
	var phase := 0 if time<33.0 else (1 if time<52.0 else 2)
	if phase==citizen.last_outing_phase: return false
	if citizen.plaza_slot<0:
		if phase!=2 or world.rain_today or citizen.purpose!=Need.COMPANY: return false
		citizen.last_outing_phase = phase
		citizen.outing = choose_visit(citizen)
		return citizen.outing!=null
	var destination := Trips.Destination.BOARD
	if phase==2 and has_reunion(citizen):
		destination = Trips.Destination.BENCHES
	elif citizen.purpose==Need.FOOD:
		destination = Trips.Destination.LUNCH
	elif world.weekly_market.is_open() and citizen.personality in [Personality.CURIOUS,Personality.WARM,Personality.INDEPENDENT]:
		destination = Trips.Destination.MARKET
	elif citizen.purpose in [Need.REST,Need.COMPANY]:
		destination = Trips.Destination.BENCHES
	elif (world.day+citizen.household+citizen.member)%3!=0:
		return false
	citizen.last_outing_phase = phase
	var outing := Trips.plan(citizen.home_route,destination,citizen.plaza_slot)
	if not Trips.first_leg_clear(world,outing): return false
	citizen.outing = outing
	return true

func choose_visit(citizen: Resident) -> Trips.Outing:
	var from := citizen.home_route[int(citizen.home_route.size()/2)]
	var best := -INF
	var selected: Trips.Outing
	for neighbor in residents:
		if neighbor.household==citizen.household or not neighbor.actor.visible or neighbor.outing: continue
		var host := neighbor.home_route[int(neighbor.home_route.size()/2)]
		var proposal := Trips.visit(from,host,citizen.member)
		if not proposal: continue
		var id := relationship_id(citizen.id,neighbor.id)
		var affinity: int = relationships.get(id,0)
		if affinity<0: continue
		var meeting: Dictionary = reunions.get(id,{})
		var score := float(affinity)*12.0-from.distance_to(host)
		if int(meeting.get("day",0))==world.day and not meeting.get("met",false): score += 40.0
		if score>best and Trips.first_leg_clear(world,proposal):
			selected = proposal
			best = score
	return selected

func update_outing(citizen: Resident, delta: float, head_home: bool) -> bool:
	if not citizen.outing: return false
	var outing := citizen.outing
	if head_home: Trips.turn_back(outing)
	if not head_home and paused(citizen,delta): return true
	var actor := citizen.actor
	var was_here := Trips.at_destination(outing)
	if Trips.advance(world,actor,outing,world.clock,delta,pace(citizen)):
		citizen.outing = null
		reset_motion(actor)
		return true
	var here := Trips.at_destination(outing)
	if here and not was_here:
		if outing.destination==Trips.Destination.LUNCH: citizen.hunger = .12
		if outing.destination==Trips.Destination.BENCHES: citizen.fatigue = .22
	if here:
		var pose: int = Trips.EXPRESSIONS[outing.destination]
		if outing.destination==Trips.Destination.VISIT and outing.leave_at-world.clock<Trips.STOP_SECONDS-2.0:
			pose = Motion.Pose.LISTEN
		Motion.set_pose(actor,pose)
		if actor.position.distance_squared_to(world.alien.position)<35.0*35.0:
			Motion.animate_mesh(actor,world.clock,1.0)
	else:
		Motion.set_pose(actor,Motion.Pose.IDLE)
		Motion.animate_mesh(actor,world.clock,0.0)
	return true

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
	var pose := citizen.pose
	var peer := resident_for(citizen.face)
	if peer and peer.face==actor and citizen.hold_until-world.clock<SOCIAL_DURATION*.45:
		if pose==Motion.Pose.TALK: pose = Motion.Pose.AGREE
		elif pose==Motion.Pose.LISTEN: pose = Motion.Pose.TALK
	Motion.set_pose(actor,pose)
	if actor.position.distance_squared_to(world.alien.position)<35.0*35.0:
		Motion.animate_mesh(actor,world.clock,1.0)
	return true

func reset_motion(actor: Node3D):
	var citizen := resident_for(actor)
	if citizen==null: return
	citizen.hold_until = 0.0
	citizen.outing = null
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

func consider_company(first: Resident, day: int, near_player: bool = true) -> bool:
	if not can_meet(first): return false
	if first.purpose not in [Need.ERRAND,Need.COMPANY,Need.REST]: return false
	var second := choose_company(first,day)
	if not second: return false
	var pair := first.household==second.household
	var relation_id := relationship_id(first.id,second.id)
	var reunion: Dictionary = reunions.get(relation_id,{})
	var making_up: bool = int(reunion.get("day",0))==day and not reunion.get("met",false)
	var affinity: int = relationships.get(relation_id,0)
	var event := posmod(first.household+second.household*2+day+int(world.day_time/12.0),7)
	var stressed := first.personality in [Personality.SHORT_TEMPERED,Personality.ANXIOUS] or second.personality==Personality.SHORT_TEMPERED
	var argument: bool = not making_up and stressed and (event<=1 or (affinity<0 and event<=2) or (first.stress>=3 and event==3))
	var reply := Motion.Pose.ARGUE if argument else (Motion.Pose.LAUGH if making_up or affinity>=2 else Motion.Pose.LISTEN)
	hold(first,SOCIAL_DURATION,Motion.Pose.ARGUE if argument else Motion.Pose.TALK,second.actor)
	hold(second,SOCIAL_DURATION,reply,first.actor)
	if making_up: reunion.met = true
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
	if near_player and (argument or checking_in) and favor.is_empty() and last_favor_day<day:
		var kind := FavorKind.CHECK_IN if checking_in else (FavorKind.NOISE if event%2==0 else FavorKind.CLEAR_PATH)
		favor = {"from":first.id,"to":second.id,"day":day,"stage":Favor.OFFER,"kind":kind,"agreed":false}
		last_favor_day = day
	return true

func choose_company(first: Resident, day: int) -> Resident:
	var next: Resident
	var best := -INF
	for candidate in residents:
		if first==candidate or not candidate.actor.visible: continue
		var gap := candidate.actor.position.distance_squared_to(first.actor.position)
		if gap<.45*.45 or gap>SOCIAL_RANGE*SOCIAL_RANGE or not can_meet(candidate): continue
		var id := relationship_id(first.id,candidate.id)
		var affinity: int = relationships.get(id,0)
		var reunion: Dictionary = reunions.get(id,{})
		var score := float(affinity)*4.0-gap+(.5 if first.household==candidate.household else 0.0)
		if int(reunion.get("day",0))==day and not reunion.get("met",false): score += 15.0
		if score>best and world.police_has_sight(first.actor.position,candidate.actor.position):
			next = candidate
			best = score
	return next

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
	var kind: int = origin.memory
	var event_day: int = origin.last
	var hops := 1
	if kind not in [Memory.HELPED,Memory.REBUFFED,Memory.SIGHTING] or int(origin.heard_day)>event_day:
		kind = int(origin.heard)
		event_day = int(origin.heard_day)
		hops = int(origin.get("heard_hops",1))+1
	if kind not in [Memory.HELPED,Memory.REBUFFED,Memory.SIGHTING] or hops>NEWS_HOPS:
		return
	if event_day<=0 or day-event_day>NEWS_AGE: return
	var entry := contact(listener.id)
	if int(entry.last)>=event_day or int(entry.heard_day)>=event_day: return
	entry.heard = kind
	entry.heard_day = event_day
	entry.heard_hops = hops
	contacts[listener.id] = entry

func report_delay(actor: Node3D) -> float:
	var citizen := resident_for(actor)
	if not citizen: return 1.35
	var entry := contact(citizen.id)
	var profile: Array = PROFILE[citizen.personality]
	var heard_recently: bool = entry.heard==Memory.SIGHTING and world.day-int(entry.heard_day)<=NEWS_AGE
	return clampf(1.35*float(profile[3])+float(entry.trust)*.19-float(entry.suspicion)*.16
		-(.19 if heard_recently else .0),.65,2.5)

func will_keep_quiet(actor: Node3D) -> bool:
	var citizen := resident_for(actor)
	if citizen==null or citizen.personality in [Personality.CURIOUS,Personality.ANXIOUS,Personality.SHORT_TEMPERED]:
		return false
	return int(contact(citizen.id).trust)>=2

func witness(actor: Node3D, quiet: bool = false):
	var citizen := resident_for(actor)
	if not citizen: return
	if not quiet: remember(citizen,Memory.SIGHTING,0)
	hold(citizen,2.6,Motion.Pose.LISTEN if quiet else Motion.Pose.STARTLED,world.alien)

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
		citizen.last_outing_phase = -1
		citizen.greeted_day = 0
	for pair in reunions.keys():
		if int(reunions[pair].day)<day-1: reunions.erase(pair)
	if not favor.is_empty() and favor.stage==Favor.OFFER and day-int(favor.day)>2: favor.clear()
	next_update = 0.0

func can_talk(citizen: Resident) -> bool:
	return citizen!=null and citizen.actor.visible and world.town_activities.town_ready() 		and world.technology.outdoor_safe() and not world.lan_coop.controls_game() 		and citizen.actor.get_meta("flee_until",0.0)<=world.clock 		and citizen.actor.position.distance_squared_to(world.alien.position)<=INTERACTION_RANGE*INTERACTION_RANGE 		and world.police_has_sight(citizen.actor.position,world.alien.position)

func offer_dialogue():
	if world.town_activities.button.visible or not world.town_activities.town_ready() 		or not world.technology.outdoor_safe() or world.adventure.action.visible: return
	call_over_for_favor()
	var selected: Resident
	var nearest := INTERACTION_RANGE*INTERACTION_RANGE
	for citizen in residents:
		if not citizen.actor.visible: continue
		var distance := citizen.actor.position.distance_squared_to(world.alien.position)
		if distance<=nearest and can_talk(citizen):
			selected = citizen
			nearest = distance
	if selected: world.town_activities.offer("Talk to "+display_name(selected),talk.bind(selected))

func call_over_for_favor():
	if favor.is_empty() or favor.stage!=Favor.OFFER: return
	var key := str(favor.day)+"/"+str(favor.from)
	if key==favor_cue: return
	var sender: Resident = by_id[favor.from]
	var actor := sender.actor
	if not actor.visible or actor.position.distance_squared_to(world.alien.position)>7.4*7.4: return
	if not world.police_has_sight(actor.position,world.alien.position): return
	favor_cue = key
	hold(sender,2.0,Motion.Pose.WAVE,world.alien)
	world.technology.robot.remind("Hey, could I ask you something?",display_name(sender))

func talk(citizen: Resident):
	if not can_talk(citizen): return
	var entry := contact(citizen.id)
	var text: String = ACTIVITIES[citizen.purpose]
	var greeting: String = PROFILE[citizen.personality][4]
	if entry.memory==Memory.NONE: remember(citizen,Memory.MET,0)
	if entry.memory in [Memory.NONE,Memory.MET] and world.day-int(entry.heard_day)<=NEWS_AGE:
		if entry.heard==Memory.HELPED: greeting = "A neighbor told me you helped them out. I thought that was kind of you."
		elif entry.heard==Memory.REBUFFED: greeting = "I think one of my neighbors mentioned you."
		elif entry.heard==Memory.SIGHTING: greeting = "Someone saw strange lights the other night. Did you see anything?"
	elif entry.memory==Memory.HELPED:
		greeting = "Thanks for helping us sort things out the other day."
	elif entry.memory==Memory.REBUFFED:
		greeting = "I’d rather leave that disagreement where it is."
	elif entry.memory==Memory.SIGHTING:
		greeting = "You were around when I saw those lights. I’m still thinking about that."
	if Trips.at_destination(citizen.outing):
		text = Trips.DESCRIPTIONS[citizen.outing.destination]
	for pair: String in reunions:
		var meeting: Dictionary = reunions[pair]
		if not meeting.met or world.day-int(meeting.day)>1: continue
		var people := pair.split("|")
		if citizen.id in people:
			var other: Resident = by_id[people[0] if people[1]==citizen.id else people[1]]
			greeting = "I saw "+display_name(other)+" again. We had a much better talk this time."
			break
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
			ui.goals.discover(ui.goals.NEIGHBOR_FAVOR,true)
			ui.goals.update_tracked_route()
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
			if agreed and not checking_in and (reunions.has(pair) or reunions.size()<MAX_REUNIONS):
				reunions[pair] = {"day":world.day+1,"met":false}
			if agreed: world.recycling_cash += 2.0
			var reply := "I’m glad we talked it through. Here’s two bucks for your trouble." if agreed else "I hear you. I’ll give them some room."
			if checking_in: reply = "Glad they’re okay. Here’s two bucks for checking in." if agreed else "I’ll stop by myself when I get a chance."
			elif agreed and sender.plaza_slot>=0 and recipient.plaza_slot>=0:
				reply = "We’ll catch up by the plaza benches tomorrow. Here’s two bucks for your trouble."
			ui.open_panel(display_name(sender),"Favor complete",reply)
			ui.add_choice("See you around",ui.close_panel)

func active_favor() -> bool:
	return not favor.is_empty() and favor.stage!=Favor.OFFER

func favor_target() -> Resident:
	if not active_favor(): return null
	return by_id[favor.to] if favor.stage==Favor.DELIVER else by_id[favor.from]

func favor_location() -> Vector3:
	var citizen := favor_target()
	if not citizen: return Vector3.INF
	if citizen.actor.visible and citizen.outing:
		return citizen.outing.route[-1] if citizen.outing.direction>0 else citizen.outing.route[0]
	return citizen.home_route[int(citizen.home_route.size()/2)]

func favor_details() -> Dictionary:
	var citizen := favor_target()
	if not citizen: return {"label":"The neighbor’s favor is finished."}
	var place := "Look outside near their home during daylight."
	if not citizen.actor.visible: place = "They’re home. Try the same block when they come out."
	if citizen.actor.visible and citizen.outing and citizen.outing.direction>0:
		place = "They’re visiting a neighbor. The waypoint marks the block." if citizen.outing.destination==Trips.Destination.VISIT 			else "Try the "+str(Trips.NAMES[citizen.outing.destination])+"."
	return {"label":"Talk to "+display_name(citizen),"bring":place,"at":favor_location()}

func snapshot() -> Dictionary:
	return {"contacts":contacts.duplicate(true),"rapport":household_rapport.duplicate(),
		"favor":favor.duplicate(),"last_favor_day":last_favor_day,"relationships":relationships.duplicate(),"reunions":reunions.duplicate(true)}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	var saved: Variant = data.get("contacts",{})
	var rapport: Variant = data.get("rapport",{})
	var task: Variant = data.get("favor",{})
	var last: Variant = data.get("last_favor_day",0)
	var ties: Variant = data.get("relationships",{})
	if not ties is Dictionary or ties.size()>MAX_RELATIONSHIPS: return false
	for pair in ties:
		if not valid_pair(pair) or not bounded(ties[pair],-3,3): return false
	var meetings: Variant = data.get("reunions",{})
	if not meetings is Dictionary or meetings.size()>MAX_REUNIONS: return false
	for pair in meetings:
		if not valid_pair(pair): return false
		var meeting: Variant = meetings[pair]
		if not meeting is Dictionary or not bounded(meeting.get("day"),1,day+1) or not meeting.get("met") is bool: return false
	if not saved is Dictionary or not rapport is Dictionary or not task is Dictionary: return false
	if saved.size()>MAX_MEMORY or rapport.size()>residents.size()/2 or not bounded(last,0,day): return false
	for id in saved:
		if not by_id.has(id) or not saved[id] is Dictionary: return false
		var entry: Dictionary = saved[id]
		if not bounded(entry.get("heard_hops",1),1,NEWS_HOPS): return false
		if not bounded(entry.get("trust"),-3,3) or not bounded(entry.get("suspicion"),0,3) 			or not bounded(entry.get("memory"),Memory.NONE,Memory.SIGHTING) or not bounded(entry.get("heard"),Memory.NONE,Memory.SIGHTING) 			or not bounded(entry.get("last"),0,day) or not bounded(entry.get("heard_day"),0,day): return false
	for home in rapport:
		if not bounded(home,0,residents.size()/2-1) or not bounded(rapport[home],-3,3): return false
	return task.is_empty() or (by_id.has(task.get("from")) and by_id.has(task.get("to")) and task.from!=task.to 		and task.get("day")==last and last>0 and bounded(task.get("stage"),Favor.OFFER,Favor.RETURN) 		and bounded(task.get("kind"),FavorKind.NOISE,FavorKind.CHECK_IN) and task.get("agreed") is bool)

func valid_pair(pair: Variant) -> bool:
	if not pair is String: return false
	var ids: PackedStringArray = pair.split("|")
	return ids.size()==2 and ids[0]<ids[1] and by_id.has(ids[0]) and by_id.has(ids[1])

func bounded(value: Variant, low: int, high: int) -> bool:
	return value is int and value>=low and value<=high

func restore(data: Dictionary):
	contacts = data.get("contacts",{}).duplicate(true)
	household_rapport = data.get("rapport",{}).duplicate()
	favor = data.get("favor",{}).duplicate()
	relationships = data.get("relationships",{}).duplicate()
	reunions = data.get("reunions",{}).duplicate(true)
	last_favor_day = data.get("last_favor_day",0)
	social_cursor = 0
	favor_cue = ""
	for citizen in residents: reset_motion(citizen.actor)
	new_day(world.day)
