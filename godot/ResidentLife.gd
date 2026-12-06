extends RefCounted
## Offline routines, social encounters, and conversations for permanent households.

const Reputation := preload("res://ResidentReputation.gd")
const Requests := preload("res://ResidentRequests.gd")
const Day := preload("res://ResidentDay.gd")
const Bonds := preload("res://ResidentBonds.gd")
const Trips := preload("res://ResidentTrips.gd")
const Motion := preload("res://ResidentMotion.gd")
const Plaza := preload("res://CommunityPlaza.gd")
enum Personality { WARM, RESERVED, CURIOUS, SHORT_TEMPERED, HARDWORKING, EASYGOING, ANXIOUS, INDEPENDENT, GREEDY, DISHONEST, UNPREDICTABLE }
enum Need { ERRAND, WORK, FOOD, REST, COMPANY, SHELTER }
enum Goal { LIVELIHOOD, BELONGING, PEACE, NOVELTY }
enum Memory { NONE, MET, HELPED, REBUFFED, SIGHTING }
enum Favor { OFFER, DELIVER, RETURN, SEARCH }
const FavorKind := Requests.Kind
const DECISION_INTERVAL := .65
const INTERACTION_RANGE := 3.0
const SOCIAL_RANGE := 3.5
const SOCIAL_DURATION := 4.5
const MAX_MEMORY := 180
const MAX_RELATIONSHIPS := 96
const MAX_REUNIONS := 12
const NEWS_AGE := 2
const NEWS_HOPS := 2
const MAX_REPUTATION := Reputation.MAX_SCORE
const WAVE_COOLDOWN := 3.0
const INVITATION_WINDOW := 8.0
const GREETING_RANGE := 5.2
const OVERHEAR_RANGE := 7.0
const REPUTATION_NEEDED := [0,4,2,5,3,0,5,3,2,3,2]
const GOALS := [Goal.BELONGING,Goal.PEACE,Goal.NOVELTY,Goal.PEACE,Goal.LIVELIHOOD,Goal.PEACE,
	Goal.PEACE,Goal.LIVELIHOOD,Goal.LIVELIHOOD,Goal.LIVELIHOOD,Goal.NOVELTY]
const RESOLUTION_AGE := 2

const PROFILE := [
	[1.00,1.28,.87,1.00,"Come say hello if you see me out later."],
	[.86,.72,1.18,.92,"I like this street best when it's quiet."],
	[1.08,1.16,.93,.77,"There’s always something new if you look closely."],
	[1.10,.83,.99,.86,"I hope the rest of the day goes a little smoother."],
	[1.16,.95,.76,.96,"I’m trying to get a few things done before supper."],
	[.91,1.02,1.32,1.27,"I’ll get around to it. There’s still daylight."],
	[1.03,.93,1.13,.72,"I like to know who’s around before I go too far."],
	[1.07,.85,.91,1.12,"I’m used to doing things my own way."],
	[1.12,.94,.89,.95,"If there’s a bargain going, I’d like first look."],
	[1.00,1.03,.95,.86,"People around here get their stories mixed up. Mine’s the one to remember."],
	[1.04,1.06,.99,1.00,"I had a plan this morning. You should hear the new one."],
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
	var job: int
	var phase := Day.Phase.AT_HOME
	var break_until := 0.0
	var outing: Trips.Outing
	var last_outing_phase := -1
	var greeted_day := 0
	var wave_after := 0.0
	var neighborhood: int
	var household: int
	var member: int
	var personality: int
	var shift: float
	var purpose := Need.ERRAND
	var stress := 0
	var mood := 0
	var mood_until := 0.0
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
var bonds := Bonds.new()
var requests := Requests.new()
var reunions: Dictionary = {}
var resolutions: Dictionary = {}
var last_favor_day := 0
var next_update := 0.0
var social_cursor := 0
var favor_cue := ""
var goodwill := 0
var last_recycle_day := 0
var neighborhood_reputation := Reputation.new()
var invited: Resident
var invitation_ends := 0.0
var next_call := 0.0
var invitation: Label3D
var overheard: Label3D
var overheard_pair: Array[Resident] = []
var overheard_lines := PackedStringArray()
var overheard_until := 0.0

func register(actor: Node3D, house: int, member: int, route: PackedVector3Array):
	var citizen := Resident.new()
	# The housing builder preserves household order even when a lot is moved.
	citizen.id = "%d/%d" % [house,member]
	citizen.household = house
	citizen.member = member
	citizen.actor = actor
	citizen.home_route = route
	citizen.neighborhood = Reputation.area_at(route[0])
	citizen.job = Day.job_for(house,member)
	if Trips.has_plaza_access(route):
		citizen.plaza_slot = plaza_resident_count()
	# Preserve the original cast in the starter streets and around the plaza.
	citizen.personality = posmod(house*5+member*3,Personality.INDEPENDENT+1)
	if house>=8 and citizen.plaza_slot<0 and member==1 and house%2==0:
		citizen.personality = Personality.GREEDY+posmod(house/2,3)
	var heritage: int = actor.get_meta("old_town_role",-1)
	if heritage>=0:
		citizen.personality = preload("res://OldTownArt.gd").PERSONALITIES[heritage]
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
	requests.setup(game)
	invitation = world.town_activities.label_at(world,Vector3.ZERO,"",36)
	invitation.modulate = Color("#fff1bf")
	invitation.hide()
	overheard = world.town_activities.label_at(world,Vector3.ZERO,"",31)
	overheard.hide()

func display_name(citizen: Resident) -> String:
	return citizen.actor.get_meta("resident_name","Neighbor")

func pace(citizen: Resident) -> float:
	var stride := 2.2*float(PROFILE[citizen.personality][0])
	if graywater_unsettled(citizen,world.day,world.day_time): stride *= 1.24
	return stride

func departure(citizen: Resident) -> float:
	return 1.0+citizen.shift

func evening(citizen: Resident) -> float:
	return 113.0 if citizen.actor.get_meta("old_town_role",-1)==4 else 88.0+citizen.shift

func update_choices(day: int, time: float, raining: bool, delta: float):
	next_update -= delta
	if next_update>0.0: return
	next_update = DECISION_INTERVAL
	settle_unclaimed_favor(day,time)
	for citizen in residents:
		update_needs(citizen,day,time)
		citizen.phase = Day.phase(time,departure(citizen),evening(citizen),citizen.shift)
		if time>=citizen.mood_until: citizen.mood = 0
		var rapport: int = household_rapport.get(citizen.household,0)
		var stress := -rapport-citizen.mood+int(raining)+int(citizen.hunger>=.76)
		if graywater_unsettled(citizen,day,time): stress += 2
		citizen.stress = clampi(stress,0,5)
		citizen.purpose = choose_need(citizen,day,time,raining)
	if time<12.0 or time>=79.0: return
	look_for_greeting(day)
	# Inspect a few residents on each pass, rather than comparing every pair every frame.
	for i in range(mini(8,residents.size())):
		var citizen := residents[social_cursor]
		social_cursor = (social_cursor+1)%residents.size()
		var near_player := citizen.actor.position.distance_squared_to(world.alien.position)<=32.0*32.0
		if not near_player and posmod(int(time*3.0)+citizen.household,6)!=0: continue
		if consider_company(citizen,day): break

func look_for_greeting(day: int):
	if invited or world.clock<next_call or not world.town_activities.town_ready() or not world.technology.outdoor_safe(): return
	var best := -INF
	var nearest: Resident
	for citizen in residents:
		var distance := citizen.actor.position.distance_squared_to(world.alien.position)
		if distance>GREETING_RANGE*GREETING_RANGE or citizen.greeted_day==day or not can_meet(citizen): continue
		var trust := int(contact(citizen.id).trust)
		var score := trust*(GREETING_RANGE*GREETING_RANGE+1.0)-distance
		if score<=best or (trust<1 and neighborhood_score(citizen.neighborhood)<2): continue
		if favor_contact(citizen) or not open_to_chat(citizen) or not reachable(citizen,GREETING_RANGE): continue
		nearest = citizen
		best = score
	if nearest: greet_player(nearest,day)

func greet_player(citizen: Resident, day: int) -> bool:
	if invited or world.clock<next_call or citizen.greeted_day==day: return false
	if not reachable(citizen,GREETING_RANGE) or not can_meet(citizen) or not open_to_chat(citizen): return false
	if neighborhood_score(citizen.neighborhood)<2 and int(contact(citizen.id).trust)<1: return false
	if favor_contact(citizen): return false
	citizen.greeted_day = day
	next_call = world.clock+12.0
	invite_conversation(citizen)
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

func graywater_unsettled(citizen: Resident, day: int, time: float) -> bool:
	if not world.adventure.chapters.fog_cleared(): return false
	var shift := floori(time/11.0)
	var swing := posmod(citizen.household*17+citizen.member*11+day*13+shift*7,19)
	return swing<(8 if citizen.personality in [Personality.RESERVED,Personality.ANXIOUS,Personality.SHORT_TEMPERED] else 4)

func choose_need(citizen: Resident, day: int, time: float, raining: bool) -> int:
	if not is_favor_participant(citizen):
		if world.adventure.chapters.fog_active() and posmod(citizen.household+citizen.member*3,5)!=0:
			return Need.SHELTER
		if time>35.0 and graywater_unsettled(citizen,day,time):
			return Need.SHELTER if citizen.personality in [Personality.RESERVED,Personality.ANXIOUS] else Need.COMPANY
	var profile: Array = PROFILE[citizen.personality]
	var hour := time+citizen.shift
	var shift := time>=departure(citizen) and hour<32.0 and citizen.job<=Day.Job.COURIER and not Day.rest_day(day,citizen.job)
	var lunch := hour>=33.0 and hour<48.0+float(profile[2])*5.0
	var unwind := hour>=67.0 or (citizen.personality==Personality.EASYGOING and hour>=23.0 and hour<32.0)
	var social_goal: bool = float(profile[1])>1.0 or (day+citizen.household)%3==0
	var scores: Array[float] = [3.0,-INF,1.0+citizen.hunger*5.0,1.0+citizen.fatigue*5.0,-INF,-INF]
	if shift: scores[Need.WORK] = 8.0
	if lunch: scores[Need.FOOD] += 9.0
	if citizen.hunger>=.76: scores[Need.FOOD] += 3.5
	if unwind or citizen.fatigue>=.72: scores[Need.REST] += 4.0
	if hour>45.0:
		scores[Need.COMPANY] = (5.5 if social_goal else 2.0)+citizen.mood*1.15
		if has_reunion(citizen,day): scores[Need.COMPANY] += 4.0
	match GOALS[citizen.personality]:
		Goal.LIVELIHOOD:
			scores[Need.WORK] += 1.8
			scores[Need.ERRAND] += 1.5
		Goal.BELONGING: scores[Need.COMPANY] += 1.4
		Goal.PEACE: scores[Need.REST] += citizen.stress*.6
		Goal.NOVELTY: scores[Need.ERRAND] += .7
	if citizen.personality==Personality.UNPREDICTABLE:
		# A new impulse each part of the day, stable between decisions and after reload.
		var impulse := posmod(day+citizen.household+int(hour/16.0),3)
		scores[[Need.ERRAND,Need.REST,Need.COMPANY][impulse]] += 3.4
	if raining:
		var rain_shy := citizen.personality in [Personality.RESERVED,Personality.ANXIOUS,Personality.EASYGOING]
		var staying_dry := (int(time/18.0)+day+citizen.household)%3!=0
		scores[Need.SHELTER] = (10.0 if rain_shy and staying_dry else 2.0)+citizen.stress*.7
	var best := Need.ERRAND
	for need in range(1,scores.size()):
		if scores[need]>scores[best]: best = need
	return best

func affect(citizen: Resident, change: int):
	citizen.mood = clampi(citizen.mood+change,-3,3)
	citizen.mood_until = world.day_time+14.0

func wants_home(citizen: Resident) -> bool:
	if citizen.actor.has_meta("old_town_role"): return false
	if citizen.purpose==Need.SHELTER: return true
	return world.day_time<citizen.break_until and not is_favor_participant(citizen)

func is_favor_participant(citizen: Resident) -> bool:
	return active_favor() and citizen.id in [favor.from,favor.to]

func pause_at(citizen: Resident, route: PackedVector3Array, step: int):
	if step==int(route.size()/2):
		if citizen.actor.has_meta("old_town_role"):
			hold(citizen,16.0+citizen.shift,Motion.Pose.WORK)
			return
		if begin_outing(citizen): return
		var phase := citizen.phase
		if phase!=citizen.last_outing_phase and phase in [Day.Phase.MORNING,Day.Phase.LUNCH,Day.Phase.AFTERNOON,Day.Phase.EVENING]:
			citizen.last_outing_phase = phase
			citizen.break_until = world.day_time+Day.rest_length(citizen.shift,phase)

		var duration: float = [1.5,6.0,5.0,7.0,2.0,4.0][citizen.purpose]
		var pose: int = [Motion.Pose.IDLE,Motion.Pose.WORK,Motion.Pose.EAT,Motion.Pose.REST,Motion.Pose.LISTEN,Motion.Pose.HUDDLE][citizen.purpose]
		hold(citizen,duration+citizen.shift*.28,pose)
		if citizen.purpose==Need.FOOD: citizen.hunger = .12
		if citizen.purpose==Need.REST: citizen.fatigue = .22

func has_reunion(citizen: Resident, day: int = -1) -> bool:
	if day<0: day = world.day
	for pair: String in reunions:
		if int(reunions[pair].day)!=day or reunions[pair].met: continue
		if citizen.id in pair.split("|"): return true
	return false

func begin_outing(citizen: Resident) -> bool:
	if citizen.outing or citizen.purpose==Need.SHELTER: return false
	var phase := citizen.phase
	if phase in [Day.Phase.AT_HOME,Day.Phase.ASLEEP] or phase==citizen.last_outing_phase: return false
	var trip: Trips.Outing
	if citizen.plaza_slot>=0:
		var meeting: Vector3 = world.plaza_market_story.meeting_site(citizen.plaza_slot,world.day,world.day_time)
		if meeting.is_finite() and not is_favor_participant(citizen):
			trip = Trips.plan_to(citizen.home_route,Trips.Destination.MARKET,citizen.plaza_slot,meeting)
			if Trips.first_leg_clear(world,trip):
				trip.plaza_meeting = true
				trip.stay_seconds = world.plaza_market_story.meeting_stay(citizen.plaza_slot,world.day,world.day_time)
				citizen.last_outing_phase = phase
				citizen.outing = trip
				return true
		var destination := Trips.Destination.BOARD
		if phase==Day.Phase.AFTERNOON and (has_reunion(citizen) or plans_to_meet_friend(citizen)):
			destination = Trips.Destination.BENCHES
		elif citizen.purpose==Need.FOOD: destination = Trips.Destination.LUNCH
		elif world.weekly_market.is_open() and citizen.purpose in [Need.ERRAND,Need.COMPANY]:
			destination = Trips.Destination.MARKET
		elif citizen.purpose in [Need.ERRAND,Need.COMPANY] and world.plaza_merchant.is_open() \
			and (citizen.job==Day.Job.SHOPPER or GOALS[citizen.personality]==Goal.LIVELIHOOD):
			destination = Trips.Destination.MERCHANT
		elif citizen.purpose in [Need.REST,Need.COMPANY]: destination = Trips.Destination.BENCHES
		elif citizen.purpose==Need.WORK: destination = Trips.Destination.ERRAND
		if destination==Trips.Destination.MERCHANT:
			var at := Plaza.MERCHANT+Vector3(-1.1+float(citizen.plaza_slot%4)*.85,0,-2.0-float(citizen.plaza_slot/4)*.8)
			trip = Trips.plan_to(citizen.home_route,destination,citizen.plaza_slot,at)
		else:
			trip = Trips.plan(citizen.home_route,destination,citizen.plaza_slot)
		if not Trips.first_leg_clear(world,trip): trip = null
	elif phase==Day.Phase.AFTERNOON and citizen.purpose==Need.COMPANY and not world.rain_today:
		trip = choose_visit(citizen)
	if not trip:
		var destination := Trips.Destination.ERRAND
		match citizen.purpose:
			Need.WORK: destination = Trips.Destination.DUTY
			Need.FOOD, Need.REST: destination = Trips.Destination.LOCAL_REST
		trip = Trips.local_stop(world,citizen.home_route,destination,citizen.member)
	if not trip: return false
	trip.stay_seconds = Day.stop_time(phase,citizen.job,Day.rest_day(world.day,citizen.job))
	citizen.last_outing_phase = phase
	citizen.outing = trip
	return true

func plans_to_meet_friend(citizen: Resident) -> bool:
	if world.rain_today: return false
	for pair: String in bonds.records:
		if bonds.status(pair,world.day)!=Bonds.Status.FRIEND: continue
		var people := pair.split("|")
		if citizen.id not in people: continue
		var other: Resident = by_id[people[0] if people[1]==citizen.id else people[1]]
		if other.plaza_slot>=0 and posmod(world.day+citizen.household+other.household,4)==0:
			return true
	return false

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
		var bond := bonds.status(id,world.day)
		if bond==Bonds.Status.RIVAL or affinity<0 or world.plaza_market_story.giving_space(citizen.plaza_slot,neighbor.plaza_slot,world.day): continue
		var meeting: Dictionary = reunions.get(id,{})
		var score := float(affinity)*12.0-from.distance_to(host)
		if bond==Bonds.Status.FRIEND: score += 32.0
		if int(meeting.get("day",0))==world.day and not meeting.get("met",false): score += 40.0
		if score>best and Trips.first_leg_clear(world,proposal):
			selected = proposal
			best = score
	return selected

func update_outing(citizen: Resident, delta: float, head_home: bool) -> bool:
	if not citizen.outing: return false
	var outing := citizen.outing
	var meeting_closed: bool = outing.plaza_meeting and not world.plaza_market_story.meeting_site(citizen.plaza_slot,world.day,world.day_time).is_finite()
	if head_home or meeting_closed or (outing.destination==Trips.Destination.MERCHANT and not world.plaza_merchant.is_open()):
		Trips.turn_back(outing)
	if not head_home and paused(citizen,delta): return true
	var actor := citizen.actor
	var was_here := Trips.at_destination(outing)
	if Trips.advance(world,actor,outing,world.clock,delta,pace(citizen)):
		citizen.outing = null
		reset_motion(actor)
		if not head_home:
			citizen.break_until = world.day_time+Day.rest_length(citizen.shift,citizen.phase)
		return true
	var here := Trips.at_destination(outing)
	if here and not was_here:
		if not outing.plaza_meeting: offer_activity_request(citizen)
		if outing.destination==Trips.Destination.LUNCH or citizen.purpose==Need.FOOD: citizen.hunger = .12
		if outing.destination in [Trips.Destination.BENCHES,Trips.Destination.LOCAL_REST]: citizen.fatigue = .22
	if here:
		var pose: int = Trips.EXPRESSIONS[outing.destination]
		if outing.plaza_meeting:
			pose = world.plaza_market_story.meeting_pose(citizen.plaza_slot,world.day)
			var toward: Vector3 = world.plaza_market_story.meeting_focus(citizen.plaza_slot,world.day)-actor.position
			if toward.length_squared()>.05:
				actor.rotation.y = lerp_angle(actor.rotation.y,atan2(toward.x,toward.z),minf(1.0,delta*7.0))
		elif outing.destination==Trips.Destination.VISIT and outing.leave_at-world.clock<outing.stay_seconds-2.0:
			pose = Motion.Pose.LISTEN
		elif outing.destination==Trips.Destination.LOCAL_REST and citizen.phase==Day.Phase.LUNCH:
			pose = Motion.Pose.EAT
		elif outing.destination==Trips.Destination.DUTY:
			match citizen.job:
				Day.Job.GARDENER: pose = Motion.Pose.TEND
				Day.Job.HANDYMAN: pose = Motion.Pose.REPAIR
				Day.Job.VOLUNTEER, Day.Job.COURIER: pose = Motion.Pose.READ
		Motion.set_pose(actor,pose)
		if actor.position.distance_squared_to(world.alien.position)<35.0*35.0:
			Motion.animate_mesh(actor,world.clock,1.0)
	else:
		Motion.set_pose(actor,Motion.Pose.IDLE)
		Motion.animate_mesh(actor,world.clock,0.0)
	return true

func offer_activity_request(citizen: Resident):
	if not favor.is_empty() or last_favor_day>=world.day or world.day_time<12.0 or world.day_time>=70.0: return
	var previous: Dictionary = resolutions.get(citizen.id,{})
	if previous.get("sender",false) and int(previous.day)>=world.day-1: return
	var seed := posmod(world.day+citizen.plaza_slot+citizen.household*3+citizen.member,11)
	var kind := -1
	if world.rain_today and citizen.purpose in [Need.ERRAND,Need.WORK] and seed<4:
		kind = FavorKind.CLEANUP
	elif citizen.purpose==Need.WORK and (seed==4 or (citizen.personality==Personality.GREEDY and seed<3)) \
		and citizen.job in [Day.Job.HANDYMAN,Day.Job.COURIER,Day.Job.VOLUNTEER]:
		kind = FavorKind.SUPPLIES
	elif citizen.purpose in [Need.WORK,Need.ERRAND,Need.FOOD] and seed in [5,8]:
		kind = FavorKind.LOST_ITEM
	if kind<0: return
	var partner := request_partner(citizen)
	if partner: create_activity_request(citizen,partner,kind,seed)

func request_partner(citizen: Resident) -> Resident:
	var family: Resident = by_id.get("%d/%d" % [citizen.household,1-citizen.member])
	var selected := family
	var best := 25.0*25.0
	for other in residents:
		if other.household==citizen.household or not other.actor.visible: continue
		var distance := citizen.actor.position.distance_squared_to(other.actor.position)
		if distance>25.0*25.0: continue
		var pair := relationship_id(citizen.id,other.id)
		var bond := bonds.status(pair,world.day)
		if bond==Bonds.Status.RIVAL or int(relationships.get(pair,0))<0: continue
		var score := distance-(160.0 if bond==Bonds.Status.FRIEND else 0.0)
		if score<best:
			best = score
			selected = other
	return selected

func create_activity_request(sender: Resident, recipient: Resident, kind: int, seed: int) -> bool:
	if not favor.is_empty() or last_favor_day>=world.day or sender==recipient: return false
	var site := sender.home_route[int(sender.home_route.size()/2)]
	if sender.outing: site = sender.outing.route[-1]
	var points := requests.place_items(site,kind,seed)
	if points.size()!=requests.target_count(kind): return false
	open_favor(sender,recipient,kind,world.day)
	if not points.is_empty():
		favor.spots = points
		favor.item = sender.job
		favor.found = 0
	return true

func open_favor(sender: Resident, recipient: Resident, kind: int, day: int):
	favor = {"from":sender.id,"to":recipient.id,"day":day,"stage":Favor.OFFER,"kind":kind,
		"agreed":false,"resolve_at":minf(87.0,world.day_time+34.0)}
	last_favor_day = day

func settle_unclaimed_favor(day: int, time: float):
	if favor.is_empty() or favor.stage!=Favor.OFFER or not favor.has("resolve_at"): return
	if day==int(favor.day) and time<float(favor.resolve_at): return
	var sender: Resident = by_id[favor.from]
	var recipient: Resident = by_id[favor.to]
	var kind: int = favor.kind
	var settled_day := mini(day,int(favor.day)+1)
	var pair := relationship_id(sender.id,recipient.id)
	var disagreement := kind in [FavorKind.NOISE,FavorKind.CLEAR_PATH]
	var avoid := disagreement and (bonds.status(pair,day)==Bonds.Status.RIVAL \
		or (int(relationships.get(pair,0))<0 and sender.personality in [Personality.RESERVED,Personality.ANXIOUS,Personality.SHORT_TEMPERED]))
	if not avoid:
		if disagreement:
			bonds.record_repair(pair,settled_day)
			world.plaza_market_story.record_reconciliation(sender.plaza_slot,recipient.plaza_slot)
		if relationships.has(pair) or relationships.size()<MAX_RELATIONSHIPS:
			relationships[pair] = mini(int(relationships.get(pair,0))+1,3)
			if sender.household==recipient.household: household_rapport[sender.household] = relationships[pair]
	for citizen in [sender,recipient]:
		var peer := recipient if citizen==sender else sender
		resolutions[citizen.id] = {"kind":kind,"day":settled_day,"peer":peer.id,"avoided":avoid,"sender":citizen==sender}
		if day==int(favor.day): affect(citizen,-1 if avoid else 1)
	if day==int(favor.day) and can_meet(sender) and can_meet(recipient) \
		and sender.actor.position.distance_squared_to(recipient.actor.position)<=SOCIAL_RANGE*SOCIAL_RANGE \
		and world.police_has_sight(sender.actor.position,recipient.actor.position):
		hold(sender,2.5,Motion.Pose.IDLE if avoid else Motion.Pose.AGREE,recipient.actor)
		if not avoid: hold(recipient,2.5,Motion.Pose.AGREE,sender.actor)
	favor.clear()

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
	if citizen==invited and invitation_ends-world.clock<INVITATION_WINDOW-1.4:
		pose = Motion.Pose.LISTEN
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

func consider_company(first: Resident, day: int) -> bool:
	if not can_meet(first): return false
	var second := setup_partner(first,day)
	var competing := second!=null
	if not second:
		if first.purpose not in [Need.ERRAND,Need.COMPANY,Need.REST]: return false
		second = choose_company(first,day)
	if not second: return false
	var pair := first.household==second.household
	var relation_id := relationship_id(first.id,second.id)
	var reunion: Dictionary = reunions.get(relation_id,{})
	var making_up: bool = int(reunion.get("day",0))==day and not reunion.get("met",false)
	var affinity: int = relationships.get(relation_id,0)
	var relation := bonds.status(relation_id,day)
	var event := posmod(first.household+second.household*2+day+int(world.day_time/12.0),7)
	var stressed := first.stress>=3 or second.stress>=3 \
		or first.personality in [Personality.SHORT_TEMPERED,Personality.ANXIOUS] or second.personality==Personality.SHORT_TEMPERED
	var clash := stressed and second.personality in [Personality.SHORT_TEMPERED,Personality.INDEPENDENT]
	var competing_for_space := competing and affinity<=0 and relation!=Bonds.Status.FRIEND
	var argument: bool = not making_up and (competing_for_space or relation==Bonds.Status.RIVAL or (stressed and
		(event<=1 or (affinity<0 and event<=2) or (first.stress>=3 and event==3) or (clash and event<5))))
	if argument and not pair:
		world.plaza_market_story.record_argument(first.plaza_slot,second.plaza_slot,day,world.day_time)
	affect(first,-2 if argument else 1)
	affect(second,-2 if argument else 1)
	bonds.record_encounter(relation_id,day,-2 if argument else (2 if making_up or affinity>=1 else 1))
	var reply := Motion.Pose.ARGUE if argument else (Motion.Pose.LAUGH if making_up or relation==Bonds.Status.FRIEND else Motion.Pose.LISTEN)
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
	var checking_in := not argument and (affinity>=1 or relation==Bonds.Status.FRIEND) \
		and (second.fatigue>.55 or second.stress>=2) and first.personality==Personality.WARM
	if (argument or checking_in) and favor.is_empty() and last_favor_day<day:
		var kind := FavorKind.CHECK_IN if checking_in else (FavorKind.NOISE if event%2==0 else FavorKind.CLEAR_PATH)
		open_favor(first,second,kind,day)
	if argument:
		var subject := event%2
		stage_overheard(first,second,
			["Could you keep it down?","It’s the middle of the day!"] if subject==0
			else ["The path is blocked again.","I was just about to clear it!"])
	elif making_up or checking_in or relation==Bonds.Status.FRIEND:
		stage_overheard(first,second,["How have you been?","Better now that we’ve talked."] if making_up
			else ["Good to see you out.","I’ll see you around."])
	return true

func setup_partner(citizen: Resident, day: int) -> Resident:
	if citizen.plaza_slot<0 or not Trips.at_destination(citizen.outing) or not citizen.outing.plaza_meeting: return null
	var market = world.plaza_market_story
	if not market.dispute_slots.is_empty(): return null
	var slot: int = market.setup_partner(citizen.plaza_slot,day,world.day_time)
	if slot<0: return null
	var other: Resident = market.plaza_neighbors()[slot]
	if not Trips.at_destination(other.outing) or not other.outing.plaza_meeting or not can_meet(other): return null
	if citizen.actor.position.distance_squared_to(other.actor.position)>SOCIAL_RANGE*SOCIAL_RANGE: return null
	return other if world.police_has_sight(citizen.actor.position,other.actor.position) else null

func stage_overheard(first: Resident, second: Resident, lines: PackedStringArray):
	var here: Vector3 = world.alien.position
	var distance := minf(first.actor.position.distance_squared_to(here),second.actor.position.distance_squared_to(here))
	if distance>15.0*15.0: return
	if not overheard_pair.is_empty() and world.clock<overheard_until:
		var current := minf(overheard_pair[0].actor.position.distance_squared_to(here),overheard_pair[1].actor.position.distance_squared_to(here))
		if current<=OVERHEAR_RANGE*OVERHEAR_RANGE or current<=distance: return
	overheard_pair = [first,second]
	overheard_lines = lines
	overheard_until = world.clock+SOCIAL_DURATION

func update_overheard():
	overheard.hide()
	if overheard_pair.is_empty(): return
	if world.clock>=overheard_until:
		overheard_pair.clear()
		return
	if not world.town_activities.town_ready() or not world.technology.outdoor_safe(): return
	var beat := int(overheard_until-world.clock<SOCIAL_DURATION*.5)
	var speaker := overheard_pair[beat]
	if not reachable(speaker,OVERHEAR_RANGE): return
	if speaker.face!=overheard_pair[1-beat].actor or world.clock>=speaker.hold_until: return
	overheard.text = overheard_lines[beat]
	overheard.position = speaker.actor.position+Vector3(0,2.65,0)
	overheard.show()

func react_to_chase(runner: Node3D):
	for citizen in residents:
		if citizen.actor.position.distance_squared_to(runner.position)>6.0*6.0: continue
		if not can_meet(citizen) or not world.police_has_sight(citizen.actor.position,runner.position): continue
		affect(citizen,-1)
		hold(citizen,2.4,Motion.Pose.STARTLED,runner)
		break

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
		var bond := bonds.status(id,day)
		var making_up: bool = int(reunion.get("day",0))==day and not reunion.get("met",false)
		if not making_up and (candidate.purpose==Need.SHELTER \
			or world.plaza_market_story.giving_space(first.plaza_slot,candidate.plaza_slot,day) \
			or (bond==Bonds.Status.RIVAL and first.personality in [Personality.RESERVED,Personality.ANXIOUS,Personality.EASYGOING])):
			continue
		if bond==Bonds.Status.FRIEND: score += 14.0
		if bond==Bonds.Status.RIVAL: score -= 13.0
		if candidate.purpose==Need.WORK: score -= 4.0
		if making_up: score += 15.0
		if score>best and world.police_has_sight(first.actor.position,candidate.actor.position):
			next = candidate
			best = score
	return next

func relationship_id(first: String, second: String) -> String:
	return first+"|"+second if first<second else second+"|"+first

func repair_neighborhood_bond(first: Resident, second: Resident, day: int, goodwill_gained: int = 2):
	var pair := relationship_id(first.id,second.id)
	bonds.record_repair(pair,day)
	if relationships.has(pair) or relationships.size()<MAX_RELATIONSHIPS:
		relationships[pair] = mini(int(relationships.get(pair,0))+goodwill_gained,3)
		if first.household==second.household: household_rapport[first.household] = relationships[pair]

func contact(id: String) -> Dictionary:
	return contacts.get(id,{"trust":0,"memory":Memory.NONE,"last":0,"heard":0,"heard_day":0,"suspicion":0})

func remember(citizen: Resident, kind: int, change: int):
	if not contacts.has(citizen.id) and contacts.size()>=MAX_MEMORY: return
	var entry := contact(citizen.id)
	entry.memory = kind
	entry.last = world.day
	entry.event_day = world.day
	entry.trust = clampi(int(entry.trust)+change,-3,3)
	if kind==Memory.SIGHTING: entry.suspicion = mini(int(entry.suspicion)+1,3)
	contacts[citizen.id] = entry

func share_news(source: Resident, listener: Resident, day: int):
	if not contacts.has(source.id) or (not contacts.has(listener.id) and contacts.size()>=MAX_MEMORY): return
	var origin := contact(source.id)
	var kind: int = origin.memory
	var event_day: int = origin.get("event_day",origin.last)
	var hops := 1
	var embellished := kind==Memory.REBUFFED and source.personality==Personality.DISHONEST
	if kind not in [Memory.HELPED,Memory.REBUFFED,Memory.SIGHTING] or int(origin.heard_day)>event_day:
		kind = int(origin.heard)
		event_day = int(origin.heard_day)
		hops = int(origin.get("heard_hops",1))+1
		embellished = origin.get("embellished",false)
	if kind not in [Memory.HELPED,Memory.REBUFFED,Memory.SIGHTING] or hops>NEWS_HOPS:
		return
	if event_day<=0 or day-event_day>NEWS_AGE: return
	var entry := contact(listener.id)
	if (entry.memory!=Memory.MET and int(entry.get("event_day",entry.last))>=event_day) or int(entry.heard_day)>=event_day: return
	if embellished and (int(entry.trust)>=1 or bonds.status(relationship_id(source.id,listener.id),day)==Bonds.Status.RIVAL): return
	entry.heard = kind
	entry.heard_day = event_day
	entry.heard_hops = hops
	entry.embellished = embellished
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
	affect(citizen,-1 if quiet else -2)
	hold(citizen,2.6,Motion.Pose.LISTEN if quiet else Motion.Pose.STARTLED,world.alien)

func clear_identity():
	for entry: Dictionary in contacts.values():
		entry.suspicion = 0
		if entry.memory==Memory.SIGHTING: entry.memory = Memory.MET
		if entry.heard==Memory.SIGHTING:
			entry.heard = Memory.NONE
			entry.heard_day = 0

func new_day(day: int):
	if not favor.is_empty() and int(favor.day)<day: settle_unclaimed_favor(day,0.0)
	for id in resolutions.keys():
		if day-int(resolutions[id].day)>RESOLUTION_AGE: resolutions.erase(id)
	neighborhood_reputation.advance(day)
	invited = null
	overheard_pair.clear()
	overheard.hide()
	invitation_ends = 0.0
	next_call = 0.0
	for citizen in residents:
		citizen.resume_after = 0.0
		citizen.hold_until = 0.0
		citizen.need_day = 0
		citizen.last_outing_phase = -1
		citizen.greeted_day = 0
		citizen.wave_after = 0.0
		citizen.break_until = 0.0
		citizen.mood = 0
		citizen.mood_until = 0.0
	bonds.age(day)
	for pair in reunions.keys():
		if int(reunions[pair].day)<day-1: reunions.erase(pair)
	if not favor.is_empty() and favor.stage==Favor.OFFER and day-int(favor.day)>2: favor.clear()
	next_update = 0.0

func neighborhood_score(area: int) -> int:
	# Old builds saved town-wide goodwill. Preserve it when upgrading an existing save.
	return mini(MAX_REPUTATION,goodwill+neighborhood_reputation.score(area))

func reputation() -> int:
	return neighborhood_score(Reputation.area_at(world.alien.position))

func credit_neighborhood(at: Vector3, amount: int) -> bool:
	if world.lan_coop.is_guest(): return false
	var area := Reputation.area_at(at)
	return earn_in(area,amount)

func earn_in(area: int, amount: int) -> bool:
	var space := MAX_REPUTATION-neighborhood_score(area)-neighborhood_reputation.awaiting(area)
	return neighborhood_reputation.earn(area,mini(space,amount),world.day)

func credit_recycling() -> bool:
	if last_recycle_day==world.day or not earn_in(Reputation.area_at(world.alien.position),1): return false
	last_recycle_day = world.day
	return true

func favor_contact(citizen: Resident) -> bool:
	if favor.is_empty(): return false
	match favor.stage:
		Favor.OFFER, Favor.RETURN: return citizen.id == favor.from
		Favor.DELIVER: return citizen.id == favor.to
	return false

func open_to_chat(citizen: Resident) -> bool:
	if favor_contact(citizen): return true
	if citizen.actor.has_meta("night_step"): return false
	if citizen.hold_until > world.clock and is_instance_valid(citizen.face) and citizen.face != world.alien:
		return false
	var entry := contact(citizen.id)
	if entry.trust < 0: return false
	var good_word: bool = entry.heard == Memory.HELPED and world.day - int(entry.heard_day) <= NEWS_AGE
	var bad_word: bool = entry.heard==Memory.REBUFFED and entry.get("embellished",false) \
		and world.day-int(entry.heard_day)<=NEWS_AGE
	var familiarity: int = 3*entry.trust+int(good_word)-int(bad_word)
	return neighborhood_score(citizen.neighborhood) + familiarity >= REPUTATION_NEEDED[citizen.personality]

func reachable(citizen: Resident, reach: float = INTERACTION_RANGE) -> bool:
	return citizen!=null and citizen.actor.visible and world.town_activities.town_ready() 		and world.technology.outdoor_safe() and not world.lan_coop.controls_game() 		and citizen.actor.get_meta("flee_until",0.0)<=world.clock 		and citizen.actor.position.distance_squared_to(world.alien.position)<=reach*reach 		and world.police_has_sight(citizen.actor.position,world.alien.position)

func can_talk(citizen: Resident) -> bool:
	if not reachable(citizen): return false
	return favor_contact(citizen) or (invited==citizen and world.clock<invitation_ends and open_to_chat(citizen))

func face_player(citizen: Resident):
	var offset: Vector3 = world.alien.position-citizen.actor.position
	if offset.length_squared()>.06: citizen.actor.rotation.y = atan2(offset.x,offset.z)

func invite_conversation(citizen: Resident):
	invited = citizen
	invitation_ends = world.clock+INVITATION_WINDOW
	hold(citizen,INVITATION_WINDOW,Motion.Pose.WAVE,world.alien)
	face_player(citizen)

func wave_to(citizen: Resident):
	if not reachable(citizen):
		world.show_notice("Move closer to say hello.")
		return
	if citizen.wave_after>world.clock: return
	citizen.wave_after = world.clock+WAVE_COOLDOWN
	if open_to_chat(citizen):
		citizen.greeted_day = world.day
		invite_conversation(citizen)
	elif can_apologize(citizen):
		world.town_activities.hide_prompt()
		invited = null
		invitation.hide()
		face_player(citizen)
		world.technology.open_panel(display_name(citizen),"Neighborhood","I’m still sore about what happened. Did you want to say something?")
		world.technology.add_choice("I’m sorry",apologize.bind(citizen))
		world.technology.add_choice("See you around",world.technology.close_panel)
		return
	else:
		if can_meet(citizen):
			hold(citizen,.65,Motion.Pose.AGREE,world.alien)
		world.show_notice(display_name(citizen)+" is on their way." if citizen.actor.has_meta("night_step")
			else display_name(citizen)+" acknowledges your wave.")
	world.stop_player_input()
	world.town_activities.begin_prompt_frame()
	offer_dialogue()
	world.town_activities.finish_prompt_frame()

func can_apologize(citizen: Resident) -> bool:
	var entry := contact(citizen.id)
	return can_meet(citizen) and entry.trust<0 and int(entry.last)<world.day

func apologize(citizen: Resident):
	if not world.technology.panel.visible or not can_apologize(citizen): return
	var entry := contact(citizen.id)
	entry.trust += 1
	entry.last = world.day
	if entry.trust==0 and entry.memory==Memory.REBUFFED: entry.memory = Memory.MET
	affect(citizen,1)
	world.technology.open_panel(display_name(citizen),"Neighborhood",
		"Thanks for saying that. Let’s start fresh." if entry.trust==0 else "I appreciate it. Give me a little more time.")
	world.technology.add_choice("See you around",world.technology.close_panel)

func offer_dialogue():
	invitation.hide()
	var outdoors: bool = world.town_activities.town_ready() and world.technology.outdoor_safe()
	requests.sync(favor,not favor.is_empty() and favor.stage==Favor.SEARCH,outdoors)
	if invited and (world.clock>=invitation_ends or not reachable(invited,GREETING_RANGE+.35)):
		if invited.face==world.alien and invited.pose==Motion.Pose.WAVE: invited.hold_until = world.clock
		invited = null
	if world.town_activities.prompt_offered or not outdoors or world.adventure.action.visible: return
	if not favor.is_empty() and favor.stage==Favor.SEARCH:
		var item := requests.nearby_item(favor,world.alien.position)
		if item>=0:
			world.town_activities.offer("Pick up "+requests.marker_name(favor).to_lower(),collect_request_item.bind(item))
			return
	call_over_for_favor()
	if invited and not reachable(invited): show_invitation(invited)
	var selected: Resident
	var best := INF
	for citizen in residents:
		if not citizen.actor.visible: continue
		var distance := citizen.actor.position.distance_squared_to(world.alien.position)
		if distance>INTERACTION_RANGE*INTERACTION_RANGE: continue
		var priority := 2 if favor_contact(citizen) else (1 if citizen==invited else 0)
		if priority==0 and citizen.wave_after>world.clock: continue
		var score := distance-float(priority)*(INTERACTION_RANGE*INTERACTION_RANGE+1.0)
		if score<best and reachable(citizen):
			selected = citizen
			best = score
	if not selected: return
	var name := display_name(selected)
	if can_talk(selected):
		show_invitation(selected)
		world.town_activities.offer("Talk to "+name,talk.bind(selected),"talk/"+selected.id)
	elif selected.wave_after<=world.clock:
		world.town_activities.offer("Wave to "+name,wave_to.bind(selected),"wave/"+selected.id)

func show_invitation(citizen: Resident):
	if overheard.visible: return
	invitation.position = citizen.actor.position+Vector3(0,2.65,0)
	invitation.text = "Over here!" if favor_contact(citizen) else "Has a moment"
	if not favor_contact(citizen) and int(contact(citizen.id).trust)>=1:
		invitation.text = "Good to see you!"
	invitation.show()

func collect_request_item(index: int):
	if favor.is_empty() or favor.stage!=Favor.SEARCH or not world.town_activities.town_ready() 		or not world.technology.outdoor_safe() or index!=requests.nearby_item(favor,world.alien.position): return
	favor.found |= 1<<index
	var complete := not requests.next_item(favor).is_finite()
	if complete:
		favor.stage = Favor.RETURN
		world.technology.robot.remind("That’s everything. Find "+display_name(by_id[favor.from])+" to finish.")
	else:
		world.technology.robot.remind("Keep going. There’s more paper on the path.")
	requests.sync(favor,not complete,true)
	world.technology.goals.update_tracked_route()

func hide_request_items():
	invitation.hide()
	requests.sync({},false,false)

func call_over_for_favor():
	if favor.is_empty() or favor.stage!=Favor.OFFER: return
	var key := str(favor.day)+"/"+str(favor.from)
	if key==favor_cue: return
	var sender: Resident = by_id[favor.from]
	if world.clock<overheard_until and overheard_pair.has(sender): return
	var actor := sender.actor
	if not actor.visible or actor.position.distance_squared_to(world.alien.position)>7.4*7.4: return
	if not world.police_has_sight(actor.position,world.alien.position): return
	favor_cue = key
	hold(sender,2.0,Motion.Pose.WAVE,world.alien)
	world.technology.robot.remind("Hey, could I ask you something?",display_name(sender))

func resolution_line(citizen: Resident) -> String:
	var result: Dictionary = resolutions.get(citizen.id,{})
	if result.is_empty(): return ""
	var peer := display_name(by_id[result.peer])
	match int(result.kind):
		FavorKind.NOISE, FavorKind.CLEAR_PATH:
			if result.avoided: return "I’m giving "+peer+" some space after our argument."
			return peer+" and I talked it over. We’re all right now."
		FavorKind.CHECK_IN: return "I checked on "+peer+". They needed a quiet afternoon." if result.sender else peer+" stopped by to check on me."
		FavorKind.LOST_ITEM: return "I found my missing "+str(Requests.ITEMS[citizen.job])+" with "+peer+"’s help." if result.sender else "I helped "+peer+" find something they dropped."
		FavorKind.SUPPLIES: return "I brought the parcel to "+peer+" myself." if result.sender else peer+" dropped the supplies off for me."
		FavorKind.CLEANUP: return peer+" and I cleared the papers the rain left on the path."
	return ""

func talk(citizen: Resident):
	if not can_talk(citizen):
		world.show_notice("They’ve moved on. Wave again when they’re nearby.")
		return
	invited = null
	world.town_activities.hide_prompt()
	invitation.hide()
	var entry := contact(citizen.id)
	var text: String = ACTIVITIES[citizen.purpose]
	var greeting: String = PROFILE[citizen.personality][4]
	if entry.memory in [Memory.NONE,Memory.MET] and entry.heard_day>0 and world.day-int(entry.heard_day)<=NEWS_AGE:
		if entry.heard==Memory.HELPED: greeting = "A neighbor told me you helped them out. I thought that was kind of you."
		elif entry.heard==Memory.REBUFFED:
			greeting = "Someone told me you started a quarrel. There may be more to it." if entry.get("embellished",false) else "I think one of my neighbors mentioned you."
		elif entry.heard==Memory.SIGHTING: greeting = "Someone saw strange lights the other night. Did you see anything?"
	elif entry.memory==Memory.HELPED:
		greeting = "Thanks for helping us sort things out the other day."
	elif entry.memory==Memory.REBUFFED:
		greeting = "I’d rather leave that disagreement where it is."
	elif entry.memory==Memory.SIGHTING:
		greeting = "You were around when I saw those lights. I’m still thinking about that."
	elif entry.trust>=1:
		greeting = "Good to see you again. I’ve started looking out for you on my rounds."
	if Trips.at_destination(citizen.outing):
		text = Trips.DESCRIPTIONS[citizen.outing.destination]
		if citizen.purpose==Need.WORK: text = Day.JOBS[citizen.job][0]
	if citizen.actor.has_meta("night_step"):
		text = "I’m heading back inside for a bit."
	else:
		var market_opinion: String = world.plaza_market_story.opinion(citizen.plaza_slot,world.day)
		var local_news := resolution_line(citizen)
		var heritage: int = citizen.actor.get_meta("old_town_role",-1)
		if heritage>=0: text = world.old_town.resident_line(heritage,entry)
		if not local_news.is_empty(): text = local_news
		if not market_opinion.is_empty(): text = market_opinion
	if world.adventure.chapters.fog_active():
		text = "My neighbors shut their blinds. I’m only out because someone has to check on the street."
	elif world.adventure.ending==world.adventure.Ending.EXPOSE:
		text = "I heard Hollis on the radio. I’m going by the plaza to read the file for myself."
	elif graywater_unsettled(citizen,world.day,world.day_time):
		text = "The air cleared, but my plans keep changing. People I know are saying different things about that fog."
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
	face_player(citizen)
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
			match int(favor.kind):
				FavorKind.LOST_ITEM:
					request = Day.JOBS[citizen.job][1]+" Could you look where I just stopped?"
				FavorKind.SUPPLIES:
					request = "I have a parcel of supplies for "+display_name(recipient)+". Could you take it over while I finish here?"
				FavorKind.CLEANUP:
					request = "The weather left papers scattered around the path. Could you gather the three loose sheets?"
			ui.open_panel(display_name(citizen),favor_title(),request)
			ui.add_choice("I’ll ask",choose_favor.bind(Favor.OFFER,true))
			ui.add_choice("Maybe later",ui.close_panel)
			return
		if citizen==recipient and favor.stage==Favor.DELIVER:
			if favor.kind==FavorKind.SUPPLIES:
				ui.open_panel(display_name(citizen),favor_title(),"Thanks. I was waiting for those supplies.")
				ui.add_choice("Hand over parcel",choose_favor.bind(Favor.DELIVER,true))
				return
			ui.open_panel(display_name(citizen),"A word with a neighbor",display_name(sender)+" sent you? What did they want to say?")
			ui.add_choice("They wanted to check on you" if checking_in else "They want to make peace",choose_favor.bind(Favor.DELIVER,true))
			ui.add_choice("Just passing by" if checking_in else "Tell them to drop it",choose_favor.bind(Favor.DELIVER,false))
			return
		if citizen==sender and favor.stage==Favor.RETURN:
			var ask := "Did you get a chance to talk to "+display_name(recipient)+"?"
			var button := "Tell them what happened"
			match int(favor.kind):
				FavorKind.LOST_ITEM:
					ask = "You found it! I was worried I’d left it out all night."
					button = "Return "+requests.marker_name(favor).to_lower()
				FavorKind.CLEANUP:
					ask = "I can see the path’s clear. Thanks for picking everything up."
					button = "Finish cleanup"
				FavorKind.SUPPLIES:
					ask = "Did the parcel get there safely?"
					button = "Confirm delivery"
			ui.open_panel(display_name(citizen),favor_title(),ask)
			ui.add_choice(button,choose_favor.bind(Favor.RETURN,true))
			return
	ui.open_panel(display_name(citizen),"Neighborhood",greeting+" "+text)
	if active_favor() and citizen.id==favor.from:
		ui.add_choice("Leave this favor",drop_favor)
	if int(entry.last) != world.day:
		ui.add_choice("Nice to see you",friendly_reply.bind(citizen))
	ui.add_choice("See you around",ui.close_panel)

func friendly_reply(citizen: Resident):
	var entry := contact(citizen.id)
	if int(entry.last) != world.day:
		var memory: int = Memory.MET if entry.memory == Memory.NONE else entry.memory
		# A friendly answer grows trust once per day without erasing a remembered favor.
		entry.memory = memory
		if not entry.has("event_day"): entry.event_day = entry.last
		entry.last = world.day
		entry.trust = mini(int(entry.trust) + 1, 3)
		if contacts.has(citizen.id) or contacts.size() < MAX_MEMORY:
			contacts[citizen.id] = entry
	world.technology.open_panel(display_name(citizen),"Neighborhood","Good to see you too. " + PROFILE[citizen.personality][4])
	world.technology.add_choice("See you around",world.technology.close_panel)

func drop_favor():
	if not active_favor(): return
	favor.clear()
	hide_request_items()
	world.technology.goals.update_tracked_route()
	world.technology.close_panel()

func choose_favor(expected: int, friendly: bool):
	if favor.is_empty() or favor.stage!=expected or not world.technology.panel.visible: return
	var sender: Resident = by_id[favor.from]
	var recipient: Resident = by_id[favor.to]
	var ui = world.technology
	match expected:
		Favor.OFFER:
			favor.stage = Favor.SEARCH if requests.target_count(favor.kind)>0 else Favor.DELIVER
			ui.goals.discover(ui.goals.NEIGHBOR_FAVOR,true)
			ui.goals.update_tracked_route()
			ui.close_panel()
			var next := favor_details()
			ui.robot.remind(str(next.label)+".")
		Favor.DELIVER:
			favor.agreed = friendly
			favor.stage = Favor.RETURN
			var answer := "All right. Let’s put it behind us." if friendly else "Fine. I’ll leave it there."
			if favor.kind==FavorKind.CHECK_IN: answer = "That’s kind of them. I just needed a minute to get off my feet." if friendly else "See you around, then."
			if favor.kind==FavorKind.SUPPLIES: answer = "I’ve got it. Let "+display_name(sender)+" know it made it here."
			ui.open_panel(display_name(recipient),favor_title(),answer)
			ui.add_choice("Back to "+display_name(sender),ui.close_panel)
		Favor.RETURN:
			var kind: int = favor.kind
			var practical := kind>=FavorKind.LOST_ITEM
			var agreed: bool = favor.agreed or practical
			var checking_in: bool = kind==FavorKind.CHECK_IN
			favor.clear()
			for citizen in [sender,recipient]:
				if practical and citizen==recipient and kind!=FavorKind.SUPPLIES: continue
				if agreed:
					remember(citizen,Memory.HELPED,1)
					affect(citizen,2)
				elif not checking_in:
					remember(citizen,Memory.REBUFFED,-1)
					affect(citizen,-2)
			var pair := relationship_id(sender.id,recipient.id)
			if agreed and not practical:
				repair_neighborhood_bond(sender,recipient,world.day)
				if not checking_in: world.plaza_market_story.record_reconciliation(sender.plaza_slot,recipient.plaza_slot)
			if agreed and not checking_in and not practical and (reunions.has(pair) or reunions.size()<MAX_REUNIONS):
				reunions[pair] = {"day":world.day+1,"met":false}
			var word_spreads := false
			if agreed:
				world.recycling_cash += float(requests.reward(kind))/100.0
				word_spreads = earn_in(sender.neighborhood,2)
			var reply := "I’m glad we talked it through. Here’s two bucks for your trouble." if agreed else "I hear you. I’ll give them some room."
			if checking_in: reply = "Glad they’re okay. Here’s two bucks for checking in." if agreed else "I’ll stop by myself when I get a chance."
			elif agreed and sender.plaza_slot>=0 and recipient.plaza_slot>=0:
				reply = "We’ll catch up by the plaza benches tomorrow. Here’s two bucks for your trouble."
			if practical: reply = "That’s a big help. Here’s $%.2f for your trouble." % (float(requests.reward(kind))/100.0)
			if word_spreads: reply += "\n\nWord about your help will spread tomorrow."
			ui.open_panel(display_name(sender),"Favor complete",reply)
			ui.add_choice("See you around",ui.close_panel)

func active_favor() -> bool:
	return not favor.is_empty() and favor.stage!=Favor.OFFER

func favor_title() -> String:
	return requests.title(favor.get("kind",FavorKind.NOISE))

func favor_target() -> Resident:
	if not active_favor(): return null
	if favor.stage==Favor.SEARCH: return null
	return by_id[favor.to] if favor.stage==Favor.DELIVER else by_id[favor.from]

func favor_location() -> Vector3:
	if active_favor() and favor.stage==Favor.SEARCH: return requests.next_item(favor)
	var citizen := favor_target()
	if not citizen: return Vector3.INF
	if citizen.actor.visible and citizen.outing:
		return citizen.outing.route[-1] if citizen.outing.direction>0 else citizen.outing.route[0]
	return citizen.home_route[int(citizen.home_route.size()/2)]

func favor_details() -> Dictionary:
	if active_favor() and favor.stage==Favor.SEARCH:
		var label := "Find the "+requests.marker_name(favor).to_lower()
		if favor.kind==FavorKind.CLEANUP: label = "Pick up the papers (%d/3)" % bit_count(int(favor.found))
		return {"label":label,"bring":"Follow the waypoint to where the resident stopped.","at":favor_location()}
	var citizen := favor_target()
	if not citizen: return {"label":"The neighbor’s favor is finished."}
	var place := "Look outside near their home during daylight."
	if not citizen.actor.visible: place = "They’re home. Try the same block when they come out."
	if citizen.actor.visible and citizen.outing and citizen.outing.direction>0:
		place = "They’re visiting a neighbor. The waypoint marks the block." if citizen.outing.destination==Trips.Destination.VISIT 			else "Try the "+str(Trips.NAMES[citizen.outing.destination])+"."
	return {"label":"Talk to "+display_name(citizen),"bring":place,"at":favor_location()}

func bit_count(bits: int) -> int:
	return (1 if bits&1 else 0)+(1 if bits&2 else 0)+(1 if bits&4 else 0)

func snapshot() -> Dictionary:
	return {"contacts":contacts.duplicate(true),"rapport":household_rapport.duplicate(),
		"favor":favor.duplicate(true),"last_favor_day":last_favor_day,"goodwill":goodwill,"local_reputation":neighborhood_reputation.snapshot(),"last_recycle_day":last_recycle_day,"relationships":relationships.duplicate(),"reunions":reunions.duplicate(true),"bonds":bonds.snapshot(),"resolutions":resolutions.duplicate(true)}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if not bounded(data.get("goodwill",0),0,MAX_REPUTATION) or not bounded(data.get("last_recycle_day",0),0,day):
		return false
	if not neighborhood_reputation.valid_snapshot(data.get("local_reputation",{}),day): return false
	var saved: Variant = data.get("contacts",{})
	var rapport: Variant = data.get("rapport",{})
	var task: Variant = data.get("favor",{})
	var last: Variant = data.get("last_favor_day",0)
	var ties: Variant = data.get("relationships",{})
	if not ties is Dictionary or ties.size()>MAX_RELATIONSHIPS: return false
	for pair in ties:
		if not valid_pair(pair) or not bounded(ties[pair],-3,3): return false
	if not bonds.valid_snapshot(data.get("bonds",{}),day,valid_pair): return false
	var meetings: Variant = data.get("reunions",{})
	if not meetings is Dictionary or meetings.size()>MAX_REUNIONS: return false
	for pair in meetings:
		if not valid_pair(pair): return false
		var meeting: Variant = meetings[pair]
		if not meeting is Dictionary or not bounded(meeting.get("day"),1,day+1) or not meeting.get("met") is bool: return false
	var outcomes: Variant = data.get("resolutions",{})
	if not outcomes is Dictionary or outcomes.size()>residents.size(): return false
	for id in outcomes:
		var result: Variant = outcomes[id]
		if not by_id.has(id) or not result is Dictionary: return false
		if not by_id.has(result.get("peer")) or result.peer==id or not bounded(result.get("day"),1,day) \
			or not bounded(result.get("kind"),FavorKind.NOISE,FavorKind.CLEANUP) \
			or not result.get("avoided") is bool or not result.get("sender") is bool: return false
	if not saved is Dictionary or not rapport is Dictionary or not task is Dictionary: return false
	if saved.size()>MAX_MEMORY or rapport.size()>residents.size()/2 or not bounded(last,0,day): return false
	for id in saved:
		if not by_id.has(id) or not saved[id] is Dictionary: return false
		var entry: Dictionary = saved[id]
		if not bounded(entry.get("heard_hops",1),1,NEWS_HOPS): return false
		if not bounded(entry.get("event_day",0),0,day) or not entry.get("embellished",false) is bool: return false
		if not bounded(entry.get("trust"),-3,3) or not bounded(entry.get("suspicion"),0,3) 			or not bounded(entry.get("memory"),Memory.NONE,Memory.SIGHTING) or not bounded(entry.get("heard"),Memory.NONE,Memory.SIGHTING) 			or not bounded(entry.get("last"),0,day) or not bounded(entry.get("heard_day"),0,day): return false
	for home in rapport:
		if not bounded(home,0,residents.size()/2-1) or not bounded(rapport[home],-3,3): return false
	if task.is_empty(): return true
	if not by_id.has(task.get("from")) or not by_id.has(task.get("to")) or task.from==task.to: return false
	if task.get("day")!=last or last<=0 or not bounded(task.get("stage"),Favor.OFFER,Favor.SEARCH) 		or not bounded(task.get("kind"),FavorKind.NOISE,FavorKind.CLEANUP) or not task.get("agreed") is bool:
		return false
	if task.has("resolve_at"):
		var deadline: Variant = task.resolve_at
		if not deadline is float or not is_finite(deadline) or deadline<=0.0 or deadline>87.0: return false
	if not requests.places_valid(task): return false
	var item_count := requests.target_count(task.kind)
	if item_count>0:
		if task.stage==Favor.DELIVER: return false
		var all_found := int(task.found)==(1<<item_count)-1
		if (task.stage==Favor.RETURN)!=all_found: return false
		if task.stage==Favor.OFFER and task.found!=0: return false
	elif task.stage==Favor.SEARCH:
		return false
	return true

func valid_pair(pair: Variant) -> bool:
	if not pair is String: return false
	var ids: PackedStringArray = pair.split("|")
	return ids.size()==2 and ids[0]<ids[1] and by_id.has(ids[0]) and by_id.has(ids[1])

func bounded(value: Variant, low: int, high: int) -> bool:
	return value is int and value>=low and value<=high

func restore(data: Dictionary):
	contacts = data.get("contacts",{}).duplicate(true)
	household_rapport = data.get("rapport",{}).duplicate()
	favor = data.get("favor",{}).duplicate(true)
	if not favor.is_empty() and favor.stage==Favor.OFFER and not favor.has("resolve_at"):
		favor.resolve_at = minf(87.0,world.day_time+24.0)
	relationships = data.get("relationships",{}).duplicate()
	reunions = data.get("reunions",{}).duplicate(true)
	resolutions = data.get("resolutions",{}).duplicate(true)
	bonds.restore(data.get("bonds",{}))
	last_favor_day = data.get("last_favor_day",0)
	goodwill = data.get("goodwill",0)
	neighborhood_reputation.restore(data.get("local_reputation",{}))
	if not data.has("local_reputation"):
		var activities = world.town_activities
		var plaza := 0
		if activities.state.dog>=activities.Dog.ECHO: plaza += 2
		if activities.state.borrow==activities.Borrow.DONE: plaza += 2
		if plaza>0: neighborhood_reputation.scores[Reputation.PLAZA] = plaza
		if activities.state.shift==activities.Shift.PAID: neighborhood_reputation.scores[Reputation.STARTER] = 2
	last_recycle_day = data.get("last_recycle_day",0)
	social_cursor = 0
	favor_cue = ""
	for citizen in residents: reset_motion(citizen.actor)
	hide_request_items()
	new_day(world.day)
