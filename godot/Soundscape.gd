extends Node

const Areas := preload("res://OuterAreas.gd")
const Plaza := preload("res://CommunityPlaza.gd")
const CatalogPath := "res://audio/catalog.json"
const BUSES := [&"Music", &"Ambience", &"Sound Effects"]
const DEFAULT_LEVELS := [.8, .7, 1.0]
const SAMPLE_INTERVAL := .20

class Voice:
	var player := AudioStreamPlayer.new()
	var id := ""
	var gain := 0.0
	var target := 0.0
	var speed := 1.0

	func fade_to(level: float, seconds: float):
		target = level
		speed = absf(target - gain) / seconds

	func advance(delta: float):
		if id.is_empty(): return
		gain = move_toward(gain, target, speed * delta)
		player.volume_db = linear_to_db(maxf(gain, .0001))
		if target == 0.0 and gain == 0.0:
			clear()

	func clear():
		player.stop()
		player.stream = null
		id = ""
		gain = 0.0
		target = 0.0

var world: Node3D
var catalog: Dictionary
var playlists: Dictionary
var music := [Voice.new(), Voice.new()]
var bed := [Voice.new(), Voice.new()]
var rain := Voice.new()
var truck := Voice.new()
var rng := RandomNumberGenerator.new()
var queues: Dictionary = {}
var previous: Dictionary = {}
var music_context := ""
var candidate := ""
var candidate_time := 0.0
var next_track_in := 0.0
var music_voice: Voice
var bed_id := ""
var sample_in := 0.0
var backgrounded := false

func setup(game: Node3D):
	world = game
	rng.randomize()
	var data = JSON.parse_string(FileAccess.get_file_as_string(CatalogPath))
	if data is Dictionary:
		catalog = data
		playlists = catalog.get("music", {})
	else:
		push_warning("Baby Bucks audio catalog is unavailable.")
	for voice in music:
		attach_voice(voice, BUSES[0])
	for voice in bed + [rain, truck]:
		attach_voice(voice, BUSES[1])
	# This runs after Main's updates, including its co-op and cutscene early returns.
	process_priority = 10

func attach_voice(voice: Voice, bus: StringName):
	voice.player.bus = bus
	add_child(voice.player)

static func set_level(index: int, level: float):
	var bus := AudioServer.get_bus_index(BUSES[index])
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(.0001, level)))
	AudioServer.set_bus_mute(bus, level <= 0.0)

func set_backgrounded(paused: bool):
	backgrounded = paused
	for voice in music + bed + [rain, truck]:
		voice.player.stream_paused = paused

func _process(delta: float):
	if backgrounded: return
	for voice in music + bed + [rain, truck]:
		voice.advance(delta)
	if music_voice == null:
		next_track_in -= delta
	elif not music_voice.player.playing:
		music_voice.clear()
		music_voice = null
		next_track_in = .25 if music_context in ["chase", "intro"] else rng.randf_range(8.0, 17.0)
	sample_in -= delta
	if sample_in > 0.0: return
	sample_in = SAMPLE_INTERVAL
	refresh_context()

func refresh_context():
	var co_op := bool(world.lan_coop.controls_game())
	var lobby := co_op and not is_instance_valid(world.lan_coop.remote)
	var chase: bool = not co_op and (world.chasing_police or world.area51.pursuing())
	var captive: bool = not co_op and (world.active_business == world.AREA_51 or world.area51.cutscene.active())
	var intro: bool = lobby or (not co_op and world.escape_pod.crash_time >= 0.0)
	var outside: bool = not intro and (co_op or world.disguise.outdoors()) and not captive
	var spot: Vector3 = world.alien.position
	var district := district_at(spot)
	var night := bool(world.disguise.at_night())
	var context := district
	if intro:
		context = "intro"
	elif captive:
		context = "containment"
	elif not co_op and (world.jailed or world.police_escort):
		context = "jail"
	elif not co_op and world.escape_pod.inside:
		context = "pod"
	elif not co_op and world.inside_mode:
		context = "home"
	elif chase and outside:
		context = "chase"
	elif not co_op and world.cast_phase != world.CastPhase.IDLE:
		context = "bog" if district == "bog" else "lake"
	elif not co_op and world.active_business >= 0:
		if world.active_business in world.WestwoodMarket.DEPARTMENTS:
			context = "westwood"
		elif world.active_business == world.ShopLife.Venue.COMMUNITY:
			context = "plaza"
		else:
			# Business interiors are stored away from their overworld positions.
			context = district_at(world.business_doors[world.active_business])
	if night and context in ["town", "forest", "lake", "plaza"]:
		context = "night"

	var duck := bool(world.adventure.signals.hear_knock.playing or world.adventure.signals.radio.playing
		or world.adventure.ruins.playback.playing or world.town_activities.bark.playing)
	var volume := .25 if not outside else .48
	if context == "chase": volume = .67
	if world.sleeping_transition: volume *= .35
	if duck: volume *= .32
	update_music(context, volume)

	var environment := ""
	if outside:
		match district:
			"bog": environment = "swamp"
			"lake": environment = "swamp" if night else "shore"
			"cliffs": environment = "wind"
			_: environment = "" if night else "birds"
	elif context in ["pod", "containment"]:
		environment = "hum"
	var bed_gain := .11 if duck else .32
	if environment != bed_id:
		bed_id = environment
		switch_voice(bed, bed_id, bed_gain, 1.3, true)
	for voice in bed:
		if not bed_id.is_empty() and voice.id == bed_id and not is_equal_approx(voice.target, bed_gain):
			voice.fade_to(bed_gain, .4)
	if outside and (world.rain_mesh.visible if co_op else world.rain_today):
		set_layer(rain, "rain", .16 if duck else .45, true)
	else:
		set_layer(rain, "", 0.0, true)
	var truck_distance := 20.0
	if outside and not co_op and world.sanitation_truck.visible:
		truck_distance = spot.distance_to(world.sanitation_truck.position)
	var truck_gain := .35 * (1.0 - smoothstep(4.0, 20.0, truck_distance))
	set_layer(truck, "traffic" if truck_gain > .01 else "", truck_gain, true)

static func district_at(spot: Vector3) -> String:
	match Areas.area_at(spot):
		0: return "westwood"
		1: return "bog"
		2: return "lake"
		3: return "forest"
		4: return "cliffs"
		5: return "southside"
		7, 8: return "forest"
	if Plaza.AREA.has_point(Vector2(spot.x, spot.z)): return "plaza"
	return "town"

func update_music(context: String, volume: float):
	if context == "cliffs": context = "forest"
	if context != candidate:
		candidate = context
		candidate_time = 0.0
	else:
		candidate_time += SAMPLE_INTERVAL
	if context != music_context:
		var immediate := context in ["chase", "intro", "containment", "jail", "pod"]
		if not immediate and candidate_time < .60 and not music_context.is_empty(): return
		music_context = context
		begin_track(context, volume, .7 if immediate else 1.6)
	elif music_voice == null and next_track_in <= 0.0:
		begin_track(context, volume, 1.1)
	elif music_voice != null and not is_equal_approx(music_voice.target, volume):
		music_voice.fade_to(volume, .3)

func begin_track(context: String, volume: float, seconds: float):
	var id := next_id(context)
	music_voice = switch_voice(music, id, volume, seconds)
	if music_voice == null: next_track_in = 8.0

func next_id(context: String) -> String:
	var tracks: Array = playlists.get(context, [])
	if tracks.is_empty(): return ""
	var queue: Array = queues.get(context, [])
	if queue.is_empty():
		for track in tracks:
			queue.append(track.id)
		# Shuffle separately from the simulation RNG and skip repeats at bag boundaries.
		for i in range(queue.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap = queue[i]
			queue[i] = queue[j]
			queue[j] = swap
		if queue.size() > 1 and queue.back() == previous.get(context):
			queue.push_front(queue.pop_back())
	var id: String = queue.pop_back()
	queues[context] = queue
	previous[context] = id
	return id

func switch_voice(voices: Array, id: String, gain: float, seconds: float, loop: bool = false) -> Voice:
	var incoming: Voice
	for voice in voices:
		if not id.is_empty() and voice.id == id:
			incoming = voice
			break
	if incoming == null and not id.is_empty():
		incoming = voices[0] if voices[0].gain <= voices[1].gain else voices[1]
		incoming.clear()
		if not load_voice(incoming, id, loop):
			incoming = null
	for voice in voices:
		voice.fade_to(gain if voice == incoming else 0.0, seconds)
	return incoming

func set_layer(voice: Voice, id: String, gain: float, loop: bool):
	if not id.is_empty() and voice.id != id:
		if not load_voice(voice, id, loop): return
	if not is_equal_approx(gain, voice.target):
		voice.fade_to(gain, .85)

func load_voice(voice: Voice, id: String, loop: bool) -> bool:
	var stream := ResourceLoader.load("res://audio/%s.ogg" % id, "AudioStreamOggVorbis", ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis
	if stream == null: return false
	stream.loop = loop
	voice.id = id
	voice.player.stream = stream
	voice.player.volume_db = -80.0
	voice.player.play()
	return true
