extends RefCounted

const Motion := preload("res://ResidentMotion.gd")

const MARA := 0
const SURVEY := 1
const RUNNER := 2
const FOG := 3
const POSTAL := 4
const RANGER := 5
const BELL := 6
const PICNIC := 7
const PAINTER := 8
const LANTERN := 9

# These are the opening scenes for the ten cases. Graywater begins with the sewer log.
const STARTS := [
	{"speaker":"Mara Vale","action":"Talk to Mara","call":"Over here! I need a second pair of eyes.",
		"offer":"The lower line has held its pressure since the cave-in. Take my incident report and find out why the clamp is still jammed.","kind":"person"},
	{"speaker":"History Hall notice","action":"Read the missing survey poster",
		"offer":"The archive is open again. The original town survey never came back from the ruins, and the display copy has the wrong stamp. Start with the reed mark, then check the old sighting stones.","kind":"poster"},
	{"speaker":"Kit","action":"Talk to Kit","call":"My folder! It went down the trail!",
		"offer":"Thanks for following me. I dropped that slip during the relay test. The repeater sends a second pulse that sounds real. Can you take the readings I couldn't finish?","kind":"runner"},
	{"speaker":"Eastbank ferry lantern","action":"Check the lantern by the boardwalk","call":"That fog took the road out of sight. There’s a ferry lamp through the mist. Stay on the planks.",
		"offer":"The lamp lights a waybill tied to a wet post. A note in the margin says crate 27 went under the boards. Find the sling before the water rises again.","kind":"fog"},
	{"speaker":"Postal clerk","action":"Talk to the postal clerk","call":"Hey! Do you know anyone in Old Town?",
		"offer":"This letter has come back twice. It’s for Tessa, but street number 16 doesn’t exist anymore. Would you see if History Hall has a record of the old address?","kind":"person"},
	{"speaker":"Pinewatch ranger","action":"Talk about the lost photo","call":"Wait! Have you been up the ranger trail?",
		"offer":"The last photo from our oldest trail camera faded. The sleeve has just enough detail to find the spot again. Bring me the location and I’ll try making a print.","kind":"person"},
	{"speaker":"Eastbank boardwalk","action":"Check where the bell rang","call":"Did you hear that? A bell rang on the empty boardwalk.",
		"offer":"Someone tied a bellmaker’s tally to the rail. It describes a practice bell, still whole after the flood. Find out why it was boxed up and where it belongs.","kind":"bell"},
	{"speaker":"Picnic shelter","action":"Pick up the note under the canopy","call":"The rain drove everyone off. There’s a note tucked under the spare chair.",
		"offer":"The caretaker left an extra seat for a traveler and wanted it to stay by the lake. The note is getting wet. Can you find the original bench?","kind":"picnic"},
	{"speaker":"Old Town painter","action":"Talk to the painter","call":"Come look! That last window’s about to go dark.",
		"offer":"The hills only turn that shade for a minute. Take this color card and check my cliffside sketch. I left a frame in Old Town for someone to finish the view.","kind":"person"},
	{"speaker":"Cemetery caretaker","action":"Talk to the caretaker","call":"After what you did for the ferry, I thought you might know what to do with this.",
		"offer":"I found the keeper’s inventory when I opened the old store cupboard. There’s one lamp left to set right. Will you find out what the keeper meant it to tell people?","kind":"person"},
]

const FOG_DURATION := 2.8
const NEAR := 2.3
const CALL_RANGE := 7.0
const CHASE_TRAIL := [Vector3(-19.2,0,-88.3),Vector3(-17.3,0,-92.0),Vector3(-18.4,0,-96.1)]

var world: Node3D
var anchors: Array[Node3D] = []
var actors := {}
var gestures := {}
var board_props := {}
var runner_path: Array[Vector3] = []
var runner_step := -1
var runner_stride := 0.0
var fog_time := 0.0
var alerted := 0
var offered := -1
var bell: AudioStreamPlayer3D

func setup(game: Node3D):
	world = game
	for next: Vector3 in CHASE_TRAIL:
		var point: Vector3 = world.clear_item_position(next)
		if not point.is_finite(): point = next
		point.y = world.ground_height(point)
		runner_path.append(point)

func decorate_start(anchor: Node3D, index: int):
	anchors.append(anchor)
	if index==MARA: return
	var kind: String = STARTS[index].kind
	match kind:
		"person","runner":
			var actor := Node3D.new()
			anchor.add_child(actor)
			var palette := [Color("#b87846"),Color("#568b7d"),Color("#a47faf"),Color("#57779e")]
			var rng := RandomNumberGenerator.new()
			rng.seed = 9997+index*173
			var style: String = {POSTAL:"postal",RANGER:"ranger"}.get(index,"")
			world.build_cozy_person(actor,palette[index%palette.size()],rng,style)
			actors[index] = actor
			var call := Label3D.new()
			actor.add_child(call)
			call.text = "Over here!"
			call.font_size = 48
			call.pixel_size = .011
			call.outline_size = 8
			call.modulate = Color("#fff0af")
			call.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			call.hide()
			gestures[index] = call
		"poster":
			anchor.hide()
			world.room_piece(anchor,Vector3(0,1.34,-.54),Vector3(1.03,.88,.068),Color("#644132"))
			world.room_piece(anchor,Vector3(0,1.34,-.494),Vector3(.87,.73,.025),Color("#f0d39a"))
			world.room_piece(anchor,Vector3(0,1.57,-.47),Vector3(.73,.09,.026),Color("#a55a4d"))
			for y in [1.40,1.31,1.22]:
				world.room_piece(anchor,Vector3(.055,y,-.47),Vector3(.49,.027,.024),Color("#4e655d"))
			var title := Label3D.new()
			anchor.add_child(title)
			title.text = "MISSING SURVEY"
			title.font_size = 28
			title.pixel_size = .005
			title.position = Vector3(0,1.57,-.445)
			title.modulate = Color("#fff0be")
		"fog":
			var lantern := Node3D.new()
			anchor.add_child(lantern)
			world.room_piece(lantern,Vector3(.38,.41,0),Vector3(.16,.82,.17),Color("#625749"))
			world.room_piece(lantern,Vector3(.38,.82,0),Vector3(.39,.15,.39),Color("#4c5652"))
			var globe: MeshInstance3D = world.ball(Vector3(.38,.65,0),Vector3(.26,.31,.27),Color("#ffd891"),lantern)
			globe.material_override.emission_enabled = true
			globe.material_override.emission = Color("#ffd891")
			world.room_piece(lantern,Vector3(-.052,.33,.14),Vector3(.25,.30,.049),Color("#d2bc93"))
			board_props[index] = lantern
			lantern.hide()
		"bell":
			var post := Node3D.new()
			anchor.add_child(post)
			world.room_piece(post,Vector3(.4,.71,0),Vector3(.14,1.42,.19),Color("#6c574a"))
			world.room_piece(post,Vector3(.13,1.33,0),Vector3(.66,.10,.15),Color("#6c574a"))
			var cup := CylinderMesh.new()
			cup.top_radius = .094
			cup.bottom_radius = .23
			cup.height = .27
			cup.radial_segments = 12
			world.mesh_at(cup,Vector3(0,1.09,0),Color("#c9a664"),post)
			world.ball(Vector3(0,.93,0),Vector3(.11,.11,.11),Color("#8d7248"),post)
			bell = AudioStreamPlayer3D.new()
			bell.bus = &"Sound Effects"
			bell.stream = bell_tone()
			bell.max_distance = 21.0
			bell.volume_db = -13.0
			post.add_child(bell)
		"picnic":
			var table := Node3D.new()
			anchor.add_child(table)
			for x in [-.44,.44]:
				world.room_piece(table,Vector3(x,.35,-.20),Vector3(.09,.70,.48),Color("#715343"))
			world.room_piece(table,Vector3(0,.73,-.20),Vector3(1.17,.10,.64),Color("#aa7955"))
			world.room_piece(table,Vector3(.14,.80,-.12),Vector3(.28,.018,.22),Color("#ead5a2"))
			world.room_piece(table,Vector3(-.38,.98,-.43),Vector3(.05,1.93,.06),Color("#8e755f"))
			var canopy := CylinderMesh.new()
			canopy.bottom_radius = .73
			canopy.top_radius = .08
			canopy.height = .26
			canopy.radial_segments = 8
			world.mesh_at(canopy,Vector3(-.38,1.88,-.43),Color("#b16f52"),table)

func bell_tone() -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 16000
	var frames := PackedByteArray()
	frames.resize(38400)
	for frame in range(frames.size()/2):
		var t := frame/16000.0
		var amp := (.60*sin(TAU*492.0*t)+.23*sin(TAU*756.0*t)+.12*sin(TAU*1190.0*t))*exp(-t*4.8)
		frames.encode_s16(frame*2,roundi(amp*20000.0*minf(t*180.0,1.0)))
	wave.data = frames
	return wave

func accepted(index: int) -> bool:
	var goals = world.technology.goals
	return goals.known(goals.case_objective(index))

func available(index: int) -> bool:
	if index==MARA: return false
	if index<=FOG: return world.adventure.lead_available(index)
	match index:
		BELL:
			return world.disguise.at_night()
		PICNIC:
			return world.rain_today
		PAINTER:
			return world.day_time>=85.0 and world.day_time<119.0
		LANTERN:
			return world.adventure.ferry_ending!=0 or world.adventure.casebook.done(BELL)
	return true

func endpoint(index: int) -> Vector3:
	if index==RUNNER: return actors[index].global_position
	return anchors[index].global_position

func reset():
	offered = -1
	alerted = 0
	fog_time = 0.0
	runner_step = -1
	runner_stride = 0.0
	if board_props.has(FOG): board_props[FOG].hide()
	if actors.has(RUNNER):
		actors[RUNNER].position = Vector3.ZERO

func update_encounters(delta: float, ready: bool):
	offered = -1
	var outdoors: bool = ready and world.technology.outdoor_safe()
	if outdoors and available(RUNNER) and not accepted(RUNNER):
		update_runner(delta)
	var nearest := NEAR
	for index in range(STARTS.size()):
		var enabled := available(index)
		var active := enabled and not accepted(index)
		var gap: float = endpoint(index).distance_to(world.alien.position) if outdoors else INF
		if index==SURVEY: anchors[index].visible = enabled
		if actors.has(index):
			var actor: Node3D = actors[index]
			var cue: Label3D = gestures[index]
			actor.visible = enabled and (index!=RUNNER or active)
			var call: bool = index!=RUNNER or runner_step==runner_path.size()
			cue.visible = active and outdoors and call and gap<CALL_RANGE
			if cue.visible:
				cue.position.y = 2.11+sin(world.clock*5.0)*.1
				actor.rotation.y = atan2(world.alien.position.x-actor.global_position.x,world.alien.position.z-actor.global_position.z)
			Motion.set_pose(actor,Motion.Pose.WAVE if cue.visible else Motion.Pose.IDLE)
			if call:
				world.sync_cozy_arms(actor)
				Motion.animate_mesh(actor,world.clock,1.0 if cue.visible else 0.0)
		if index==FOG:
			board_props[FOG].visible = enabled
			# Keep the approach cue while the event is open, including after its first evening.
			if outdoors and active:
				fog_time = minf(FOG_DURATION,fog_time+delta) if gap<15.0 else 0.0
			elif not active:
				fog_time = 0.0
		if not outdoors or not active: continue
		if index==FOG and fog_time<FOG_DURATION: continue
		if index==FOG and gap<15.0 and not alert_sent(index): announce(index)
		if index==RUNNER and runner_step!=runner_path.size(): continue
		if gap<CALL_RANGE and STARTS[index].has("call") and not alert_sent(index):
			announce(index)
		if gap<nearest:
			nearest = gap
			offered = index

func alert_sent(index: int) -> bool:
	return bool(alerted&(1<<index))

func announce(index: int):
	alerted |= 1<<index
	var entry: Dictionary = STARTS[index]
	world.technology.robot.remind(entry.call,entry.speaker if entry.kind in ["person","runner"] else "Robot")
	if index==BELL: bell.play()

func update_runner(delta: float):
	var actor: Node3D = actors[RUNNER]
	var gap: float = actor.global_position.distance_to(world.alien.position)
	if gap>42.0:
		runner_step = -1
		actor.position = Vector3.ZERO
		alerted &= ~(1<<RUNNER)
		return
	if runner_step==-1:
		if gap>6.3: return
		runner_step = 0
		announce(RUNNER)
		return
	if runner_step>=runner_path.size(): return
	var target: Vector3 = runner_path[runner_step]
	var offset := target-actor.global_position
	offset.y = 0.0
	if offset.length()<.28:
		runner_step += 1
		if runner_step==runner_path.size():
			world.animate_walking_pose(actor,0.0)
			world.technology.robot.remind("Kit has stopped ahead. You can talk now.")
		return
	if gap>10.0: return
	var step := offset.limit_length(delta*4.2)
	var position: Vector3 = world.solid_walk(actor.global_position,step)
	position.y = world.ground_height(position)
	actor.global_position = position
	actor.rotation.y = atan2(offset.x,offset.z)
	runner_stride += delta*13.0
	world.animate_walking_pose(actor,sin(runner_stride)*.65)

func open_offer():
	if offered<0 or accepted(offered) or not available(offered): return
	if not world.technology.outdoor_safe() or endpoint(offered).distance_to(world.alien.position)>=NEAR: return
	var entry: Dictionary = STARTS[offered]
	var ui = world.technology
	ui.open_panel(entry.speaker,"",entry.offer)
	ui.add_choice("I’ll help" if entry.kind in ["person","runner"] else "Follow this lead",begin.bind(offered))
	ui.add_choice("Later",ui.close_panel)

func begin(index: int):
	if accepted(index) or not available(index) or not world.technology.outdoor_safe(): return
	if endpoint(index).distance_to(world.alien.position)>=NEAR: return
	if index==RUNNER and runner_step!=runner_path.size(): return
	if index==FOG and fog_time<FOG_DURATION: return
	world.adventure.casebook.start_from_encounter(index)
