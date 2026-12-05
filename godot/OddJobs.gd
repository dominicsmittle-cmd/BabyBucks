extends RefCounted

const Calendar := preload("res://TownCalendar.gd")
const Catch := preload("res://FishingCatch.gd")
const Areas := preload("res://OuterAreas.gd")
const Hall := preload("res://HistoryHall.gd")
const FUNERAL := Areas.PARK_DESK+Vector3(-8.7,0,5.4)
const RIVAL := Areas.PARK_DESK+Vector3(4.9,0,5.4)
const GARAGE := Vector3(17.1,0,-55.7)
const COLLECTOR := Vector3(-82,0,14.05)
const TROPHY_DOCK := Catch.RIVER_DOCKS+1
const TROPHY_START := 62.5
const TROPHY_END := 93.75
const FISH_REWARD := 850
const HORN_NAMES := ["Red • Low","Blue • Middle","Yellow • High"]
const HORN_COLORS := [Color("#c26056"),Color("#608aaa"),Color("#d1aa59")]
const FUNERAL_CHOICES := ["Save the fish","Finish the speech","Ask why it’s a trout"]
const FUNERAL_REWARDS := [500,325,425]
const FUNERAL_OUTCOMES := [
	"You tip the bowl into Maple Lake. The fish bolts. Marnie pays you for the shortest funeral she’s ever attended.",
	"You reach the line about resting peacefully. The bowl slides toward the lake and Marnie grabs it. “Fine. We’ll call it a going-away party.”",
	"Marnie looks in the bowl. Her neighbor lent her the wrong fish. You’re paid to keep the mix-up between the two of you.",
]
const BOOT_STYLES := ["Rain boot","Work boot","Cowboy boot"]
const BOOT_REGIONS := ["River","Maple Lake","Eastbank"]
const SAMPLE_RATE := 16000

var world: Node3D
var funeral_fish: Node3D
var funeral_stage := 0
var funeral_result := 0
var fish_flop_elapsed := 0.0
var trophy_stage := 0
var clue_month := -1
var choir_day := 0
var choir_input: Array[int] = []
var choir_sounds: Array[AudioStreamWAV] = []
var horns: AudioStreamPlayer
var horn_cars: Array[Node3D] = []
var choir_replay := 0
var choir_playing := false
var boot_tags: Array = []

func setup(game: Node3D):
	world = game
	var table := prop(FUNERAL+Vector3(0,0,-.9))
	world.room_piece(table,Vector3(0,.38,0),Vector3(1.08,.76,.62),Color("#7b6963"))
	world.room_piece(table,Vector3(0,.80,0),Vector3(1.18,.13,.69),Color("#b293b5"))
	world.ball(Vector3(0,.99,0),Vector3(.52,.29,.52),Color("#79b4ba"),table)
	funeral_fish = Node3D.new()
	table.add_child(funeral_fish)
	funeral_fish.position = Vector3(0,1.16,.04)
	world.ball(Vector3.ZERO,Vector3(.34,.16,.13),Color("#cf804b"),funeral_fish)
	world.ball(Vector3(-.17,0,0),Vector3(.10,.16,.08),Color("#db9d66"),funeral_fish)
	Hall.add_sign(world,FUNERAL+Vector3(0,1.46,-.92),"FISH MEMORIAL",25)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13934
	world.build_cozy_person(prop(FUNERAL+Vector3(-.92,0,-1.0)),Color("#8c6690"),rng)
	var rival := prop(RIVAL+Vector3(0,0,-.66))
	world.build_cozy_person(rival,Color("#517c80"),rng)
	Hall.add_sign(rival,Vector3(0,2.22,0),"REESE • FISHING RIVAL",25)
	Hall.add_sign(world,COLLECTOR+Vector3(0,1.54,-.62),"PATCH • BOOT COLLECTOR",24)
	Hall.add_sign(world,GARAGE+Vector3(0,1.64,-.5),"HORN TEST",24)
	for i in range(HORN_NAMES.size()):
		var car := prop(GARAGE+Vector3(2.3+i*2.3,0,-.9))
		horn_cars.append(car)
		world.room_piece(car,Vector3(0,.39,0),Vector3(1.31,.49,1.96),HORN_COLORS[i])
		world.room_piece(car,Vector3(0,.73,-.16),Vector3(1.16,.32,1.02),Color("#8099a2"))
		for side in [-.54,.54]:
			for z in [-.60,.60]:
				world.ball(Vector3(side,.22,z),Vector3(.38,.43,.43),Color("#3c3835"),car)
		choir_sounds.append(make_horn([247.0,330.0,440.0][i]))
	horns = AudioStreamPlayer.new()
	horns.bus = &"Sound Effects"
	horns.volume_db = -13.0
	world.add_child(horns)
	update_funeral()

func prop(at: Vector3) -> Node3D:
	var node := Node3D.new()
	world.add_child(node)
	node.position = at
	return node

func nearby(at: Vector3) -> bool:
	return world.technology.outdoor_safe() and world.town_activities.near(at,1.75)

func offer_activity(activities) -> bool:
	if activities.near(FUNERAL,1.75):
		activities.offer("The wrong fish funeral" if funeral_result==0 else "Visit the fish memorial",show_funeral)
	elif activities.near(RIVAL,1.75):
		activities.offer("Talk to the fishing rival",show_rival)
	elif activities.near(GARAGE,1.75):
		activities.offer("Car alarm choir",show_choir)
	elif activities.near(COLLECTOR,1.75):
		activities.offer("Trade fishing boots",show_boots)
	else:
		return false
	return true

func update_funeral():
	funeral_fish.visible = funeral_result==0
	funeral_fish.rotation.z = .33 if funeral_stage==2 else .0

func animate(delta: float):
	if funeral_stage==2 and funeral_result==0 and world.technology.panel.visible and nearby(FUNERAL):
		fish_flop_elapsed += delta
		funeral_fish.rotation.z = sin(fish_flop_elapsed*17.0)*.43

func show_funeral():
	if not nearby(FUNERAL): return
	var ui = world.technology
	if funeral_result>0:
		ui.open_panel("The wrong fish funeral","Fish memorial",FUNERAL_OUTCOMES[funeral_result-1])
	elif funeral_stage==0:
		ui.open_panel("The wrong fish funeral","Maple Lake","Marnie offers to pay you to say a few words for her goldfish, Captain Bubbles.")
		ui.add_choice("Take the job",advance_funeral.bind(1))
	elif funeral_stage==1:
		ui.open_panel("Captain Bubbles","The eulogy","“Dear friends, Captain Bubbles never let a little water stand in the way of his dreams.”")
		ui.add_choice("Keep reading",advance_funeral.bind(2))
	else:
		ui.open_panel("The bowl moved","The eulogy","The fish flops hard enough to tilt the bowl. Also, that’s definitely a trout.")
		for i in range(FUNERAL_CHOICES.size()): ui.add_choice(FUNERAL_CHOICES[i],finish_funeral.bind(i))
	ui.add_choice("Close",ui.close_panel)

func advance_funeral(next: int):
	if not nearby(FUNERAL) or funeral_result!=0 or next!=funeral_stage+1 or next>2: return
	funeral_stage = next
	update_funeral()
	show_funeral()

func finish_funeral(choice: int):
	if not nearby(FUNERAL) or funeral_stage!=2 or funeral_result!=0 or choice not in range(FUNERAL_REWARDS.size()): return
	funeral_result = choice+1
	pay(FUNERAL_REWARDS[choice])
	update_funeral()
	var ui = world.technology
	ui.open_panel("The wrong fish funeral","Paid $%.2f" % (FUNERAL_REWARDS[choice]/100.0),FUNERAL_OUTCOMES[choice])
	ui.add_choice("Close",ui.close_panel)

func show_rival():
	if not nearby(RIVAL): return
	var ui = world.technology
	var words: String = [
		"Reese lost a record pike with colored line in its mouth. Sign up for Maple Lake derbies and fish either pier to help find pieces of it.",
		"The first piece has green thread. Reese remembers tying that line at Maple Lake. Try again at the next derby.",
		"The second piece has blue paint from the east pier. Try there during a later derby, between 4 and 9 PM.",
		"You landed Reese’s lost pike. Tell Reese what you caught to collect the reward.",
		"Reese is already telling people the pike was twice that size.",
	][maxi(0,trophy_stage-1)]
	if trophy_stage==0: words = "“I lost the biggest pike in Maple Lake.” Reese points at a snapped line and offers $8.50 to anyone who catches it."
	ui.open_panel("The trophy fish that got away","Maple Lake",words)
	if trophy_stage==0: ui.add_choice("Follow the fishing line",start_trophy)
	if trophy_stage==4: ui.add_choice("Report your catch  •  $8.50",finish_trophy)
	ui.add_choice("Close",ui.close_panel)

func start_trophy():
	if not nearby(RIVAL) or trophy_stage!=0: return
	trophy_stage = 1
	show_rival()

func finish_trophy():
	if not nearby(RIVAL) or trophy_stage!=4: return
	trophy_stage = 5
	pay(FISH_REWARD)
	show_rival()

func competing_at_lake(dock: int) -> bool:
	return dock>=Catch.RIVER_DOCKS and dock<Catch.BOG_FIRST_DOCK and Calendar.derby_open(world.day) \
		and world.town_legacy.state.derby_month==Calendar.month(world.day)

func trophy_hook(dock: int) -> bool:
	return trophy_stage==3 and Calendar.month(world.day)>clue_month and competing_at_lake(dock) \
		and dock==TROPHY_DOCK and world.day_time>=TROPHY_START and world.day_time<TROPHY_END

func fish_line(dock: int) -> String:
	if trophy_stage not in [1,2] or not competing_at_lake(dock) or Calendar.month(world.day)<=clue_month: return ""
	clue_month = Calendar.month(world.day)
	trophy_stage += 1
	return "Line clue • Check next derby" if trophy_stage==2 else "Line clue • East pier, 4–9 PM next derby"

func timed_pike() -> String:
	trophy_stage = 4
	var fish := Catch.SPECIES.find("Pike")*Catch.SPECIES_STRIDE+3800
	world.fish_catch.append(fish)
	world.town_legacy.record_fish(fish,TROPHY_DOCK)
	return "Reese’s trophy pike • Talk to Reese"

func make_horn(pitch: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	var data := PackedByteArray()
	data.resize(2*4800)
	for i in range(4800):
		var time := float(i)/SAMPLE_RATE
		var envelope := minf(time/.025,1.0)*(1.0-smoothstep(.20,.30,time))
		var sound := sin(TAU*pitch*time)+.24*sin(TAU*2.0*pitch*time)
		data.encode_s16(i*2,roundi(sound*envelope*11200.0))
	stream.data = data
	return stream

func choir_pattern(day: int) -> Array[int]:
	var first := (day-1)%3
	var second := (first+1+(day%2))%3
	var third := 3-first-second
	return [first,second,first,third]

func show_choir():
	if not nearby(GARAGE): return
	var ui = world.technology
	if choir_day==world.day:
		ui.open_panel("Car alarm choir","Paid for today","The owner found their car. The mechanic says a new key fob is coming in tomorrow.")
	else:
		var progress := "%d / 4 notes" % choir_input.size()
		ui.open_panel("Car alarm choir",progress,"The mechanic will pay $3.75 if you can honk these three cars in the same order as the ringtone.")
		ui.add_choice("Play ringtone",play_choir,choir_playing)
		var row: HBoxContainer = ui.add_row()
		for i in range(HORN_NAMES.size()):
			ui.add_choice(HORN_NAMES[i],honk.bind(i),choir_playing,row)
	ui.add_choice("Close",leave_choir)

func leave_choir():
	stop_horns()
	world.technology.close_panel()

func stop_horns():
	choir_replay += 1
	choir_playing = false
	choir_input.clear()
	horns.stop()
	for car in horn_cars: car.position.y = 0.0

func sound_horn(index: int):
	horns.stream = choir_sounds[index]
	horns.play()

func play_choir():
	if not nearby(GARAGE) or choir_day==world.day or choir_playing: return
	choir_replay += 1
	var replay := choir_replay
	choir_playing = true
	choir_input.clear()
	show_choir()
	var ui = world.technology
	for index in choir_pattern(world.day):
		if replay!=choir_replay or not ui.panel.visible or not nearby(GARAGE): break
		sound_horn(index)
		ui.description.text = HORN_NAMES[index]
		horn_cars[index].position.y = .17
		await world.get_tree().create_timer(.46).timeout
		if replay!=choir_replay: return
		horn_cars[index].position.y = 0.0
	if replay!=choir_replay: return
	choir_playing = false
	if ui.panel.visible and nearby(GARAGE): show_choir()

func honk(index: int):
	if not nearby(GARAGE) or choir_day==world.day or choir_playing: return
	sound_horn(index)
	var sequence := choir_pattern(world.day)
	var ui = world.technology
	if index!=sequence[choir_input.size()]:
		choir_input.clear()
		show_choir()
		ui.description.text = "That note didn’t match. Play the ringtone and try again."
		return
	choir_input.append(index)
	if choir_input.size()==sequence.size():
		choir_day = world.day
		choir_input.clear()
		pay(375)
	show_choir()

func dock_region(dock: int) -> int:
	if dock<Catch.RIVER_DOCKS: return 0
	return 1 if dock<Catch.BOG_FIRST_DOCK else 2

func add_boot(dock: int) -> String:
	var region := dock_region(dock)
	var style := randi_range(0,BOOT_STYLES.size()-1)
	var side := randi_range(0,1)
	var tag := (style*2+side)*BOOT_REGIONS.size()+region
	boot_tags.append(tag)
	return "%s • Flea market or recycling" % boot_name(tag)

func boot_name(tag: int) -> String:
	var type := tag/BOOT_REGIONS.size()
	return "%s %s" % ["Left" if type%2==0 else "Right",str(BOOT_STYLES[type/2]).to_lower()]

func find_pair() -> Vector2i:
	var pair := Vector2i(-1,-1)
	for first in range(boot_tags.size()):
		var a: int = boot_tags[first]/BOOT_REGIONS.size()
		for second in range(first+1,boot_tags.size()):
			var b: int = boot_tags[second]/BOOT_REGIONS.size()
			if a/2!=b/2 or a==b: continue
			if pair.x<0: pair = Vector2i(first,second)
			if boot_tags[first]%BOOT_REGIONS.size()!=boot_tags[second]%BOOT_REGIONS.size(): return Vector2i(first,second)
	return pair

func pair_price(pair: Vector2i) -> int:
	return 225 if boot_tags[pair.x]%BOOT_REGIONS.size()!=boot_tags[pair.y]%BOOT_REGIONS.size() else 150

func show_boots():
	if not nearby(COLLECTOR): return
	var ui = world.technology
	ui.open_panel("Boot futures","%d wet boots" % world.wet_boots,"Patch buys singles for 50¢, $1.50 for a pair, or $2.25 if the two boots came from different districts.")
	var pair := find_pair()
	if pair.x>=0:
		ui.add_choice("Sell best pair  •  $%.2f" % (pair_price(pair)/100.0),sell_pair)
	if world.wet_boots>0: ui.add_choice("Choose a single boot",show_boot_singles)
	ui.add_choice("Close",ui.close_panel)

func show_boot_singles(page: int = 0):
	if not nearby(COLLECTOR): return
	var count: int = world.wet_boots
	page = clampi(page,0,maxi(0,(count-1)/2))
	var ui = world.technology
	ui.open_panel("Single boots","50¢ each","Keep any boots you want to match later.")
	for i in range(page*2,mini(count,page*2+2)):
		var label := "Unmarked boot"
		if i<boot_tags.size():
			var tag: int = boot_tags[i]
			label = boot_name(tag)+"  •  "+BOOT_REGIONS[tag%BOOT_REGIONS.size()]
		ui.add_choice(label,sell_single.bind(i,page))
	var row: HBoxContainer = ui.add_row()
	if page>0: ui.add_choice("Previous",show_boot_singles.bind(page-1),false,row)
	if page*2+2<count: ui.add_choice("Next",show_boot_singles.bind(page+1),false,row)
	ui.add_choice("Back",show_boots,false,row)

func sell_pair():
	if not nearby(COLLECTOR): return
	var pair := find_pair()
	if pair.x<0 or world.wet_boots<2: return
	var price := pair_price(pair)
	boot_tags.remove_at(pair.y)
	boot_tags.remove_at(pair.x)
	world.wet_boots -= 2
	pay(price)
	show_boots()

func sell_single(index: int, page: int):
	if not nearby(COLLECTOR) or index not in range(world.wet_boots): return
	if index<boot_tags.size(): boot_tags.remove_at(index)
	world.wet_boots -= 1
	pay(50)
	if world.wet_boots>0: show_boot_singles(page)
	else: show_boots()

func pay(cents: int):
	world.recycling_cash = (world.cash_cents()+cents)/100.0
	world.refresh_recycling_hud()

func snapshot() -> Dictionary:
	return {"funeral_stage":funeral_stage,"funeral_result":funeral_result,"trophy":trophy_stage,
		"clue_month":clue_month,"choir_day":choir_day,"boots":boot_tags.duplicate()}

func valid_snapshot(data: Variant, day: int, boots: int) -> bool:
	if not data is Dictionary: return false
	for key in ["funeral_stage","funeral_result","trophy","choir_day"]:
		if not data.get(key,0) is int: return false
	var clue: Variant = data.get("clue_month",-1)
	var tags: Variant = data.get("boots",[])
	if not clue is int or clue not in range(-1,Calendar.month(day)+1) or not tags is Array or tags.size()>boots: return false
	for tag in tags:
		if not tag is int or tag not in range(BOOT_STYLES.size()*2*BOOT_REGIONS.size()): return false
	var trophy: int = data.get("trophy",0)
	var funeral: int = data.get("funeral_stage",0)
	var result: int = data.get("funeral_result",0)
	return trophy in range(6) and (trophy>=2)==(clue>=0) and funeral in range(3) \
		and result in range(FUNERAL_REWARDS.size()+1) and (result==0 or funeral==2) and data.get("choir_day",0) in range(day+1)

func restore(data: Dictionary):
	funeral_stage = data.get("funeral_stage",0)
	funeral_result = data.get("funeral_result",0)
	trophy_stage = data.get("trophy",0)
	clue_month = data.get("clue_month",-1)
	choir_day = data.get("choir_day",0)
	boot_tags = data.get("boots",[]).duplicate()
	stop_horns()
	update_funeral()
