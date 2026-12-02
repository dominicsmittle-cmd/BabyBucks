extends RefCounted

const ORIGIN := Vector3(0,0,-210)
const ENTRY := Vector3(0,0,2.25)
const TABLE_SEAT := Vector3(1.9,0,-.7)
const REAR_GATE := Vector3(3.35,0,-3.8)
const GUIDE_ROUTE := [Vector3(3.35,0,-.7),Vector3(3.35,0,-2.9)]
const BOUNDS := Rect2(-4.55,-3.48,9.1,7.15)
const FURNITURE := [Rect2(-4.6,-2.94,1.7,2.8),Rect2(-4.6,.28,1.7,2.8),Rect2(-.95,-1.4,2.0,1.65)]
const CELL_NAMES := ["Milo","Rudy","Dex","Ollie"]
const OUTFITS := [Color("#b97546"),Color("#aa8651"),Color("#779283"),Color("#8a779a")]
const CAUTION := [.40,.67,.28,.52]
const LINES := [[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]
const MAX_LOSSES := 2

var world: Node3D
var room: Node3D
var cellmate: Node3D
var nameplate: Label3D
var gate: Node3D
var exit_sign: Label3D
var action: Button
var wait_button: Button
var overlay: ColorRect
var heading: Label
var message: Label
var close_button: Button
var replay: Button
var tiles: Array[Button] = []
var board: Array[int] = []
var round_over := false
var bot_delay := 0.0
var guide_step := 0

func setup(game: Node3D, root: Control):
	world = game
	build_cell()
	action = action_button(root,"Play Tic-Tac-Toe")
	action.pressed.connect(open_board)
	wait_button = action_button(root,"Serve until 6 AM")
	wait_button.pressed.connect(func():
		if world.jailed and world.jail_losses>=MAX_LOSSES: world.advance_alien_day())
	build_board(root)
	hide_room()

func build_cell():
	room = Node3D.new()
	world.add_child(room)
	room.position = ORIGIN
	var concrete := Color("#637581")
	var iron := Color("#293a48")
	var trim := Color("#a1afb4")
	world.room_piece(room,Vector3(0,-.26,0),Vector3(10.3,.52,8.3),iron)
	for x in range(-2,3):
		for z in range(-2,2):
			var tile_tint := Color("#aeb7bc") if (x+z)%2==0 else Color("#a1abb0")
			world.room_piece(room,Vector3(x*2.0,.015,z*2.0+1.0),Vector3(1.98,.03,1.98),tile_tint)
	world.room_piece(room,Vector3(-1.35,1.1,-3.95),Vector3(7.3,2.2,.2),concrete)
	world.room_piece(room,Vector3(4.65,1.1,-3.95),Vector3(.7,2.2,.2),concrete)
	world.room_piece(room,Vector3(-4.9,1.1,0),Vector3(.22,2.2,8.0),concrete)
	world.room_piece(room,Vector3(4.9,.24,0),Vector3(.22,.48,8.0),concrete)
	world.room_piece(room,Vector3(0,.24,3.95),Vector3(10.0,.48,.22),concrete)
	world.room_piece(room,Vector3(-1.34,.55,-3.82),Vector3(7.2,.13,.03),trim)
	world.room_piece(room,Vector3(-1.35,1.58,-3.83),Vector3(2.2,.68,.08),iron)
	for x in [-2.2,-1.77,-1.34,-.91,-.48]:
		world.room_piece(room,Vector3(x,1.58,-3.76),Vector3(.055,.64,.05),trim)
	for z in [-1.55,1.68]:
		world.room_piece(room,Vector3(-3.74,.19,z),Vector3(1.36,.38,2.38),iron)
		world.room_piece(room,Vector3(-3.74,.41,z),Vector3(1.30,.13,2.30),Color("#d2d7d4"))
		world.room_piece(room,Vector3(-3.74,.51,z-.76),Vector3(.95,.12,.49),Color("#e8e3da"))
		world.room_piece(room,Vector3(-3.74,.51,z+.24),Vector3(1.31,.10,1.38),Color("#637e94"))
	world.room_piece(room,Vector3(0,.36,-.58),Vector3(1.65,.72,1.28),iron)
	world.room_piece(room,Vector3(0,.76,-.58),Vector3(1.86,.14,1.42),Color("#746855"))
	world.room_piece(room,Vector3(0,.84,-.58),Vector3(.73,.025,.73),Color("#d6c39e"))
	for offset in [-.12,.12]:
		world.room_piece(room,Vector3(offset,.859,-.58),Vector3(.024,.012,.68),iron)
		world.room_piece(room,Vector3(0,.859,-.58+offset),Vector3(.68,.012,.024),iron)
	for x in [2.35,4.37]:
		world.room_piece(room,Vector3(x,1.12,-3.9),Vector3(.13,2.24,.21),iron)
	world.room_piece(room,Vector3(3.36,2.23,-3.9),Vector3(2.15,.15,.21),iron)
	gate = Node3D.new()
	room.add_child(gate)
	gate.position = Vector3(4.29,0,-3.88)
	for x in [-1.8,-1.5,-1.2,-.9,-.6,-.3,0.0]:
		world.room_piece(gate,Vector3(x,1.03,0),Vector3(.065,2.06,.09),iron)
	for y in [.18,1.86]:
		world.room_piece(gate,Vector3(-.9,y,0),Vector3(1.88,.09,.13),iron)
	exit_sign = label_3d(room,Vector3(3.35,2.46,-3.9),.012)
	exit_sign.text = "REAR EXIT"
	var bulb := OmniLight3D.new()
	room.add_child(bulb)
	bulb.position = Vector3(0,3.25,.5)
	bulb.omni_range = 12
	bulb.light_energy = 2.5
	bulb.light_color = Color("#fff4de")

func label_3d(parent: Node3D, at: Vector3, pixel_size: float) -> Label3D:
	var label := Label3D.new()
	parent.add_child(label)
	label.position = at
	label.pixel_size = pixel_size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return label

func action_button(root: Control, caption: String) -> Button:
	var button := Button.new()
	root.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position += Vector2(-236,-98)
	button.size = Vector2(214,64)
	button.text = caption
	button.add_theme_font_size_override("font_size",19)
	return button

func box_style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style

func build_board(root: Control):
	overlay = ColorRect.new()
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("#0c1826ca")
	overlay.z_index = 20
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	card.custom_minimum_size.x = 380
	var surface := box_style(Color("#1c303c"),16)
	surface.border_color = Color("#5b7884")
	surface.set_border_width_all(1)
	surface.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel",surface)
	var theme := Theme.new()
	theme.default_font_size = 18
	theme.set_stylebox("normal","Button",box_style(Color("#365263"),8))
	theme.set_stylebox("hover","Button",box_style(Color("#476b7c"),8))
	theme.set_stylebox("pressed","Button",box_style(Color("#537887"),8))
	theme.set_stylebox("disabled","Button",box_style(Color("#263f4c"),8))
	theme.set_color("font_disabled_color","Button",Color("#f4d397"))
	card.theme = theme
	var body := VBoxContainer.new()
	card.add_child(body)
	body.add_theme_constant_override("separation",9)
	heading = Label.new()
	body.add_child(heading)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",23)
	message = Label.new()
	body.add_child(message)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size",16)
	var board_center := CenterContainer.new()
	body.add_child(board_center)
	var grid := GridContainer.new()
	board_center.add_child(grid)
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	for i in range(9):
		var tile := Button.new()
		grid.add_child(tile)
		tile.custom_minimum_size = Vector2(65,60)
		tile.add_theme_font_size_override("font_size",26)
		tile.pressed.connect(play_tile.bind(i))
		tiles.append(tile)
	var footer := HBoxContainer.new()
	body.add_child(footer)
	footer.add_theme_constant_override("separation",8)
	close_button = footer_button(footer,"Back to cell")
	close_button.pressed.connect(close_board)
	replay = footer_button(footer,"Play again")
	replay.pressed.connect(reset_round)

func footer_button(parent: Control, caption: String) -> Button:
	var button := Button.new()
	parent.add_child(button)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 45
	button.text = caption
	return button

func show_room():
	if is_instance_valid(cellmate):
		cellmate.hide()
		cellmate.queue_free()
	cellmate = Node3D.new()
	room.add_child(cellmate)
	cellmate.position = TABLE_SEAT
	cellmate.rotation.y = -.9
	var inmate: int = world.jail_cellmate
	world.build_cozy_person(cellmate,OUTFITS[inmate])
	nameplate = label_3d(cellmate,Vector3(0,1.95,0),.010)
	nameplate.text = CELL_NAMES[inmate]
	guide_step = 0
	gate.rotation.y = 0.0
	exit_sign.modulate = Color("#b7bfc4")
	reset_round()
	overlay.hide()
	room.show()
	frame_camera()
	refresh_actions()

func hide_room():
	room.hide()
	action.hide()
	wait_button.hide()
	overlay.hide()

func frame_camera():
	world.view_camera.size = 10.8
	world.view_camera.position = ORIGIN+Vector3(4.3,16,19)
	world.view_camera.look_at(ORIGIN+Vector3(0,.35,0))

func update(delta: float):
	if overlay.visible:
		if bot_delay>0.0:
			bot_delay = maxf(0.0,bot_delay-delta)
			if bot_delay==0.0: play_bot()
		return
	var player: Node3D = world.alien
	var p := player.position-ORIGIN
	var camera_basis: Basis = world.view_camera.global_basis
	var right := Vector3(camera_basis.x.x,0,camera_basis.x.z).normalized()
	var back := Vector3(camera_basis.z.x,0,camera_basis.z.z).normalized()
	var motion: Vector2 = (world.stick_vector+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var direction := right*motion.x+back*motion.y
	var next := cell_walk(p,direction*delta*2.7)
	var stride := 0.0
	if next.distance_squared_to(p)>.000001:
		player.rotation.y = atan2(direction.x,direction.z)
		world.alien_stride += delta*9.0
		stride = sin(world.alien_stride)*.65
	player.position = ORIGIN+next
	player.get_node("LeftLeg").rotation.x = stride
	player.get_node("RightLeg").rotation.x = -stride
	world.sync_cozy_arms(player)
	if world.jail_escape_ready:
		lead_to_gate(delta)
		if guide_step==GUIDE_ROUTE.size() and next.z<REAR_GATE.z and absf(next.x-REAR_GATE.x)<.78:
			world.escape_jail()
			return
	refresh_actions()

func cell_walk(p: Vector3, step: Vector3) -> Vector3:
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		var candidate: Vector3 = p+step*axis
		var point := Vector2(candidate.x,candidate.z)
		var at_open_gate: bool = world.jail_escape_ready and guide_step==GUIDE_ROUTE.size() and absf(candidate.x-REAR_GATE.x)<.78 and candidate.z>=-4.25 and candidate.z<=BOUNDS.position.y
		if (BOUNDS.has_point(point) or at_open_gate) and not FURNITURE.any(func(fixture): return fixture.has_point(point)):
			p = candidate
	return p

func lead_to_gate(delta: float):
	if guide_step>=GUIDE_ROUTE.size(): return
	if world.walk_crate_customer(cellmate,GUIDE_ROUTE[guide_step],delta,2.6):
		guide_step += 1
		if guide_step==GUIDE_ROUTE.size():
			gate.rotation.y = -PI/2.0
			exit_sign.modulate = Color("#a9ebbd")

func refresh_actions():
	var available: bool = world.jail_losses<MAX_LOSSES and not world.jail_escape_ready
	action.visible = available and not overlay.visible and world.alien.position.distance_to(ORIGIN+TABLE_SEAT)<2.6
	wait_button.visible = world.jail_losses>=MAX_LOSSES and not overlay.visible
	if world.jail_escape_ready:
		world.alien_status.text = "Jail • Follow %s to the rear exit" % CELL_NAMES[world.jail_cellmate]
	elif world.jail_losses>=MAX_LOSSES:
		world.alien_status.text = "Jail • Serve until 6 AM"
	else:
		world.alien_status.text = "Jail • Challenge %s (%d left)" % [CELL_NAMES[world.jail_cellmate],MAX_LOSSES-world.jail_losses]

func open_board():
	if not world.jailed or not action.visible: return
	overlay.show()
	world.settings_panel.hide()
	world.stop_player_input()
	world.stick_base.hide()
	action.hide()

func close_board():
	overlay.hide()
	world.stick_base.show()
	refresh_actions()

func reset_round():
	board.assign([0,0,0,0,0,0,0,0,0])
	round_over = false
	bot_delay = 0.0
	heading.text = "Tic-Tac-Toe vs %s" % CELL_NAMES[world.jail_cellmate]
	message.text = "Your turn • You play X"
	close_button.text = "Back to cell"
	replay.hide()
	refresh_board()

func refresh_board():
	for i in range(tiles.size()):
		tiles[i].text = ["","X","O"][board[i]]
		tiles[i].disabled = board[i]!=0 or round_over or bot_delay>0.0

func play_tile(index: int):
	if not overlay.visible or round_over or bot_delay>0.0 or board[index]!=0: return
	board[index] = 1
	if not check_round(1):
		bot_delay = .44
		message.text = "%s is thinking…" % CELL_NAMES[world.jail_cellmate]
	refresh_board()

func play_bot():
	var options: Array[int] = []
	for i in range(board.size()):
		if board[i]==0: options.append(i)
	var choice := winning_move(options,2)
	if choice<0 and randf()<CAUTION[world.jail_cellmate]:
		choice = winning_move(options,1)
	if choice<0: choice = options.pick_random()
	board[choice] = 2
	if not check_round(2): message.text = "Your turn • You play X"
	refresh_board()

func winning_move(options: Array[int], mark: int) -> int:
	for index in options:
		board[index] = mark
		var won := has_line(mark)
		board[index] = 0
		if won: return index
	return -1

func has_line(mark: int) -> bool:
	for line in LINES:
		if board[line[0]]==mark and board[line[1]]==mark and board[line[2]]==mark: return true
	return false

func check_round(mark: int) -> bool:
	if has_line(mark):
		round_over = true
		if mark==1:
			world.jail_escape_ready = true
			message.text = "You won. %s knows a way out." % CELL_NAMES[world.jail_cellmate]
			close_button.text = "Follow %s" % CELL_NAMES[world.jail_cellmate]
		else:
			world.jail_losses += 1
			if world.jail_losses==MAX_LOSSES:
				message.text = "Two losses. Your sentence ends at 6 AM."
			else:
				message.text = "%s won. One try left." % CELL_NAMES[world.jail_cellmate]
				replay.show()
	elif not board.has(0):
		round_over = true
		message.text = "Draw • Try again"
		replay.show()
	return round_over
