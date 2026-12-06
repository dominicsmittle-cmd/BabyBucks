extends RefCounted

const Market := preload("res://WeeklyMarket.gd")
const Plaza := preload("res://CommunityPlaza.gd")
const Motion := preload("res://ResidentMotion.gd")
const Bonds := preload("res://ResidentBonds.gd")

enum Side { TOGETHER, MINA, OREN }
enum Plan { PENDING, SHARED, SEPARATE }

const NAMES := ["Mina", "Oren"]
const SPONSORS := [0, 4]
const CAST_SIZE := 8
const DISPUTE_START := 23.0
const DISPUTE_END := 52.0
const MEETING_START := 19.0
const DECISION_TIME := 51.0
const ARGUMENT_AT := [Vector3(12.0,0,62.9), Vector3(14.5,0,62.9)]
const MEETING_AT := [Vector3(7.0,0,61.5), Vector3(9.5,0,63.5), Vector3(17.6,0,63.5)]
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
	if market_day==0:
		market_day = Market.first_market_on_or_after(day+int(time>=Market.CLOSE))
	if stances.is_empty() and (day>market_day or (day==market_day and time>=DISPUTE_START)):
		stances = pick_stances(day)
	# Rollover also evaluates these transitions when the player sleeps through an afternoon.
	if plan==Plan.PENDING and (day>market_day+1 or (day==market_day+1 and time>=DECISION_TIME)):
		plan = Plan.SHARED if stances.count(Side.TOGETHER)>=3 else Plan.SEPARATE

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
	if day==market_day+1 and time>=MEETING_START and time<DECISION_TIME:
		var site: Vector3 = MEETING_AT[faction]
		return site+Vector3(float(slot%4)*.81,0,float(slot/4)*1.1)
	if followup_open(day,time):
		var booth := WEST_STALL if plan==Plan.SEPARATE and faction==Side.OREN else Plaza.BOOTH
		return booth+Vector3((float(slot%4)-1.5)*.95,0,-2.3-float(slot/4)*1.05)
	return Vector3.INF

func meeting_pose(slot: int, day: int) -> int:
	if day>market_day+1: return Motion.Pose.BROWSE
	if slot==stances.find(stances[slot]): return Motion.Pose.AGREE if stances[slot]==Side.TOGETHER else Motion.Pose.TALK
	return Motion.Pose.LISTEN

func meeting_focus(slot: int, day: int) -> Vector3:
	var faction := stances[slot]
	if day>market_day+1:
		return WEST_STALL if plan==Plan.SEPARATE and faction==Side.OREN else Plaza.BOOTH
	return MEETING_AT[faction]+Vector3(1.05,0,.8)

func opinion(slot: int, day: int) -> String:
	if slot not in range(CAST_SIZE) or stances.is_empty(): return ""
	if day in [market_day,market_day+1] and plan==Plan.PENDING: return OPINIONS[stances[slot]]
	if day==market_day+Market.INTERVAL and plan!=Plan.PENDING:
		if plan==Plan.SHARED: return "I came to see if they’d really share the counter. There’s room for both of them now."
		return "Mina took the pavilion. Oren set up on the west side. At least nobody’s waiting for a turn today."
	return ""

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
	if stances.is_empty(): return "COMMUNITY NOTICE BOARD"
	if plan==Plan.PENDING: return "MARKET DISPUTE"
	if world.day>market_day+Market.INTERVAL: return "COMMUNITY NOTICE BOARD"
	return "ONE SHARED STALL" if plan==Plan.SHARED else "TWO MARKET STALLS"

func offer_activity(activities) -> bool:
	if activities.near(BOARD_FRONT,1.6):
		if stances.is_empty():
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
	if active_followup():
		words = ["The volunteers got both lots of boxes under the awning. I didn’t think they’d pull it off.",
			"We’ve got a dry half of the counter each. It turns out we can work with that."][index] if plan==Plan.SHARED else [
			"I stayed at the pavilion. Oren's set up over by Rowe’s cart.",
			"West side for me today. My regulars helped me bring the tables over this morning."][index]
	else:
		words = ["My boxes sat in the rain while Oren’s were under cover. I’m asking for a fair turn.",
			"I had paper goods out. One good shower and they’d be ruined. I can set up on my own if I have to."][index]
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
	world.town_activities.note("Market notice","Community Plaza",words)
	world.town_activities.choice("What the neighbors said",show_opinions)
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
	for faction in range(remarks.size()):
		var slot := stances.find(faction)
		if slot>=0 and neighbors[slot]!=null:
			reports.append("%s: %s" % [world.resident_life.display_name(neighbors[slot]),remarks[faction]])
	world.town_activities.note("Neighbors’ notes","Community Plaza", "\n".join(reports))
	world.town_activities.choice("Back to notice",func():
		world.town_activities.close()
		show_board())
	world.town_activities.close_choice()

func snapshot() -> Dictionary:
	if market_day==0: return {}
	return {"market_day":market_day,"stances":stances.duplicate(),"plan":plan}

func valid_snapshot(saved: Variant, day: int) -> bool:
	if not saved is Dictionary: return false
	if saved.is_empty(): return true
	var first: Variant = saved.get("market_day")
	var votes: Variant = saved.get("stances")
	var agreed: Variant = saved.get("plan")
	if not first is int or first>day+Market.INTERVAL or not Market.market_date(first): return false
	if not votes is Array or not agreed is int or agreed not in Plan.values(): return false
	# A save can be captured after a calendar change and before the next outdoor update.
	if votes.is_empty(): return agreed==Plan.PENDING
	if votes.size()!=CAST_SIZE or day<first: return false
	for vote in votes:
		if not vote is int or vote not in Side.values(): return false
	if agreed==Plan.PENDING: return true
	return day>first and agreed==(Plan.SHARED if votes.count(Side.TOGETHER)>=3 else Plan.SEPARATE)

func restore(saved: Dictionary):
	market_day = saved.get("market_day",0)
	stances.assign(saved.get("stances",[]))
	plan = saved.get("plan",Plan.PENDING)
