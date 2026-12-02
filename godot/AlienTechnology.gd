extends RefCounted

const MenuCard := preload("res://MenuCard.gd")
const Cliffs := preload("res://NorthsideCliffs.gd")
const Areas := preload("res://OuterAreas.gd")
const South := preload("res://Southside.gd")
const Catch := preload("res://FishingCatch.gd")

enum Project { MATTER, WEATHER, NEURAL, QUANTUM, GRAVITY, SIGNAL }

const COMPONENTS := ["Matter Core", "Weather Crystal", "Neural Chip", "Quantum Module", "Gravity Core", "Signal Receiver"]
const DEVICES := ["Matter Converter", "Weather Manipulator", "Mind Reader", "Duplicator", "Gravity Glove", "Alien Scanner"]
const FINISH := [3, 4, 3, 3, 4, 3]
const INK := Color("#263a3a")
const METAL := Color("#52605b")
const COPPER := Color("#b08056")
const LIGHT := Color("#8ce8cb")
const WRECK := Vector3(-8.7, 0, -16.8)
const HATCH := Vector3(1.70, 0, 1.17)
const LAB_ORIGIN := Vector3(0, 0, 310)
const BENCH := Vector3(0, 0, -2.05)
const LADDER := Vector3(1.65, 0, 2.05)
const INEZ := Vector3(105, 0, -93.1)
const REED := Vector3(123, 0, -92.3)
const BOG_CORE := Vector3(174.82, 0, -152.9)
const CLIFF_MARKS := [Vector3(27, 0, -177.8), Vector3(39.8, 0, -181.8), Vector3(48, 0, -187.3)]
const MARNIE := Vector3(-139, 0, -102)
const BROOCH := Vector3(-242, 0, -186)
const DROP := South.SWAP_STALL + Vector3(4.5, 0, 2.9)
const LOCKBOX := Vector3(11.6, 0, 20.2)
const FOREST_FINAL := Vector3(222, 0, 154)
const TUNERS := [Vector3(68, 0, 85), Vector3(68, 0, -37), Vector3(226, 0, -82)]
const STASHES := [Vector3(34, 0, 149), Vector3(169, 0, 113), Vector3(219, 0, -101)]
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
	["An estate resident visits the bakery at Westwood Market during the day. She lost something inside the hedge.",
		"Marnie lost her dragonfly brooch in the northwest garden near the tall hedge. Watch for estate security.",
		"Take the brooch back to Marnie at Westwood Market after she opens her bakery table the next morning."],
	["Larry hears things after the laundromat closes. Ask him about the noise coming from Washer Twelve.",
		"Wait until the next evening. The crew’s delivery is tucked behind the swap stall in Southside.",
		"Take the ticket back to the washers. Listen for the old service latch under the east window."],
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
	"Lift heavy sealed hatches near the lake, Pinewatch and Eastbank.",
	"Get a direction and signal strength for the nearest active anomaly.",
]

var world: Node3D
var device_rng := RandomNumberGenerator.new()
var room: Node3D
var hatch: Node3D
var marnie: Node3D
var contact: Node3D
var contact_kind := 0
var contact_arrived := false
var contact_shown_day := 0
var contact_next := false
var light: OmniLight3D
var lab_lights: Array[MeshInstance3D] = []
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
var in_lab := false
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
	add_site("wreck", WRECK, "Inspect scorched debris", "wreck")
	add_site("inez", INEZ, "Knock for Inez")
	add_site("reed", REED, "Knock for Reed")
	add_site("matter", BOG_CORE, "Look under the wet planks", "coil")
	for i in range(CLIFF_MARKS.size()):
		add_site("storm_%d" % i, Cliffs.on_ground(CLIFF_MARKS[i]), "Inspect lightning trace" if i<2 else "Check the fractured shelf", "trace" if i<2 else "rock")
	marnie = make_person(MARNIE, "Marnie", Color("#856669"))
	world.social.register("marnie", marnie, "Marnie", MARNIE)
	add_site("marnie", MARNIE, "Ask Marnie about Westwood")
	add_site("brooch", BROOCH, "Search by the hedge", "brooch")
	add_site("larry", Vector3(7, 0, 19.1), "Ask Larry about Washer Twelve")
	add_site("ticket", DROP, "Check behind the swap stall", "ticket")
	add_site("washer", LOCKBOX, "Open the washer service latch", "case")
	add_site("kit", Cliffs.on_ground(Cliffs.HOST), "Ask Kit about the lightning")
	add_site("ranger", Areas.FOREST_DESK, "Ask Rowan about the fallen rock")
	add_site("tree_mark", Areas.FOREST_MARKS[0]+Vector3(.75, 0, 0), "Read the marked trail post")
	add_site("stone_mark", Areas.FOREST_GLADE+Vector3(1.7, 0, -3.6), "Inspect the paired stones", "trace")
	add_site("gravity", FOREST_FINAL, "Check the split rock", "rock")
	for i in range(TUNERS.size()):
		add_site("radio_%d" % i, TUNERS[i], "Tune in the signal", "radio")
	for i in range(STASHES.size()):
		add_site("stash_%d" % i, STASHES[i], "Search the exposed compartment", "hatch")
		lifted_parts.append(points["stash_%d" % i].node.get_node("Lid"))
	add_site("investigator", INQUIRY, "Speak to the investigator")

	hatch = add_site("lab", world.interior_origin+HATCH, "Open the concealed hatch", "hatch")
	build_lab()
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
	field_button.text = "Field notes"
	field_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	field_button.offset_left = -71
	field_button.offset_right = 71
	field_button.offset_top = 16
	field_button.offset_bottom = 63
	field_button.pressed.connect(show_notes)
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
		"wreck":
			var dent: MeshInstance3D = world.ball(Vector3(0,.35,0), Vector3(2.7,.82,1.94), INK, holder)
			dent.rotation.z = .34
			var plate: MeshInstance3D = world.ball(Vector3(.4,.64,.07), Vector3(1.70,.31,1.37), METAL, holder)
			plate.rotation.z = .34
			glow(holder, Vector3(.17,.83,.13), Vector3(.42,.15,.3), LIGHT)
			for i in range(5):
				var flake: MeshInstance3D = world.room_piece(holder, Vector3(-1.65+i*.68,.045,.82+sin(i)*.46), Vector3(.34,.07,.31), COPPER)
				flake.rotation.y = i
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
			var paper: MeshInstance3D = world.room_piece(holder, Vector3(0,.065,0), Vector3(.25,.04,.31), Color("#d8bb83"))
			paper.rotation.y = .43
		"case":
			world.room_piece(holder, Vector3(0,.16,0), Vector3(.64,.31,.49), METAL)
			world.room_piece(holder, Vector3(0,.22,.25), Vector3(.13,.11,.035), COPPER)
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
	return holder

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

func build_lab():
	room = Node3D.new()
	world.add_child(room)
	room.position = LAB_ORIGIN
	world.room_piece(room, Vector3(0,-.24,0), Vector3(12.5,.35,9), Color("#50483e"))
	world.room_piece(room, Vector3(0,-.08,0), Vector3(9.5,.16,7.3), INK)
	world.room_piece(room, Vector3(0,1.3,-3.64), Vector3(9.5,2.6,.28), Color("#596560"))
	world.room_piece(room, Vector3(-4.70,1.3,0), Vector3(.28,2.6,7.3), Color("#6b675b"))
	for x in range(-4, 5):
		world.room_piece(room, Vector3(x,.008,0), Vector3(.032,.014,7.12), METAL)
	for z in [-2,0,2]:
		world.room_piece(room, Vector3(0,.014,z), Vector3(9.25,.016,.032), METAL)
	glow(room, Vector3(0,2.3,-3.48), Vector3(5.9,.09,.06), LIGHT)
	world.room_piece(room, Vector3(0,.54,-2.82), Vector3(3.54,1.08,1.05), METAL)
	world.room_piece(room, Vector3(0,1.11,-2.82), Vector3(3.76,.12,1.19), COPPER)
	for i in range(DEVICES.size()):
		var x := -.5+(i%3)*.5
		var z := -2.65-int(i/3)*.41
		lab_lights.append(glow(room, Vector3(x,1.22,z), Vector3(.27,.11,.19), Color("#68c1bc")))
	for x in [-1.50, 1.50]:
		world.room_piece(room, Vector3(x,1.44,-3.22), Vector3(.59,.58,.13), INK)
		glow(room, Vector3(x,1.45,-3.13), Vector3(.46,.42,.09), Color("#609b8d"))
	for x in [1.30, 2.0]:
		world.room_piece(room, Vector3(x,.95,2.87), Vector3(.10,1.90,.12), COPPER)
	for i in range(5):
		world.room_piece(room, Vector3(1.65,.22+float(i)*.33,2.87), Vector3(.69,.082,.12), METAL)
	light = OmniLight3D.new()
	light.position = Vector3(0,3.2,-.42)
	light.light_color = Color("#c5f5db")
	light.omni_range = 11
	light.light_energy = 1.1
	room.add_child(light)
	room.hide()

func field_safe() -> bool:
	return (
		not world.wall_map_open and not world.home_computer_open and not world.sleeping_transition
		and not world.jailed and not world.police_escort and not world.emergency_active
		and not world.water.wet() and not world.water.in_recovery() and world.cliff_fall_elapsed<0.0
		and world.social.stun_left<=0.0 and world.social.stage==world.TownSocial.Stage.NONE
		and not world.bus_picker.visible and world.bus_state not in [world.BusState.BOARDING,world.BusState.RIDING]
		and not world.load_menu.visible and not world.options_menu.visible
		and not world.appearance_menu.visible and not world.northside.showing_view
		and not is_instance_valid(world.active_officer)
	)

func outdoor_safe() -> bool:
	return field_safe() and not world.at_home_mode and not world.inside_mode and world.active_business<0

func storm() -> bool:
	return world.rain_today and (world.day%4==0 or forced_storm_day==world.day)

func radio_hours() -> bool:
	return world.day_time>=RADIO_START and world.day_time<RADIO_END

func field_ready(id: String) -> bool:
	if id=="wreck": return not found
	if not found: return false
	match id:
		"lab": return world.inside_mode and not in_lab
		"inez": return stage[Project.MATTER]==0 and world.day_time<world.CIVILIAN_EVENING
		"reed": return stage[Project.MATTER]==1 and world.day>dates[Project.MATTER] and world.day_time<world.CIVILIAN_EVENING
		"matter": return stage[Project.MATTER]==2
		"kit": return stage[Project.WEATHER]==0 and world.northside.host.visible
		"marnie": return marnie.visible and (stage[Project.NEURAL]==0 or (stage[Project.NEURAL]==2 and world.day>dates[Project.NEURAL]))
		"brooch": return stage[Project.NEURAL]==1
		"larry": return stage[Project.QUANTUM]==0 and world.day_time>=88.0 and world.shop_owners[1].visible
		"ticket": return stage[Project.QUANTUM]==1 and world.day>dates[Project.QUANTUM] and world.day_time>=86.0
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
		return lifted&flag!=0 and emptied&flag==0
	return false

func refresh_sites():
	marnie.visible = found and world.day_time>=7.0 and world.day_time<72.0
	for id in points:
		var site: Node3D = points[id].node
		if id.begins_with("stash_"):
			var i := int(id.right(1))
			site.visible = found
			lifted_parts[i].position = Vector3(1.25,.11,-.36) if lifted&(1<<i)!=0 else Vector3.ZERO
		elif id=="wreck":
			site.show()
		else:
			site.visible = field_ready(id)
	for i in range(lab_lights.size()):
		lab_lights[i].visible = unlocked&(1<<i)!=0

func tick(delta: float):
	use_button.hide()
	field_button.hide()
	near_action = ""
	if panel.visible or not field_safe(): return
	if cooldown>0.0: cooldown = maxf(0.0, cooldown-delta)
	if world.inside_mode:
		if in_lab:
			field_button.visible = true
			use_button.text = "Climb back upstairs"
			near_action = "ladder"
			if world.alien.position.distance_to(LAB_ORIGIN+BENCH)<2.05:
				use_button.text = "Use research bench"
				near_action = "bench"
			use_button.show()
		else:
			hatch.visible = found
			field_button.visible = found
			if found and world.alien.position.distance_to(hatch.position)<1.20: offer("lab")
		return
	if not outdoor_safe(): return
	if contact_next:
		contact_next = false
		begin_inquiry()
	update_inquiry(delta)
	refresh_sites()
	field_button.visible = found and world.day_time<150.0
	var nearest := 2.18
	for id in points:
		if id=="lab" or not field_ready(id): continue
		var site: Node3D = points[id].node
		var gap: float = world.alien.position.distance_to(site.position)
		if gap<nearest:
			nearest = gap
			near_action = id
	if near_action!="": offer(near_action)

func weather_flash() -> float:
	if not storm() or absf(world.alien.position.z+172.0)>=59.0: return 0.0
	var phase := fposmod(world.clock,11.0)
	return 1.15 if phase<.12 or (phase>.25 and phase<.31) else 0.0

func offer(id: String):
	near_action = id
	use_button.text = points[id].prompt
	use_button.show()

func activate():
	if not field_safe() or panel.visible: return
	match near_action:
		"ladder": leave_lab()
		"bench": show_workbench()
		"lab":
			if world.inside_mode and world.alien.position.distance_to(hatch.position)<1.21: enter_lab()
		_:
			var id := near_action
			if outdoor_safe() and points.has(id) and field_ready(id) and world.alien.position.distance_to(points[id].node.position)<2.2:
				examine(id)

func examine(id: String):
	match id:
		"wreck":
			found = true
			show_story("Crash recorder", "The recorder recognizes your hands. Six systems are missing. A sketch on the back shows a hatch you disguised in the floor near the right wall at home. The surviving memory is mostly static, but it gives you a few places to start.")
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
			show_story("Kit", "The lookout gets storms around every fourth day. Leave toward Eastbank while the thunder’s going and watch the uphill side of the first bend. Something in the rock flashes blue.")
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
				recover(Project.NEURAL, "Marnie pins the dragonfly to her coat and slides you the chip under a folded bakery napkin. “It knew what I wanted to order.”")
		"brooch":
			advance(Project.NEURAL)
			show_story("Dragonfly brooch", "Brass wings stick out of the leaves by the hedge. It’s Marnie’s. Take it to the bakery after she opens her table tomorrow.")
		"larry":
			advance(Project.QUANTUM)
			show_story("Larry", "Washer Twelve ate my delivery slip, then spat out two. Come back tomorrow night. I’ll leave a ticket behind the Southside swap stall. Read the wash instructions closely.")
		"ticket":
			advance(Project.QUANTUM)
			show_story("Laundry ticket", "Under the swap stall is a folded slip. ‘Service hatch, east side of the laundromat. Start cold, spin gently, repeat.’")
		"washer":
			open_panel("Washer Twelve", "Service latch", "The ticket reads ‘Start cold, spin gently, repeat.’ Which program will open the latch?")
			add_choice("Cold / Gentle / Repeat", func(): recover(Project.QUANTUM, "The motor clicks twice. An iridescent module drops into the coin return."))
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
			elif id.begins_with("stash_"): collect_stash(int(id.right(1)))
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

func enter_lab():
	in_lab = true
	world.apply_home_actions(["","",""])
	world.inside_button.hide()
	world.outfit_button.hide()
	world.interior_room.hide()
	room.show()
	world.teleport_player(LAB_ORIGIN+LADDER)
	update_lab(0.0)

func leave_lab():
	in_lab = false
	room.hide()
	world.interior_room.show()
	world.teleport_player(world.interior_origin+HATCH+Vector3(-.37,0,-.33))
	world.update_interior_view()

func update_lab(delta: float):
	var motion: Vector2 = (world.stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var right: Vector3 = world.view_camera.global_transform.basis.x
	right.y = 0
	var forward: Vector3 = -world.view_camera.global_transform.basis.z
	forward.y = 0
	var direction := right.normalized()*motion.x-forward.normalized()*motion.y
	var at: Vector3 = world.alien.position+direction*delta*2.7-LAB_ORIGIN
	at.x = clampf(at.x,-4.25,4.25)
	at.z = clampf(at.z,-3.13,3.18)
	if absf(at.x)<1.95 and at.z<-2.22: at.z = -2.22
	world.alien.position = LAB_ORIGIN+at
	if motion.length()>.08:
		world.alien.rotation.y = atan2(direction.x,direction.z)
	world.alien_stride += delta*9.0*motion.length()
	world.alien.get_node("LeftLeg").rotation.x = sin(world.alien_stride)*.65*motion.length()
	world.alien.get_node("RightLeg").rotation.x = -sin(world.alien_stride)*.65*motion.length()
	world.sync_cozy_arms(world.alien)
	world.view_camera.size = 12.6
	world.view_camera.position = LAB_ORIGIN+Vector3(6,12,14)
	world.view_camera.look_at(LAB_ORIGIN+Vector3(0,.45,0))
	world.alien_status.text = "Home • Hidden laboratory"
	world.stick_base.show()

func open_panel(heading: String, subtitle: String, words: String):
	radio_audio.stop()
	world.stop_player_input()
	world.close_fishing()
	world.social.hide_actions()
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

func show_notes():
	if not found or not field_safe(): return
	var total := 0
	for i in range(COMPONENTS.size()):
		if stage[i]==FINISH[i]: total += 1
	open_panel("Field notes", "%d / %d recovered" % [total, COMPONENTS.size()], "The recorder pieced together a few leads. New details come from the people and places in each note.")
	for i in range(COMPONENTS.size()):
		add_choice(("✓  " if stage[i]==FINISH[i] else "")+COMPONENTS[i], show_lead.bind(i))
	if unlocked>0 and outdoor_safe(): add_choice("Use a gadget", show_devices)
	if suspicion>0: add_choice("Town rumors · %d" % suspicion, show_rumors)

func show_lead(i: int):
	var words: String = "Recovered. Assemble the device at your research bench."
	if unlocked&(1<<i)!=0: words = "Installed on the research bench. "+FIELD_HINTS[i]
	elif stage[i]<FINISH[i]: words = HINTS[i][stage[i]]
	open_panel("Field notes", COMPONENTS[i], words)
	add_choice("Back", show_notes)

func show_workbench():
	if not in_lab: return
	open_panel("Research bench", "Rebuild your ship’s gadgets", "Recovered components fit into the sockets on the bench.")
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
	if not in_lab or stage[i]<FINISH[i] or unlocked&(1<<i)!=0: return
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
				if lifted&(1<<n)==0 and world.alien.position.distance_to(STASHES[n])<3.2:
					match_index = n
					break
			if match_index<0:
				show_story(DEVICES[i], "No sealed hatch within reach. Look for metal plates set into the ground away from the paths.")
				return
			lifted |= 1<<match_index
			var lid := lifted_parts[match_index]
			var slide := world.create_tween()
			slide.tween_property(lid,"position",Vector3(0,.92,0),.32)
			slide.tween_property(lid,"position",Vector3(1.25,.11,-.36),.38)
			message = "The lid floats up and slides aside. You can reach inside now."
		Project.SIGNAL:
			message = scanner_reading()
	cooldown = FIELD_TIME
	var observer := nearest_witness(10.0 if i in [Project.WEATHER,Project.GRAVITY] else 6.5)
	if not observer.is_empty():
		witness = observer
		suspicion = mini(100,suspicion+(18 if i in [Project.WEATHER,Project.GRAVITY] else 11))
		observed_day = world.day
		contact_next = true
		message += "\n\n%s noticed." % world.social.profiles[observer].name
	world.refresh_recycling_hud()
	show_story(DEVICES[i], message)

func collect_stash(i: int):
	if emptied&(1<<i)!=0: return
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
		if id in ["wreck","lab","inez","reed","kit","marnie","larry","ranger","investigator"]: continue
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
		"agents_day":agents_day,"copy_day":copy_day,"forced_storm_day":forced_storm_day,"observed_day":observed_day}

func valid_snapshot(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	if not data.get("found") is bool or not data.get("witness") is String: return false
	for name in ["inquiry_day","agents_day","copy_day","forced_storm_day","observed_day"]:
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
	room.hide()
	in_lab = false
	found = data.get("found",false)
	stage = data.get("stage",[0,0,0,0,0,0]).duplicate()
	dates = data.get("dates",[0,0,0,0,0,0]).duplicate()
	unlocked = data.get("unlocked",0)
	lifted = data.get("lifted",0)
	emptied = data.get("emptied",0)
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
