extends RefCounted

const Motion := preload("res://ResidentMotion.gd")

const Plaza := preload("res://CommunityPlaza.gd")
const Catalog := preload("res://HouseCatalog.gd")
const Fish := preload("res://FishingCatch.gd")
const Shops := preload("res://ShopLife.gd")
const Faces := preload("res://AppearanceMenu.gd")
const Transit := preload("res://TransitArt.gd")

enum Dog { OFFER, SEARCH, FOLLOW, REUNITE, ECHO, DONE }
enum Shift { OFFER, COFFEE, KEYS, RETURN_KEYS, TAB, PAID }
enum Borrow { OFFER, BORROWER, RETURN, DONE }

const OWNER := Vector3(-5.8,0,61.6)
const DOG_BANK := Vector3(-9,0,-21.8)
const GRATE := Vector3(-11.5,0,32.4)
const BORROW_START := Vector3(14,0,60)
const BORROWER := Vector3(14,0,25.5)
const OLD_BAY := Vector3(-44,.18,55.85)
const OLD_PLATFORM := Vector3(-44,0,57.58)
const OLD_ROAD := Vector3(-44,0,53)
const RACK := Vector3(-46.15,0,59.25)
const OVERLOOK := Vector3(-44.5,0,62.0)
const MARKET_AT := [Vector3(-161,0,165.35),Vector3(-157,0,165.35)]
const MARKET_NAMES := ["Bree’s Fish Swap","Wick’s Night Trades"]
const MARKET_REWARDS := [[26,30,45],[55,60,70]]
const KEYS := Vector3(3.4,.48,.9)
const CUSTOMER_COUNTER := Vector3(1.16,0,.38)
const COUNTER_STAND := Vector3(0,0,-.52)
const CUSTOMER_NAMES := ["Ada","Cal","June"]
const PORCH_NAMES := ["Mara","Eli"]
const PORCH_TALES := [
	"The ferry used to ring its bell twice in a fog. Once to say it was leaving and once to say it had found the other bank. You can still find that bell in History Hall.",
	"I used to sit at the old bus shelter and watch the lights come on across town. Keep an eye on the roadside if your driver takes the long way around.",
]
const PHOTO_SETS := [
	[
		[Vector3(-8,1.9,19),Vector3(-8,0,22.2),"A red canopy over the gas pumps."],
		[Vector3(-227,1.8,-59.1),Vector3(-227,0,-56.5),"A museum with a broad stone doorstep in Old Town."],
		[Vector3(4,2.1,77.85),Vector3(4,0,79.65),"The double doors on the south side of the Community Center."],
	],
	[
		[Vector3(-44,1.55,57.58),Vector3(-44,0,59.55),"A slate-blue roadside shelter west of the Community Center."],
		[Vector3(-115,2.1,-105.4),Vector3(-115,0,-103.42),"The big entrance shared by House Co and two other shops."],
		[Vector3(-213,1.1,18),Vector3(-213,0,15),"The iron gate at the old cemetery."],
	],
]
const STATE_DEFAULTS := {
	"dog":Dog.OFFER, "echo_follow":false, "shift":Shift.OFFER, "coffee_tip":0, "tab":0, "shift_day":0,
	"borrow":Borrow.OFFER, "borrow_face":-1, "borrow_truth":false,
	"lantern_on":true, "porch_day":0, "porch_seen":0,
	"market_fish_day":0, "market_wick_day":0, "wrong_stop_day":0, "postcard":false,
	"hunt_week":-1, "hunt_step":0, "hunt_prizes":0, "hunt_display":true,
}

var world: Node3D
var state := STATE_DEFAULTS.duplicate()
var button: Button
var action := Callable()
var prompt_offered := false
var prompt_key := ""
var pressed_key := ""
var press_started := false
var owner: Node3D
var dog: Node3D
var dog_model: Node3D
var grate: Node3D
var relay_led: MeshInstance3D
var bark: AudioStreamPlayer
var plain_bark: AudioStreamWAV
var drain_echo: AudioStreamWAV
var borrower: Node3D
var neighbor: Node3D
var friend: Node3D
var traveler: Node3D
var stalls: Array[Node3D] = []
var customers: Array[Node3D] = []
var keys: Node3D
var shelter_waiting := false
var bus_resume := PackedVector3Array()
var photo_view: SubViewport
var photo_camera: Camera3D
var photo: TextureRect
var wave_target: Label3D

func setup(game: Node3D, root: Control):
	world = game
	button = Button.new()
	root.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position += Vector2(-271,-264)
	button.size = Vector2(248,54)
	button.button_down.connect(func():
		press_started = true
		pressed_key = prompt_key)
	button.pressed.connect(func():
		var matches := not press_started or pressed_key == prompt_key
		press_started = false
		if matches and button.visible and action.is_valid(): action.call())
	button.hide()

	owner = person(world,OWNER,"Nora",Color("#b67f53"))
	wave_target = label_at(owner,Vector3(0,2.7,0),"Over here!",32)
	wave_target.hide()
	dog = node_at(world,DOG_BANK)
	dog_model = node_at(dog,Vector3.ZERO)
	if not world.safe_static_model("gobkit-corgi",1.04,dog_model):
		world.ball(Vector3(0,.35,0),Vector3(.49,.48,.82),Color("#c88349"),dog_model)
		world.ball(Vector3(0,.55,.39),Vector3(.41,.41,.44),Color("#d99851"),dog_model)
		for x in [-.16,.16]:
			world.ball(Vector3(x,.75,.38),Vector3(.16,.31,.15),Color("#b97943"),dog_model)
			for z in [-.28,.26]:
				world.ball(Vector3(x,.15,z),Vector3(.13,.28,.14),Color("#f5e3c1"),dog_model)
	label_at(dog,Vector3(0,1.16,0),"Biscuit",30)
	dog.hide()
	grate = node_at(world,GRATE)
	var iron := Color("#4b5553")
	world.room_piece(grate,Vector3(0,.075,0),Vector3(1.17,.13,.86),iron)
	for x in [-.40,-.20,0,.20,.40]:
		world.room_piece(grate,Vector3(x,.14,0),Vector3(.083,.045,.66),Color("#828f85"))
	relay_led = world.room_piece(grate,Vector3(.34,.17,.29),Vector3(.13,.06,.09),Color("#86ffe1"))
	relay_led.hide()
	bark = AudioStreamPlayer.new()
	bark.bus = &"Sound Effects"
	world.add_child(bark)
	plain_bark = make_bark()
	drain_echo = make_bark(true)
	bark.volume_db = -13.0

	neighbor = person(world,BORROW_START,"Mae",Color("#78a5a3"))
	borrower = person(world,BORROWER,"Casey",Color("#8f7caa"))
	borrower.hide()
	friend = person(world,porch_position()+Vector3(-1.1,0,.15),"Mara",Color("#986451"))
	friend.hide()
	setup_market()
	setup_shelter()
	setup_shift()
	if DisplayServer.get_name()!="headless":
		setup_photo()

func node_at(parent: Node3D, at: Vector3) -> Node3D:
	var prop := Node3D.new()
	parent.add_child(prop)
	prop.position = at
	return prop

func label_at(parent: Node3D, at: Vector3, words: String, points: int) -> Label3D:
	var plate := Label3D.new()
	parent.add_child(plate)
	plate.position = at
	plate.text = words
	plate.font_size = points
	plate.outline_size = 5
	plate.pixel_size = .009
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return plate

func person(parent: Node3D, at: Vector3, name: String, color: Color) -> Node3D:
	var actor := node_at(parent,at)
	world.build_cozy_person(actor,color)
	label_at(actor,Vector3(0,2.13,0),name,32).name = "Nameplate"
	return actor

func make_bark(echo: bool = false) -> AudioStreamWAV:
	var result := AudioStreamWAV.new()
	result.format = AudioStreamWAV.FORMAT_16_BITS
	result.mix_rate = 16000
	var pcm := PackedByteArray()
	pcm.resize(32000 if echo else 16000)
	var noise := RandomNumberGenerator.new()
	noise.seed = 742
	for i in range(6720):
		var t := float(i)/16000.0
		var syllable := fposmod(t,.23)
		var attack := minf(1.0,syllable/.012)
		var envelope := attack*exp(-32.0*syllable) if t<.42 else 0.0
		var pitch := TAU*(435.0*syllable-480.0*syllable*syllable)
		var voice := sin(pitch)+.4*sin(pitch*2.1)+.17*noise.randf_range(-1.0,1.0)
		var sample := roundi(voice*14400.0*envelope)
		pcm.encode_s16(2*i,sample)
		if echo: pcm.encode_s16(17600+2*i,roundi(sample*.42))
	result.data = pcm
	return result

func play_bark(echo: bool = false):
	bark.stream = drain_echo if echo else plain_bark
	bark.play()

func near(at: Vector3, distance: float = 2.0) -> bool:
	return world.alien.position.distance_squared_to(at)<=distance*distance

func town_ready() -> bool:
	return world.technology.field_safe() and world.alien.visible and not world.technology.panel.visible \
		and not world.shop_life.panel.visible and not world.house_co_owner.panel.visible and not world.settings_panel.visible \
		and world.escape_pod.crash_time<0.0

func offer(words: String, callback: Callable, key: String = ""):
	prompt_offered = true
	prompt_key = words if key.is_empty() else key
	button.text = words
	action = callback
	button.show()

func begin_prompt_frame():
	prompt_offered = false

func finish_prompt_frame():
	if not prompt_offered: hide_prompt()

func hide_prompt():
	prompt_offered = false
	press_started = false
	button.hide()

func hide_outdoor_actors():
	for actor in [owner,dog,neighbor,borrower,friend,traveler]:
		actor.hide()
	for stall in stalls: stall.hide()

func tick(delta: float):
	var outdoors: bool = world.technology.outdoor_safe() and world.alien.visible and world.escape_pod.crash_time<0.0
	update_actors(delta,outdoors)
	if not town_ready(): return
	if world.town_purchases.offer_safe(self) or world.salvage_kit.offer_activity(self): return
	if world.active_business==Shops.Venue.GAS:
		tick_shift()
	elif world.inside_mode:
		if state.hunt_prizes>0 and near(world.interior_origin+Vector3(1.58,0,-1.34),1.18):
			offer("Put away souvenir" if state.hunt_display else "Display souvenir",toggle_souvenir)
	elif outdoors:
		tick_outdoors()

func tick_outdoors():
	if world.odd_jobs.offer_activity(self) or world.yard_sales.offer_activity(self) or world.town_legacy.offer_activity(self): return
	if world.town_purchases.offer_activity(self): return
	if near(OWNER,2.4) and state.dog in [Dog.OFFER,Dog.REUNITE]:
		offer("Talk to Nora" if state.dog==Dog.OFFER else "Bring Biscuit home",talk_to_owner)
	elif state.dog==Dog.SEARCH and near(dog.position):
		offer("Call Biscuit",find_dog)
	elif state.dog==Dog.FOLLOW and near(GRATE) and dog.position.distance_to(GRATE)<4.6:
		offer("Listen at the drain",hear_echo)
	elif state.dog>=Dog.ECHO and near(GRATE):
		offer("Inspect the drain",show_relay)
	elif near(BORROW_START,2.2) and state.borrow in [Borrow.OFFER,Borrow.RETURN]:
		offer("Talk to Mae",talk_to_mae)
	elif state.borrow==Borrow.BORROWER and near(BORROWER,2.2):
		offer("Ask Casey about the compass",talk_to_casey)
	elif near(hunt_board(),1.85):
		offer("Weekly photo hunt",show_hunt)
	elif world.plaza_market_story.offer_activity(self):
		return
	elif hunt_active() and near(hunt_target(),1.75):
		offer("Check photo with robot",match_photo)
	elif friend.visible and near(friend.position):
		offer("Talk to "+friend.get_node("Nameplate").text,porch_visit)
	elif world.starter_home and near(porch_position(),1.65):
		offer("Porch lantern",show_porch)
	elif near(RACK):
		offer("Browse old postcards",read_postcard)
	elif traveler.visible and near(traveler.position):
		offer("Talk to Leena",talk_to_traveler)
	elif world.disguise.at_night():
		for index in range(MARKET_AT.size()):
			if near(MARKET_AT[index]+Vector3(0,0,1.35)):
				offer(MARKET_NAMES[index],show_market.bind(index))
				return

func update_actors(delta: float, outdoors: bool):
	owner.visible = outdoors and (state.dog<=Dog.REUNITE or near(OWNER,15.0))
	wave_target.visible = owner.visible and state.dog==Dog.OFFER and near(OWNER,8.5)
	if wave_target.visible:
		owner.rotation.y = atan2(world.alien.position.x-OWNER.x,world.alien.position.z-OWNER.z)
	Motion.set_pose(owner,Motion.Pose.WAVE if wave_target.visible else Motion.Pose.IDLE)
	world.sync_cozy_arms(owner)
	Motion.animate_mesh(owner,world.clock,1.0 if wave_target.visible else 0.0)
	neighbor.visible = outdoors and state.borrow!=Borrow.BORROWER
	borrower.visible = outdoors and state.borrow==Borrow.BORROWER
	dog.visible = outdoors and state.dog in [Dog.SEARCH,Dog.FOLLOW,Dog.REUNITE]
	if dog.visible and state.dog in [Dog.FOLLOW,Dog.REUNITE] and world.lan_coop.follows_local_dog():
		follow_dog(delta)
	elif state.dog==Dog.SEARCH:
		dog.position = DOG_BANK
	relay_led.visible = state.dog>=Dog.ECHO
	for stall in stalls: stall.visible = outdoors and world.disguise.at_night()
	var visitor_index := posmod(floori(float(world.day-1)/2.0),PORCH_NAMES.size())
	friend.get_node("Nameplate").text = PORCH_NAMES[visitor_index]
	friend.visible = outdoors and world.starter_home and lantern_installed() and state.lantern_on \
		and world.disguise.at_night() and world.day%2==1 and state.porch_day!=world.day
	traveler.visible = outdoors and state.wrong_stop_day==world.day
	if is_instance_valid(world.lot.porch_light):
		world.lot.porch_light.visible = state.lantern_on
	update_shift_actors(delta)

func follow_dog(delta: float):
	var target: Vector3 = world.alien.position
	var direction := target-dog.position
	direction.y = 0.0
	if direction.length()>13.0:
		var regroup: Vector3 = world.clear_item_position(target+Vector3(-1.45,0,.75))
		if regroup.is_finite(): dog.position = regroup
		return
	if direction.length()<1.25:
		dog_model.position.y = 0.0
		dog_model.rotation.z = 0.0
		return
	dog.position = world.solid_walk(dog.position,direction.limit_length(delta*5.25))
	dog.position.y = world.ground_height(dog.position)
	dog.rotation.y = lerp_angle(dog.rotation.y,atan2(direction.x,direction.z),minf(delta*12.0,1.0))
	dog_model.position.y = absf(sin(world.clock*16.0))*.09
	dog_model.rotation.z = sin(world.clock*16.0)*.09

func note(title: String, detail: String, words: String):
	hide_prompt()
	world.technology.open_panel(title,detail,words)

func choice(words: String, callback: Callable, disabled: bool = false):
	world.technology.add_choice(words,callback,disabled)

func close():
	world.technology.close_panel()
	world.technology.goals.update_tracked_route()

func close_choice():
	choice("Close",close)

func start_route(id: int):
	if world.technology.goals.discover(id,true): world.technology.goals.track_quest(id)

func talk_to_owner():
	if state.dog==Dog.OFFER:
		note("Nora","Community Plaza","Biscuit slipped his collar. He loves the river path behind the neighborhood. Could you call him home?")
		choice("I’ll find Biscuit",func():
			if state.dog!=Dog.OFFER: return
			state.dog = Dog.SEARCH
			start_route(world.technology.goals.DOG_CASE)
			close())
	elif state.dog==Dog.REUNITE and dog.position.distance_to(OWNER)<4.6:
		state.dog = Dog.ECHO
		if not world.lan_coop.is_guest(): world.recycling_cash += 4.0
		world.resident_life.credit_neighborhood(OWNER,2)
		world.world_cutscenes.reunion(owner,show_drain_lead)
	else:
		world.show_notice("Give Biscuit a moment to catch up.")

func show_drain_lead():
	note("Biscuit is home","Nora • +$4.00","Someone heard the drain bark back last night. Try listening there after dusk.")
	choice("Check the drain after dusk",func():
		state.echo_follow = true
		world.technology.goals.track_quest(world.technology.goals.DOG_CASE)
		close())
	choice("Maybe later",close)

func find_dog():
	if state.dog!=Dog.SEARCH or not near(dog.position): return
	state.dog = Dog.FOLLOW
	play_bark()
	world.show_notice("Biscuit is following you. Check the drain on the way to Nora.")

func hear_echo():
	if state.dog!=Dog.FOLLOW or not near(GRATE) or dog.position.distance_to(GRATE)>=4.6: return
	state.dog = Dog.REUNITE
	play_bark(true)
	note("A bark from below","Biscuit stops at the grate","Biscuit gives two short barks. Half a second later, both barks come back from under the street. A tiny green light blinks in the dark.")
	close_choice()

func show_relay():
	if state.dog==Dog.DONE:
		show_transmission()
	elif state.dog==Dog.ECHO and not world.disguise.at_night():
		note("The drain","Come back after dusk","Daylight washes out the relay’s display. When it gets dark, you’ll be able to see the signal.")
		close_choice()
	elif state.dog==Dog.ECHO:
		note("The listening relay","Restore the sound pattern","The display recorded Biscuit’s call before it lost power. Match what you heard above the grate to restart it.")
		choice("One long bark",repair_relay.bind(false))
		choice("Two short barks",repair_relay.bind(true))
		choice("Replay Biscuit’s bark",play_bark)
		close_choice()

func repair_relay(correct: bool):
	if state.dog!=Dog.ECHO or not near(GRATE) or not world.disguise.at_night(): return
	if not correct:
		world.technology.description.text = "The display blinks amber. Replay Biscuit’s bark and try again."
		return
	state.dog = Dog.DONE
	show_transmission()

func show_transmission():
	note("Relay transmission","Biscuit’s mystery solved","RECOVERY SIGNAL 02. Impact confirmed beyond the north ridge. The beacon is still running. If anyone can hear this, keep a porch light on.")
	close_choice()

func setup_shift():
	var room: Node3D = world.business_rooms[Shops.Venue.GAS]
	for i in range(CUSTOMER_NAMES.size()):
		var customer := person(room,Vector3(0,0,3.4),CUSTOMER_NAMES[i],[Color("#967253"),Color("#527f94"),Color("#9a6480")][i])
		customers.append(customer)
		customer.hide()
	keys = node_at(room,KEYS)
	var ring := TorusMesh.new()
	ring.inner_radius = .063
	ring.outer_radius = .093
	world.mesh_at(ring,Vector3.ZERO,Color("#dfbc61"),keys)
	for z in [-.06,.06]:
		world.room_piece(keys,Vector3(.13,0,z),Vector3(.19,.035,.05),Color("#ebd18d"))
	keys.hide()

func shift_active() -> bool:
	return state.shift>Shift.OFFER and state.shift<Shift.PAID

func shift_customer() -> int:
	match int(state.shift):
		Shift.COFFEE: return 0
		Shift.KEYS, Shift.RETURN_KEYS: return 1
		Shift.TAB: return 2
		Shift.PAID: return 2 if world.day>state.shift_day else -1
	return -1

func update_shift_actors(delta: float):
	var inside: bool = world.active_business==Shops.Venue.GAS
	var index := shift_customer()
	if inside:
		world.shop_life.clerks[Shops.Venue.GAS].visible = not shift_active()
		if shift_active(): world.shop_life.counter_button.visible = false
	if shift_active(): world.shop_owners[Shops.Venue.GAS].hide()
	for i in range(customers.size()):
		var customer := customers[i]
		var show_customer: bool = inside and index==i
		if show_customer and not customer.visible: customer.position = Vector3(.8,0,3.45)
		customer.visible = show_customer
		if show_customer:
			world.walk_npc(customer,CUSTOMER_COUNTER,delta,2.8)
	keys.visible = inside and state.shift==Shift.RETURN_KEYS

func tick_shift():
	var room: Node3D = world.business_rooms[Shops.Venue.GAS]
	if state.shift==Shift.RETURN_KEYS and near(room.position+KEYS,1.2):
		offer("Pick up Cal’s keys",return_keys)
	elif state.shift==Shift.PAID and customers[2].visible and near(customers[2].global_position,1.7):
		offer("Talk to June",remember_tab)
	elif near(room.position+COUNTER_STAND,1.7):
		match int(state.shift):
			Shift.OFFER:
				if not world.disguise.at_night(): offer("Ask Tom about a shift",show_shift)
			Shift.COFFEE, Shift.KEYS, Shift.TAB: offer("Serve "+CUSTOMER_NAMES[shift_customer()],show_shift)

func show_shift():
	match int(state.shift):
		Shift.OFFER:
			note("One Shift at Tom’s","Three customers","I’ve got a delivery to make. Cover the counter for three customers and I’ll pay you $5.00. Keep whatever tips they leave.")
			choice("Cover the counter",func():
				if state.shift!=Shift.OFFER: return
				state.shift = Shift.COFFEE
				start_route(world.technology.goals.TOM_SHIFT)
				close())
		Shift.COFFEE:
			note("Ada","First customer","Just a plain coffee, please. No sugar today.")
			choice("Serve plain coffee",serve_coffee.bind(true))
			choice("Serve sweet coffee",serve_coffee.bind(false))
		Shift.KEYS:
			note("Cal","Second customer","I filled up before coming in, then set my keys down by the right-hand seat. Could you take a look?")
			choice("Look by the seat",func():
				state.shift = Shift.RETURN_KEYS
				close())
		Shift.TAB:
			note("June","Third customer","I forgot my wallet. Any chance I could grab a coffee and pay tomorrow?")
			choice("Put it on a tab",finish_shift.bind(true))
			choice("Ask June to come back",finish_shift.bind(false))
	close_choice()

func serve_coffee(correct: bool):
	if state.shift!=Shift.COFFEE: return
	state.coffee_tip = 75 if correct else 0
	state.shift = Shift.KEYS
	var line := "Ada: Perfect. Keep the change!" if correct else "Ada: I’ll take it this time, but I usually drink it plain."
	world.world_cutscenes.handoff(world.WorldCutscenes.Prop.COFFEE,customers[0],line,CUSTOMER_COUNTER)

func return_keys():
	if state.shift!=Shift.RETURN_KEYS: return
	state.shift = Shift.TAB
	note("Cal","Keys returned","You found them! Thanks. I can finally get the car out of Tom’s way.")
	close_choice()

func finish_shift(tab: bool):
	if state.shift!=Shift.TAB: return
	state.tab = 1 if tab else 2
	state.shift = Shift.PAID
	state.shift_day = world.day
	var pay: float = (500+int(state.coffee_tip))/100.0
	if not world.lan_coop.is_guest(): world.recycling_cash += pay
	world.resident_life.credit_neighborhood(world.shop_home[0],2)
	note("Tom","Shift complete • +$%.2f" % pay,"I’m back. Thanks for handling the counter. Here’s your pay and Ada’s tip." if state.coffee_tip>0 else "I’m back. Thanks for handling the counter. Here’s your pay.")
	close_choice()

func remember_tab():
	note("June","Tom’s Fuel","You covered my coffee. I paid Tom back. Tell him I owe you one." if state.tab==1 else "I brought my wallet this time. Thanks for keeping the coffee hot.")
	close_choice()

func talk_to_mae():
	if state.borrow==Borrow.OFFER:
		note("Mae","Borrowed Face","Casey? You look just like them in that outfit! I’m looking for the brass compass I lent them. If you see them near the loop road, would you ask?")
		choice("Find Casey",func():
			if state.borrow!=Borrow.OFFER: return
			state.borrow_face = world.appearance_preset
			state.borrow = Borrow.BORROWER
			start_route(world.technology.goals.BORROWED_FACE)
			close())
	elif state.borrow==Borrow.RETURN:
		var words := "You changed your look. Now I see how I mixed you up with Casey." if world.appearance_preset!=state.borrow_face else "There’s that look again. I’d have sworn you were Casey from across the square."
		note("Mae","Return the compass",words+" Is that my compass?")
		choice("Explain the mix-up",finish_borrow.bind(true))
		choice("Hand it back quietly",finish_borrow.bind(false))
	close_choice()

func talk_to_casey():
	if state.borrow!=Borrow.BORROWER: return
	note("Casey","The brass compass","Mae lent it to me when the trail markers were washed out. I kept planning to return it. Would you take it back for me?")
	choice("Take the compass",func():
		state.borrow = Borrow.RETURN
		close())
	close_choice()

func finish_borrow(clear_up: bool):
	if state.borrow!=Borrow.RETURN: return
	state.borrow = Borrow.DONE
	state.borrow_truth = clear_up
	if not world.lan_coop.is_guest(): world.recycling_cash += 2.0
	world.resident_life.credit_neighborhood(BORROW_START,2)
	if world.technology.outdoor_safe() and near(BORROW_START):
		var line := "Mae: I’ll tell Casey I got it back. Now I know whose hello I missed, too." if clear_up else "Mae: I’m glad it found its way home. Here’s $2 for your next bus fare."
		world.world_cutscenes.handoff(world.WorldCutscenes.Prop.COMPASS,neighbor,line)
	else:
		close()

func porch_position() -> Vector3:
	return world.lot.center+Vector3(-1.24,0,world.tent_footprint.end.y-world.lot.center.z+1.05)

func lantern_installed() -> bool:
	return bool(world.lot.fixtures&world.lot.LANTERN)

func show_porch():
	if not world.starter_home: return
	if lantern_installed():
		note("Porch lantern","On" if state.lantern_on else "Off","An evening light gives neighbors a reason to stop and say hello.")
		choice("Turn off lantern" if state.lantern_on else "Light the lantern",func():
			state.lantern_on = not state.lantern_on
			if is_instance_valid(world.lot.porch_light): world.lot.porch_light.visible = state.lantern_on
			close())
	else:
		note("Porch lantern","$6.00 or 2 scrap","Hang a lantern by your tent so neighbors can see a light after dusk.")
		choice("Install porch lantern",func():
			world.lot.add_lamp()
			show_porch(),world.cash_cents()<600 and world.collected_litter[3]<2)
	close_choice()

func porch_visit():
	if not friend.visible or not near(friend.position) or state.porch_day==world.day: return
	state.porch_day = world.day
	var index := PORCH_NAMES.find(friend.get_node("Nameplate").text)
	var first: bool = (state.porch_seen&(1<<index))==0
	state.porch_seen |= 1<<index
	if first: world.fishing_bait += 2
	note(PORCH_NAMES[index],"At your tent"+(" • +2 bait" if first else ""),PORCH_TALES[index])
	close_choice()

func setup_market():
	for i in range(MARKET_AT.size()):
		var stall: Node3D = world.weekly_market.make_stall(MARKET_AT[i],Color("#5b6f8e") if i==0 else Color("#99705d"),MARKET_NAMES[i])
		stall.reparent(world)
		stall.position = MARKET_AT[i]
		person(stall,Vector3(.0,0,-.77),"Bree" if i==0 else "Wick",Color("#7c6b91"))
		var lamp: MeshInstance3D = world.ball(Vector3(1.10,1.87,.61),Vector3(.19,.25,.19),Color("#ffd698"),stall)
		lamp.material_override.emission_enabled = true
		lamp.material_override.emission = Color("#e89b53")
		stall.hide()
		stalls.append(stall)

func market_kind(index: int) -> int:
	return 2 if index==0 else posmod(world.day-1,3)

func market_stock(index: int) -> int:
	for item: int in MARKET_REWARDS[index]:
		if not world.house_owned.has(item): return item
	return -1

func market_goods(kind: int) -> Array[int]:
	var goods: Array[int] = []
	match kind:
		0:
			for id: int in world.house_owned:
				if not world.house_installed.values().has(id): goods.append(id)
		1:
			for id: int in world.hat_owned:
				if id!=world.hat_equipped: goods.append(id)
		2:
			for fish: int in world.fish_catch:
				if Fish.weight_of(fish)>=Fish.GRAM_RANGES[3].x and not goods.has(fish): goods.append(fish)
	return goods

func market_item_name(kind: int, value: int) -> String:
	match kind:
		0: return Catalog.PRODUCTS[value][0]
		1: return world.hat_names[value]
	return "%s %s (%dg)" % [Fish.size_of(value),Fish.SPECIES[Fish.species_of(value)],Fish.weight_of(value)]

func show_market(index: int, page: int = 0):
	if not world.disguise.at_night() or not near(MARKET_AT[index]+Vector3(0,0,1.35)): return
	var night_key := "market_fish_day" if index==0 else "market_wick_day"
	if state[night_key]==world.day:
		note(MARKET_NAMES[index],"Traded tonight","Come back another evening. I’ve already made my swap for tonight.")
		close_choice()
		return
	var kind := market_kind(index)
	var stock := market_stock(index)
	var reward: String = Catalog.PRODUCTS[stock][0] if stock>=0 else "five bait and $2.00"
	var wants: String = ["a spare decoration from House Co","a hat you aren’t wearing","a Large or Trophy fish"][kind]
	var goods := market_goods(kind)
	note(MARKET_NAMES[index],"Trade for "+reward,"I’m looking for "+wants+"." if not goods.is_empty() else "I’m looking for "+wants+". Bring one back to trade.")
	var last := maxi(0,ceili(goods.size()/3.0)-1)
	var current := clampi(page,0,last)
	for value: int in goods.slice(current*3,current*3+3):
		choice("Trade "+market_item_name(kind,value),trade.bind(index,value))
	if last>0:
		var row: HBoxContainer = world.technology.add_row()
		world.technology.add_choice("Previous",show_market.bind(index,current-1),current==0,row)
		world.technology.add_choice("Next",show_market.bind(index,current+1),current==last,row)
	else:
		close_choice()

func trade(index: int, value: int):
	var key := "market_fish_day" if index==0 else "market_wick_day"
	var kind := market_kind(index)
	if not world.disguise.at_night() or not near(MARKET_AT[index]+Vector3(0,0,1.35)) \
		or state[key]==world.day or not market_goods(kind).has(value): return
	var stock := market_stock(index)
	match kind:
		0: world.house_owned.erase(value)
		1: world.hat_owned.erase(value)
		2: world.fish_catch.erase(value)
	state[key] = world.day
	if stock>=0:
		world.house_owned[stock] = true
		note(MARKET_NAMES[index],"Swap complete",str(Catalog.PRODUCTS[stock][0])+" is yours. Open House Co to install it for free.")
	else:
		world.fishing_bait += 5
		world.recycling_cash += 2.0
		note(MARKET_NAMES[index],"Swap complete","+5 bait and $2.00.")
	close_choice()

func setup_shelter():
	world.build_bus_bay(OLD_BAY,OLD_ROAD.z,2.45)
	Transit.shelter(world,{"shelter":OLD_PLATFORM,"road_z":OLD_ROAD.z,"name":"Old Overlook","color":Color("#576e87")})
	world.room_piece(world,RACK+Vector3(0,.67,0),Vector3(.78,1.30,.24),Color("#766049"))
	for i in range(3):
		for x in [-.22,0,.22]:
			world.room_piece(world,RACK+Vector3(x,.47+i*.29,.14),Vector3(.18,.19,.05),[Color("#a6c6bf"),Color("#d6b589"),Color("#9ab3cd")][i])
	label_at(world,RACK+Vector3(0,1.35,0),"POSTCARDS",27)
	Plaza.bench(world,OVERLOOK)
	world.landscape.walk(world,PackedVector3Array([OLD_PLATFORM,Vector3(-43,0,59.2),OVERLOOK]),.7,.11)
	traveler = person(world,OVERLOOK+Vector3(2.05,0,.7),"Leena",Color("#ad796f"))
	traveler.hide()

func scenic_route(points: PackedVector3Array) -> PackedVector3Array:
	if state.wrong_stop_day==world.day: return points
	var lane: PackedInt32Array = world.bus_circuit
	var marker: int = world.closest_bus_node(lane,OLD_ROAD)
	var index := points.find(world.bus_graph.get_point_position(marker))
	if index<5 or index+5>=points.size(): return points
	var from := points[index-5]
	var to := points[index+5]
	var heading := signf(to.x-from.x)
	bus_resume = PackedVector3Array([OLD_BAY+Vector3(heading*2.25,0,0)])
	bus_resume.append_array(points.slice(index+5))
	var approach := points.slice(0,index-4)
	approach.append(OLD_BAY-Vector3(heading*2.45,0,0))
	approach.append(OLD_BAY)
	return approach

func stop_at_shelter() -> bool:
	if bus_resume.is_empty(): return false
	if not shelter_waiting:
		shelter_waiting = true
		world.alien.position = world.bus_vehicle.position
		note("Old Overlook","Scenic stop","The driver stops at an old shelter. “I can drop you here. There’s a postcard rack and a bench with a view.”")
		choice("Get off at Old Overlook",leave_scenic_bus)
		choice("Stay on the bus",continue_scenic_bus)
	else:
		continue_scenic_bus()
	return true

func continue_scenic_bus():
	if not shelter_waiting: return
	world.set_bus_points(bus_resume)
	reset_bus_stop()
	close()
	world.stick_base.hide()

func leave_scenic_bus():
	if not shelter_waiting: return
	var destination: int = world.bus_destination
	var path := bus_resume.duplicate()
	path.append_array(world.bus_graph.get_point_path(world.bus_docks[destination],world.bus_exit_nodes[destination]))
	world.set_bus_points(path)
	world.bus_departure = -1
	world.bus_destination = -1
	world.bus_state = world.BusState.LEAVING
	reset_bus_stop()
	state.wrong_stop_day = world.day
	world.teleport_player(OLD_PLATFORM+Vector3(.05,0,.7))
	world.alien.show()
	world.collision_cooldown = maxf(world.collision_cooldown,2.5)
	close()
	world.show_notice("Old Overlook • Follow the path to the bench and postcard rack.")

func reset_bus_stop():
	shelter_waiting = false
	bus_resume.clear()

func read_postcard():
	note("Postcard rack","Old Overlook","A faded postcard shows this road before the houses went up. On the back, someone circled the bench and wrote: “Good place to see the town wake up.”")
	if not state.postcard:
		choice("Keep the postcard",func():
			state.postcard = true
			close())
	close_choice()

func talk_to_traveler():
	note("Leena","Old Overlook","I only catch the scenic bus. The driver gives me a few minutes here before the next run. There’s a picture of this shelter in one of the Plaza’s photo hunts.")
	close_choice()

func hunt_board() -> Vector3:
	return Plaza.BOARD+Vector3(0,0,-.7)

func week() -> int:
	return floori(float(world.day-1)/7.0)

func hunt_index() -> int:
	return posmod(week(),PHOTO_SETS.size())

func hunt_active() -> bool:
	return state.hunt_week==week() and state.hunt_step<3

func hunt_target() -> Vector3:
	return PHOTO_SETS[hunt_index()][state.hunt_step][1] if hunt_active() else Vector3.INF

func setup_photo():
	photo_view = SubViewport.new()
	photo_view.size = Vector2i(384,184)
	photo_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world.add_child(photo_view)
	photo_view.world_3d = world.get_viewport().world_3d
	photo_camera = Camera3D.new()
	photo_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	photo_camera.size = 7.2
	photo_view.add_child(photo_camera)
	photo_camera.current = true
	photo = TextureRect.new()
	photo.texture = photo_view.get_texture()
	photo.custom_minimum_size = Vector2(0,118)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	world.technology.body.add_child(photo)
	world.technology.body.move_child(photo,world.technology.actions.get_index())
	photo.hide()
	world.technology.panel_opening.connect(photo.hide)
	world.technology.panel.visibility_changed.connect(func():
		if not world.technology.panel.visible: photo.hide())

func show_hunt():
	if state.hunt_week!=week():
		note("Town Scavenger Hunt","Week %d" % (week()+1),"Take three photo clues from the Plaza. When you recognize a landmark, walk up and ask your robot to check the photo. Find all three to earn a tent souvenir.")
		choice("Take this week’s photos",start_hunt)
	elif state.hunt_step>=3:
		note("Town Scavenger Hunt","Set complete","You found all three landmarks. The next set appears when the new week starts.")
	else:
		var card: Array = PHOTO_SETS[hunt_index()][state.hunt_step]
		note("Town Scavenger Hunt","Photo %d of 3" % (state.hunt_step+1),card[2])
		if is_instance_valid(photo):
			var focus: Vector3 = card[0]
			photo_camera.position = focus+Vector3(5,4,9)
			photo_camera.look_at(focus)
			photo.show()
			photo_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	close_choice()

func start_hunt():
	if state.hunt_week==week(): return
	state.hunt_week = week()
	state.hunt_step = 0
	start_route(world.technology.goals.PHOTO_HUNT)
	show_hunt()

func match_photo():
	if not hunt_active() or not near(hunt_target(),1.75): return
	state.hunt_step += 1
	if state.hunt_step<3:
		show_hunt()
		return
	if not world.lan_coop.is_guest():
		state.hunt_prizes += 1
		state.hunt_display = true
		world.resident_life.credit_neighborhood(hunt_board(),1)
	world.lot.rebuild()
	note("Photo set complete","Souvenir earned","Your robot made a little landmark plaque from this week’s photos. It’s on display inside your tent.")
	close_choice()

func build_souvenir(room: Node3D):
	if state.hunt_prizes<=0 or not state.hunt_display: return
	var at := Vector3(1.58,.62,-1.87)
	world.room_piece(room,at-Vector3(0,.41,0),Vector3(.64,.12,.34),Color("#846956"))
	world.room_piece(room,at-Vector3(0,.22,0),Vector3(.45,.28,.14),Color("#937559"))
	world.room_piece(room,at,Vector3(.58,.37,.12),Color("#bd9353"))
	for i in range(3):
		world.room_piece(room,at+Vector3((i-1)*.15,0,.067),Vector3(.115,.22,.016),[Color("#7a9b87"),Color("#a15f52"),Color("#657e96")][i])

func toggle_souvenir():
	state.hunt_display = not state.hunt_display
	world.lot.rebuild()

func quest_known(id: int) -> bool:
	var goals = world.technology.goals
	match id:
		goals.DOG_CASE: return state.dog!=Dog.OFFER
		goals.TOM_SHIFT: return state.shift!=Shift.OFFER
		goals.BORROWED_FACE: return state.borrow!=Borrow.OFFER
	return state.hunt_week==week()

func quest_finished(id: int) -> bool:
	var goals = world.technology.goals
	match id:
		goals.DOG_CASE: return state.dog==Dog.DONE or (state.dog==Dog.ECHO and not state.echo_follow)
		goals.TOM_SHIFT: return state.shift==Shift.PAID
		goals.BORROWED_FACE: return state.borrow==Borrow.DONE
	return not hunt_active()

func quest_start(id: int) -> Vector3:
	var goals = world.technology.goals
	match id:
		goals.DOG_CASE: return OWNER
		goals.TOM_SHIFT: return world.business_doors[Shops.Venue.GAS]
		goals.BORROWED_FACE: return BORROW_START
	return hunt_board()

func quest_step(id: int) -> Dictionary:
	var goals = world.technology.goals
	var details := {"label":"Complete"} if quest_finished(id) else {}
	if not details.is_empty(): return details
	match id:
		goals.DOG_CASE:
			match int(state.dog):
				Dog.SEARCH: return {"label":"Find Biscuit","at":DOG_BANK}
				Dog.FOLLOW: return {"label":"Bring Biscuit to the drain","at":GRATE}
				Dog.REUNITE: return {"label":"Bring Biscuit home","at":OWNER}
				Dog.ECHO: return {"label":"Listen at the drain after dusk","at":GRATE}
		goals.TOM_SHIFT:
			var customer := shift_customer()
			var task: String = "Find Cal’s keys by the seat" if state.shift==Shift.RETURN_KEYS else "Serve "+CUSTOMER_NAMES[customer]
			return {"label":task,"at":quest_start(id)} if world.active_business!=Shops.Venue.GAS else {"label":task}
		goals.BORROWED_FACE:
			if state.borrow==Borrow.BORROWER: return {"label":"Ask Casey about the compass","at":BORROWER}
			return {"label":"Return the compass to Mae","at":BORROW_START}
	return {"label":"Photo %d of 3" % (state.hunt_step+1),"bring":PHOTO_SETS[hunt_index()][state.hunt_step][2]}

func snapshot() -> Dictionary:
	return state.duplicate()

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	for key in STATE_DEFAULTS:
		if typeof(data.get(key,STATE_DEFAULTS[key]))!=typeof(STATE_DEFAULTS[key]): return false
	for key in ["porch_day","market_fish_day","market_wick_day","wrong_stop_day","shift_day"]:
		if data.get(key,0) not in range(day+1): return false
	var dog_stage: int = data.get("dog",Dog.OFFER)
	var shift_stage: int = data.get("shift",Shift.OFFER)
	var borrow_stage: int = data.get("borrow",Borrow.OFFER)
	var face: int = data.get("borrow_face",-1)
	return dog_stage in Dog.values() and shift_stage in Shift.values() and borrow_stage in Borrow.values() \
		and face in range(-1,Faces.PRESETS.size()) and data.get("tab",0) in range(3) \
		and data.get("coffee_tip",0) in [0,75] and data.get("porch_seen",0) in range(4) \
		and data.get("hunt_week",-1) in range(-1,floori(float(day-1)/7.0)+1) \
		and data.get("hunt_step",0) in range(4) and data.get("hunt_prizes",0) in range(day+1)

func restore(data: Dictionary):
	state = STATE_DEFAULTS.duplicate()
	for key in state: state[key] = data.get(key,state[key])
	dog.position = DOG_BANK
	reset_bus_stop()
	hide_prompt()
