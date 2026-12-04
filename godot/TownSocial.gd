extends RefCounted

const TownDialogue := preload("res://TownDialogue.gd")
const ResidentDialogue := preload("res://ResidentDialogue.gd")
const Relationships := preload("res://ResidentRelationships.gd")
enum Job { FRIEND, DISTRACTION, ADVERTISING, BOUNDARY, ERRAND }
enum Stage { NONE, CHAT, OFFER, FRIEND, DISTRACTION, RESPONSE, TOPIC, RUMOR, RELATIONSHIP, GIFT, ERRAND }

const AD_NAMES := ["Sunrise Coffee mascot","Maple Duck costume","Neon Laundromat jacket"]
const AD_COLORS := [Color("#e28742"),Color("#e2bc52"),Color("#489fa7")]
const AD_SPOTS := [Vector3(-24,0,1.25),Vector3(25,0,1.25)]
const JOB_NAMES := ["Rent-a-Friend","Distraction for Hire","Human Advertising","Stay away","Larry’s private errand"]
const PAY := [500,650,800,200,900]
const RARE_AD_CHANCE := 15
const INTRO_SPOT := Vector3(-4.9,0,-1.75)
const TALK_RANGE := 3.5
const WAVE_RANGE := 11.0
const DISTRACTION_SECONDS := 11.0
const DISTRACTION_SPOT := Vector3(-8,0,22.7)
const ERRAND_SPOT := Vector3(52.0,0,24.65)
const GATHER_START := 44.0
const GATHER_END := 70.0
const SOCIAL_TIES := {
	"shop_0":["mail","shop_1"], "shop_1":["wick","shop_0"], "ranger":["park",""], "park":["ranger",""],
}
const RELATIONSHIP_ACTIONS := {"discount":"Ask about regulars’ prices","errand":"Ask about private work",
	"pass":"Ask for a Westwood invitation","gather":"Ask about the get-together","invite":"Ask about getting together",
	"gift":"Give a gift","rumor":"Ask about town rumors","back":"Back to conversation"}

const MOODS := ["Friendly","Restless","Quiet","Grumpy"]
const FRIEND_LINES := [
	"Thanks for hanging out. I never know how to start these things.",
	"Say we’re opening a tiny café. What would you call it?",
	"One last question. What’s a good excuse to get outside again tomorrow?",
]
const FRIEND_CHOICES := [
	["We can just hang out","Tell me about your day","I can be quiet too","Leave early"],
	["The Spare Chair","Beans With Benefits","No Coffee, Just Chairs","Leave early"],
	["We could meet again","Go watch the ducks","See where the bus goes","Leave early"],
]
const DISTRACTION_LINES := [
	"Hi. I was just about to go. Did you need something?",
	"Really? That reminds me of a duck that kept following me around.",
	"I ought to get going. Unless there’s a good end to this story?",
]
const DISTRACTION_CHOICES := [
	["Ask about their day","Mention a surprise","Awkward silence","Walk away"],
	["Check the time","Ask what the duck did","Awkward silence","Walk away"],
	["Awkward silence","Check behind them","Ask how the story ends","Walk away"],
]

var world: Node3D
var dialogue: TownDialogue
var talk: Button
var objective: Label
var bubble: Label3D
var pair_bubble: PanelContainer
var pair_speaker: Label
var pair_line: Label
const CHAT_WIDTH := 346.0
const REPLY_TIME := 2.65
var stars: Array[Label3D] = []
var guard: Node3D
var guard_id := ""
var guard_grace := 0.0
var guard_warned := false
var guard_chase := false
var stun_left := 0.0
var stun_push := Vector3.ZERO
var stun_cooldown := 0.0
var profiles := {}
var by_node := {}
var household_ids: Array[String] = []
var offers := {}
var offer_day := -1
var intro_id := ""
var intro_step := 0
var opinions := {}
var relationships := Relationships.new()
var household_members := {}
var errand_prop: Node3D
var party_prop: Node3D
var relationship_actions: Array[String] = []
var conversations := {}
var taken := {}
var contracts := {}
var arrests := 0
var outfits := 0
var equipped := -1
var costume: Node3D
var job := {}

var nearby := ""
var wave_id := ""
var fleeing := {}
var pair: Array[String] = []
var pair_left := 0.0
var pair_delay := 11.0
var stage := Stage.NONE
var speaker_id := ""
var speaking: Node3D
var beat := 0
var response_time := 0.0
var good_reply := 0
var pitch_kind := -1
var pitch_cash := 0
var pitch_bonus := false
var asks := 0
var close_to_flee := false
var stage_clock := 0.0
var camera_before: Transform3D
var zoom_before := 17.0
var chat_topics: Array[int] = []
var active_topic := -1
var chat_rumor := ""
var conversation_angle := Vector3.ZERO

func setup(game: Node3D, root: Control):
	world = game
	dialogue = TownDialogue.new()
	root.add_child(dialogue)
	dialogue.build()
	dialogue.selected.connect(reply)
	dialogue.dismissed.connect(dismiss)
	talk = Button.new()
	root.add_child(talk)
	talk.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	talk.position += Vector2(-255,-405)
	talk.size = Vector2(235,55)
	talk.add_theme_font_size_override("font_size",18)
	talk.pressed.connect(talk_nearby)
	talk.hide()
	objective = Label.new()
	root.add_child(objective)
	objective.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	objective.offset_left = -217
	objective.offset_right = 217
	objective.offset_top = 64.0
	objective.offset_bottom = 98.0
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.add_theme_font_size_override("font_size",18)
	objective.add_theme_color_override("font_shadow_color",Color("#151e27"))
	objective.add_theme_constant_override("shadow_offset_x",2)
	objective.add_theme_constant_override("shadow_offset_y",2)
	objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective.hide()
	bubble = make_bubble(36,.011,Color("#ffdc9d"))
	make_chatter_card(root)
	for i in range(3):
		var star := make_bubble(37,.010,Color("#ffe198"))
		star.text = "✦"
		stars.append(star)
	for i in range(world.local_residents.size()):
		var person: Node3D = world.local_residents[i]
		var route: PackedVector3Array = world.local_routes[i]
		var id := "resident_%d" % i
		var title: String = person.get_meta("resident_name","Neighbor %d" % (i+1))
		register(id,person,title,route[0],i)
		if person.has_meta("household"):
			var key: int = person.get_meta("household")
			if not household_members.has(key): household_members[key] = []
			household_members[key].append(id)
			if route[0].distance_to(world.alien_home)<110.0:
				household_ids.append(id)
	for i in range(world.walkers.size()):
		register("walker_%d" % i,world.walkers[i],["Avery","Sam","Casey","Morgan","Riley","Jamie","Blair","Charlie"][i%8])
	for i in range(world.office_workers.size()):
		register("office_%d" % i,world.office_workers[i],"Office worker")
	for i in range(world.shop_owners.size()):
		register("shop_%d" % i,world.shop_owners[i],["Tom","Larry"][i],world.shop_home[i])
	for i in range(world.bog_town.residents.size()):
		var entry: Dictionary = world.bog_town.residents[i]
		register("bog_%d" % i,entry.person,world.bog_town.NAMES[i],entry.door)
	for i in range(world.southside.crew.size()):
		register("south_%d" % i,world.southside.crew[i],world.southside.NAMES[i],world.southside.MEMBER_SPOTS[i])
	register("wick",world.southside.vendor,"Wick")
	register("park",world.maple_park.keeper,"Keeper June")
	register("ranger",world.forest.ranger,"Ranger Rowan")
	register("kit",world.northside.host,"Kit")
	register("estate_host",world.westwood.host,"Vivian Ashford")
	for i in range(1,world.northside.visitors.size()):
		register("lookout_%d" % i,world.northside.visitors[i],["Drew","Emery","Frankie","Ari"][i-1])
	for i in range(world.laundry_visitors.size()):
		register("laundry_%d" % i,world.laundry_visitors[i],"Laundromat customer")
	if is_instance_valid(world.postal_worker): register("mail",world.postal_worker,"Mail carrier")
	for i in range(world.indoor_contacts.size()):
		var entry: Dictionary = world.indoor_contacts[i]
		register("counter_%d" % i,entry.person,entry.title)
	setup_relationship_props()
	seed_offers()
	place_intro()

func register(id: String, person: Node3D, title: String, home: Vector3 = Vector3.INF, resident_index: int = -1):
	var temperament := posmod(id.hash(),MOODS.size())
	world.set_character_temperament(person,temperament)
	profiles[id] = {"person":person,"name":title,"home":home,"resident":resident_index,"temperament":temperament,
		"voice":ResidentDialogue.voice(id,title,person.has_meta("resident_name")),
		"life":Relationships.describe(id,person.has_meta("household"))}
	by_node[person] = id

func make_chatter_card(root: Control):
	pair_bubble = PanelContainer.new()
	root.add_child(pair_bubble)
	pair_bubble.custom_minimum_size.x = CHAT_WIDTH
	pair_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair_bubble.z_index = 4
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#fff0d8")
	frame.border_color = Color("#ae805e")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(13)
	frame.set_content_margin_all(10)
	frame.shadow_color = Color("#2c221b55")
	frame.shadow_size = 3
	frame.shadow_offset = Vector2(0,2)
	pair_bubble.add_theme_stylebox_override("panel",frame)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation",3)
	pair_bubble.add_child(lines)
	pair_speaker = Label.new()
	pair_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair_speaker.add_theme_font_size_override("font_size",15)
	pair_speaker.add_theme_color_override("font_color",Color("#77553c"))
	lines.add_child(pair_speaker)
	pair_line = Label.new()
	pair_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pair_line.add_theme_font_size_override("font_size",19)
	pair_line.add_theme_color_override("font_color",Color("#3f3025"))
	lines.add_child(pair_line)
	pair_bubble.hide()

func make_bubble(font: int, pixel: float, tint: Color) -> Label3D:
	var sign := Label3D.new()
	world.add_child(sign)
	sign.modulate = tint
	sign.font_size = font
	sign.pixel_size = pixel
	sign.outline_size = 10
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.hide()
	return sign

static func ads_today(day: int) -> bool:
	var dice := RandomNumberGenerator.new()
	dice.seed = 252191+day*7297
	return dice.randi_range(0,99)<RARE_AD_CHANCE

func seed_offers():
	if offer_day==world.day: return
	offer_day = world.day
	offers.clear()
	if household_ids.size()<3: return
	var slots := household_ids.duplicate()
	var random := RandomNumberGenerator.new()
	random.seed = 680331+int(world.day)*131
	for i in range(slots.size()-1,0,-1):
		var j := random.randi_range(0,i)
		var other: String = slots[j]
		slots[j] = slots[i]
		slots[i] = other
	# Open the first morning with a reachable resident near the tent.
	if world.day==1:
		slots.sort_custom(func(a,b): return starter_distance(a)<starter_distance(b))
	offers[slots[0]] = Job.FRIEND
	offers[slots[1]] = Job.DISTRACTION
	if ads_today(world.day): offers[slots[2]] = Job.ADVERTISING
	if arrests>=3 and slots.size()>3: offers[slots[3]] = Job.BOUNDARY

func starter_distance(id: String) -> float:
	var home: Vector3 = profiles[id].home
	return home.distance_to(world.alien_home)+(65.0 if home.z< -24.0 else 0.0)

func place_intro():
	if world.day!=1 or world.day_time>=25.0 or not intro_id.is_empty(): return
	for id in offers:
		if offers[id]!=Job.FRIEND or int(taken.get(id,-1))==world.day: continue
		intro_id = id
		intro_step = 0
		var person: Node3D = profiles[id].person
		person.position = INTRO_SPOT
		person.show()
		person.remove_meta("night_home")
		break

func opinion(id: String) -> int:
	return int(opinions.get(id,0))

func change_opinion(id: String, amount: int):
	if profiles.has(id): opinions[id] = clampi(opinion(id)+amount,-6,6)

func is_trusted(id: String) -> bool:
	return relationships.trusted(id,opinion(id))

func remember(id: String, event: String, points: int):
	if not profiles.has(id): return
	relationships.remember(id,event,world.day)
	change_opinion(id,points)

func mood(id: String) -> int:
	var temperament: int = profiles[id].temperament
	if opinion(id)<=-2: return 3
	if opinion(id)>=3: return 0
	if world.rain_today and temperament==1: return 3
	return temperament if posmod(world.day+int(world.day_time/21.0)+temperament,5)>0 else posmod(temperament+1,MOODS.size())

func offer_for(id: String) -> int:
	if gathering_open() and id==relationships.gathering.host: return -1
	if int(taken.get(id,-1))==world.day or world.day_time>=72.0 or not job.is_empty(): return -1
	if active_contract(id): return -1
	var offered := int(offers.get(id,-1))
	if int(profiles[id].resident)>=0 and opinion(id)<=-3: offered = Job.BOUNDARY
	if offered==Job.BOUNDARY and int(contracts.get(id,-100))>world.day-3: return -1
	return offered

func active_contract(id: String) -> bool:
	return int(contracts.get(id,0))>world.day

func available(person: Node3D) -> bool:
	return is_instance_valid(person) and person.is_visible_in_tree() and not person.get_meta("crossing",false)

func can_talk() -> bool:
	return not world.at_home_mode and not world.inside_mode and not world.wall_map_open and not world.jailed \
		and not world.police_escort and not world.emergency_active and not world.water.wet() \
		and not is_instance_valid(world.active_officer) and not world.northside.showing_view and stun_left<=0.0

func update(delta: float):
	if stun_cooldown>0.0: stun_cooldown = maxf(0.0,stun_cooldown-delta)
	if not can_talk():
		hide_actions()
		return
	seed_offers()
	update_gathering()
	update_job()
	if world.active_business<0: update_guard(delta)
	if stun_left>0: return
	update_chatter(delta)
	var chosen := ""
	var chosen_gap := TALK_RANGE
	var waving := ""
	var wave_gap := WAVE_RANGE
	for id in profiles:
		var person: Node3D = profiles[id].person
		if not available(person): continue
		var gap: float = world.alien.position.distance_to(person.position)
		if gap>=WAVE_RANGE: continue
		var priority_gap := gap-.45 if offer_for(id)>=0 and gap<TALK_RANGE else gap
		if priority_gap<chosen_gap and world.police_has_sight(world.alien.position,person.position):
			chosen = id
			chosen_gap = priority_gap
		if gap<wave_gap and offer_for(id)>=0 and world.police_has_sight(world.alien.position,person.position):
			waving = id
			wave_gap = gap
	show_wave(waving)
	nearby = chosen
	talk.visible = not nearby.is_empty()
	if talk.visible:
		var offer := offer_for(nearby)
		talk.text = "Job • "+JOB_NAMES[offer] if offer>=0 else "Talk to "+profiles[nearby].name

func hide_actions():
	talk.hide()
	objective.hide()
	bubble.hide()
	pair_bubble.hide()
	reset_wave()

func reset_wave():
	if wave_id.is_empty(): return
	var person: Node3D = profiles[wave_id].person
	if is_instance_valid(person): person.get_node("RightArm").rotation.z = 0
	wave_id = ""

func show_wave(id: String):
	if wave_id!=id: reset_wave()
	wave_id = id
	bubble.visible = not id.is_empty()
	if not bubble.visible: return
	var person: Node3D = profiles[id].person
	var phase: float = world.clock*7.3
	face(person,world.alien.position)
	var arm := person.get_node("RightArm") as Node3D
	arm.rotation.x = -.46
	arm.rotation.z = 2.24+sin(phase)*.30
	bubble.position = person.position+Vector3(0,2.44+sin(phase*.45)*.06,0)
	bubble.text = "Job available"

func face(person: Node3D, target: Vector3):
	var direction := target-person.position
	if Vector2(direction.x,direction.z).length_squared()>.015:
		person.rotation.y = atan2(direction.x,direction.z)

func handle_resident(person: Node3D, delta: float) -> bool:
	var id: String = by_node.get(person,"")
	if id==intro_id and not id.is_empty():
		if int(taken.get(id,-1))!=world.day and world.day_time<25.0:
			idle_walk_pose(person)
			return true
		var index: int = profiles[id].resident
		var house_route: PackedVector3Array = world.local_routes[index]
		var retreat := [Vector3(-24,0,1.65),Vector3(-24,0,8.15),house_route[2]]
		if intro_step<retreat.size():
			var pace := 5.2 if fleeing.get(id,-1)==world.day else 2.6
			if world.walk_crate_customer(person,retreat[intro_step],delta,pace): intro_step += 1
			return true
		person.set_meta("waypoint",mini(3,house_route.size()-1))
		intro_id = ""
	if gathering_open() and party_attendee(id):
		person.show()
		var destination := gathering_spot()
		if id!=relationships.gathering.host:
			var index: int = profiles[id].resident
			var route: PackedVector3Array = world.local_routes[index]
			destination = destination.move_toward(route[2],1.15)
		world.walk_crate_customer(person,world.pedestrian_target(person.position,destination),delta,2.35)
		return true
	if fleeing.get(id,-1)==world.day:
		if person.visible:
			world.update_resident_return(person,world.local_routes[profiles[id].resident],delta,5.3)
		return true
	return pose_held(person,id)

func pose_held(person: Node3D, id: String = "") -> bool:
	if id.is_empty(): id = by_node.get(person,"")
	if id==wave_id and not id.is_empty() and stage==Stage.NONE:
		if person.position.distance_to(world.alien.position)>WAVE_RANGE: return false
		idle_walk_pose(person)
		return true
	if pair.has(id) and pair_left>0:
		idle_walk_pose(person)
		return true
	return false

func idle_walk_pose(person: Node3D):
	for side in ["LeftLeg","RightLeg"]: person.get_node(side).rotation.x = 0.0
	world.sync_cozy_arms(person)

func update_chatter(delta: float):
	if pair_left>0:
		pair_left -= delta
		if pair_left<=0:
			pair.clear()
			pair_bubble.hide()
			return
		var first: Node3D = profiles[pair[0]].person
		var second: Node3D = profiles[pair[1]].person
		if not available(first) or not available(second) or first.position.distance_to(world.alien.position)>20.0:
			pair_left = 0
			pair.clear()
			pair_bubble.hide()
			return
		face(first,second.position)
		face(second,first.position)
		var opening := pair_left>REPLY_TIME
		var speaker_node := first if opening else second
		var speaker_id: String = pair[0] if opening else pair[1]
		var line: String = chatter_topic(pair[0]) if opening else ["I needed that laugh.","Remind me later. I’m running behind.","That explains a lot.","The whole street’s gone strange."][mood(pair[1])]
		show_chatter_card(speaker_node,profiles[speaker_id].name,line)
		return
	pair_delay -= delta
	if pair_delay>0.0 or world.active_business>=0 or world.day_time>=85.0: return
	pair_delay = randf_range(11.0,20.0)
	var near: Array[String] = []
	for id in profiles:
		var person: Node3D = profiles[id].person
		if available(person) and (int(profiles[id].resident)>=0 or id.begins_with("walker_")) and offer_for(id)<0 and id!=wave_id and person.position.distance_to(world.alien.position)<14.0:
			near.append(id)
	for id in near:
		for other in near:
			if id==other: continue
			var a: Node3D = profiles[id].person
			var b: Node3D = profiles[other].person
			var gap := a.position.distance_to(b.position)
			if gap>1.1 and gap<3.7 and world.police_has_sight(a.position,b.position):
				pair = [id,other]
				pair_left = REPLY_TIME+maxf(3.4,1.15+chatter_topic(id).length()*.047)
				return

func chatter_topic(id: String) -> String:
	var topics: Array = profiles[id].voice.topics
	return topics[posmod(id.hash()+world.day,topics.size())].line

func show_chatter_card(speaker: Node3D, speaker_name: String, words: String):
	var camera: Camera3D = world.view_camera
	var point := speaker.position+Vector3(0,2.35,0)
	var rect := world.get_viewport().get_visible_rect() as Rect2
	var anchor := camera.unproject_position(point)
	if camera.is_position_behind(point) or not rect.has_point(anchor):
		pair_bubble.hide()
		return
	if pair_line.text!=words or pair_speaker.text!=speaker_name:
		pair_speaker.text = speaker_name
		pair_line.text = words
		pair_bubble.reset_size()
	var bounds := pair_bubble.size
	var left := clampf(anchor.x-bounds.x*.5,12.0,rect.size.x-bounds.x-12.0)
	var top := clampf(anchor.y-bounds.y-10.0,92.0,rect.size.y-bounds.y-18.0)
	pair_bubble.position = Vector2(left,top)
	pair_bubble.show()

func talk_nearby():
	if not nearby.is_empty(): start_talk(nearby)

func tap_person(screen: Vector2) -> bool:
	if not can_talk() or stage!=Stage.NONE or nearby.is_empty() or not talk.visible: return false
	var person: Node3D = profiles[nearby].person
	var point := person.position+Vector3(0,1,0)
	if world.view_camera.is_position_behind(point) or world.view_camera.unproject_position(point).distance_to(screen)>38.0: return false
	start_talk(nearby)
	return stage!=Stage.NONE

func start_talk(id: String):
	if not can_talk() or not profiles.has(id) or stage!=Stage.NONE: return
	var person: Node3D = profiles[id].person
	if not available(person) or person.position.distance_to(world.alien.position)>TALK_RANGE or not world.police_has_sight(world.alien.position,person.position): return
	world.stop_player_input()
	world.close_fishing()
	world.stick_base.hide()
	world.settings_panel.hide()
	hide_actions()
	speaker_id = id
	speaking = person
	relationships.meet(id,world.day)
	if id=="shop_0": world.district_art.fuel_canopy.hide()
	camera_before = world.view_camera.global_transform
	zoom_before = world.view_camera.size
	conversation_angle = pick_conversation_angle(person.position)
	stage_clock = 0
	face(speaking,world.alien.position)
	face(world.alien,speaking.position)
	idle_walk_pose(speaking)
	idle_walk_pose(world.alien)
	if not job.is_empty() and job.kind==Job.ERRAND and job.employer==id and job.visits==1:
		stage = Stage.ERRAND
		present("You brought it back sealed. Good. Here’s what I promised.",["Hand over the parcel","Keep it for now"])
	elif not job.is_empty() and job.target==id and job.kind==Job.DISTRACTION:
		stage = Stage.DISTRACTION
		beat = 0
		show_distraction()
	elif not job.is_empty() and job.target==id and job.kind==Job.FRIEND:
		stage = Stage.FRIEND
		beat = 0
		show_friend()
	else:
		pitch_kind = offer_for(id)
		if pitch_kind>=0:
			pitch_cash = PAY[pitch_kind]
			pitch_bonus = false
			asks = 0
			close_to_flee = false
			stage = Stage.OFFER
			show_offer()
		else:
			show_chat()

func show_chat():
	stage = Stage.CHAT
	var voice: Dictionary = profiles[speaker_id].voice
	var visited: Dictionary = conversations.get(speaker_id,{})
	var topics: Array = voice.topics
	var first := posmod(speaker_id.hash()+int(visited.get("count",0)),topics.size())
	if first==int(visited.get("topic",-1)): first = (first+1)%topics.size()
	chat_topics.assign([first,(first+1)%topics.size()])
	chat_rumor = world.technology.rumor_for(speaker_id)
	var options: Array[String] = [topics[chat_topics[0]].label,topics[chat_topics[1]].label,
		"Get to know "+str(profiles[speaker_id].name).get_slice(" ",0),"See you"]
	var line: String = voice.greeting
	if world.rain_today: line = voice.get("rain",line)
	if not visited.is_empty() and int(visited.day)<world.day:
		var last: Array = topics[int(visited.topic)].answers[int(visited.answer)]
		line = last[2]
	if active_contract(speaker_id):
		present("We agreed you’d stay off my property until tomorrow.",["See you"])
		chat_topics.clear()
		chat_rumor = ""
		return
	var remembered := relationships.reminder(speaker_id,world.day)
	if not remembered.is_empty():
		line = remembered
	elif opinion(speaker_id)<=-2:
		line = "I can spare a minute. What is it?"
	elif can_offer_gathering(speaker_id):
		line = "I’m thinking of getting the neighbors together. Ask me about it before you go."
	elif is_trusted(speaker_id):
		var local_news := relationship_news(speaker_id)
		if not local_news.is_empty(): line = local_news
	present(line,options)

func pick_conversation_angle(at: Vector3) -> Vector3:
	var midpoint: Vector3 = world.alien.position.lerp(at,.5)
	var between: Vector3 = at-world.alien.position
	var side := Vector3(-between.z,0,between.x).normalized() if between.length_squared()>.05 else Vector3.BACK
	if side.z<0.0: side = -side
	if world.active_business<0:
		if world.police_has_sight(midpoint,midpoint+side*7.0): return side*7.0+Vector3.UP*6.7
		if world.police_has_sight(midpoint,midpoint-side*7.0): return -side*7.0+Vector3.UP*6.7
	return Vector3(2.0,11.4,4.1)

func answer_chat(index: int):
	if index<chat_topics.size():
		active_topic = chat_topics[index]
		stage = Stage.TOPIC
		var topic: Dictionary = profiles[speaker_id].voice.topics[active_topic]
		var line: String = current_yard_sale() if topic.label=="Find a yard sale" else topic.line
		if line.is_empty(): line = topic.line
		present(line,[topic.answers[0][0],topic.answers[1][0],"See you"])
	elif index==chat_topics.size() and not chat_topics.is_empty():
		show_relationship()
	else:
		close_scene()

func relationship_news(id: String) -> String:
	var person: Node3D = profiles[id].person
	if SOCIAL_TIES.has(id):
		var ally: String = SOCIAL_TIES[id][0]
		var memory: Dictionary = relationships.contacts.get(ally,{})
		var age: int = world.day-int(memory.get("event_day",0))
		if age in range(1,4) and memory.get("event") in ["gift","helped"]:
			return "%s told me about your favor. I trust their judgment." % str(profiles[ally].name)
	if id=="shop_0":
		return "Good to see a regular. Ask at the counter and I’ll take a little off your bill."
	if id=="shop_1":
		return "You’ve earned a little trust. Ask if you want to hear about private work."
	if id=="estate_host":
		return "If you feel like seeing the gardens, ask me for an invitation."
	for neighbor in household_members.get(person.get_meta("household",-1),[]):
		if neighbor==id: continue
		var memory: Dictionary = relationships.contacts.get(neighbor,{})
		var age: int = world.day-int(memory.get("event_day",0))
		if age not in range(1,5): continue
		if memory.get("event") in ["gift","helped","gathering"]:
			return "%s told me you stopped to help. Word gets around at our doorstep." % str(profiles[neighbor].name).get_slice(" ",0)
		if memory.get("event")=="let_down":
			return "%s mentioned a favor that fell through. I told them to give you another chance." % str(profiles[neighbor].name).get_slice(" ",0)
	return ""

func show_relationship():
	stage = Stage.RELATIONSHIP
	relationship_actions.clear()
	var id := speaker_id
	var life: Dictionary = profiles[id].life
	var details: Array[String] = [life.occupation,life.personality,life.means]
	if not str(life.routine_name).is_empty(): details.append(life.routine_name)
	var note := ""
	if SOCIAL_TIES.has(id):
		var ties: Array = SOCIAL_TIES[id]
		note = "Friends with "+str(profiles[ties[0]].name)+"."
		if not str(ties[1]).is_empty(): note += " Rivalry with "+str(profiles[ties[1]].name)+"."
	if id=="shop_0":
		if is_trusted(id): note += " Regulars get better counter prices."
		if is_trusted(id): relationship_actions.append("discount")
	elif id=="shop_1":
		if not is_trusted(id): note += " Larry remembers who keeps their word."
		if is_trusted(id) and opinion(id)>=4 and offer_for_private_errand():
			relationship_actions.append("errand")
	elif id=="estate_host":
		note = "Vivian can put your name on the Westwood guest list."
		if is_trusted(id): relationship_actions.append("pass")
	elif id in household_ids and relationships.gathering.get("host","")==id:
		relationship_actions.append("gather")
	elif can_offer_gathering(id):
		relationship_actions.append("invite")
	if (world.shop_life.flowers>0 or world.shop_life.gifts>0) and relationships.gift_available(id,world.day):
		relationship_actions.append("gift")
	if not chat_rumor.is_empty():
		relationship_actions.append("rumor")
	relationship_actions.append("back")
	var choices: Array[String] = []
	for action in relationship_actions:
		choices.append(RELATIONSHIP_ACTIONS[action])
	var line := " · ".join(details)
	if not note.is_empty(): line += "\n"+note
	present(line,choices)

func answer_relationship(index: int):
	if index not in range(relationship_actions.size()): return
	match relationship_actions[index]:
		"discount":
			respond("Inside, I’ll take 20% off coffee and gift boxes. You’ve been good company.")
		"errand":
			if not offer_for_private_errand(): return
			pitch_kind = Job.ERRAND
			pitch_cash = PAY[pitch_kind]
			pitch_bonus = false
			asks = 0
			close_to_flee = false
			stage = Stage.OFFER
			show_offer()
		"pass":
			relationships.guest_day = world.day
			respond("I’ve put you on today’s guest list. Go through the front gate, and please leave the display cases alone.")
		"invite":
			relationships.gathering = {"host":speaker_id,"day":world.day+1}
			relationships.last_invitation = world.day
			respond("Come by my front walk tomorrow afternoon. Bring yourself. There’ll be a table and a couple of neighbors.")
		"gather":
			if not gathering_open() or speaking.position.distance_to(gathering_spot())>3.6:
				respond("Meet me at my place in the afternoon. Look for the table out front.")
				return
			var attendee := speaker_id
			relationships.gathering.clear()
			party_prop.hide()
			remember(attendee,"gathering",2)
			for neighbor in household_members.get(speaking.get_meta("household",-1),[]):
				if neighbor!=attendee:
					relationships.meet(neighbor,world.day)
					remember(neighbor,"gathering",1)
			world.add_crate_stock(0,2,0.0)
			respond("You made it! Take these two spare DVDs when you go. I was going to put them out at the next yard sale.")
		"gift":
			stage = Stage.GIFT
			var choices: Array[String] = []
			if world.shop_life.flowers>0: choices.append("Give wildflower")
			if world.shop_life.gifts>0: choices.append("Give wrapped gift")
			choices.append("Back")
			present("What would you like to give?",choices)
		"rumor":
			stage = Stage.RUMOR
			present(chat_rumor,["Back","See you"])
		"back": show_chat()

func answer_gift(index: int):
	var has_flower: bool = world.shop_life.flowers>0
	var flower := has_flower and index==0
	var wrapped: bool = world.shop_life.gifts>0 and index==(1 if has_flower else 0)
	if (not flower and not wrapped) or not relationships.gift_available(speaker_id,world.day):
		show_relationship()
		return
	if flower:
		world.shop_life.flowers -= 1
	else:
		world.shop_life.gifts -= 1
	relationships.gave_gift(speaker_id,world.day)
	remember(speaker_id,"gift",1 if flower else 2)
	respond("You thought of me? Thanks. I’ll remember this.")

func offer_for_private_errand() -> bool:
	return speaker_id=="shop_1" and job.is_empty() and int(taken.get("shop_1",0))!=world.day and world.day_time<65.0

func carries_larrys_errand() -> bool:
	return not job.is_empty() and job.kind==Job.ERRAND and job.day==world.day and world.day_time<=job.deadline

func setup_relationship_props():
	errand_prop = Node3D.new()
	world.add_child(errand_prop)
	errand_prop.position = ERRAND_SPOT
	world.room_piece(errand_prop,Vector3(0,.18,0),Vector3(.54,.36,.47),Color("#935f40"))
	world.room_piece(errand_prop,Vector3(0,.37,0),Vector3(.09,.025,.48),Color("#ffe4a7"))
	var parcel_label := make_bubble(31,.010,Color("#fff0ba"))
	parcel_label.reparent(errand_prop,false)
	parcel_label.position.y = 1.1
	parcel_label.text = "Sealed parcel"
	parcel_label.show()
	errand_prop.hide()
	party_prop = Node3D.new()
	world.add_child(party_prop)
	world.room_piece(party_prop,Vector3(0,.61,0),Vector3(1.15,.14,.66),Color("#e8b36e"))
	for x in [-.43,.43]:
		for z in [-.22,.22]:
			world.room_piece(party_prop,Vector3(x,.27,z),Vector3(.085,.55,.085),Color("#775642"))
	for x in [-.35,.0,.35]:
		world.ball(Vector3(x,.72,0),Vector3(.19,.12,.18),Color("#ae5744"),party_prop)
	var party_label := make_bubble(30,.010,Color("#fff0ba"))
	party_label.reparent(party_prop,false)
	party_label.position.y = 2.45
	party_label.text = "Neighborhood get-together"
	party_label.show()
	party_prop.hide()

func can_offer_gathering(id: String) -> bool:
	return id in household_ids and is_trusted(id) and relationships.gathering.is_empty() \
		and (relationships.last_invitation==0 or world.day-relationships.last_invitation>=3)

func gathering_open() -> bool:
	return relationships.gathering.get("day",0)==world.day and world.day_time>=GATHER_START and world.day_time<GATHER_END

func gathering_spot() -> Vector3:
	var index: int = profiles[relationships.gathering.host].resident
	return world.local_routes[index][1]

func party_attendee(id: String) -> bool:
	if not profiles.has(id): return false
	var host: String = relationships.gathering.host
	var person: Node3D = profiles[host].person
	return id==host or id in household_members.get(person.get_meta("household",-1),[])

func update_gathering():
	var booking := relationships.gathering
	if not booking.is_empty() and (booking.day<world.day or (booking.day==world.day and world.day_time>=GATHER_END)):
		var host: String = booking.host
		relationships.gathering.clear()
		remember(host,"let_down",-1)
		notice("You missed %s’s get-together." % str(profiles[host].name).get_slice(" ",0))
	party_prop.visible = gathering_open()
	if party_prop.visible:
		var index: int = profiles[booking.host].resident
		var home: Vector3 = world.local_routes[index][0]
		party_prop.position = gathering_spot().move_toward(home,1.12)

func resident_departure(person: Node3D, fallback: float) -> float:
	var id: String = by_node.get(person,"")
	if not person.has_meta("household") or not profiles.has(id): return fallback
	var routine: int = profiles[id].life.routine
	return Relationships.DEPARTURES[routine]+float(posmod(int(person.get_meta("household")),4))*.8

func resident_pause(person: Node3D, waypoint: int, route: PackedVector3Array) -> float:
	if waypoint==0:
		return float(person.get_meta("home_wait",3.0))
	if not person.has_meta("household") or waypoint!=route.size()/2: return 0.0
	var id: String = by_node.get(person,"")
	if not profiles.has(id): return 0.0
	var routine: int = profiles[id].life.routine
	return [3.0,8.0,5.0,12.0][routine]

func current_yard_sale() -> String:
	var closest: Node3D
	var distance := INF
	for sale: Node3D in world.community_events:
		if not sale.visible or sale.get_node("EventSign").text!="YARD SALE" or int(sale.get_meta("sale_count",0))<1: continue
		var gap := sale.position.distance_squared_to(speaking.position)
		if gap<distance:
			closest = sale
			distance = gap
	if closest==null: return "I haven’t seen a sale set up right now. Look for tables in front yards as the day gets going."
	var where := "south of the community center road"
	if closest.position.z< -25.0: where = "on the north road, on the river side"
	elif closest.position.z<0.0: where = "on the house side of Main Street"
	elif closest.position.z<20.0: where = "on the shop side of Main Street"
	return "There’s a table set up %s. Last I heard they still had a %s for sale." % [where,world.crate_names[int(closest.get_meta("sale_item",0))].to_lower()]

func finish_topic(index: int):
	if index>=2:
		close_scene()
		return
	var choice: Array = profiles[speaker_id].voice.topics[active_topic].answers[index]
	var past: Dictionary = conversations.get(speaker_id,{})
	conversations[speaker_id] = {"count":mini(1000000,int(past.get("count",0))+1),
		"topic":active_topic,"answer":index,"day":world.day}
	var points: int = choice[3]
	if points<=0 or int(past.get("day",0))!=world.day:
		change_opinion(speaker_id,points)
	respond(choice[1])

func present(line: String, choices: Array, timed: bool = false):
	dialogue.present("%s  •  %s  •  %s" % [profiles[speaker_id].name,MOODS[mood(speaker_id)],
		relationships.standing(speaker_id,opinion(speaker_id))],line,choices,timed)

func show_offer(prefix: String = ""):
	var line: String
	match pitch_kind:
		Job.FRIEND:
			line = "Rent-a-Friend. Pay you to hang out for a bit? I’m practicing being less awkward."
		Job.DISTRACTION:
			var target := distraction_target(speaker_id)
			line = "Distraction for Hire. Keep %s talking by the gas station while I set up their surprise. Keep the conversation going." % profiles[target].name
		Job.ADVERTISING:
			line = "Human Advertising. Wear the %s at both sidewalk spots on Main Street. You can keep it afterward." % AD_NAMES[outfit_today()]
		_:
			line = "I’ll pay you to stay away from my place until tomorrow. I already hired a bodyguard. Yes, I pay them more."
	var payment := "$%.2f" % (pitch_cash/100.0)
	if pitch_bonus: payment += " and a rare collectible"
	if not prefix.is_empty(): line = prefix+"\n"+line
	var choices := ["Accept job • "+payment,"No thanks"]
	if pitch_kind!=Job.BOUNDARY:
		choices.append_array(["Ask for more cash","Ask for a rare item"])
	present(line,choices)

func waiting_for_distraction(person: Node3D) -> bool:
	return not job.is_empty() and job.kind==Job.DISTRACTION and by_node.get(person,"")==job.target

func distraction_target(provider: String) -> String:
	if profiles.has("shop_0") and provider!="shop_0": return "shop_0"
	return household_ids[0] if household_ids[0]!=provider else household_ids[1]

func outfit_today() -> int:
	for shift in range(AD_NAMES.size()):
		var index: int = posmod(world.day+shift,AD_NAMES.size())
		if (outfits&(1<<index))==0: return index
	return posmod(world.day,AD_NAMES.size())

func animate(delta: float):
	stage_clock += delta
	if not is_instance_valid(speaking):
		close_scene()
		return
	var midpoint: Vector3 = world.alien.position.lerp(speaking.position,.5)
	var target := midpoint+conversation_angle
	var camera: Camera3D = world.view_camera
	camera.position = camera.position.lerp(target,minf(delta*9.0,1.0))
	camera.look_at(midpoint+Vector3(0,-.65,0))
	camera.size = lerpf(camera.size,6.35,minf(delta*10.0,1.0))
	var emote := speaking.get_node("RightArm") as Node3D
	emote.rotation.x = -.38+sin(stage_clock*7.0)*.21
	emote.rotation.z = -.16
	if stage==Stage.DISTRACTION:
		response_time -= delta
		dialogue.patience.value = maxf(0.0,response_time/DISTRACTION_SECONDS)
		if response_time<=0.0: fail_distraction("Well, that got quiet. I’m going home.")

func reply(index: int):
	match stage:
		Stage.OFFER: answer_offer(index)
		Stage.CHAT: answer_chat(index)
		Stage.TOPIC: finish_topic(index)
		Stage.RELATIONSHIP: answer_relationship(index)
		Stage.GIFT: answer_gift(index)
		Stage.ERRAND:
			if index==0 and carries_larrys_errand() and job.visits==1:
				finish_job()
				respond("You kept your word. I’ll remember that.")
			else: close_scene()
		Stage.RUMOR:
			if index==0: show_relationship()
			else: close_scene()
		Stage.FRIEND:
			if index==3:
				cancel_job("Rent-a-Friend ended early.")
				close_scene()
			else:
				beat += 1
				if beat>=FRIEND_LINES.size():
					finish_job()
					respond("Thanks. I’m putting that café name on a napkin.")
				else: show_friend()
		Stage.DISTRACTION:
			if index!=good_reply:
				fail_distraction("Something’s up. I’m going to see what it is.")
			else:
				beat += 1
				if beat>=DISTRACTION_LINES.size():
					finish_job()
					respond("Wait, is that a surprise party? You got me.")
				else: show_distraction()
		Stage.RESPONSE:
			close_scene()

func answer_offer(index: int):
	if index==1:
		taken[speaker_id] = world.day
		respond("Fair enough. See you around.")
		return
	if index==0:
		taken[speaker_id] = world.day
		if pitch_kind==Job.BOUNDARY:
			contracts[speaker_id] = world.day+1
			world.recycling_cash += pitch_cash/100.0
			guard_grace = 10.0
			notice("Stay-away deal • +$%.2f. Give the property some space." % (pitch_cash/100.0))
			respond("Here you go. You have a few seconds to clear the front walk.")
			return
		var target := distraction_target(speaker_id) if pitch_kind==Job.DISTRACTION else speaker_id
		var deadline := minf(world.day_time+39.0,87.0)
		if pitch_kind==Job.ERRAND: deadline = minf(world.day_time+53.0,115.0)
		job = {"kind":pitch_kind,"day":world.day,"employer":speaker_id,"target":target,"cash":pitch_cash,
			"bonus":pitch_bonus,"outfit":outfit_today(),"visits":0,"deadline":deadline}
		refresh_costume()
		if pitch_kind==Job.FRIEND:
			stage = Stage.FRIEND
			beat = 0
			show_friend()
		else:
			close_scene()
			update_job()
		return
	if pitch_kind==Job.BOUNDARY: return
	asks += 1
	if asks>=3 or asks>=2 and (mood(speaker_id) in [1,3] or opinion(speaker_id)<0):
		change_opinion(speaker_id,-2)
		taken[speaker_id] = world.day
		close_to_flee = true
		respond("That’s it. I’m going home.")
		return
	if index==2:
		pitch_cash += 150 if asks==1 else 100
		show_offer("I can add a little cash.")
	elif index==3 and not pitch_bonus:
		pitch_bonus = true
		show_offer("Fine. I have a collectible I can throw in.")
	else:
		show_offer("One collectible is plenty.")

func show_friend():
	present(FRIEND_LINES[beat],FRIEND_CHOICES[beat])

func show_distraction():
	response_time = DISTRACTION_SECONDS
	var choices: Array = DISTRACTION_CHOICES[beat].duplicate()
	choices.shuffle()
	good_reply = choices.find(DISTRACTION_CHOICES[beat][beat])
	present(DISTRACTION_LINES[beat],choices,true)

func fail_distraction(line: String):
	cancel_job("Distraction failed • The conversation slipped away.")
	respond(line)

func respond(line: String):
	stage = Stage.RESPONSE
	present(line,["Continue"])

func dismiss():
	if stage==Stage.DISTRACTION:
		cancel_job("Distraction failed • You left the conversation.")
	if stage==Stage.FRIEND:
		cancel_job("Rent-a-Friend ended early.")
	close_scene()

func close_scene():
	if stage==Stage.NONE: return
	if speaker_id=="shop_0": world.district_art.fuel_canopy.show()
	if is_instance_valid(speaking):
		speaking.get_node("RightArm").rotation.z = 0
		world.sync_cozy_arms(speaking)
		if close_to_flee and int(profiles[speaker_id].resident)>=0:
			fleeing[speaker_id] = world.day
	stage = Stage.NONE
	speaking = null
	speaker_id = ""
	close_to_flee = false
	dialogue.hide()
	world.view_camera.global_transform = camera_before
	world.view_camera.size = zoom_before
	world.stick_base.show()
	world.stop_player_input()

func update_job():
	objective.hide()
	errand_prop.visible = not job.is_empty() and job.kind==Job.ERRAND and job.visits==0 and world.active_business<0
	if job.is_empty():
		var booking := relationships.gathering
		if not booking.is_empty() and world.active_business<0:
			var host_name: String = profiles[booking.host].name
			objective.text = "Get-together · %s’s home %s" % [host_name,"tomorrow afternoon" if booking.day>world.day else "this afternoon"]
			objective.show()
		return
	if int(job.day)!=world.day or world.day_time>float(job.deadline):
		cancel_job("The job expired. Try a new offer tomorrow.")
		return
	match int(job.kind):
		Job.FRIEND:
			objective.text = "Rent-a-Friend • Talk to "+profiles[job.target].name
		Job.DISTRACTION:
			objective.text = "Distraction • Find "+profiles[job.target].name+" outside the gas station"
		Job.ERRAND:
			if job.visits==0 and world.active_business<0 and world.alien.position.distance_to(ERRAND_SPOT)<1.6:
				job.visits = 1
				errand_prop.hide()
				notice("Sealed parcel picked up. Bring it back to Larry.")
			objective.text = "Private errand · "+("Pick up the parcel by the Post Office" if job.visits==0 else "Return the parcel to Larry")
		Job.ADVERTISING:
			for i in range(AD_SPOTS.size()):
				if world.alien.position.distance_to(AD_SPOTS[i])<3.8:
					job.visits |= 1<<i
			if int(job.visits)==3:
				finish_job()
				return
			var next := "west crosswalk" if (int(job.visits)&1)==0 else "east crosswalk"
			objective.text = "Advertising • Main Street’s "+next
	objective.show()

func finish_job():
	var payment: int = job.cash
	var bonus: bool = job.bonus
	var title: String = JOB_NAMES[job.kind]
	if int(job.kind)==Job.ADVERTISING:
		var index: int = job.outfit
		outfits |= 1<<index
		equipped = index
		title = AD_NAMES[index]+" unlocked"
	remember(job.employer,"helped",2)
	world.recycling_cash += payment/100.0
	if bonus: world.add_crate_stock(2,1,0.0)
	job.clear()
	objective.hide()
	refresh_costume()
	notice("%s • +$%.2f%s" % [title,payment/100.0," + rare collectible" if bonus else ""])

func cancel_job(text: String):
	if job.is_empty(): return
	remember(job.employer,"let_down",-1)
	job.clear()
	errand_prop.hide()
	objective.hide()
	refresh_costume()
	notice(text)

func notice(text: String):
	world.recycle_notice = text
	world.recycle_notice_time = 7.0
	world.refresh_recycling_hud()

func update_guard(delta: float):
	guard_grace = maxf(0.0,guard_grace-delta)
	var choice := ""
	var gap := 19.0
	for id in contracts:
		if not active_contract(id): continue
		var distance: float = world.alien.position.distance_to(profiles[id].home)
		if distance<gap:
			choice = id
			gap = distance
	if choice.is_empty():
		clear_guard()
		return
	if guard_id!=choice:
		clear_guard()
		guard_id = choice
		guard = Node3D.new()
		world.add_child(guard)
		guard.position = guard_post(choice)
		world.build_cozy_person(guard,Color("#2c3e55"),null,"guard")
		world.ball(Vector3(0,1.42,.307),Vector3(.45,.095,.060),Color("#172532"),guard)
		world.room_piece(guard,Vector3(-.14,.91,.22),Vector3(.08,.09,.018),Color("#dfb872"))
	var post := guard_post(guard_id)
	var close: bool = world.alien.position.distance_to(post)<5.3 or gap<6.2
	if not close:
		guard_warned = false
		if gap>10.0: guard_chase = false
	if close and guard_grace<=0.0 and not guard_warned and stun_cooldown<=0.0:
		guard_warned = true
		guard_grace = 1.65
		notice("Bodyguard: They paid you to give this place some space.")
	if close and guard_warned and guard_grace<=0.0 and stun_cooldown<=0.0: guard_chase = true
	var goal: Vector3 = world.alien.position if guard_chase else post
	var gap_to_goal := goal-guard.position
	if gap_to_goal.length()>.12:
		face(guard,goal)
		var distance := minf(gap_to_goal.length(),delta*(4.75 if guard_chase else 2.2))
		guard.position = world.solid_walk(guard.position,gap_to_goal.normalized()*distance)
		var stride: float = sin(world.clock*11.0)*.5
		guard.get_node("LeftLeg").rotation.x = stride
		guard.get_node("RightLeg").rotation.x = -stride
		world.sync_cozy_arms(guard)
	else:
		idle_walk_pose(guard)
	if guard_chase and guard.position.distance_to(world.alien.position)<1.18:
		if knock_down(guard.position,"The bodyguard knocked you dizzy."):
			guard_chase = false
			guard_warned = false

func guard_post(id: String) -> Vector3:
	var index: int = profiles[id].resident
	var route: PackedVector3Array = world.local_routes[index]
	var sidewalk := route[1] if route.size()>1 else route[0]+Vector3(0,0,2.7)
	return sidewalk+Vector3(.72,0,0)

func clear_guard():
	if is_instance_valid(guard):
		guard.hide()
		guard.queue_free()
	guard = null
	guard_id = ""
	guard_warned = false
	guard_chase = false

func knock_down(origin: Vector3, line: String) -> bool:
	if stun_left>0 or stun_cooldown>0 or not can_talk(): return false
	var direction: Vector3 = world.alien.position-origin
	direction.y = 0
	stun_push = direction.normalized() if direction.length_squared()>.01 else Vector3.FORWARD
	stun_left = 2.55
	stun_cooldown = 6.0
	world.stop_player_input()
	world.close_fishing()
	world.stick_base.hide()
	world.collision_cooldown = maxf(world.collision_cooldown,4.0)
	hide_actions()
	notice(line)
	return true

func step_stun(delta: float):
	var before := stun_left
	stun_left = maxf(0.0,stun_left-delta)
	var elapsed := 2.55-stun_left
	var lean := smoothstep(0.0,.32,elapsed)*(1.0-smoothstep(1.73,2.55,elapsed))
	world.alien.rotation.z = lean*1.42
	world.alien.rotation.x = lean*-.19
	if elapsed<.36:
		world.alien.position = world.solid_walk(world.alien.position,stun_push*delta*5.3)
	for i in range(stars.size()):
		var angle := elapsed*5.6+i*TAU/3.0
		stars[i].visible = stun_left>0.0
		stars[i].position = world.alien.position+Vector3(cos(angle)*.49,1.0+sin(angle*2.0)*.15,sin(angle)*.49)
	world.follow_player(delta)
	world.recycle_notice_time = maxf(0.0,world.recycle_notice_time-(before-stun_left))
	world.refresh_recycling_hud()
	if stun_left==0.0:
		world.alien.rotation.x = 0
		world.alien.rotation.z = 0
		world.stick_base.show()
		world.stop_player_input()

func record_arrest():
	arrests += 1
	offer_day = -1
	for id in household_ids:
		var person: Node3D = profiles[id].person
		if person.position.distance_to(world.alien.position)<26.0:
			change_opinion(id,-1)

func cycle_outfit():
	if outfits==0: return
	for i in range(AD_NAMES.size()+1):
		equipped = equipped+1 if equipped+1<AD_NAMES.size() else -1
		if equipped==-1 or outfits&(1<<equipped): break
	refresh_costume()

func refresh_costume():
	if is_instance_valid(costume):
		costume.hide()
		costume.queue_free()
	costume = null
	var id := equipped
	if not job.is_empty() and job.kind==Job.ADVERTISING: id = job.outfit
	if id<0: return
	costume = Node3D.new()
	world.alien.add_child(costume)
	var color: Color = AD_COLORS[id]
	match id:
		0:
			var cup := CylinderMesh.new()
			cup.top_radius = .34
			cup.bottom_radius = .23
			cup.height = .53
			world.mesh_at(cup,Vector3(0,.91,.10),color,costume)
			world.ball(Vector3(0,1.18,.10),Vector3(.71,.12,.71),Color("#f3e4c9"),costume)
			world.room_piece(costume,Vector3(0,.88,.44),Vector3(.35,.19,.045),Color("#f9d9a1"))
		1:
			world.ball(Vector3(0,.80,.12),Vector3(.77,.65,.66),color,costume)
			world.ball(Vector3(0,1.05,.40),Vector3(.36,.15,.27),Color("#e88c42"),costume)
			for side in [-1.0,1.0]:
				world.ball(Vector3(side*.32,.82,.05),Vector3(.28,.43,.27),Color("#f3d573"),costume)
		2:
			world.ball(Vector3(0,.82,.06),Vector3(.64,.64,.57),color,costume)
			for side in [-1.0,1.0]:
				world.room_piece(costume,Vector3(side*.14,.84,.32),Vector3(.045,.31,.055),Color("#e2d74f"))

func snapshot() -> Dictionary:
	return {"opinions":opinions.duplicate(),"taken":taken.duplicate(),"contracts":contracts.duplicate(),
		"conversations":conversations.duplicate(true),"arrests":arrests,"outfits":outfits,"equipped":equipped,
		"job":job.duplicate(),"relationships":relationships.snapshot()}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	for field in ["opinions","taken","contracts"]:
		var entries: Variant = data.get(field,{})
		if not entries is Dictionary or entries.size()>profiles.size(): return false
		for id in entries:
			if not id is String or not profiles.has(id) or not entries[id] is int: return false
			if field=="opinions":
				if entries[id] < -6 or entries[id]>6: return false
			elif entries[id]<0 or entries[id]>day+1: return false
	var memories: Variant = data.get("conversations",{})
	if not memories is Dictionary or memories.size()>profiles.size(): return false
	for id in memories:
		var entry: Variant = memories[id]
		if not id is String or not profiles.has(id) or not entry is Dictionary: return false
		for key in ["count","topic","answer","day"]:
			if not entry.get(key) is int: return false
		if entry.count<1 or entry.count>1000000 or entry.day<1 or entry.day>day: return false
		if entry.topic<0 or entry.topic>=profiles[id].voice.topics.size() or entry.answer not in [0,1]: return false
	var record: Variant = data.get("arrests",0)
	var wardrobe: Variant = data.get("outfits",0)
	var wearing: Variant = data.get("equipped",-1)
	if not record is int or record<0 or not wardrobe is int or wardrobe<0 or wardrobe>=8: return false
	if not wearing is int or wearing< -1 or wearing>=AD_NAMES.size(): return false
	if wearing>=0 and (wardrobe&(1<<wearing))==0: return false
	if not relationships.valid(data.get("relationships",{}),day,profiles): return false
	var work: Variant = data.get("job",{})
	if not work is Dictionary: return false
	if work.is_empty(): return true
	for key in ["kind","day","cash","outfit","visits"]:
		if not work.get(key) is int: return false
	if work.kind not in [Job.FRIEND,Job.DISTRACTION,Job.ADVERTISING,Job.ERRAND] or work.day!=day or work.cash<0 or work.cash>2500: return false
	if work.outfit<0 or work.outfit>=AD_NAMES.size() or work.visits<0 or work.visits>3: return false
	if not work.get("deadline") is float or not is_finite(work.deadline) or work.deadline<0 or work.deadline>150: return false
	if not work.get("bonus") is bool: return false
	for key in ["employer","target"]:
		if not work.get(key) is String or not profiles.has(work[key]): return false
	if work.kind==Job.ERRAND and (work.employer!="shop_1" or work.target!="shop_1" or work.visits>1): return false
	return true

func restore(data: Dictionary):
	close_scene()
	hide_actions()
	clear_guard()
	fleeing.clear()
	pair.clear()
	pair_left = 0.0
	stun_left = 0.0
	stun_cooldown = 0.0
	guard_grace = 3.0
	for star in stars: star.hide()
	opinions = data.get("opinions",{}).duplicate()
	conversations = data.get("conversations",{}).duplicate(true)
	relationships.restore(data.get("relationships",{}),conversations)
	errand_prop.hide()
	party_prop.hide()
	taken = data.get("taken",{}).duplicate()
	contracts = data.get("contracts",{}).duplicate()
	arrests = data.get("arrests",0)
	outfits = data.get("outfits",0)
	equipped = data.get("equipped",-1)
	job = data.get("job",{}).duplicate()
	offer_day = -1
	intro_id = ""
	intro_step = 0
	refresh_costume()
