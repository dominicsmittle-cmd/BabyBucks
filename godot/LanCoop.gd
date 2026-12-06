extends RefCounted

const Session := preload("res://LanCoopSession.gd")
const Progress := preload("res://LanCoopProgress.gd")
const Lots := preload("res://LanCoopLots.gd")
const Menu := preload("res://MenuCard.gd")
const Appearance := preload("res://AppearanceMenu.gd")
const Economy := preload("res://TownEconomy.gd")
const PlayerArt := preload("res://PlayerCharacter.gd")
const GobkitCast := preload("res://GobkitCast.gd")
const Plaza := preload("res://CommunityPlaza.gd")
const OfflineResident := preload("res://LanCoopOfflineResident.gd")
const WORLD_INTERVAL := .25
const CHECKPOINT_INTERVAL := 8.0
const SEND_INTERVAL := 1.0/20.0
const MAX_PREDICTION := .12
const REMOTE_IDLE_AFTER := .22
const TELEPORT_DISTANCE_SQUARED := 16.0

var session := Session.new()
var lots := Lots.new()
var offline_resident := OfflineResident.new()
var shared_pod_link := false
var world: Node3D
var root: Control
var menu: Menu
var heading_note: Label
var status: Label
var lobby: VBoxContainer
var room_picker: OptionButton
var address_field: LineEdit
var code_field: LineEdit
var lot_picker: OptionButton
var host_button: Button
var join_button: Button
var leave_button: Button
var game_button: Button
var save_button: Button
var can_start := false
var displayed_rooms: Array = []
var remote: Node3D
var hidden_plaza_residents: Array[Node3D] = []
var remote_stride := 0.0
var remote_art: PlayerArt
var remote_character: GobkitCast.Character
var remote_look := PackedByteArray()
var send_in := 0.0
var sent_sequence := 0
var local_velocity := Vector2.ZERO
var solo_progress := {}
var solo_in_crash := false
var pending_quests := {}
var accepted_quests := {}
var world_in := 0.0
var checkpoint_in := CHECKPOINT_INTERVAL
var sent_update := 0
var received_update := 0
var waiting_update := false
var requested_day := 0
var save_requested := false
var leaving := false
var host_closing := false
var quit_after_leaving := false
var dog_leader := 1
var leave_deadline := 0
var lot_index := 0
var previous_position := Vector3.ZERO
var previous_zone := 0

func setup(game: Node3D, hud: Control):
	world = game
	root = hud
	lots.setup(game)
	offline_resident.setup(game,dress_avatar)
	game_button = Button.new()
	root.add_child(game_button)
	game_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	game_button.position += Vector2(-146,70)
	game_button.size = Vector2(128,38)
	game_button.text = "Local Co-op"
	game_button.pressed.connect(func():
		world.stop_player_input()
		menu.show()
		refresh_lobby())
	game_button.hide()

	menu = Menu.new()
	root.add_child(menu)
	var body := menu.build_card("Local Co-op",Vector2(445,0))
	menu.closed.connect(close_menu)
	heading_note = Label.new()
	heading_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(heading_note)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(status)
	lobby = VBoxContainer.new()
	lobby.add_theme_constant_override("separation",8)
	body.add_child(lobby)
	lot_picker = OptionButton.new()
	lot_picker.custom_minimum_size.y = 40
	for label in Lots.NAMES: lot_picker.add_item(label)
	lobby.add_child(lot_picker)
	host_button = menu.button(lobby,"Host a room")
	host_button.pressed.connect(func():
		host_room(Session.local_address())
		refresh_lobby())

	room_picker = OptionButton.new()
	room_picker.custom_minimum_size.y = 43
	lobby.add_child(room_picker)
	room_picker.item_selected.connect(func(index: int):
		address_field.text = str(room_picker.get_item_metadata(index)) if index > 0 else "")
	address_field = LineEdit.new()
	address_field.placeholder_text = "Host Wi-Fi address (if room is missing)"
	address_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	address_field.max_length = 15
	address_field.custom_minimum_size.y = 43
	lobby.add_child(address_field)
	code_field = LineEdit.new()
	code_field.placeholder_text = "Six-digit room code"
	code_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	code_field.max_length = 6
	code_field.custom_minimum_size.y = 43
	lobby.add_child(code_field)
	join_button = menu.button(lobby,"Join room")
	join_button.pressed.connect(func():
		session.join(address_field.text.strip_edges(),code_field.text.strip_edges())
		refresh_lobby())
	save_button = menu.button(body,"Save co-op progress")
	save_button.pressed.connect(func():
		request_save()
		close_menu())
	leave_button = menu.button(body,"Leave room")
	leave_button.pressed.connect(leave_room)
	menu.hide()

func host_room(address: String) -> bool:
	lot_index = int(world.coop_player_two.get("lot",lot_picker.selected))
	var hosted := session.host(address)
	if hosted:
		game_button.show()
	else:
		session.scan()
	return hosted

func open(available: bool):
	can_start = available or session.state != Session.State.IDLE
	if session.state == Session.State.IDLE:
		address_field.clear()
		code_field.clear()
		displayed_rooms.clear()
		refresh_rooms()
	var saved_lot: int = world.coop_player_two.get("lot",-1)
	if saved_lot>=0: lot_picker.select(saved_lot)
	host_button.disabled = not world.can_start_coop()
	lot_picker.disabled = saved_lot>=0 or host_button.disabled
	world.stop_player_input()
	if can_start: session.scan()
	menu.show()
	refresh_lobby()

func close_menu():
	menu.hide()
	world.stop_player_input()
	if session.state in [Session.State.IDLE,Session.State.JOINING]:
		session.stop()

func controls_game() -> bool:
	return menu.visible or (session.state == Session.State.PLAYING and not session.hosting and solo_progress.is_empty())

func playing() -> bool:
	return is_instance_valid(remote)

func is_guest() -> bool:
	return playing() and not session.hosting and not solo_progress.is_empty()

func request_save() -> bool:
	if not playing(): return false
	if session.hosting:
		var saved: bool = world.save_progress(true)
		world.show_notice("Co-op saved" if saved else "Co-op save failed")
		checkpoint_in = CHECKPOINT_INTERVAL
		return saved
	save_requested = true
	world_in = 0
	return true

func leave_room():
	if not playing():
		finish_leave()
		return
	leaving = true
	leave_deadline = Time.get_ticks_msec()+2500
	world_in = 0
	if session.hosting:
		host_closing = true
		session.send_state(Session.CLOSE,{})
	refresh_lobby()

func finish_leave():
	if session.hosting and playing(): request_save()
	end_play()
	session.stop()
	game_button.hide()
	leaving = false
	host_closing = false
	menu.hide()
	if quit_after_leaving:
		world.save_ready = false
		world.get_tree().quit()

func before_load():
	# A guest never loads over the host's live session.
	if session.hosting or session.state != Session.State.PLAYING:
		finish_leave()

func tick(delta: float):
	session.tick()
	if session.state == Session.State.PLAYING and session.hosting and not playing():
		begin_host()
	for message in session.messages:
		match message.kind:
			Session.HOST_SYNC: receive_host(message.data)
			Session.GUEST_UPDATE: receive_guest(message.data)
			Session.CLOSE:
				leaving = true
				host_closing = true
				leave_deadline = Time.get_ticks_msec()+2500
				world_in = 0
	session.messages.clear()
	if session.state != Session.State.PLAYING and playing():
		if session.hosting: world.save_progress(true)
		end_play()
		world.show_notice("Player 2 is back at their lot." if is_instance_valid(offline_resident.actor) and session.hosting else session.notice)
		if host_closing or quit_after_leaving: finish_leave()
	if playing():
		update_remote(delta)
		send_in -= delta
		if send_in <= 0.0:
			var period := maxf(SEND_INTERVAL,SEND_INTERVAL-send_in)
			send_in = SEND_INTERVAL
			sent_sequence += 1
			var zone := player_zone()
			var displacement: Vector3 = world.alien.position-previous_position
			local_velocity = (Vector2(displacement.x,displacement.z)/period).limit_length(9.0) if zone==previous_zone and displacement.length_squared()<4.0 else Vector2.ZERO
			previous_position = world.alien.position
			previous_zone = zone
			session.send_pose(player_pose())
		world_in -= delta
		if world_in <= 0.0:
			world_in = WORLD_INTERVAL
			if session.hosting:
				send_host()
			elif not waiting_update:
				send_guest()
		if session.hosting:
			checkpoint_in -= delta
			if checkpoint_in<=0.0:
				checkpoint_in = CHECKPOINT_INTERVAL
				if world.autosave_enabled: world.save_progress(true)
	game_button.visible = (playing() or session.hosting) and world.can_start_coop() \
		and not world.settings_panel.visible and not menu.visible
	if leaving and Time.get_ticks_msec()>=leave_deadline: finish_leave()
	if menu.visible:
		if can_start and session.state == Session.State.IDLE: session.scan()
		refresh_lobby()

func refresh_lobby():
	lobby.visible = can_start and session.state == Session.State.IDLE
	leave_button.visible = session.state != Session.State.IDLE
	leave_button.disabled = leaving
	save_button.visible = playing() and not leaving
	heading_note.text = "Connect two phones on the same Wi-Fi. Choose Player 2’s crash site when hosting." if can_start else "Head outside and finish your current activity to start co-op."
	match session.state:
		Session.State.HOSTING:
			status.text = "%s\nRoom code  %s\nWi-Fi address  %s" % [
				session.notice if not session.notice.is_empty() else "Waiting for Player 2…",session.code,session.address]
			leave_button.text = "Close room"
		Session.State.JOINING:
			status.text = "Joining the host…"
			leave_button.text = "Cancel"
		Session.State.PLAYING:
			heading_note.text = "Quests and the town clock are shared. Each player has their own money, items and home."
			status.text = "Saving both players…" if leaving else ("Both players are connected." if playing() else "Loading Player 2…")
			leave_button.text = "End co-op" if session.hosting else "Leave co-op"
		_:
			status.text = session.notice
			if session.rooms.keys() != displayed_rooms:
				refresh_rooms()
	status.visible = not status.text.is_empty()

func refresh_rooms():
	displayed_rooms = session.rooms.keys()
	room_picker.clear()
	room_picker.add_item("Choose a nearby room" if not displayed_rooms.is_empty() else "Looking for nearby rooms…")
	for ip: String in displayed_rooms:
		room_picker.add_item("Baby Bucks  •  "+ip)
		room_picker.set_item_metadata(room_picker.item_count-1,ip)
		if ip == address_field.text:
			room_picker.select(room_picker.item_count-1)

func begin_host():
	var fresh: bool = world.coop_player_two.is_empty()
	if fresh:
		var character: Dictionary = world.save_defaults.duplicate(true)
		character.day = world.day
		character.day_time = world.day_time
		character.rain_today = world.rain_today
		character.appearance_preset = 1
		character.position = Lots.SITES[lot_index]+Vector3(0,0,3)
		world.coop_player_two = {"lot":lot_index,"character":character,"landed":false}
	begin_play()
	send_host(true)

func begin_play():
	southside_owed = 0
	offline_resident.clear()
	shared_pod_link = false
	menu.hide()
	world.stop_player_input()
	game_button.show()
	remote = Node3D.new()
	world.add_child(remote)
	remote.scale = world.alien.scale
	remote.hide()
	send_in = 0.0
	world_in = 0.0
	sent_sequence = 0
	sent_update = 0
	received_update = 0
	local_velocity = Vector2.ZERO
	previous_zone = 0
	checkpoint_in = CHECKPOINT_INTERVAL
	waiting_update = false
	requested_day = 0
	save_requested = false
	leaving = false
	host_closing = false
	dog_leader = 1

func end_play():
	if not playing(): return
	restore_plaza_residents()
	var guest := not solo_progress.is_empty()
	remote.hide()
	remote.queue_free()
	remote = null
	shared_pod_link = false
	remote_art = null
	remote_character = null
	remote_look.clear()
	remote_stride = 0.0
	world.stop_player_input()
	dog_leader = 1
	if guest:
		lots.hide_other()
		world.reset_for_load()
		lots.move_home(-1)
		world.restore_progress(solo_progress)
		world.spawn_litter()
		if solo_in_crash: world.escape_pod.start_crash()
		solo_in_crash = false
		solo_progress.clear()
	else:
		sync_offline_resident()
	game_button.visible = session.hosting
	leaving = false

func sync_offline_resident():
	var partner: Dictionary = world.coop_player_two
	if playing() or not partner.get("landed",false):
		offline_resident.clear()
		return
	var profile: Dictionary = partner.character
	var base: Array = profile.get("disguise_indices",world.save_defaults.disguise_indices)
	var colors := base+[profile.get("eye_color_index",0),profile.get("shoe_color_index",0)]
	Economy.colors_for_outfit(colors,profile.get("town_economy",{}).get("outfit",-1))
	var hat: int = profile.get("hat_equipped",-1)
	if hat not in range(world.hat_names.size()) or not profile.get("hat_owned",[]).has(hat): hat = -1
	var look := PackedByteArray([profile.get("appearance_preset",0)])
	look.append_array(PackedByteArray(colors))
	look.append(hat+1)
	offline_resident.move_in(look,lots.other_bounds,partner.lot,profile.get("starter_home",true))

func hide_solo_plaza_residents():
	var plaza_sidewalks := Plaza.AREA.grow(2.0)
	for resident: Node3D in world.local_residents:
		var at := Vector2(resident.position.x,resident.position.z)
		if resident.visible and plaza_sidewalks.has_point(at):
			hidden_plaza_residents.append(resident)
			resident.hide()

func restore_plaza_residents():
	for resident in hidden_plaza_residents:
		if is_instance_valid(resident): resident.show()
	hidden_plaza_residents.clear()

func player_zone() -> int:
	if not world.alien.visible or world.escape_pod.inside or world.escape_pod.crash_time>=0.0 or world.inside_mode or world.jailed:
		return 0
	return world.active_business+2 if world.active_business>=0 else 1

func captures_guest_profile() -> Dictionary:
	var progress: Dictionary = world.capture_progress()
	progress.erase("coop_player_two")
	return progress

# Rewards completed in this room stay payable until the connected profile records them.
var southside_owed := 0

func share_southside_rewards(mask: int):
	if not playing() or not session.hosting or not is_instance_valid(remote) or leaving: return
	southside_owed |= mask
	world.southside.settle_profile(world.coop_player_two.character,southside_owed)
	world_in = 0.0

func send_host(initial: bool = false, ack: int = 0, award: Dictionary = {}, final: bool = false, saved: bool = false):
	var host_home := {"starter_home":world.starter_home,"lot_fixtures":world.lot.fixtures,
		"house_installed":world.house_installed,"canvas_index":world.canvas_index,
		"town_activities":{"lantern_on":world.town_activities.state.lantern_on}}
	var partner: Dictionary = world.coop_player_two.character
	lots.show_other(lot_index,lots.property(partner))
	var data := {"day":world.day,"time":world.day_time,"rain":world.rain_today,"quests":Progress.capture(world),
		"plaza_market_story":world.plaza_market_story.snapshot(),
		"pod_link":world.pod_link.linked(),"southside_owed":southside_owed,
		"home":lots.property(host_home),"ack":ack,"award":award,"final":final,"saved":saved,
		"dog_leader":dog_leader,"dog_at":world.town_activities.dog.position}
	if initial:
		data.lot = lot_index
		data.character = partner
		data.landed = world.coop_player_two.landed
	session.send_state(Session.HOST_SYNC,data)

func send_guest():
	pending_quests = Progress.capture(world)
	sent_update += 1
	waiting_update = true
	session.send_state(Session.GUEST_UPDATE,{"sequence":sent_update,"character":captures_guest_profile(),
		"base":accepted_quests,"quests":pending_quests,"skip_day":requested_day,"save":save_requested or leaving,
		"final":leaving,"landed":world.escape_pod.crash_time<0.0,"dog_at":world.town_activities.dog.position})
	save_requested = false
	requested_day = 0

func receive_guest(data: Dictionary):
	var sequence: Variant = data.get("sequence")
	if not session.hosting or not sequence is int or sequence<=received_update: return
	received_update = sequence
	var final: bool = data.get("final",false)==true
	var profile: Variant = data.get("character")
	var valid: bool = profile is Dictionary and not profile.has("coop_player_two") and world.valid_saved_progress(profile) \
		and profile.has_all(["recycling_cash","neith_network","town_activities","town_economy"])
	if not valid or profile.day>world.day:
		send_host(false,sequence,{},final)
		return
	var before := Progress.capture(world)
	var proposed: Variant = data.get("quests")
	var base: Variant = data.get("base")
	var award := {}
	if Progress.valid(world,proposed,world.day) and Progress.valid(world,base,world.day):
		var next := Progress.merge(before,base,proposed)
		if Progress.valid(world,next,world.day):
			Progress.apply(world,next)
			var district_rewards := Progress.Southside.newly_done(before.southside,next.southside)
			if district_rewards!=0:
				world.southside.apply_rewards(district_rewards)
				share_southside_rewards(district_rewards)
			if before.dog.dog==world.town_activities.Dog.SEARCH and next.dog.dog==world.town_activities.Dog.FOLLOW:
				dog_leader = 2
			award = Progress.rewards(before,next,proposed,world.day)
			profile.recycling_cash += float(award.cash)/100.0
			profile.town_economy.outfits = int(profile.town_economy.get("outfits",0)) | int(award.outfits)
			profile.neith_network.shards = mini(world.neith.SHARD_LIMIT,profile.neith_network.shards+int(award.shards))
			if award.souvenirs>0:
				profile.town_activities.hunt_prizes += award.souvenirs
				profile.town_activities.hunt_display = true
	if dog_leader==2: sync_dog(data.get("dog_at"))
	world.southside.settle_profile(profile,southside_owed)
	world.coop_player_two.character = profile
	if data.get("landed",false)==true and not world.coop_player_two.landed:
		world.coop_player_two.landed = true
		world.show_notice("Player 2 landed at the "+Lots.NAMES[lot_index].get_slice(" • ",0))
	if data.get("skip_day")==world.day:
		world.apply_day_advance()
	var saved := false
	if data.get("save",false)==true:
		saved = world.save_progress(true)
		checkpoint_in = CHECKPOINT_INTERVAL
	send_host(false,sequence,award,final,saved)

func receive_host(data: Dictionary):
	if session.hosting: return
	var day: Variant = data.get("day")
	var time: Variant = data.get("time")
	var rain: Variant = data.get("rain")
	var quests: Variant = data.get("quests")
	var home: Variant = data.get("home")
	var plaza_market: Variant = data.get("plaza_market_story",{})
	var district_owed: Variant = data.get("southside_owed",0)
	if not district_owed is int or district_owed not in range(world.southside.reward_limit()): return
	if not day is int or day<1 or not time is float or not is_finite(time) or time<0 or time>=150.0 or not rain is bool:
		return
	if not Progress.valid(world,quests,day) or not valid_property(home) \
		or not world.plaza_market_story.valid_snapshot(plaza_market,day): return
	var initial := not playing()
	if initial:
		var index: Variant = data.get("lot")
		var profile: Variant = data.get("character")
		if not index is int or index not in range(Lots.SITES.size()) or not profile is Dictionary or profile.has("coop_player_two"):
			return
		if not world.valid_saved_progress(profile) or profile.day>day: return
		solo_in_crash = world.escape_pod.crash_time>=0.0
		solo_progress = world.capture_progress()
		world.reset_for_load()
		lot_index = index
		lots.move_home(index)
		world.restore_progress(profile)
		world.spawn_litter()
		begin_play()
		accepted_quests = quests
		Progress.apply(world,quests)
		if data.get("landed",false)!=true: world.escape_pod.start_crash()
	if day > world.day:
		world.day = day-1
		world.apply_day_advance()
	world.day_time = time
	shared_pod_link = data.get("pod_link",false)==true
	world.rain_today = rain
	world.plaza_market_story.restore(plaza_market)
	world.refresh_day_hud()
	world.update_daylight()
	lots.show_other(-1,home)
	dog_leader = 2 if data.get("dog_leader",1)==2 else 1
	if dog_leader==1: sync_dog(data.get("dog_at"))
	world.southside.apply_rewards(district_owed)
	if initial: return
	var ack: Variant = data.get("ack")
	if waiting_update and ack==sent_update:
		waiting_update = false
		var next := Progress.merge(quests,pending_quests,Progress.capture(world))
		Progress.apply(world,next if Progress.valid(world,next,world.day) else quests)
		accepted_quests = quests
		apply_reward(data.get("award",{}))
		if data.get("saved",false)==true: world.show_notice("Co-op saved on the host")
		if leaving and data.get("final",false)==true: finish_leave()
	elif not waiting_update:
		var next := Progress.merge(quests,accepted_quests,Progress.capture(world))
		Progress.apply(world,next if Progress.valid(world,next,world.day) else quests)
		accepted_quests = quests

func follows_local_dog() -> bool:
	return not playing() or dog_leader == (2 if is_guest() else 1)

func sync_dog(position: Variant):
	if position is Vector3 and position.is_finite() and absf(position.x)<=world.MAP_HALF_WIDTH \
		and absf(position.z)<=world.MAP_HALF_DEPTH and absf(position.y)<=50.0:
		world.town_activities.dog.position = position

func apply_reward(award: Dictionary):
	if award.is_empty(): return
	world.recycling_cash += float(award.cash)/100.0
	world.town_economy.outfits |= int(award.outfits)
	world.neith.shards = mini(world.neith.SHARD_LIMIT,world.neith.shards+int(award.shards))
	if award.souvenirs>0:
		world.town_activities.state.hunt_prizes += award.souvenirs
		world.town_activities.state.hunt_display = true
		world.lot.rebuild()

func valid_property(home: Variant) -> bool:
	if not home is Dictionary or not home.get("tent") is bool or not home.get("fixtures") is int or not home.get("canvas") is int \
		or not home.get("lantern_on",true) is bool:
		return false
	var installed: Variant = home.get("installed")
	return home.fixtures in range(4) and home.canvas in range(world.interior_palette.size()) and installed is Dictionary \
		and world.valid_house_account({"house_owned":installed.values(),"house_installed":installed})

func player_pose() -> PackedByteArray:
	var pose := PackedByteArray()
	pose.resize(Session.POSE_SIZE)
	pose[0] = Session.VERSION
	pose[1] = Session.POSE
	var at: Vector3 = world.alien.position
	pose.encode_float(2,at.x)
	pose.encode_float(6,at.y)
	pose.encode_float(10,at.z)
	pose.encode_float(14,wrapf(world.alien.rotation.y,-PI,PI))
	pose[18] = world.appearance_preset
	var colors: Array = world.appearance_colors()
	for i in range(colors.size()):
		pose[19+i] = colors[i]
	pose[24] = world.hat_equipped+1
	pose.encode_u32(Session.POSE_SEQUENCE_OFFSET,sent_sequence)
	pose.encode_float(Session.POSE_VELOCITY_OFFSET,local_velocity.x)
	pose.encode_float(Session.POSE_VELOCITY_OFFSET+4,local_velocity.y)
	pose[Session.POSE_ZONE_OFFSET] = player_zone()
	return pose

func update_remote(delta: float):
	var pose := session.remote_pose
	if pose.is_empty():
		return
	var at := Vector3(pose.decode_float(2),pose.decode_float(6),pose.decode_float(10))
	var angle := pose.decode_float(14)
	var velocity := Vector2(pose.decode_float(Session.POSE_VELOCITY_OFFSET),pose.decode_float(Session.POSE_VELOCITY_OFFSET+4))
	if not at.is_finite() or not is_finite(angle) or absf(angle) > TAU or not velocity.is_finite() or velocity.length_squared() > 81.1:
		return
	var zone := pose[Session.POSE_ZONE_OFFSET]
	if zone == 0 or zone != player_zone():
		remote.hide()
		return
	if zone == 1 and (absf(at.x)>world.MAP_HALF_WIDTH or absf(at.z)>world.MAP_HALF_DEPTH or absf(at.y)>50.0):
		return
	if zone >= 2:
		var room: Node3D = world.business_rooms[world.active_business]
		if world.active_business==world.RUINS_CATACOMBS:
			if not world.adventure.ruins.catacombs.valid_remote(at): return
		elif at.distance_to(room.position)>42.0 and at.distance_to(world.mall_room.position)>42.0: return
	var look := pose.slice(18,25)
	if remote_look != look:
		for child in remote.get_children():
			remote.remove_child(child)
			child.queue_free()
		remote.remove_meta("gobkit_character")
		remote.remove_meta("gobkit_model")
		remote_character = null
		remote_art = null
		if not dress_remote(look): return
		remote_look = look
	if not remote.visible:
		remote.position = at
		remote.rotation.y = angle
		remote.show()
	var age := float(Time.get_ticks_msec()-session.pose_arrived_at)*.001
	var prediction := minf(age,MAX_PREDICTION)
	var target := at+Vector3(velocity.x,0,velocity.y)*prediction
	if zone==1:
		target.x = clampf(target.x,-world.MAP_HALF_WIDTH,world.MAP_HALF_WIDTH)
		target.z = clampf(target.z,-world.MAP_HALF_DEPTH,world.MAP_HALF_DEPTH)
	elif world.active_business==world.RUINS_CATACOMBS:
		var ruins = world.adventure.ruins.catacombs
		target = ruins.room.position+ruins.walk(at-ruins.room.position,target-at)
	var blend := 1.0-exp(-delta*24.0)
	remote.position = at if remote.position.distance_squared_to(at) > TELEPORT_DISTANCE_SQUARED else remote.position.lerp(target,blend)
	remote.rotation.y = lerp_angle(remote.rotation.y,angle,blend)
	var speed := velocity.length() if age <= REMOTE_IDLE_AFTER else 0.0
	if remote_character:
		remote_character.animate_at_speed(delta,speed)
	elif remote_art:
		var moving := speed > .08
		remote_stride += delta*speed*3.0
		world.animate_walking_pose(remote,sin(remote_stride)*.65 if moving else 0.0)
		remote_art.animate(delta,remote_stride,moving)

func dress_remote(look: PackedByteArray) -> bool:
	var model := dress_avatar(remote,look,"Player 2" if session.hosting else "Player 1")
	if model.is_empty(): return false
	remote_character = model.rig
	remote_art = model.art
	if remote_character: remote_character.set_process(false)
	return true

func dress_avatar(actor: Node3D, look: PackedByteArray, caption: String) -> Dictionary:
	var preset := look[0]
	var hat := look[6]-1
	if preset >= Appearance.PRESETS.size() or hat >= world.hat_names.size():
		return {}
	var colors: Array[Color] = []
	for i in range(Appearance.COLORS.size()):
		if look[1+i] >= Appearance.COLORS[i].size():
			return {}
		colors.append(Appearance.COLORS[i][look[1+i]])
	var character: GobkitCast.Character = world.gobkit_cast.dress(actor,"player",preset)
	var art: PlayerArt
	var hat_mount: Node3D
	if character:
		character.set_wardrobe(colors)
		hat_mount = character.hat_mount
	else:
		art = PlayerArt.new()
		var design := art.build(actor,world.character_art)
		for i in range(colors.size()):
			for part: MeshInstance3D in design.parts[i]:
				part.material_override.albedo_color = colors[i]
		hat_mount = art.head
	if hat >= 0:
		var hat_node := Node3D.new()
		hat_mount.add_child(hat_node)
		if not character:
			hat_node.position = Vector3(-.006,.257,-.018)
		world.make_hat(hat_node,hat)
	var nameplate := Label3D.new()
	nameplate.text = caption
	nameplate.position.y = 2.18
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.font_size = 32
	nameplate.pixel_size = .006
	nameplate.modulate = Color("#fff1d1")
	nameplate.outline_modulate = Color("#382a22")
	nameplate.outline_size = 8
	actor.add_child(nameplate)
	return {"rig":character,"art":art}
