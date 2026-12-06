extends Node

const Areas := preload("res://OuterAreas.gd")
const Radio := preload("res://TownRadio.gd")
const CatalogPath := "res://audio/catalog.json"
const BUSES := [&"Music", &"Ambience", &"Sound Effects"]
const DEFAULT_LEVELS := [.8, .5, 1.0]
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
var next_track_in := 0.0
var music_voice: Voice
var bed_id := ""
var sample_in := 0.0
var backgrounded := false
var station := 1
var signal_strength := 1.0
var shortcut: Button

func setup(game: Node3D):
	world = game
	rng.randomize()
	var data = JSON.parse_string(FileAccess.get_file_as_string(CatalogPath))
	if data is Dictionary:
		catalog = data
		playlists = catalog.get("music", {}).duplicate()
		for index in range(1,Radio.STATIONS.size()):
			var tracks := []
			for group in Radio.PLAYLISTS[index]:
				tracks.append_array(playlists.get(group,[]))
			playlists[station_key(index)] = tracks
	else:
		push_warning("Baby Bucks audio catalog is unavailable.")
	for voice in music:
		attach_voice(voice, BUSES[0])
	for voice in bed + [rain, truck]:
		attach_voice(voice, BUSES[1])
	station = clampi(int(world.options_file.get_value("options","radio_station",1)),0,Radio.STATIONS.size()-1)
	Radio.build_tower(world)
	shortcut = Button.new()
	shortcut.text = "Radio"
	var hud: Control = world.town_hud.get_parent()
	hud.add_child(shortcut)
	shortcut.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	shortcut.offset_left = 44.0
	shortcut.offset_right = 124.0
	shortcut.offset_top = 16.0
	shortcut.offset_bottom = 64.0
	shortcut.pressed.connect(world.show_options.bind("Radio"))
	shortcut.hide()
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
		next_track_in = .15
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
	if outside:
		signal_strength = Radio.strength(spot)
	elif not co_op and world.active_business >= 0 and not captive:
		signal_strength = Radio.strength(world.business_doors[world.active_business])
	elif not co_op and (world.inside_mode or world.escape_pod.inside):
		signal_strength = Radio.strength(world.escape_pod.surface_exit() if world.escape_pod.inside else world.lot.center)
	var zone := Areas.area_at(spot)
	var context := station_key(station)
	if intro:
		context = "intro"
	elif captive:
		context = "containment"
	elif not co_op and (world.jailed or world.police_escort):
		context = "jail"
	elif chase and outside:
		context = "chase"

	var duck := bool(world.adventure.signals.hear_knock.playing or world.adventure.signals.radio.playing
		or world.adventure.ruins.playback.playing or world.town_activities.bark.playing)
	var volume := .48 * signal_strength if context.begins_with("station") else .42
	if not outside: volume *= .78
	if world.sleeping_transition: volume *= .35
	if duck: volume *= .3
	update_music(context, volume)

	var safe: bool = world.town_activities.town_ready() and not world.lan_coop.controls_game() and world.town_hud.visible
	shortcut.visible = safe and not world.escape_pod.inside and not world.at_home_mode
	var track := track_title(music_voice.id) if music_voice != null and context == station_key(station) else ""
	world.options_menu.update_radio(station,Radio.reception(signal_strength),track)

	var environment := ""
	if outside:
		match zone:
			1: environment = "swamp"
			2: environment = "shore"
			4: environment = "wind"
	elif world.escape_pod.inside or captive:
		environment = "hum"
	var bed_gain := .035 if duck else .12
	if environment != bed_id:
		bed_id = environment
		switch_voice(bed, bed_id, bed_gain, 1.3, true)
	for voice in bed:
		if not bed_id.is_empty() and voice.id == bed_id and not is_equal_approx(voice.target, bed_gain):
			voice.fade_to(bed_gain, .4)
	if outside and (world.rain_mesh.visible if co_op else world.rain_today):
		set_layer(rain, "rain", .045 if duck else .16, true)
	else:
		set_layer(rain, "", 0.0, true)
	var truck_distance := 20.0
	if outside and not co_op and world.sanitation_truck.visible:
		truck_distance = spot.distance_to(world.sanitation_truck.position)
	var truck_gain := (.035 if duck else .12) * (1.0 - smoothstep(4.0, 20.0, truck_distance))
	set_layer(truck, "traffic" if truck_gain > .01 else "", truck_gain, true)

func offer_tower():
	if world.town_activities.prompt_offered or world.adventure.action.visible: return
	if not world.town_activities.town_ready() or not world.technology.outdoor_safe(): return
	if world.alien.position.distance_squared_to(Radio.TUNER) > 2.1 * 2.1: return
	world.town_activities.offer("Tune the radio",world.show_options.bind("Radio"))

func set_station(index: int):
	if index not in range(Radio.STATIONS.size()) or index == station: return
	station = index
	world.write_option("radio_station",station)
	refresh_context()

func station_key(index: int) -> String:
	return "" if index == 0 else "station%d" % index

func track_title(id: String) -> String:
	for track in playlists.get(station_key(station),[]):
		if track.id == id: return track.title
	return ""

func update_music(context: String, volume: float):
	if context != music_context:
		music_context = context
		begin_track(context, volume, .7)
	elif not context.is_empty() and music_voice == null and next_track_in <= 0.0:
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
