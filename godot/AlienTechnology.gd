extends RefCounted

const MenuCard := preload("res://MenuCard.gd")
const Cliffs := preload("res://NorthsideCliffs.gd")
const Areas := preload("res://OuterAreas.gd")
const South := preload("res://Southside.gd")
const Catch := preload("res://FishingCatch.gd")
const WestFieldwork := preload("res://WestFieldwork.gd")

enum Project { MATTER, WEATHER, NEURAL, QUANTUM, GRAVITY, SIGNAL }

const COMPONENTS := ["Matter Core", "Weather Crystal", "Neural Chip", "Quantum Module", "Gravity Core", "Signal Receiver"]
const DEVICES := ["Matter Converter", "Weather Manipulator", "Mind Reader", "Duplicator", "Gravity Glove", "Alien Scanner"]
const FINISH := [3, 4, 3, 3, 4, 3]
const INK := Color("#263a3a")
const METAL := Color("#52605b")
const COPPER := Color("#b08056")
const LIGHT := Color("#8ce8cb")
const INEZ := Vector3(105, 0, -93.1)
const REED := Vector3(123, 0, -92.3)
const BOG_CORE := Vector3(174.82, 0, -152.9)
const CLIFF_MARKS := Cliffs.LIGHTNING_MARKS
const STORM_INTERVAL := 4
const MARNIE := Vector3(-139, 0, -102)
const BROOCH := Vector3(-242, 0, -186)
const DROP := South.DELIVERY_CRATE+Vector3(0,.50,0)
const LARRY := Vector3(7, 0, 19.1)
const LARRY_START := 80.0
const LOCKBOX := Vector3(10.99, 0, 16.16)
const OPEN_LID := Vector3(1.25,.11,-.36)
const HATCH_NAMES := ["Maple Lake", "Pinewatch", "Eastbank"]
const FOREST_FINAL := Areas.SPLIT_ROCK
const TUNERS := [Vector3(68, 0, 85), Vector3(68, 0, -37), Areas.EASTBANK_TUNER]
const STASHES := [Vector3(34, 0, 149), Areas.FOREST_STASH, Vector3(219, 0, -101)]
const INQUIRY := Vector3(-5.5, 0, -10.7)
const RADIO_START := 97.0
const RADIO_END := 133.0
const POLICE_THRESHOLD := 27
const AGENT_THRESHOLD := 59
const FIELD_TIME := 14.0
const CALLS := ["Short. Long. Short.", "A low note rises to a high note, then falls back.", "A held note that sounds just like home."]
const TONES := [[Vector2(.13,430),Vector2(.36,430),Vector2(.13,430)],
	[Vector2(.20,335),Vector2(.20,620),Vector2(.20,335)], [Vector2(.75,485)]]
const HINTS := [
	["Inez in Eastbank took a piece of the hull. Knock at the first cottage along the approach.",
		"Inez wants a tire from the bog. After a night has passed, ask Reed at the next cottage about the bell.",
		"Reed’s bell is on the long boardwalk. The humming starts where the plank road turns over the largest pool."],
	["Ask Kit at the Northside Cliffs lookout. Lightning shows a trail the picnic crowd never sees.",
		"Follow the Eastbank trail from the lookout in a storm. Look near the bend for metal that flashes blue.",
		"The first mark points uphill, away from the public path. Follow the blue flashes to the next scorch mark.",
		"The second mark leads east along the shelf, just below the drop. Find the fractured rock while the storm lasts."],
	["An estate resident visits Pippin’s shoe store at Westwood Market during the day. She lost something inside the hedge.",
		"Marnie lost her dragonfly brooch in the northwest garden near the tall hedge. Watch for estate security.",
		"Take the brooch back to Marnie at Westwood Market outside the shoe store the next morning."],
	["Ask Larry about Washer Twelve outside Neon Laundry in the late afternoon or evening.",
		"Meet the delivery truck at the loading bay behind the Southside swap stalls.",
		"Use the ticket at the marked service hatch on the east side of Neon Laundry. The ticket says Cold / Gentle / Repeat."],
	["Ranger Rowan saw a rock fall uphill. Start at the Pinewatch Ranger Station.",
		"Rowan marked a fork toward the long forest loop. Check the trail post nearest the station.",
		"The marked post points toward the far glade on the big loop. Look for the two stones by the bend.",
		"Fractured stone points northeast, past the bear’s clearing. Find the black split rock before the loop curves north."],
	["The ship’s radio wakes up late. Start near Keeper June’s desk at Maple Lake, where the speaker crackles.",
		"The first signal bends north. Listen on the far riverbank just east of the community center bridge.",
		"The echo keeps going east. Try the low antenna on the dry approach between the tackle shop and the forest crossing."],
]
const FIELD_HINTS := [
	"Feed it four pieces of ordinary litter.",
	"Switch between showers and clear sky. A rainy pulse can turn into a thunderstorm.",
	"Read the nearest citizen’s actual mood and opinion.",
	"Copy one piece of bait or a collectible already in your bag. One copy a day.",
	"Walk up to a metal hatch and use the glove at Maple Lake’s south meadow, beside the Pinewatch loop, or on the dry Eastbank approach.",
	"Get a direction and signal strength for the nearest active anomaly.",
]

var world: Node3D
var west := WestFieldwork.new()
var tracked_quest := ""
var pickup_truck_day := 0
var device_rng := RandomNumberGenerator.new()
var marnie: Node3D
var contact: Node3D
var contact_kind := 0
var contact_arrived := false
var contact_shown_day := 0
var contact_next := false
var workbench_lights: Array[MeshInstance3D] = []
var points: Dictionary = {}
var lifted_parts: Array[Node3D] = []
var panel: MenuCard
var body: VBoxContainer
var actions: GridContainer
var radio_audio: AudioStreamPlayer
var title: Label
var description: Label
var field_button: Button
var use_button: Button
var near_action := ""
var stage := [0, 0, 0, 0, 0, 0]
var dates := [0, 0, 0, 0, 0, 0]
var unlocked := 0
var lifted := 0
var emptied := 0
var found := false
var suspicion := 0
var witness := ""
var inquiry_day := 0
var agents_day := 0
var copy_day := 0
var forced_storm_day := 0
var cooldown := 0.0
var observed_day := 0

func setup(game: Node3D, root: Control):
	world = game
	device_rng.randomize()
	add_site("inez", INEZ, "Knock for Inez")
	add_site("reed", REED, "Knock for Reed")
	add_site("matter", BOG_CORE, "Look under the wet planks", "coil")
	for i in range(CLIFF_MARKS.size()):
		var id := "storm_%d" % i
		add_site(id, Cliffs.on_ground(CLIFF_MARKS[i]), "Inspect lightning trace" if i<2 else "Check the fractured shelf", "trace" if i<2 else "rock")
		set_site_marker(id,"Lightning trace" if i<2 else "Fractured shelf",.95)
	marnie = make_person(MARNIE, "Marnie", Color("#856669"))
	world.social.register("marnie", marnie, "Marnie", MARNIE)
	add_site("marnie", MARNIE, "Ask Marnie about Westwood")
	add_site("brooch", BROOCH, "Search by the hedge", "brooch")
	add_site("larry", LARRY, "Start Washer Twelve with Larry")
	set_site_marker("larry","Washer Twelve lead",2.35)
	add_site("ticket", DROP, "Collect laundry ticket", "ticket")
	set_site_marker("ticket","Laundry delivery",1.22)
	var service_hatch := add_site("washer", LOCKBOX, "Use ticket on service hatch", "case")
	service_hatch.rotation.y = PI*.5
	set_site_marker("washer","Washer Twelve",1.12)
	add_site("kit", Cliffs.on_ground(Cliffs.HOST), "Ask Kit about the lightning")
	add_site("ranger", Areas.FOREST_DESK, "Ask Rowan about the fallen rock")
	add_site("tree_mark", Areas.FOREST_SIGN_SPOTS[0], "Read the marked trail post")
	add_site("stone_mark", Areas.PAIRED_STONES, "Inspect the paired stones", "trace")
	add_site("gravity", FOREST_FINAL, "Check the split rock", "rock")
	for i in range(TUNERS.size()):
		add_site("radio_%d" % i, TUNERS[i], "Tune in the signal", "radio")
	for i in range(STASHES.size()):
		var hatch := add_site("stash_%d" % i, STASHES[i], "", "hatch")
		set_site_marker("stash_%d" % i,HATCH_NAMES[i]+" hatch",1.0)
		lifted_parts.append(hatch.get_node("Lid"))
	add_site("investigator", INQUIRY, "Speak to the investigator")
	west.setup(world)
	world.weekly_market.setup(world)
	world.plaza_merchant.setup(world)
	world.pda.setup(world)
	world.town_economy.setup(world)

	use_button = Button.new()
	root.add_child(use_button)
	use_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	use_button.offset_left = -148
	use_button.offset_right = 148
	use_button.offset_top = -78
	use_button.offset_bottom = -24
	use_button.pressed.connect(activate)
	use_button.hide()
	field_button = Button.new()
	root.add_child(field_button)
	field_button.text = "PDA"
	field_button.tooltip_text = "Personal Digital Assistant"
	field_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	field_button.offset_left = -71
	field_button.offset_right = 71
	field_button.offset_top = 16
	field_button.offset_bottom = 63
	field_button.pressed.connect(show_pda)
	field_button.hide()

	panel = MenuCard.new()
	root.add_child(panel)
	body = panel.build_card("Field notes", Vector2(500, 0))
	panel.closed.connect(close_panel)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 23)
	body.add_child(title)
	description = Label.new()
	description.custom_minimum_size = Vector2(460, 0)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(description)
	actions = GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation", 9)
	actions.add_theme_constant_override("v_separation", 7)
	body.add_child(actions)
	panel.hide()
	radio_audio = AudioStreamPlayer.new()
	radio_audio.volume_db = -15.0
	root.add_child(radio_audio)
	refresh_sites()

func add_site(id: String, at: Vector3, prompt: String, shape: String = "") -> Node3D:
	var holder := Node3D.new()
	holder.name = id.capitalize().replace(" ", "")
	world.add_child(holder)
	holder.position = at
	points[id] = {"node":holder, "prompt":prompt}
	match shape:
		"coil":
			world.room_piece(holder, Vector3(0,.08,0), Vector3(.65,.14,.26), METAL)
			glow(holder, Vector3(0,.17,0), Vector3(.37,.09,.11), LIGHT)
		"trace":
			for i in range(3):
				glow(holder, Vector3(i*.30-.24,.045,i*.13), Vector3(.21,.026,.07), Color("#82b9ba"))
		"rock":
			for side in [-1,1]:
				var rock: MeshInstance3D = world.ball(Vector3(side*.44,.43,.04), Vector3(.93,.89,1.1), INK, holder)
				rock.rotation.z = side*.22
			glow(holder, Vector3(0,.27,.09), Vector3(.15,.28,.18), LIGHT)
		"brooch":
			world.ball(Vector3(0,.10,0), Vector3(.16,.15,.43), COPPER, holder)
			for side in [-1,1]:
				world.ball(Vector3(side*.13,.11,.045), Vector3(.27,.10,.13), Color("#bca374"), holder)
		"ticket":
			var paper: MeshInstance3D = world.room_piece(holder, Vector3(0,.065,0), Vector3(.38,.05,.43), Color("#f9d892"))
			paper.rotation.y = .43
		"case":
			world.room_piece(holder, Vector3(0,.34,0), Vector3(.88,.69,.24), METAL)
			world.room_piece(holder, Vector3(0,.36,.13), Vector3(.66,.45,.05), INK)
			glow(holder, Vector3(.19,.36,.17), Vector3(.16,.08,.08), LIGHT)
		"radio":
			world.room_piece(holder, Vector3(0,.26,0), Vector3(.62,.53,.43), METAL)
			world.room_piece(holder, Vector3(-.15,.59,0), Vector3(.032,.55,.032), COPPER)
			glow(holder, Vector3(.12,.31,.22), Vector3(.18,.065,.032), LIGHT)
		"hatch":
			world.room_piece(holder, Vector3(0,.02,0), Vector3(1.39,.13,1.13), INK)
			var lid := Node3D.new()
			lid.name = "Lid"
			holder.add_child(lid)
			world.room_piece(lid, Vector3(0,.10,0), Vector3(1.28,.10,1.04), METAL)
			for side in [-1,1]:
				world.room_piece(lid, Vector3(side*.48,.164,0), Vector3(.08,.05,.87), COPPER)
			world.room_piece(lid, Vector3(0,.18,.26), Vector3(.34,.08,.08), COPPER)
		"quarry_desk", "ruins_desk":
			world.room_piece(holder, Vector3(0,.37,0), Vector3(1.42,.74,.69), Color("#787563"))
			world.room_piece(holder, Vector3(0,.78,0), Vector3(1.61,.14,.84), Color("#b38c61"))
			world.room_piece(holder, Vector3(.23,.88,.02), Vector3(.48,.07,.32), Color("#e1d8b1"))
			set_site_marker(id,"Survey desk" if shape=="quarry_desk" else "Caretaker’s desk",2.12)
		"sample":
			world.room_piece(holder, Vector3(0,.17,0), Vector3(.75,.27,.63), METAL)
			for i in range(3):
				glow(holder, Vector3((i-1)*.17,.36,.025*i), Vector3(.14,.16+.06*i,.17), Color("#e7b267"))
			set_site_marker(id,WestFieldwork.SAMPLE_NAMES[int(id.right(1))],1.07)
		"relic":
			world.room_piece(holder, Vector3(0,.25,0), Vector3(.68,.51,.56), Color("#7b8a77"))
			world.room_piece(holder, Vector3(0,.53,0), Vector3(.61,.13,.44), COPPER)
			set_site_marker(id,WestFieldwork.RELIC_NAMES[int(id.right(1))],1.15)
		"cistern":
			world.room_piece(holder, Vector3(0,.08,0), Vector3(1.9,.25,1.46), INK)
			var lid := Node3D.new()
			lid.name = "Lid"
			holder.add_child(lid)
			world.room_piece(lid,Vector3(0,.24,0),Vector3(1.83,.14,1.39),METAL)
			for i in range(3):
				world.room_piece(lid,Vector3((i-1)*.45,.35,-.07),Vector3(.23,.12,.32),COPPER)
			set_site_marker(id,"Waterworks cistern",1.23)
	return holder

func set_site_marker(id: String, words: String, height: float):
	var label := Label3D.new()
	points[id].node.add_child(label)
	points[id].marker = label
	label.position.y = height
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = .008
	label.font_size = 34
	label.modulate = Color("#ffe6b1")
	label.outline_size = 7
	label.text = words

func glow(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh: MeshInstance3D = world.room_piece(parent, at, size, tint)
	var material := mesh.material_override as StandardMaterial3D
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = .75
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func make_person(at: Vector3, words: String, color: Color) -> Node3D:
	var person := Node3D.new()
	world.add_child(person)
	person.position = at
	world.build_cozy_person(person, color, device_rng)
	var name_tag := Label3D.new()
	name_tag.text = words
	name_tag.position.y = 2.08
	name_tag.font_size = 34
	name_tag.pixel_size = .009
	name_tag.outline_size = 8
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	person.add_child(name_tag)
	return person

func attach_workbench(parent: Node3D, at: Vector3):
	for i in range(COMPONENTS.size()):
		var x := (i-2.5)*.25
		world.room_piece(parent,at+Vector3(x,0,0),Vector3(.20,.06,.20),METAL)
		workbench_lights.append(glow(parent,at+Vector3(x,.048,0),Vector3(.15,.055,.15),LIGHT))
	refresh_sites()

func field_safe() -> bool:
	return (
		not world.wall_map_open and not world.home_computer_open and not world.sleeping_transition and not world.forced_player_motion()
		and not world.jailed and not world.police_escort and not world.emergency_active
		and not world.water.wet() and not world.water.in_recovery() and world.cliff_fall_elapsed<0.0
		and world.social.stun_left<=0.0 and world.social.stage==world.TownSocial.Stage.NONE
		and not world.bus_picker.visible and world.bus_state not in [world.BusState.BOARDING,world.BusState.RIDING]
		and not world.load_menu.visible and not world.options_menu.visible
		and not world.appearance_menu.visible and not world.northside.showing_view
		and not is_instance_valid(world.active_officer)
	)

func outdoor_safe() -> bool:
	return field_safe() and not world.escape_pod.inside and not world.at_home_mode and not world.inside_mode and world.active_business<0

func storm() -> bool:
	return world.rain_today and (world.day%STORM_INTERVAL==0 or forced_storm_day==world.day)

func storm_forecast() -> String:
	if storm(): return "Thunder is active at Northside Cliffs today."
	var next_day: int = world.day+STORM_INTERVAL-posmod(world.day,STORM_INTERVAL)
	return "Next forecast storm at Northside Cliffs is Day %d." % next_day

func radio_hours() -> bool:
	return world.day_time>=RADIO_START and world.day_time<RADIO_END

func delivery_scheduled() -> bool:
	return found and stage[Project.QUANTUM]==1 and world.day>dates[Project.QUANTUM]

func ticket_ready() -> bool:
	return delivery_scheduled() and (world.day>dates[Project.QUANTUM]+1 or world.day_time>=world.southside.delivery_arrival())

func quiet_laundry() -> bool:
	if not found: return false
	return (stage[Project.QUANTUM]==0 and world.day_time>=LARRY_START) or stage[Project.QUANTUM]==2

func field_ready(id: String) -> bool:
	if id=="market_board": return true
	if id=="market_booth": return true
	if id=="plaza_merchant": return world.plaza_merchant.is_open()
	if world.town_economy.owns(id): return world.town_economy.ready(id)
	if west.owns(id): return west.ready(id)
	if not found: return false
	match id:
		"inez": return stage[Project.MATTER]==0 and world.day_time<world.CIVILIAN_EVENING
		"reed": return stage[Project.MATTER]==1 and world.day>dates[Project.MATTER] and world.day_time<world.CIVILIAN_EVENING
		"matter": return stage[Project.MATTER]==2
		"kit": return stage[Project.WEATHER]==0 and world.northside.host.visible
		"marnie": return marnie.visible and (stage[Project.NEURAL]==0 or (stage[Project.NEURAL]==2 and world.day>dates[Project.NEURAL]))
		"brooch": return stage[Project.NEURAL]==1
		"larry": return stage[Project.QUANTUM]==0 and world.day_time>=LARRY_START and world.shop_owners[1].visible
		"ticket": return ticket_ready()
		"washer": return stage[Project.QUANTUM]==2
		"ranger": return stage[Project.GRAVITY]==0 and world.forest.rescue_phase==0
		"tree_mark": return stage[Project.GRAVITY]==1
		"stone_mark": return stage[Project.GRAVITY]==2
		"gravity": return stage[Project.GRAVITY]==3
		"investigator": return contact_arrived and is_instance_valid(contact)
	if id.begins_with("storm_"): return storm() and stage[Project.WEATHER]==int(id.right(1))+1
	if id.begins_with("radio_"): return radio_hours() and stage[Project.SIGNAL]==int(id.right(1))
	if id.begins_with("stash_"):
		var flag := 1<<int(id.right(1))
		return emptied&flag==0
	return false

func refresh_sites():
	world.southside.update_delivery(delivery_scheduled() or pickup_truck_day==world.day)
	points.larry.node.position = world.shop_owners[1].position
	west.refresh()
	world.town_economy.refresh()
	marnie.visible = found and world.day_time>=7.0 and world.day_time<72.0
	for id in points:
		var site: Node3D = points[id].node
		var mark: Label3D = points[id].get("marker")
		if mark!=null: mark.visible = site.position.distance_squared_to(world.alien.position)<24.0*24.0
		if id.begins_with("stash_"):
			var i := int(id.right(1))
			site.visible = found
			var open := lifted&(1<<i)!=0
			points[id].prompt = "Search "+HATCH_NAMES[i]+" hatch" if open else (
				"Lift "+HATCH_NAMES[i]+" hatch" if unlocked&(1<<Project.GRAVITY)!=0 else "Inspect sealed hatch")
			mark.visible = mark.visible and emptied&(1<<i)==0
		elif id.begins_with("ruins_") or id.begins_with("history_"):
			site.visible = true
			if id not in ["ruins_desk","history_desk"]: mark.visible = mark.visible and west.ready(id)
		elif id=="quarry_desk":
			site.visible = true
		else:
			site.visible = field_ready(id)
	for i in range(workbench_lights.size()):
		workbench_lights[i].visible = unlocked&(1<<i)!=0

func tick(delta: float):
	near_action = ""
	var ready := not panel.visible and field_safe()
	var in_town := ready and outdoor_safe()
	field_button.visible = ready and (in_town or world.inside_mode or world.escape_pod.inside or world.active_business>=0) \
		and not world.shop_life.panel.visible and not world.house_co_owner.panel.visible
	if ready and cooldown>0.0: cooldown = maxf(0.0,cooldown-delta)
	if in_town:
		if contact_next:
			contact_next = false
			begin_inquiry()
		update_inquiry(delta)
		refresh_sites()
		var nearest := 2.18
		for id in points:
			if not field_ready(id): continue
			var gap := field_distance(id)
			if gap<nearest:
				nearest = gap
				near_action = id
	use_button.visible = not near_action.is_empty()
	if use_button.visible:
		use_button.text = points[near_action].prompt
		if near_action=="market_booth" and not world.weekly_market.booth_open(): use_button.text = "Check booth hours"
	world.town_hud.show_quest(quest_objective() if in_town else "")

func quest_objective() -> String:
	match tracked_quest:
		"first_sale": return world.pda.first_sale_objective()
		"market": return world.weekly_market.objective()
		"quarry":
			if west.quarry_step>0: return west.objective(true)
		"ruins":
			if west.ruins_started and not west.ruins_paid: return west.objective(false)
		"history","restoration":
			var index := 0 if tracked_quest=="history" else 1
			if west.tour_started[index] and not west.tour_paid[index]: return west.tour_objective(index)
		"night":
			if world.southside.job_day==world.day and world.southside.job_stage in [South.Job.PICKUP,South.Job.ACTIVE]:
				return world.southside.job_objective(world.southside.night_job())
		"weather":
			if stage[Project.WEATHER] in [1,2,3]:
				if not storm(): return storm_forecast()
				return ["Find the first lightning trace east of the lookout.","Follow the rocky shelf to the second trace.","Follow the shelf to the fractured rock."][stage[Project.WEATHER]-1]
		"washer":
			match int(stage[Project.QUANTUM]):
				1: return "Collect the ticket behind the swap stalls." if ticket_ready() else (
					"Meet the Southside delivery truck at dusk." if delivery_scheduled() else "Meet the Southside delivery truck tomorrow at dusk.")
				2: return "Use the ticket at Neon Laundry’s east-side hatch."
	return ""

func toggle_tracking(quest: String, reopen: Callable):
	tracked_quest = "" if tracked_quest==quest else quest
	reopen.call()

func add_tracking(quest: String, reopen: Callable):
	add_choice("Unpin objective" if tracked_quest==quest else "Pin objective",toggle_tracking.bind(quest,reopen))

func weather_flash() -> float:
	if not storm() or absf(world.alien.position.z+172.0)>=59.0: return 0.0
	var phase := fposmod(world.clock,11.0)
	return 1.15 if phase<.12 or (phase>.25 and phase<.31) else 0.0

func field_distance(id: String) -> float:
	if id=="larry": return world.alien.position.distance_to(world.shop_owners[1].position)
	return world.alien.position.distance_to(points[id].node.position)

func activate():
	if not outdoor_safe() or panel.visible: return
	var id := near_action
	if points.has(id) and field_ready(id) and field_distance(id)<2.2:
		examine(id)

func tap_site(screen: Vector2) -> bool:
	if not use_button.visible or near_action.is_empty() or panel.visible or not outdoor_safe(): return false
	if near_action not in ["washer","ticket","market_board","market_booth","plaza_merchant"] and not near_action.begins_with("stash_") and not near_action.begins_with("storm_") and not west.owns(near_action) and not world.town_economy.owns(near_action): return false
	var site: Node3D = points[near_action].node
	if world.view_camera.unproject_position(site.global_position+Vector3.UP*.5).distance_to(screen)>43.0: return false
	activate()
	return true

func use_pod_workstation():
	if not world.escape_pod.inside or panel.visible or not field_safe(): return
	if found:
		show_workbench()
		return
	found = true
	refresh_sites()
	open_panel("Crash recorder","","Six systems scattered across town during the crash. Find their components and bring them to this workstation to rebuild the ship’s gadgets.")
	add_choice("Read field notes",show_notes)
	add_choice("Open workstation",show_workbench)

func examine(id: String):
	if world.town_economy.owns(id):
		world.town_economy.examine(id)
		return
	if west.owns(id):
		west.examine(id)
		refresh_sites()
		world.refresh_recycling_hud()
		return
	match id:
		"market_board": world.weekly_market.show_orders(false)
		"market_booth": world.weekly_market.show_booth()
		"plaza_merchant": world.plaza_merchant.show_shop()
		"inez":
			if world.wet_tires<1:
				show_story("Inez", "That round thing in the reeds? No, I mean a rubber tire. Bring me one you fish out of this bog and I’ll tell you what I saw.")
			else:
				world.wet_tires -= 1
				advance(Project.MATTER)
				show_story("Inez", "Perfect. It’ll keep my porch from floating away. Wait until tomorrow, then knock for Reed at the next cottage. Bring a catfish. He listens better with supper in his hands.")
		"reed":
			var fish_index := -1
			for i in range(world.fish_catch.size()):
				if Catch.species_of(world.fish_catch[i])==5:
					fish_index = i
					break
			if fish_index<0:
				show_story("Reed", "Bring me a catfish and I’ll tell you where I put the thing I pulled out of the bell.")
			else:
				world.fish_catch.remove_at(fish_index)
				advance(Project.MATTER)
				show_story("Reed", "I left it under a loose plank where the boardwalk turns over the big pool. Stay on the boards. The alligators have started claiming right of way.")
		"matter": recover(Project.MATTER, "You pry a warm coil from beneath the wet planks. It hums when you pass it over a rusted nail.")
		"kit":
			advance(Project.WEATHER)
			tracked_quest = "weather"
			show_story("Kit", "Follow the rocky shelf from the first bend of Eastbank Trail while it’s thundering. Something in the rock flashes blue.

"+storm_forecast())
		"storm_0":
			advance(Project.WEATHER)
			show_story("Blue trace", "A blue flash runs up a narrow strip of rock heading uphill from the bend. Follow it away from the public path.")
		"storm_1":
			advance(Project.WEATHER)
			show_story("Blue trace", "Lightning reveals a second line burned into the slope. It heads east along the shelf, below the drop.")
		"storm_2": recover(Project.WEATHER, "Blue light pools in a crack on the shelf. You pull the crystal free before the next strike.")
		"marnie":
			if stage[Project.NEURAL]==0:
				advance(Project.NEURAL)
				show_story("Marnie", "I dropped my dragonfly brooch in the northwest garden, by the tall hedge. The front gate staff won’t even take a message. If you find it, I’ll bring you that odd chip I found in my fountain. Give me until the next morning.")
			else:
				recover(Project.NEURAL, "Marnie pins the dragonfly to her coat and slides you the chip under the flap of a shoe box. “It knew what I wanted to order.”")
		"brooch":
			advance(Project.NEURAL)
			show_story("Dragonfly brooch", "Brass wings stick out of the leaves by the hedge. It’s Marnie’s. Meet her outside the shoe store tomorrow.")
		"larry":
			advance(Project.QUANTUM)
			tracked_quest = "washer"
			show_story("Washer Twelve started", "Tomorrow at dusk, follow Warehouse Road to the Southside swap meet. The truck unloads at the marked delivery bay behind the stalls. Pick up the ticket from the crate.")
		"ticket":
			if world.southside.delivery_truck.visible: pickup_truck_day = world.day
			advance(Project.QUANTUM)
			show_story("Laundry ticket collected", "Return to Neon Laundry. The marked service hatch is just outside the east wall. The ticket says ‘Start cold, spin gently, repeat.’")
		"washer":
			open_panel("Washer Twelve", "Service latch", "The ticket reads ‘Start cold, spin gently, repeat.’ Which program will open the latch?")
			add_choice("Cold / Gentle / Repeat", open_washer)
			add_choice("Hot / Fast / Stop", wrong_program)
			add_choice("Cold / Fast / Stop", wrong_program)
		"ranger":
			advance(Project.GRAVITY)
			show_story("Ranger Rowan", "That rock fell uphill. I marked the trail where I saw it. Start at the fork closest to the station. If a bear charges, get back to the main trail.")
		"tree_mark":
			advance(Project.GRAVITY)
			show_story("Marked trail post", "Rowan scratched two triangles into the post. The little one points to the far glade. Look for the paired stones off the big loop.")
		"stone_mark":
			advance(Project.GRAVITY)
			show_story("Paired stones", "Both stones cracked upward from the ground. The fragments point northeast, past the bear’s clearing. Look for a dark rock split in two.")
		"gravity": recover(Project.GRAVITY, "Something is holding the two halves of the split rock apart. You pull out the core and the rock settles back into the dirt.")
		"investigator": interview()
		_:
			if id.begins_with("radio_"): radio_puzzle(int(id.right(1)))
			elif id.begins_with("stash_"): use_hatch(int(id.right(1)))
	refresh_sites()
	world.refresh_recycling_hud()

func advance(project: int):
	stage[project] += 1
	dates[project] = world.day

func recover(project: int, line: String):
	if stage[project]>=FINISH[project]: return
	stage[project] = FINISH[project]
	dates[project] = world.day
	refresh_sites()
	show_story(COMPONENTS[project]+" recovered", line+" Take it to the research bench under your home.")

func open_washer():
	if not field_ready("washer"): return
	recover(Project.QUANTUM, "The latch clicks twice and opens. An iridescent module drops into the service tray.")
	refresh_sites()

func wrong_program():
	show_story("Washer Twelve", "The machine shakes and spits the ticket back out. Read the instructions and try again.")

func play_signal(i: int):
	const RATE := 16000
	var samples := PackedByteArray()
	var time := 0
	for note: Vector2 in TONES[i]:
		var size := int(note.x*RATE)
		samples.resize((time+size+2000)*2)
		for n in range(size):
			var rise := minf(n/210.0,(size-n)/360.0)
			var wave := sin(TAU*note.y*n/RATE)+.23*sin(TAU*note.y*2.01*n/RATE)
			samples.encode_s16((time+n)*2,roundi(wave*clampf(rise,0,1)*14500))
		time += size+2000
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = samples
	radio_audio.stream = stream
	radio_audio.play()

func radio_puzzle(i: int):
	open_panel("Crash radio", "Tune the receiver", CALLS[i])
	var choices := [
		["Short / Long / Short", "Long / Long / Short", "Short / Short / Long"],
		["Low / High / Low", "High / Low / High", "High / High / Low"],
		["Three short notes", "One long note", "Two rising notes"],
	]
	for j in range(choices[i].size()):
		add_choice(choices[i][j], accept_frequency.bind(i,j))
	add_choice("Hear it again",play_signal.bind(i))
	play_signal(i)

func accept_frequency(i: int, choice: int):
	if not radio_hours() or stage[Project.SIGNAL]!=i: return
	if choice!=[0,0,1][i]:
		show_story("Crash radio", "The speaker breaks up. Listen to the call and try another frequency.")
	elif i==2:
		recover(Project.SIGNAL, "The final note stays steady. You unscrew the antenna and find a tiny receiver still replying to your crashed ship.")
	else:
		advance(Project.SIGNAL)
		show_story("Signal locked", HINTS[Project.SIGNAL][i+1])

func open_panel(heading: String, subtitle: String, words: String):
	radio_audio.stop()
	world.stop_player_input()
	world.close_fishing()
	world.social.hide_actions()
	world.southside.hide_action()
	world.settings_panel.hide()
	world.stick_base.hide()
	field_button.hide()
	use_button.hide()
	for button in actions.get_children():
		actions.remove_child(button)
		button.queue_free()
	panel.heading.text = heading
	title.text = subtitle
	title.visible = not subtitle.is_empty()
	description.text = words
	panel.show()

func add_choice(label: String, callback: Callable, disabled: bool = false):
	var button := panel.button(actions, label)
	button.add_theme_font_size_override("font_size", 17)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = disabled
	button.pressed.connect(callback)

func close_panel():
	radio_audio.stop()
	panel.hide()
	world.stop_player_input()
	if not world.water.in_recovery() and not world.emergency_active and not world.jailed:
		world.stick_base.show()

func show_story(heading: String, words: String):
	open_panel(heading, "", words)
	add_choice("Continue", close_panel)

func show_pda():
	world.pda.show_home()

func show_journal():
	if not field_safe(): return
	open_panel("PDA","Quest directory","Choose a town lead for directions or to check your next step.")
	add_choice("Community Market",world.weekly_market.show_orders.bind(true))
	add_choice("Quarry survey",show_west_quest.bind(true))
	add_choice("Ruins investigation",show_west_quest.bind(false))
	add_choice("Old Town heritage trail",show_tour_notes.bind(0))
	add_choice("Waterworks restoration",show_tour_notes.bind(1))
	add_choice("Southside night work",show_night_work)
	add_choice("Jobs from neighbors",show_neighbor_jobs)
	add_choice("Alien field notes" if found else "Crash investigation",show_notes if found else show_crash_lead)
	add_choice("PDA home",show_pda)

func show_tour_notes(index: int):
	open_panel("PDA","Old Town heritage trail" if index==0 else "Waterworks restoration",west.tour_objective(index))
	if west.tour_started[index] and not west.tour_paid[index]:
		add_tracking("history" if index==0 else "restoration",show_tour_notes.bind(index))
	add_choice("Back to quests",show_journal)

func show_west_quest(quarry: bool):
	var words := west.objective(quarry)
	if not quarry and west.relics>0 and not west.cistern_open:
		for i in range(WestFieldwork.INSCRIPTIONS.size()):
			if west.relics&(1<<i)!=0: words += "\n"+WestFieldwork.INSCRIPTIONS[i]
	open_panel("Quest journal","Quarry survey" if quarry else "Ruins investigation",words)
	if (quarry and west.quarry_step>0) or (not quarry and west.ruins_started and not west.ruins_paid):
		add_tracking("quarry" if quarry else "ruins",show_west_quest.bind(quarry))
	add_choice("Back",show_journal)

func show_night_work():
	var job: Dictionary = world.southside.night_job()
	var words := "Read the Night Work board by the Southside bus stop. Accept a job at the board or speak to the contact outside their shop after dusk."
	if world.southside.job_day==world.day and world.southside.job_stage in [South.Job.PICKUP,South.Job.ACTIVE]:
		words = world.southside.job_objective(job)
	elif world.southside.job_day==world.day and world.southside.job_stage in [South.Job.DONE,South.Job.CANCELED]:
		words = "Tonight’s shift is over. Check back tomorrow."
	open_panel("Quest journal","Southside night work",words)
	if world.southside.job_day==world.day and world.southside.job_stage in [South.Job.PICKUP,South.Job.ACTIVE]:
		add_tracking("night",show_night_work)
	add_choice("Back",show_journal)

func show_neighbor_jobs():
	open_panel("Quest journal","Jobs from neighbors","Look for a resident waving with a job offer before evening. Walk up and tap their job button to hear the offer, then accept it to start.")
	if not world.social.job.is_empty():
		description.text = world.social.objective.text
	add_choice("Back",show_journal)

func show_crash_lead():
	open_panel("Quest journal","Crash investigation","Use Return to Escape Pod, then inspect the alien workstation inside. The recorder will give you six leads to follow around town.")
	add_choice("PDA home",show_pda)

func recovered_components() -> int:
	var total := 0
	for i in range(COMPONENTS.size()):
		if stage[i]==FINISH[i]: total += 1
	return total

func show_notes():
	if not found or not field_safe(): return
	open_panel("Alien field notes", "%d / %d recovered" % [recovered_components(), COMPONENTS.size()], "The recorder pieced together a few leads. New details come from the people and places in each note.")
	for i in range(COMPONENTS.size()):
		add_choice(("✓  " if stage[i]==FINISH[i] else "")+COMPONENTS[i], show_lead.bind(i))
	if unlocked>0 and outdoor_safe(): add_choice("Use a gadget", show_devices)
	if suspicion>0: add_choice("Town rumors · %d" % suspicion, show_rumors)
	add_choice("PDA home",show_pda)

func show_lead(i: int):
	var words: String = "Recovered. Assemble the device at your research bench."
	if unlocked&(1<<i)!=0: words = "Installed on the research bench. "+FIELD_HINTS[i]
	elif stage[i]<FINISH[i]: words = HINTS[i][stage[i]]
	if i==Project.WEATHER and stage[i] in [1,2,3]: words += "

"+storm_forecast()
	if i==Project.QUANTUM and stage[i]==1:
		if ticket_ready():
			words = "The ticket is ready in the marked crate behind the swap stalls. You can collect it even after the truck leaves."
		elif not delivery_scheduled():
			words = "The delivery truck is due tomorrow at dusk. Follow Warehouse Road to the loading bay behind the swap stalls."
		else:
			words = "The truck unloads tonight, just after dusk. Wait by the marked delivery bay behind the swap stalls."
	open_panel("Field notes", COMPONENTS[i], words)
	if i==Project.QUANTUM and stage[i] in [1,2]: add_tracking("washer",show_lead.bind(i))
	if i==Project.WEATHER and stage[i] in [1,2,3]: add_tracking("weather",show_lead.bind(i))
	add_choice("Back", show_notes)

func show_workbench():
	if not world.escape_pod.inside: return
	open_panel("Alien workstation", "Rebuild your ship’s gadgets", "Recovered components fit into the sockets on the workbench.")
	add_choice("Field notes",show_notes)
	add_choice("Workstation upgrades",world.town_economy.show_addons)
	for i in range(DEVICES.size()):
		var done := unlocked&(1<<i)!=0
		add_choice(("✓  " if done else "")+DEVICES[i], show_recipe.bind(i))

func show_recipe(i: int):
	var built := unlocked&(1<<i)!=0
	var words: String = FIELD_HINTS[i]
	if stage[i]<FINISH[i]: words += "\n\nStill looking for the "+COMPONENTS[i]+"."
	open_panel("Research bench", DEVICES[i], words)
	add_choice("Back", show_workbench)
	add_choice("Assembled" if built else "Assemble", assemble.bind(i), built or stage[i]<FINISH[i])

func assemble(i: int):
	if not world.escape_pod.inside or stage[i]<FINISH[i] or unlocked&(1<<i)!=0: return
	unlocked |= 1<<i
	refresh_sites()
	show_recipe(i)

func show_devices():
	if not outdoor_safe(): return
	open_panel("Gadgets", "Use in town", "Neighbors can report what they see. Wait between uses.")
	for i in range(DEVICES.size()):
		if unlocked&(1<<i)!=0: add_choice(DEVICES[i], device_details.bind(i))
	add_choice("Back", show_notes)

func device_details(i: int):
	var words: String = FIELD_HINTS[i]
	if cooldown>0.0: words += "\nRecharging for %d seconds." % ceili(cooldown)
	open_panel("Gadgets", DEVICES[i], words)
	add_choice("Back", show_devices)
	add_choice("Use", use_device.bind(i), cooldown>0.0)

func use_device(i: int):
	if not outdoor_safe() or unlocked&(1<<i)==0 or cooldown>0.0: return
	var message := ""
	match i:
		Project.MATTER:
			var spare := 0
			for kind in range(4): spare += world.collected_litter[kind]
			if spare<4:
				show_story(DEVICES[i], "The converter needs four bottles, cans, pieces of cardboard, or bits of scrap.")
				return
			var owed := 4
			for kind in range(4):
				var used := mini(owed,world.collected_litter[kind])
				world.collected_litter[kind] -= used
				owed -= used
			match device_rng.randi_range(0,5):
				0:
					world.add_crate_stock(2,1,0.0)
					message = "The converter prints a tiny figurine of you, with a much bigger nose."
				1,2:
					world.add_crate_stock(1,1,0.0)
					message = "Out drops a watch that runs backward."
				_:
					world.fishing_bait += 3
					message = "The converter gives you three perfectly ordinary pieces of bait. One waves."
		Project.WEATHER:
			world.rain_today = not world.rain_today
			world.rain_mesh.visible = world.rain_today
			if world.rain_today and device_rng.randf()<.48:
				forced_storm_day = world.day
				message = "Thunder answers the switch. The storm is here until morning or until you clear it."
			else:
				forced_storm_day = 0
				message = "Rain starts falling sideways for a second." if world.rain_today else "The clouds fold in on themselves. The sky clears."
		Project.NEURAL:
			var id := nearest_witness(5.0)
			if id.is_empty():
				show_story(DEVICES[i], "Nobody’s close enough to read. Try within talking distance.")
				return
			var name: String = world.social.profiles[id].name
			var mood: String = world.social.MOODS[world.social.mood(id)]
			var regard: int = world.social.opinion(id)
			var thought := "I haven’t made up my mind about you." if regard==0 else ("I’m glad you’re here." if regard>0 else "Maybe they’ll walk right past me.")
			message = "%s · %s\n“%s”" % [name,mood,thought]
			if world.social.active_contract(id): message += "\nThey’re also thinking of your stay-away agreement."
		Project.QUANTUM:
			if copy_day==world.day:
				show_story(DEVICES[i], "The module needs one night to settle between copies.")
				return
			var owned: bool = world.crate_goods[1]>0 or world.crate_goods[2]>0
			if not owned and world.fishing_bait<=0 and world.peanut_butter_bait<=0:
				show_story(DEVICES[i], "Put bait, a watch, or a rare figurine in your bag first.")
				return
			copy_day = world.day
			if device_rng.randf()<.19:
				world.fishing_bait += 1
				message = "The machine prints a worm in a tuxedo. It still counts as bait."
			elif world.crate_goods[2]>0 or world.crate_goods[1]>0:
				var item := 2 if world.crate_goods[2]>0 else 1
				world.add_crate_stock(item,1,0.0)
				message = "You copied a %s." % world.crate_names[item].to_lower()
			elif world.peanut_butter_bait>0:
				world.peanut_butter_bait += 1
				message = "Two peanut butter balls sit in the tray where there used to be one."
			else:
				world.fishing_bait += 1
				message = "You copied a piece of bait."
		Project.GRAVITY:
			var match_index := -1
			for n in range(STASHES.size()):
				if lifted&(1<<n)==0 and field_distance("stash_%d" % n)<3.2:
					match_index = n
					break
			if match_index<0:
				show_story(DEVICES[i], "No sealed hatch within reach. Look for metal plates set into the ground away from the paths.")
				return
			lift_hatch(match_index)
			message = "The lid floats up and slides aside. You can reach inside now."
		Project.SIGNAL:
			message = scanner_reading()
	cooldown = FIELD_TIME*.5 if world.town_economy.has_gear(world.TownEconomy.Upgrade.PROCESSOR) else FIELD_TIME
	var observer := nearest_witness(10.0 if i in [Project.WEATHER,Project.GRAVITY] else 6.5)
	if not observer.is_empty():
		witness = observer
		var concern := 18 if i in [Project.WEATHER,Project.GRAVITY] else 11
		if world.town_economy.has_gear(world.TownEconomy.Upgrade.SHIELD): concern = ceili(concern*.5)
		suspicion = mini(100,suspicion+concern)
		observed_day = world.day
		contact_next = true
		message += "\n\n%s noticed." % world.social.profiles[observer].name
	world.refresh_recycling_hud()
	show_story(DEVICES[i], message)

func lift_hatch(i: int):
	lifted |= 1<<i
	var lid := lifted_parts[i]
	var slide := world.create_tween()
	lid.set_meta("opening",slide)
	slide.tween_property(lid,"position",Vector3(0,.92,0),.32)
	slide.tween_property(lid,"position",OPEN_LID,.38)
	refresh_sites()

func use_hatch(i: int):
	var flag := 1<<i
	if emptied&flag!=0: return
	if lifted&flag!=0:
		collect_stash(i)
	elif unlocked&(1<<Project.GRAVITY)==0:
		show_story(HATCH_NAMES[i]+" hatch","The lid is too heavy to move. Follow Ranger Rowan’s lead in the alien field notes, then build the Gravity Glove at the pod workstation.")
	elif cooldown>0.0:
		show_story("Gravity Glove","Recharging for %d more seconds." % ceili(cooldown))
	else:
		use_device(Project.GRAVITY)

func collect_stash(i: int):
	if lifted&(1<<i)==0 or emptied&(1<<i)!=0: return
	emptied |= 1<<i
	if i==0:
		world.fishing_bait += 7
		show_story("Maple Lake compartment", "Inside is a sealed bait tin. Seven pieces of bait, still wriggling.")
	elif i==1:
		world.add_crate_stock(2,1,0.0)
		show_story("Pinewatch compartment", "You find a hand-carved figurine of a bear wearing the ranger’s hat.")
	else:
		world.add_crate_stock(1,1,0.0)
		world.peanut_butter_bait += 2
		show_story("Eastbank compartment", "A waterproof watch and two peanut butter balls. The watch is set to tomorrow.")

func scanner_reading() -> String:
	var best := INF
	var bearing := Vector3.ZERO
	for id in points:
		if west.owns(id) or world.town_economy.owns(id) or id in ["market_board","market_booth","plaza_merchant","inez","reed","kit","marnie","larry","ranger","investigator"]: continue
		var candidate := field_ready(id)
		if id.begins_with("stash_"):
			candidate = emptied&(1<<int(id.right(1)))==0
		if not candidate: continue
		var direction: Vector3 = points[id].node.position-world.alien.position
		direction.y = 0
		if direction.length()<best:
			best = direction.length()
			bearing = direction
	if best>95.0: return "Static. Try nearer a rumor, or at a different hour."
	if best<3.5: return "One continuous tone. You’re practically standing on it."
	var compass := ["north","northeast","east","southeast","south","southwest","west","northwest"]
	var index := posmod(roundi(atan2(bearing.x,-bearing.z)/(PI/4.0)),8)
	var strength := "Strong" if best<20.0 else ("Steady" if best<44.0 else "Faint")
	return "%s pulse to the %s." % [strength,compass[index]]

func nearest_witness(radius: float) -> String:
	var nearest := ""
	var best := radius
	for id in world.social.profiles:
		var person: Node3D = world.social.profiles[id].person
		if not world.social.available(person) or absf(person.position.y-world.alien.position.y)>2.6: continue
		var gap: float = person.position.distance_to(world.alien.position)
		if gap<best and world.police_has_sight(person.position,world.alien.position):
			best = gap
			nearest = id
	return nearest

func rumor_for(id: String) -> String:
	if suspicion<15: return ""
	if id==witness:
		return "I saw that thing in your hands. People are asking what it was."
	if suspicion>=AGENT_THRESHOLD:
		return "People in matching coats asked me which lot was yours. I told them to try the post office."
	if suspicion>=POLICE_THRESHOLD:
		return "An officer was asking about sparks near the road. Any idea what they meant?"
	return "Someone said the streetlights started blinking when you walked past."

func show_rumors():
	var text := "A few neighbors are talking. It dies down if you keep the gadgets private."
	if suspicion>=AGENT_THRESHOLD:
		text = "Agents are asking about your lot. Look by the road at home if you want to speak to them."
	elif suspicion>=POLICE_THRESHOLD:
		text = "The police are looking into reports. Look by the road near your lot for the officer."
	open_panel("Field notes", "Town rumors · %d" % suspicion, text)
	add_choice("Back", show_notes)

func begin_inquiry():
	if is_instance_valid(contact):
		if contact_kind!=1 or suspicion<AGENT_THRESHOLD or agents_day==world.day: return
		clear_inquiry()
	if suspicion>=AGENT_THRESHOLD and agents_day!=world.day:
		contact_kind = 2
	elif suspicion>=POLICE_THRESHOLD and inquiry_day!=world.day:
		contact_kind = 1
	else: return
	var start := INQUIRY+Vector3(-7,0,0)
	contact = make_person(start,"Agent Finch",INK) if contact_kind==2 else world.make_patrol_officer(start,device_rng)
	contact_shown_day = world.day
	contact_arrived = false

func update_inquiry(delta: float):
	if not is_instance_valid(contact): return
	if contact_shown_day!=world.day:
		clear_inquiry()
		return
	if not contact_arrived:
		contact_arrived = world.walk_crate_customer(contact,INQUIRY,delta,2.3)
	elif world.alien.position.distance_to(INQUIRY)<12.0:
		world.social.face(contact,world.alien.position)

func interview():
	if not contact_arrived or not is_instance_valid(contact): return
	if contact_kind==2:
		open_panel("Agent Finch", "A formal visit", "“We’re looking for the person who taught a cloud to rain upward. You keep anything unusual at this address?”")
		add_choice("It’s a camping lot", resolve_inquiry.bind(19))
		add_choice("I’ll let you know", resolve_inquiry.bind(9))
	else:
		open_panel("Town officer", "Checking a report", "“Neighbors saw lights and heard a bang. I’m following up on the report.”")
		add_choice("It was an old flashlight", resolve_inquiry.bind(15))
		add_choice("I’ll keep the noise down", resolve_inquiry.bind(10))

func resolve_inquiry(reduction: int):
	if not is_instance_valid(contact): return
	if contact_kind==2: agents_day = world.day
	else: inquiry_day = world.day
	suspicion = maxi(0,suspicion-reduction)
	clear_inquiry()
	show_story("Visit over", "They write something down and close the notebook. The visit took some heat out of the rumors.")

func clear_inquiry():
	if is_instance_valid(contact): contact.queue_free()
	contact = null
	contact_kind = 0
	contact_arrived = false
	contact_shown_day = 0
	contact_next = suspicion>=POLICE_THRESHOLD

func next_day():
	if observed_day<world.day-1:
		suspicion = maxi(0,suspicion-8)
	clear_inquiry()
	cooldown = 0.0
	refresh_sites()

func snapshot() -> Dictionary:
	return {"found":found,"stage":stage.duplicate(),"dates":dates.duplicate(),"unlocked":unlocked,
		"lifted":lifted,"emptied":emptied,"suspicion":suspicion,"witness":witness,"inquiry_day":inquiry_day,
		"agents_day":agents_day,"copy_day":copy_day,"forced_storm_day":forced_storm_day,"observed_day":observed_day,
		"west_fieldwork":west.snapshot(),"tracked_quest":tracked_quest,"pickup_truck_day":pickup_truck_day}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	if not data.get("found") is bool or not data.get("witness") is String: return false
	if not west.valid_snapshot(data.get("west_fieldwork",{}),day): return false
	if data.get("tracked_quest","") not in ["","quarry","ruins","night","washer","weather","market","history","restoration","first_sale"]: return false
	for name in ["inquiry_day","agents_day","copy_day","forced_storm_day","observed_day","pickup_truck_day"]:
		var value: Variant = data.get(name,0)
		if not value is int or value<0 or value>day: return false
	for name in ["unlocked","lifted","emptied","suspicion"]:
		var value: Variant = data.get(name,-1)
		var maximum := {"unlocked":63,"lifted":7,"emptied":7,"suspicion":100}
		if not value is int or value<0 or value>maximum[name]: return false
	if data.emptied&data.lifted!=data.emptied: return false
	var steps: Variant = data.get("stage")
	var done_on: Variant = data.get("dates")
	if not steps is Array or not done_on is Array or steps.size()!=FINISH.size() or done_on.size()!=FINISH.size(): return false
	for i in range(FINISH.size()):
		if not steps[i] is int or steps[i]<0 or steps[i]>FINISH[i]: return false
		if not done_on[i] is int or done_on[i]<0 or done_on[i]>day: return false
		if data.unlocked&(1<<i)!=0 and steps[i]!=FINISH[i]: return false
	return true

func restore(data: Dictionary):
	panel.hide()
	found = data.get("found",false)
	stage = data.get("stage",[0,0,0,0,0,0]).duplicate()
	dates = data.get("dates",[0,0,0,0,0,0]).duplicate()
	unlocked = data.get("unlocked",0)
	lifted = data.get("lifted",0)
	emptied = data.get("emptied",0)
	for i in range(lifted_parts.size()):
		var lid := lifted_parts[i]
		var opening: Tween = lid.get_meta("opening",null) if lid.has_meta("opening") else null
		if opening!=null and opening.is_valid(): opening.kill()
		lid.position = OPEN_LID if lifted&(1<<i)!=0 else Vector3.ZERO
	west.restore(data.get("west_fieldwork",{}))
	tracked_quest = data.get("tracked_quest","")
	pickup_truck_day = data.get("pickup_truck_day",0)
	suspicion = data.get("suspicion",0)
	witness = data.get("witness","")
	inquiry_day = data.get("inquiry_day",0)
	agents_day = data.get("agents_day",0)
	copy_day = data.get("copy_day",0)
	forced_storm_day = data.get("forced_storm_day",0)
	observed_day = data.get("observed_day",0)
	cooldown = 0.0
	clear_inquiry()
	refresh_sites()
