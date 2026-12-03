extends ColorRect

signal finished(won: bool)
signal closed

const ThemeStyle := preload("res://CozyTheme.gd")
const SWAPS := [5, 7, 9]
const SWAP_TIME := [.52, .39, .29]
const PAIRS := [Vector2i(0, 1), Vector2i(1, 2), Vector2i(0, 2)]
const PEEK_TIME := 1.30

enum Stage { READY, PEEK, SHUFFLE, PICK, RESULT }

class ShellCup extends Button:
	var lift := 0.0:
		set(value):
			lift = value
			queue_redraw()

	func _draw():
		draw_set_transform(Vector2(0,-lift))
		var body := PackedVector2Array([
			Vector2(18,20),Vector2(62,20),Vector2(74,68),Vector2(68,74),
			Vector2(12,74),Vector2(6,68)])
		draw_colored_polygon(body,Color("#9d4438"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(24,24),Vector2(39,24),Vector2(37,69),Vector2(13,69)]),Color("#c86850"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(8,61),Vector2(72,61),Vector2(74,68),Vector2(6,68)]),Color("#e5ab71"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(18,20),Vector2(23,16),Vector2(57,16),Vector2(62,20)]),Color("#e69268"))
		body.append(body[0])
		draw_polyline(body,Color("#542e28"),2.0,true)

var rng := RandomNumberGenerator.new()
var cups: Array[ShellCup] = []
var felt: Control
var ball: Panel
var title: Label
var status: Label
var next_button: Button
var stage := Stage.READY
var slots := [0, 1, 2]
var ball_cup := 0
var swap_pair := Vector2i.ZERO
var previous_pair := -1
var direction := 1.0
var swaps_left := 0
var elapsed := 0.0
var round_index := 0
var inmate := ""
var practice := false
var can_replay := false
var round_won := false

func build():
	rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#171d24b8")
	z_index = 20
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	card.theme = ThemeStyle.make()
	var body := VBoxContainer.new()
	card.add_child(body)
	body.add_theme_constant_override("separation",9)
	title = Label.new()
	body.add_child(title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",24)
	status = Label.new()
	body.add_child(status)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size",17)
	var tray := PanelContainer.new()
	body.add_child(tray)
	tray.add_theme_stylebox_override("panel",ThemeStyle.surface(Color("#2b594c"),Color("#a2795c"),14,0))
	felt = Control.new()
	felt.custom_minimum_size = Vector2(402,160)
	tray.add_child(felt)
	ball = Panel.new()
	ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ball.size = Vector2(20,20)
	ball.add_theme_stylebox_override("panel",ThemeStyle.surface(Color("#ffd567"),Color("#775121"),10,0))
	felt.add_child(ball)
	var plain := StyleBoxEmpty.new()
	for i in range(3):
		var cup := ShellCup.new()
		felt.add_child(cup)
		cup.size = Vector2(80,82)
		for key in ["normal","hover","pressed","disabled"]:
			cup.add_theme_stylebox_override(key,plain)
		cup.add_theme_stylebox_override("focus",ThemeStyle.surface(Color.TRANSPARENT,Color("#ffd567"),10,0))
		cup.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cup.pressed.connect(pick.bind(i))
		cups.append(cup)
	var footer := HBoxContainer.new()
	body.add_child(footer)
	footer.add_theme_constant_override("separation",8)
	var close_button := footer_button(footer,"Back to cell")
	close_button.pressed.connect(func(): closed.emit())
	next_button = footer_button(footer,"Start round")
	next_button.pressed.connect(continue_game)
	hide()

func footer_button(parent: Control, caption: String) -> Button:
	var button := Button.new()
	parent.add_child(button)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 48
	button.text = caption
	return button

func reset_game(name_text: String, for_practice: bool):
	inmate = name_text
	practice = for_practice
	round_index = 0
	prepare_round()

func prepare_round():
	stage = Stage.READY
	slots = [0, 1, 2]
	previous_pair = -1
	elapsed = 0.0
	round_won = false
	ball.hide()
	layout_cups()
	set_picking(false)
	title.text = "%s   •   Round %d of %d" % ["Practice" if practice else "Cup and ball",round_index+1,SWAPS.size()]
	status.text = "Follow the ball as %s swaps the cups." % inmate
	next_button.text = "Start round"
	next_button.show()

func continue_game():
	if stage==Stage.RESULT:
		if round_won and round_index+1<SWAPS.size():
			round_index += 1
		elif can_replay:
			round_index = 0
		else:
			return
		prepare_round()
	if stage!=Stage.READY: return
	stage = Stage.PEEK
	elapsed = 0.0
	ball_cup = rng.randi_range(0,2)
	ball.position = cup_position(ball_cup)+Vector2(30,47)
	ball.show()
	status.text = "Watch where the ball starts."
	next_button.hide()

func step(delta: float):
	match stage:
		Stage.PEEK:
			elapsed = minf(PEEK_TIME,elapsed+delta)
			cups[ball_cup].lift = 47.0*smoothstep(0.0,.20,elapsed)*(1.0-smoothstep(.91,PEEK_TIME,elapsed))
			if elapsed>=PEEK_TIME:
				ball.hide()
				swaps_left = SWAPS[round_index]
				status.text = "Keep your eyes on that cup."
				begin_swap()
		Stage.SHUFFLE:
			elapsed += delta
			var time: float = SWAP_TIME[round_index]
			var t := clampf(elapsed/time,0.0,1.0)
			var arc := sin(t*PI)*direction*23.0
			var start := cup_position(swap_pair.x)
			var end := cup_position(swap_pair.y)
			cups[slots[swap_pair.x]].position = start.lerp(end,t)+Vector2(0,arc)
			cups[slots[swap_pair.y]].position = end.lerp(start,t)-Vector2(0,arc)
			if t<1.0: return
			var left: int = slots[swap_pair.x]
			slots[swap_pair.x] = slots[swap_pair.y]
			slots[swap_pair.y] = left
			layout_cups()
			swaps_left -= 1
			if swaps_left>0:
				begin_swap()
			else:
				stage = Stage.PICK
				status.text = "Tap the cup hiding the ball."
				set_picking(true)
		Stage.RESULT:
			elapsed = minf(.28,elapsed+delta)
			cups[ball_cup].lift = 47.0*smoothstep(0.0,.28,elapsed)

func begin_swap():
	stage = Stage.SHUFFLE
	elapsed = 0.0
	previous_pair = rng.randi_range(0,2) if previous_pair<0 else (previous_pair+rng.randi_range(1,2))%PAIRS.size()
	swap_pair = PAIRS[previous_pair]
	direction = -1.0 if rng.randf()<.5 else 1.0
	cups[slots[swap_pair.x]].z_index = 2 if direction>0.0 else 1
	cups[slots[swap_pair.y]].z_index = 1 if direction>0.0 else 2

func cup_position(slot: int) -> Vector2:
	return Vector2(37.0+slot*124.0,53.0)

func layout_cups():
	for slot in range(3):
		var cup := cups[slots[slot]]
		cup.position = cup_position(slot)
		cup.lift = 0.0
		cup.z_index = 0

func set_picking(enabled: bool):
	for cup in cups:
		cup.disabled = not enabled
		cup.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE

func pick(cup_id: int):
	if stage!=Stage.PICK: return
	stage = Stage.RESULT
	elapsed = 0.0
	set_picking(false)
	ball.position = cup_position(slots.find(ball_cup))+Vector2(30,47)
	ball.show()
	round_won = cup_id==ball_cup
	if round_won and round_index+1<SWAPS.size():
		status.text = "You found it. The next shuffle is faster."
		next_button.text = "Next round"
		next_button.show()
	else:
		finished.emit(round_won)

func show_result(words: String, replay_caption: String = ""):
	status.text = words
	can_replay = not replay_caption.is_empty()
	next_button.text = replay_caption
	next_button.visible = can_replay
