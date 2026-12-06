extends RefCounted

const Market := preload("res://WeeklyMarket.gd")
const Plaza := preload("res://CommunityPlaza.gd")
const Motion := preload("res://ResidentMotion.gd")
const Bonds := preload("res://ResidentBonds.gd")

enum Side { TOGETHER, MINA, OREN }
enum Plan { PENDING, SHARED, SEPARATE }
enum Dispute { OPEN, RECONCILED, UNRESOLVED }

const NAMES := ["Mina", "Oren"]
const SPONSORS := [0, 4]
const CAST_SIZE := 8
const DISPUTE_START := 23.0
const DISPUTE_END := 52.0
const MEETING_START := 19.0
const DECISION_TIME := 51.0
const MEDIATION_TIME := 42.0
const MEDIATOR_UNDECIDED := -2
const ARGUMENT_AT := [Vector3(12.0,0,62.9), Vector3(14.5,0,62.9)]
const MEETING_AT := [Vector3(7.0,0,61.5), Vector3(9.5,0,63.5), Vector3(17.6,0,63.5)]
const MEDIATION_AT := [Vector3(11.65,0,63.45), Vector3(13.55,0,63.45), Vector3(12.60,0,62.4)]
const WEST_STALL := Vector3(-11.95,0,65.9)
const BOARD_FRONT := Plaza.BOARD+Vector3(0,0,2.8)
const OPINIONS := [
	"One busy stall is better than two quiet ones. I told both of them I’d help with the setup.",
	"Mina’s boxes got soaked. I’m sticking with her until they sort out whose turn it is under the awning.",
	"Oren always helps me carry things home. I told him I’d back him if he needs his own stall.",
]

var world: Node3D
var market_day := 0
var stances: Array[int] = []
var plan := Plan.PENDING
var dispute_slots: Array[int] = []
var dispute_day := 0
var dispute_result := Dispute.OPEN
var mediator := MEDIATOR_UNDECIDED
var vendors: Array[Node3D] = []
var extra_stall: Node3D
var pavilion_label: Label3D

func setup(game: Node3D):
	world = game
	extra_stall = world.weekly_market.make_stall(WEST_STALL,Color("#765d79"),"OREN'S STALL")
	extra_stall.hide()
	pavilion_label = world.weekly_market.pavilion.get_node("StallSign")
	for i in range(NAMES.size()):
		var tint := Color("#a76e41") if i==0 else Color("#6e5b8a")
		var vendor: Node3D = world.town_activities.person(world,ARGUMENT_AT[i],NAMES[i],tint)
		vendor.hide()
		vendors.append(vendor)

func advance(day: int, time: float):
	if world.lan_coop.is_guest(): return
	if market_day==0 or day>market_day+Market.INTERVAL: schedule(day,time)
	if stances.is_empty() and (day>market_day or (day==market_day and time>=DISPUTE_START)):
		stances = pick_stances(market_day)
		assign_disputing_neighbors(market_day)
	if plan!=Plan.PENDING: return
	if dispute_slots.size()==2 and day>market_day and (day>market_day+1 or time>=MEETING_START):
		if mediator==MEDIATOR_UNDECIDED: mediator = choose_mediator(market_day+1)
		if dispute_result==Dispute.OPEN and mediator>=0 and (day>market_day+1 or time>=MEDIATION_TIME):
			var neighbors := plaza_neighbors()
			world.resident_life.repair_neighborhood_bond(neighbors[dispute_slots[0]],neighbors[dispute_slots[1]],market_day+1,3)
			dispute_result = Dispute.RECONCILED
	# Rollover also evaluates these transitions when the player sleeps through an afternoon.
	if day>market_day+1 or (day==market_day+1 and time>=DECISION_TIME):
		if dispute_slots.size()==2 and dispute_result==Dispute.OPEN: dispute_result = Dispute.UNRESOLVED
		plan = agreed_plan(stances,dispute_result)

func agreed_plan(votes: Array, result: int) -> int:
	if result==Dispute.UNRESOLVED: return Plan.SEPARATE
	if result==Dispute.RECONCILED or votes.count(Side.TOGETHER)>=3: return Plan.SHARED
	return Plan.SEPARATE

func schedule(day: int, time: float):
	market_day = Market.first_market_on_or_after(day+int(time>=Market.CLOSE))
	stances.clear()
	plan = Plan.PENDING
	dispute_slots.clear()
	dispute_day = 0
	dispute_result = Dispute.OPEN
	mediator = MEDIATOR_UNDECIDED

func record_argument(first: int, second: int, day: int, time: float):
	if world.lan_coop.is_guest() or first not in range(CAST_SIZE) or second not in range(CAST_SIZE) or first==second: return
	if market_day==0 or day>market_day+Market.INTERVAL: schedule(day,time)
	if not dispute_slots.is_empty() or plan!=Plan.PENDING or day>market_day: return
	dispute_slots.assign([first,second])
	dispute_day = day
	assign_disputing_neighbors(day)

func assign_disputing_neighbors(day: int):
	if dispute_slots.is_empty() or stances.is_empty(): return
	var first := dispute_slots[0]
	var second := dispute_slots[1]
	if stances[first]!=Side.TOGETHER and stances[second]!=Side.TOGETHER and stances[first]!=stances[second]: return
	var neighbors := plaza_neighbors()
	var first_preference := loyalty(neighbors[first],neighbors[SPONSORS[0]],day)-loyalty(neighbors[first],neighbors[SPONSORS[1]],day)
	var second_preference := loyalty(neighbors[second],neighbors[SPONSORS[0]],day)-loyalty(neighbors[second],neighbors[SPONSORS[1]],day)
	stances[first] = Side.MINA if first_preference>=second_preference else Side.OREN
	stances[second] = Side.OREN if stances[first]==Side.MINA else Side.MINA

func choose_mediator(day: int) -> int:
	var neighbors := plaza_neighbors()
	var life = world.resident_life
	var pair: String = life.relationship_id(neighbors[dispute_slots[0]].id,neighbors[dispute_slots[1]].id)
	if life.bonds.status(pair,day)==Bonds.Status.RIVAL: return -1
	var chosen := -1
	var best := 0
	for slot in range(CAST_SIZE):
		if slot in dispute_slots: continue
		var first := loyalty(neighbors[slot],neighbors[dispute_slots[0]],day)
		var second := loyalty(neighbors[slot],neighbors[dispute_slots[1]],day)
		if mini(first,second)<1: continue
		var score := mini(first,second)*2+int(stances[slot]==Side.TOGETHER)
		if score>best:
			chosen = slot
			best = score
	return chosen

func record_reconciliation(first: int, second: int):
	if plan==Plan.PENDING and first!=second and first in dispute_slots and second in dispute_slots:
		dispute_result = Dispute.RECONCILED

func giving_space(first: int, second: int, day: int) -> bool:
	return dispute_result!=Dispute.RECONCILED and first!=second and first in dispute_slots and second in dispute_slots \
		and day<=market_day+Market.INTERVAL

func pick_stances(day: int) -> Array[int]:
	var neighbors := plaza_neighbors()
	var choices: Array[int] = []
	for slot in range(CAST_SIZE):
		var citizen = neighbors[slot]
		var mina := loyalty(citizen,neighbors[SPONSORS[0]],day)
		var oren := loyalty(citizen,neighbors[SPONSORS[1]],day)
		choices.append(Side.MINA if mina>maxi(0,oren) else (Side.OREN if oren>maxi(0,mina) else Side.TOGETHER))
	return choices

func plaza_neighbors() -> Array:
	var neighbors := []
	neighbors.resize(CAST_SIZE)
	for citizen in world.resident_life.residents:
		if citizen.plaza_slot in range(CAST_SIZE): neighbors[citizen.plaza_slot] = citizen
	return neighbors

func loyalty(citizen, sponsor, day: int) -> int:
	if citizen==null or sponsor==null: return 0
	if citizen.household==sponsor.household: return 9
	var life = world.resident_life
	var pair: String = life.relationship_id(citizen.id,sponsor.id)
	match life.bonds.status(pair,day):
		Bonds.Status.FRIEND: return 6
		Bonds.Status.RIVAL: return -6
	return int(life.relationships.get(pair,0))

func meeting_site(slot: int, day: int, time: float) -> Vector3:
	if stances.is_empty() or slot not in range(CAST_SIZE): return Vector3.INF
	var faction := stances[slot]
	if setup_partner(slot,day,time)>=0: return MEDIATION_AT[faction-1]
	if day==market_day+1 and time>=MEETING_START and time<DECISION_TIME:
		var seat := mediation_seat(slot)
		if seat>=0: return MEDIATION_AT[seat]
		var site: Vector3 = MEETING_AT[faction]
		return site+Vector3(float(slot%4)*.81,0,float(slot/4)*1.1)
	if followup_open(day,time):
		var booth := WEST_STALL if plan==Plan.SEPARATE and faction==Side.OREN else Plaza.BOOTH
		return booth+Vector3((float(slot%4)-1.5)*.95,0,-2.3-float(slot/4)*1.05)
	return Vector3.INF

func meeting_pose(slot: int, day: int) -> int:
	if day>market_day+1: return Motion.Pose.BROWSE
	var seat := mediation_seat(slot)
	if seat>=0:
		if dispute_result==Dispute.RECONCILED: return Motion.Pose.AGREE
		return Motion.Pose.TALK if seat==2 else Motion.Pose.LISTEN
	if slot==stances.find(stances[slot]): return Motion.Pose.AGREE if stances[slot]==Side.TOGETHER else Motion.Pose.TALK
	return Motion.Pose.LISTEN

func meeting_focus(slot: int, day: int) -> Vector3:
	var faction := stances[slot]
	if day==market_day and faction!=Side.TOGETHER: return MEDIATION_AT[Side.OREN-faction]
	if day>market_day+1:
		return WEST_STALL if plan==Plan.SEPARATE and faction==Side.OREN else Plaza.BOOTH
	if mediation_seat(slot)>=0:
		return MEDIATION_AT[0] if slot==mediator else MEDIATION_AT[2]
	return MEETING_AT[faction]+Vector3(1.05,0,.8)

func mediation_seat(slot: int) -> int:
	if mediator<0: return -1
	return 2 if slot==mediator else dispute_slots.find(slot)

func setup_partner(slot: int, day: int, time: float) -> int:
	if day!=market_day or time<DISPUTE_START or time>=DISPUTE_END or stances.is_empty(): return -1
	var mina := stances.find(Side.MINA)
	var oren := stances.find(Side.OREN)
	if slot==mina: return oren
	if slot==oren: return mina
	return -1

func meeting_stay(slot: int, day: int, time: float) -> float:
	if setup_partner(slot,day,time)>=0: return (DISPUTE_END-time)/world.DAY_CLOCK_RATE
	if day!=market_day+1 or mediation_seat(slot)<0: return 32.0
	return (DECISION_TIME-time)/world.DAY_CLOCK_RATE

func opinion(slot: int, day: int) -> String:
	if slot not in range(CAST_SIZE) or stances.is_empty(): return ""
	if not dispute_slots.is_empty() and day>=market_day and day<=market_day+Market.INTERVAL:
		if slot in dispute_slots:
			var peer := neighbor_name(dispute_slots[1] if slot==dispute_slots[0] else dispute_slots[0])
			match dispute_result:
				Dispute.RECONCILED: return "I talked it through with "+peer+". We can help at the same counter again."
				Dispute.UNRESOLVED: return "I’m giving "+peer+" some room after our argument. I’ll help at my own stall."
			return "I’m still sore about my argument with "+peer+". I might need some space at the market."
		if slot==mediator:
			return "We talked it through. They’re both coming back to the pavilion." if dispute_result==Dispute.RECONCILED \
				else "I know both of them. I’ll ask them to sit down together."
	if day in [market_day,market_day+1] and plan==Plan.PENDING: return OPINIONS[stances[slot]]
	if day==market_day+Market.INTERVAL and plan!=Plan.PENDING:
		if plan==Plan.SHARED: return "I came to see if they’d really share the counter. There’s room for both of them now."
		return "Mina took the pavilion. Oren set up on the west side. At least nobody’s waiting for a turn today."
	return ""

func neighbor_name(slot: int) -> String:
	return world.resident_life.display_name(plaza_neighbors()[slot])

func followup_open(day: int, time: float) -> bool:
	return plan!=Plan.PENDING and day==market_day+Market.INTERVAL and Market.market_open_at(day,time)

func active_followup() -> bool:
	return followup_open(world.day,world.day_time)

func extra_counter_open() -> bool:
	return plan==Plan.SEPARATE and active_followup()

func update_view():
	var day: int = world.day
	var time: float = world.day_time
	var dispute := not stances.is_empty() and day==market_day and time>=DISPUTE_START and time<DISPUTE_END
	var meeting := not stances.is_empty() and day==market_day+1 and time>=MEETING_START and time<DECISION_TIME
	var market := followup_open(day,time)
	extra_stall.visible = market and plan==Plan.SEPARATE
	pavilion_label.text = ("MINA'S STALL" if extra_stall.visible else "MINA & OREN") if market else "PLAZA PAVILION"
	world.weekly_market.board_status.text = board_headline()
	for i in range(vendors.size()):
		var vendor := vendors[i]
		vendor.visible = dispute or meeting or market
		if not vendor.visible: continue
		var pose := Motion.Pose.IDLE
		if market:
			var booth := WEST_STALL if i==1 and extra_stall.visible else Plaza.BOOTH
			vendor.position = booth+Vector3(-.78 if i==0 else .78,0,-.78)
			vendor.rotation.y = 0.0
			pose = Motion.Pose.WORK
		else:
			vendor.position = ARGUMENT_AT[i] if dispute else MEETING_AT[Side.MINA+i]+Vector3(1.05,0,.8)
			vendor.rotation.y = (PI*.5 if i==0 else -PI*.5) if dispute else PI
			var speaking := posmod(floori((time-DISPUTE_START)*1.6),2)==i
			pose = (Motion.Pose.ARGUE if dispute else Motion.Pose.TALK) if speaking else Motion.Pose.LISTEN
		if vendor.position.distance_squared_to(world.alien.position)<32.0*32.0:
			Motion.set_pose(vendor,pose)
			world.sync_cozy_arms(vendor)
			Motion.animate_mesh(vendor,world.clock,1.0)

func board_headline() -> String:
	if not dispute_slots.is_empty() and plan==Plan.PENDING: return "MARKET DISPUTE"
	if stances.is_empty(): return "COMMUNITY NOTICE BOARD"
	if plan==Plan.PENDING: return "MARKET DISPUTE"
	if world.day>market_day+Market.INTERVAL: return "COMMUNITY NOTICE BOARD"
	return "ONE SHARED STALL" if plan==Plan.SHARED else "TWO MARKET STALLS"

func offer_activity(activities) -> bool:
	if activities.near(BOARD_FRONT,1.6):
		if (stances.is_empty() and dispute_slots.is_empty()) or world.day>market_day+Market.INTERVAL:
			activities.offer("Read town notices",show_town_events)
		else:
			activities.offer("Read market notice",show_board)
		return true
	if stances.is_empty(): return false
	var selected := -1
	var best := INF
	for i in range(vendors.size()):
		if not vendors[i].visible: continue
		var distance: float = world.alien.position.distance_squared_to(vendor_approach(i))
		if distance<best and distance<=1.65*1.65:
			best = distance
			selected = i
	if selected<0: return false
	activities.offer("Ask "+NAMES[selected]+" about the market",talk_to_vendor.bind(selected))
	return true

func vendor_approach(index: int) -> Vector3:
	if not active_followup(): return vendors[index].position
	var counter := WEST_STALL if index==1 and extra_counter_open() else Plaza.BOOTH
	return counter+Vector3(-.78 if index==0 else .78,0,1.15)

func talk_to_vendor(index: int):
	if not world.town_activities.town_ready() or not world.technology.outdoor_safe() \
		or not vendors[index].visible or not world.town_activities.near(vendor_approach(index),1.65): return
	var words: String
	if not dispute_slots.is_empty():
		if active_followup() and plan==Plan.SEPARATE:
			words = ["My crew is setting up here. Oren took his crew to the west side so the neighbors can have some space.",
				"We’re working the west side today. A little room should do both crews some good."][index]
		elif active_followup():
			words = ["The neighbors sorted it out. Both crews helped me set up this morning.",
				"We’re back under the same awning. You can thank the neighbors for that."][index]
		else:
			words = ["A couple of our regulars had an argument. I’d like to give them time to sort it out before we set up again.",
				"I can take my crew to the west side next week if that’s what it takes."][index]
	elif active_followup():
		words = ["The volunteers got both lots of boxes under the awning. I didn’t think they’d pull it off.",
			"We’ve got a dry half of the counter each. It turns out we can work with that."][index] if plan==Plan.SHARED else [
			"I stayed at the pavilion. Oren's set up over by Rowe’s cart.",
			"West side for me today. My regulars helped me bring the tables over this morning."][index]
	elif market_day==Market.FIRST_DAY:
		words = ["My boxes sat in the rain while Oren’s were under cover. I’m asking for a fair turn.",
			"I had paper goods out. One good shower and they’d be ruined. I can set up on my own if I have to."][index]
	else:
		words = ["The neighbors are figuring out how much space each crew needs. We’ll have a plan by tomorrow.",
			"We’re checking with the regulars before we set up next week."][index]
	world.town_activities.note(NAMES[index],"Community Plaza Market",words)
	world.town_activities.close_choice()

func show_board():
	if not world.town_activities.town_ready() or not world.technology.outdoor_safe() or not world.town_activities.near(BOARD_FRONT,1.6): return
	var next_day := market_day+Market.INTERVAL
	var words := "Mina and Oren both need room under the awning. The neighbors are meeting on Day %d to work it out." % (market_day+1)
	if plan==Plan.SHARED:
		words = "%d neighbors offered to help. Mina and Oren %s the pavilion on Day %d." % [stances.count(Side.TOGETHER),
			"shared" if world.day>next_day else "will share",next_day]
	elif plan==Plan.SEPARATE:
		words = "On Day %d, Mina %s the pavilion while Oren %s on the west side. Neighbors helped each vendor with setup." % [next_day,
			"took" if world.day>next_day else "will take","set up" if world.day>next_day else "will set up"]
	if not dispute_slots.is_empty():
		var neighbors := "%s and %s" % [neighbor_name(dispute_slots[0]),neighbor_name(dispute_slots[1])]
		match dispute_result:
			Dispute.RECONCILED:
				words = "%s worked things out. Both crews %s the pavilion on Day %d." % [neighbors,
					"shared" if world.day>next_day else "will share",next_day]
			Dispute.UNRESOLVED:
				words = "%s are giving each other room after their argument. Mina %s the pavilion and Oren %s on the west side on Day %d." % [neighbors,
					"took" if world.day>next_day else "will take","set up" if world.day>next_day else "will set up",next_day]
			Dispute.OPEN:
				words = "%s had an argument on Day %d. The neighbors plan to talk about the stalls on Day %d." % [neighbors,dispute_day,market_day+1]
	world.town_activities.note("Market notice","Community Plaza",words)
	if not stances.is_empty(): world.town_activities.choice("What the neighbors said",show_opinions)
	world.town_activities.choice("Town events",show_town_events)
	if world.adventure.ending==world.adventure.Ending.EXPOSE:
		world.town_activities.choice("Graywater broadcast",show_broadcast)
	world.town_activities.close_choice()

func show_broadcast():
	world.town_activities.note("Graywater broadcast","Community Plaza",
		"Hollis: I saw them open the storm gate. Now we have the experiment file. Copies are here at the plaza for anyone who wants to read them.")
	world.town_activities.close_choice()

func show_town_events(page: int = 0):
	if not world.technology.outdoor_safe() or not world.town_activities.near(BOARD_FRONT,1.6): return
	world.town_activities.note("Town events","Community Plaza",world.adventure.town_event_notices(page))
	if page>0:
		world.town_activities.choice("Earlier events",show_town_events.bind(page-1))
	if (page+1)*world.adventure.EVENTS_PER_PAGE<world.adventure.LEAD_EVENTS.size():
		world.town_activities.choice("More town events",show_town_events.bind(page+1))
	world.town_activities.close_choice()

func show_opinions():
	var neighbors := plaza_neighbors()
	var reports: PackedStringArray = []
	var remarks := ["I’ll help them share the counter.", "I’m helping Mina.", "I’m helping Oren."]
	if not dispute_slots.is_empty():
		for slot in dispute_slots:
			reports.append("%s — %s" % [neighbor_name(slot),opinion(slot,world.day)])
	else:
		for faction in range(remarks.size()):
			var slot := stances.find(faction)
			if slot>=0 and neighbors[slot]!=null:
				reports.append("%s — %s" % [world.resident_life.display_name(neighbors[slot]),remarks[faction]])
	world.town_activities.note("Neighbors’ notes","Community Plaza", "\n".join(reports))
	world.town_activities.choice("Back to notice",func():
		world.town_activities.close()
		show_board())
	world.town_activities.close_choice()

func snapshot() -> Dictionary:
	if market_day==0: return {}
	var saved := {"market_day":market_day,"stances":stances.duplicate(),"plan":plan}
	if not dispute_slots.is_empty():
		saved.dispute = {"slots":dispute_slots.duplicate(),"day":dispute_day,"result":dispute_result,"mediator":mediator}
	return saved

func valid_snapshot(saved: Variant, day: int) -> bool:
	if not saved is Dictionary: return false
	if saved.is_empty(): return true
	var first: Variant = saved.get("market_day")
	var votes: Variant = saved.get("stances")
	var agreed: Variant = saved.get("plan")
	if not first is int or first>day+Market.INTERVAL or not Market.market_date(first): return false
	if not votes is Array or not agreed is int or agreed not in Plan.values(): return false
	var dispute: Variant = saved.get("dispute",{})
	if not dispute is Dictionary: return false
	var result := Dispute.OPEN
	if not dispute.is_empty():
		var slots: Variant = dispute.get("slots")
		var heard_on: Variant = dispute.get("day")
		var friend: Variant = dispute.get("mediator")
		var outcome: Variant = dispute.get("result")
		if not slots is Array or slots.size()!=2 or slots[0]==slots[1]: return false
		for slot in slots:
			if not slot is int or slot not in range(CAST_SIZE): return false
		if not heard_on is int or heard_on<1 or heard_on>mini(day,first) or first-heard_on>Market.INTERVAL: return false
		if not friend is int or friend<MEDIATOR_UNDECIDED or friend>=CAST_SIZE or friend in slots: return false
		if friend!=MEDIATOR_UNDECIDED and day<=first: return false
		if not outcome is int or outcome not in Dispute.values(): return false
		if outcome==Dispute.UNRESOLVED and agreed!=Plan.SEPARATE: return false
		if outcome==Dispute.OPEN and agreed!=Plan.PENDING: return false
		result = outcome
	# A save can be captured after a calendar change and before the next outdoor update.
	if votes.is_empty(): return agreed==Plan.PENDING
	if votes.size()!=CAST_SIZE or day<first: return false
	for vote in votes:
		if not vote is int or vote not in Side.values(): return false
	if agreed==Plan.PENDING: return true
	return day>first and agreed==agreed_plan(votes,result)

func restore(saved: Dictionary):
	market_day = saved.get("market_day",0)
	stances.assign(saved.get("stances",[]))
	plan = saved.get("plan",Plan.PENDING)
	var dispute: Dictionary = saved.get("dispute",{})
	dispute_slots.assign(dispute.get("slots",[]))
	dispute_day = dispute.get("day",0)
	dispute_result = dispute.get("result",Dispute.OPEN)
	mediator = dispute.get("mediator",MEDIATOR_UNDECIDED)
