extends RefCounted

const Session := preload("res://LanCoopSession.gd")
const Menu := preload("res://MenuCard.gd")
const Appearance := preload("res://AppearanceMenu.gd")
const PlayerArt := preload("res://PlayerCharacter.gd")
const GobkitCast := preload("res://GobkitCast.gd")
const NorthsideCliffs := preload("res://NorthsideCliffs.gd")
const SPAWN := Vector3(4,0,63)
const SEND_INTERVAL := 1.0/15.0

var session := Session.new()
var world: Node3D
var root: Control
var menu: Menu
var heading_note: Label
var status: Label
var lobby: VBoxContainer
var room_picker: OptionButton
var address_field: LineEdit
var code_field: LineEdit
var host_button: Button
var join_button: Button
var leave_button: Button
var game_button: Button
var can_start := false
var displayed_rooms: Array = []
var remote: Node3D
var remote_stride := 0.0
var remote_art: PlayerArt
var remote_look := PackedByteArray()
var send_in := 0.0
var solo_transform: Transform3D
var solo_camera: Transform3D
var solo_focus: Vector3
var solo_visibility: Dictionary = {}
var solo_alien_visible := true
var solo_rain_visible := false

func setup(game: Node3D, hud: Control):
	world = game
	root = hud
	game_button = Button.new()
	root.add_child(game_button)
	game_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	game_button.position += Vector2(-181,16)
	game_button.size = Vector2(163,48)
	game_button.text = "Co-op • 2/2"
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
	host_button = menu.button(lobby,"Host a room")
	host_button.pressed.connect(func():
		session.host(Session.local_address())
		if session.state == Session.State.IDLE:
			session.scan()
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
	leave_button = menu.button(body,"Leave room")
	leave_button.pressed.connect(func():
		end_play()
		session.stop()
		if can_start: session.scan()
		refresh_lobby())
	menu.hide()

func open(available: bool):
	can_start = available
	address_field.clear()
	code_field.clear()
	displayed_rooms.clear()
	refresh_rooms()
	world.stop_player_input()
	if can_start: session.scan()
	menu.show()
	refresh_lobby()

func close_menu():
	menu.hide()
	world.stop_player_input()
	if not remote:
		session.stop()

func controls_game() -> bool:
	return menu.visible or is_instance_valid(remote)

func accepts_movement() -> bool:
	return is_instance_valid(remote) and not menu.visible

func tick(delta: float):
	session.tick()
	if session.state == Session.State.PLAYING:
		if not remote:
			begin_play()
		if accepts_movement():
			walk(delta)
		update_remote(delta)
		send_in -= delta
		if send_in <= 0.0:
			send_in = SEND_INTERVAL
			session.send_pose(player_pose())
	elif remote:
		end_play()
		menu.show()
	if menu.visible:
		if can_start and session.state == Session.State.IDLE: session.scan()
		refresh_lobby()

func refresh_lobby():
	lobby.visible = can_start and session.state == Session.State.IDLE
	leave_button.visible = session.state != Session.State.IDLE
	heading_note.text = "Two players on the same Wi-Fi. Meet at Community Plaza and explore together." if can_start else "Head outside and finish your current activity to start co-op."
	match session.state:
		Session.State.HOSTING:
			status.text = "%s\nRoom code  %s\nWi-Fi address  %s" % [
				session.notice if not session.notice.is_empty() else "Waiting for Player 2…",session.code,session.address]
			leave_button.text = "Close room"
		Session.State.JOINING:
			status.text = "Joining the host…"
			leave_button.text = "Cancel"
		Session.State.PLAYING:
			status.text = "Both players are connected."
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

func begin_play():
	menu.hide()
	solo_transform = world.alien.transform
	solo_camera = world.view_camera.transform
	solo_focus = world.camera_focus
	solo_alien_visible = world.alien.visible
	solo_rain_visible = world.rain_mesh.visible
	for control in root.get_children():
		if control in [menu,game_button,world.stick_base] or not control is CanvasItem:
			continue
		solo_visibility[control] = control.visible
		control.hide()
	solo_visibility[world.stick_base] = world.stick_base.visible
	world.alien.show()
	world.stick_base.show()
	game_button.show()
	world.rain_mesh.hide()
	world.update_daylight(37.5)
	var spawn := SPAWN + Vector3(-1.5 if session.hosting else 1.5,0,0)
	world.teleport_player(spawn)
	world.alien.rotation = Vector3.ZERO
	world.follow_player(1.0)
	remote = Node3D.new()
	world.add_child(remote)
	remote.scale = world.alien.scale
	remote.hide()
	send_in = 0.0

func end_play():
	if not remote:
		return
	remote.hide()
	remote.queue_free()
	remote = null
	remote_art = null
	remote_look.clear()
	remote_stride = 0.0
	game_button.hide()
	for control in solo_visibility:
		if is_instance_valid(control):
			control.visible = solo_visibility[control]
	solo_visibility.clear()
	world.alien.transform = solo_transform
	world.alien.visible = solo_alien_visible
	world.view_camera.transform = solo_camera
	world.camera_focus = solo_focus
	world.rain_mesh.visible = solo_rain_visible
	world.update_daylight()
	world.stop_player_input()
	world.animate_walking_pose(world.alien,0.0)

func walk(delta: float):
	var motion: Vector2 = (world.stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var sprinting: bool = world.stick_vector.length() >= (world.SPRINT_RELEASE if world.alien_running else world.SPRINT_START)
	if sprinting != world.alien_running:
		world.alien_running = sprinting
		world.show_sprint_feedback()
	var before: Vector3 = world.alien.position
	if motion.length() > .08:
		var direction: Vector3 = world.walk_direction(motion)
		var next: Vector3 = world.solid_walk(before,direction*(5.5 if sprinting else 2.8)*delta)
		next.x = clampf(next.x,-world.MAP_HALF_WIDTH,world.MAP_HALF_WIDTH)
		next.z = clampf(next.z,-world.MAP_HALF_DEPTH,world.MAP_HALF_DEPTH)
		next.y = world.ground_height(next)
		if not NorthsideCliffs.crossed_ledge(before,next) and not world.water.river_entry(next):
			world.alien.position = next
		world.alien.rotation.y = lerp_angle(world.alien.rotation.y,atan2(direction.x,direction.z),minf(delta*14,1))
	var moving: bool = before.distance_squared_to(world.alien.position) > .000001
	if moving:
		world.alien_stride += delta*(15.0 if sprinting else 9.0)
	world.animate_walking_pose(world.alien,sin(world.alien_stride)*.65 if moving else 0.0)
	if not world.player_character:
		world.player_art.animate(delta,world.alien_stride,moving)
	world.follow_player(delta)

func player_pose() -> PackedByteArray:
	var pose := PackedByteArray()
	pose.resize(Session.POSE_SIZE)
	pose[0] = Session.VERSION
	pose[1] = Session.POSE
	var at: Vector3 = world.alien.position
	pose.encode_float(2,at.x)
	pose.encode_float(6,at.y)
	pose.encode_float(10,at.z)
	pose.encode_float(14,world.alien.rotation.y)
	pose[18] = world.appearance_preset
	var colors: Array = world.appearance_colors()
	for i in range(colors.size()):
		pose[19+i] = colors[i]
	pose[24] = world.hat_equipped+1
	return pose

func update_remote(delta: float):
	var pose := session.remote_pose
	if pose.is_empty():
		return
	var at := Vector3(pose.decode_float(2),pose.decode_float(6),pose.decode_float(10))
	var angle := pose.decode_float(14)
	if not at.is_finite() or not is_finite(angle) or absf(angle) > TAU:
		return
	if absf(at.x) > world.MAP_HALF_WIDTH or absf(at.z) > world.MAP_HALF_DEPTH or absf(at.y) > 50.0:
		return
	var look := pose.slice(18)
	if remote_look.is_empty():
		if not dress_remote(look):
			return
		remote_look = look
		remote.position = at
		remote.rotation.y = angle
		remote.show()
	var before := remote.position
	remote.position = at if before.distance_squared_to(at) > 16.0 else before.lerp(at,minf(delta*14.0,1.0))
	remote.rotation.y = lerp_angle(remote.rotation.y,angle,minf(delta*14.0,1.0))
	if remote_art:
		var moving := before.distance_squared_to(remote.position) > .00001
		if moving: remote_stride += delta*9.0
		world.animate_walking_pose(remote,sin(remote_stride)*.65 if moving else 0.0)
		remote_art.animate(delta,remote_stride,moving)

func dress_remote(look: PackedByteArray) -> bool:
	var preset := look[0]
	var hat := look[6]-1
	if preset >= Appearance.PRESETS.size() or hat >= world.hat_names.size():
		return false
	var colors: Array[Color] = []
	for i in range(Appearance.COLORS.size()):
		if look[1+i] >= Appearance.COLORS[i].size():
			return false
		colors.append(Appearance.COLORS[i][look[1+i]])
	var character: GobkitCast.Character = world.gobkit_cast.dress(remote,"player",preset)
	var hat_mount: Node3D
	if character:
		character.set_wardrobe(colors)
		hat_mount = character.hat_mount
	else:
		remote_art = PlayerArt.new()
		var design := remote_art.build(remote,world.character_art)
		for i in range(colors.size()):
			for part: MeshInstance3D in design.parts[i]:
				part.material_override.albedo_color = colors[i]
		hat_mount = remote_art.head
	if hat >= 0:
		var hat_node := Node3D.new()
		hat_mount.add_child(hat_node)
		if not character:
			hat_node.position = Vector3(-.006,.257,-.018)
		world.make_hat(hat_node,hat)
	var nameplate := Label3D.new()
	nameplate.text = "Player 2" if session.hosting else "Player 1"
	nameplate.position.y = 2.18
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.font_size = 32
	nameplate.pixel_size = .006
	nameplate.modulate = Color("#fff1d1")
	nameplate.outline_modulate = Color("#382a22")
	nameplate.outline_size = 8
	remote.add_child(nameplate)
	return true
