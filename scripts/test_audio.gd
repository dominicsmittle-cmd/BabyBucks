extends SceneTree

const GAME := preload("res://Main.tscn")
const Soundscape := preload("res://Soundscape.gd")
const Radio := preload("res://TownRadio.gd")
const Areas := preload("res://OuterAreas.gd")

var failures := 0
var town: Node3D

func _initialize():
	call_deferred("run")

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		printerr(message)

func settle(audio: Soundscape):
	for i in range(5):
		audio.refresh_context()

func run():
	town = GAME.instantiate()
	root.add_child(town)
	town.set_process(false)
	town.save_ready = false
	var audio: Soundscape = town.soundscape
	audio.set_process(false)
	check_assets(audio)
	check_contexts(audio)
	check_mix(audio)
	town.queue_free()
	await process_frame
	if failures == 0: print("Audio catalog, routing, crossfades, pause, and saved mix passed.")
	quit(0 if failures == 0 else 1)

func check_assets(audio: Soundscape):
	var count := 0
	var seen := {}
	for playlist in audio.catalog.music.values():
		for track in playlist:
			count += 1
			check_asset(track, seen)
	check(count == 29, "Soundtrack must contain 29 individually documented tracks")
	for recording in audio.catalog.ambience.values():
		check_asset(recording, seen)
	check(audio.catalog.ambience.size() == 6 and not audio.catalog.ambience.has("birds"), "The old birds loop is still in the mix")
	for i in range(8):
		var previous_id: String = audio.previous.get("town", "")
		check(audio.next_id("town") != previous_id, "The shuffle repeated the previous track")

func check_asset(entry: Dictionary, seen: Dictionary):
	var id: String = entry.id
	check(not seen.has(id) and entry.source.begins_with("https://") and entry.download.begins_with("https://"),
		"Missing or duplicate catalog entry for " + id)
	seen[id] = true
	var asset := load("res://audio/" + id + ".ogg") as AudioStreamOggVorbis
	check(asset != null and asset.get_length() > .5, "Godot failed to load " + id)

func check_contexts(audio: Soundscape):
	town.escape_pod.crash_time = 0.0
	audio.refresh_context()
	check(audio.music_context == "intro", "Crash did not start the introduction score")
	town.escape_pod.reset()
	town.alien.show()
	town.day_time = 20.0
	town.alien.position = Radio.TUNER
	audio.set_station(1)
	settle(audio)
	check(audio.music_context == "station1" and audio.bed_id.is_empty(), "Town FM or quiet daytime ambience did not start")
	check(is_equal_approx(audio.signal_strength,1.0), "The plaza tuner did not get full reception")
	var tower: Node3D = town.get_node("CommunityRadioTower")
	check(tower.position == Radio.TOWER and not town.world_blocked(Radio.TUNER,Radio.TUNER),
		"The tower or its approach is misplaced")
	town.town_activities.hide_prompt()
	town.adventure.hide_action()
	audio.offer_tower()
	check(town.town_activities.button.text == "Tune the radio" and town.town_activities.button.visible,
		"The tower could not be tuned from the ground")
	town.town_activities.button.pressed.emit()
	check(town.options_menu.radio_page.is_visible_in_tree(), "The tuner did not open the radio menu")
	town.options_menu.station_buttons[2].pressed.emit()
	check(audio.station == 2 and town.options_file.get_value("options","radio_station") == 2, "Tuning Easy FM did not persist")
	settle(audio)
	check(audio.music_context == "station2" and not audio.track_title(audio.music_voice.id).is_empty(),
		"The selected station did not play a catalog track")
	town.options_menu.hide()
	var radio_voice := audio.music_voice
	radio_voice.advance(2.0)
	town.alien.position = Vector3(Areas.LAKE.x,0,Areas.LAKE.y)
	settle(audio)
	check(audio.music_voice == radio_voice and audio.bed_id == "shore", "Crossing into Maple Lake retuned the receiver")
	town.alien.position = Vector3(-235,0,-185)
	audio.refresh_context()
	check(audio.signal_strength < .55 and audio.music_voice.target < .27, "Distant reception did not quiet the music")
	town.alien.position = Vector3(Areas.LAKE.x,0,Areas.LAKE.y)
	town.rain_today = true
	audio.refresh_context()
	check(audio.rain.id == "rain" and audio.bed_id == "shore" and audio.rain.target < .2, "Rain did not layer quietly over the shore")
	town.chasing_police = true
	audio.refresh_context()
	check(audio.music_context == "chase", "A chase did not interrupt the radio")
	check(radio_voice.player.playing and radio_voice.target == 0.0, "Previous music did not fade out")
	radio_voice.advance(2.0)
	check(radio_voice.player.stream == null, "A faded track is still in memory")
	town.chasing_police = false
	town.day_time = 105.0
	settle(audio)
	check(audio.music_context == "station2" and audio.bed_id == "shore", "Night retuned the radio or changed the lake into a swamp")
	town.active_business = town.AREA_51
	audio.refresh_context()
	check(audio.music_context == "containment" and audio.bed_id == "hum" and audio.rain.target == 0.0,
		"Containment did not clear the outdoor weather")
	town.active_business = -1
	town.jailed = true
	audio.refresh_context()
	check(audio.music_context == "jail", "Jail music did not take priority")
	town.jailed = false
	town.lan_coop.menu.show()
	audio.refresh_context()
	check(audio.music_context == "intro", "Co-op lobby did not use the menu score")
	town.lan_coop.menu.hide()
	town.escape_pod.inside = true
	settle(audio)
	check(audio.music_context == "station2" and audio.bed_id == "hum", "Pod reception or ambience is incorrect")
	audio.set_backgrounded(true)
	check(audio.music_voice.player.stream_paused and audio.backgrounded, "Backgrounding did not pause playback")
	audio.set_backgrounded(false)
	check(not audio.music_voice.player.stream_paused, "Audio did not resume")
	audio.set_station(0)
	check(audio.music_voice == null and audio.music_context.is_empty(), "Turning off the radio kept the station playing")

func check_mix(audio: Soundscape):
	var options = town.options_menu
	town.show_options()
	options.show_page("Audio")
	check(options.audio_page.visible and options.sliders.size() == 4, "Options did not expose the audio controls")
	options.sliders[1].value = 0.0
	options.sliders[2].value = .35
	options.sliders[3].value = .25
	var music_bus := AudioServer.get_bus_index(&"Music")
	var ambience_bus := AudioServer.get_bus_index(&"Ambience")
	var effects_bus := AudioServer.get_bus_index(&"Sound Effects")
	check(AudioServer.is_bus_mute(music_bus) and not AudioServer.is_bus_mute(0), "Music mute affected the wrong buses")
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(ambience_bus)), .35), "Ambience volume was not applied")
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(effects_bus)), .25)
		and town.town_activities.bark.bus == &"Sound Effects", "Existing quest effects missed their volume bus")
	town.flush_mix_options()
	var saved := ConfigFile.new()
	check(saved.load(town.OPTIONS_PATH) == OK and is_equal_approx(saved.get_value("options", "sfx_volume", 0.0), .25),
		"Audio preferences were not saved")
	options.show_page("Audio credits")
	check(options.credits_page.visible and options.credits_page.get_child(0).text.contains(audio.catalog.artist),
		"The game does not show the music credit")
