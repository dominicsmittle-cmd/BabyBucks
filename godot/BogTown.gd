extends RefCounted

const Areas := preload("res://OuterAreas.gd")
const NAMES := ["Inez","Reed","Nell","Silas","Orla","Hollis","Iona","Tansy"]
const OFFER_PRICE := 1.25
enum Mood { HOME, OUTBOUND, OUTSIDE, OPEN, RETURNING }

var world: Node3D
var rng := RandomNumberGenerator.new()
var residents: Array[Dictionary] = []
var refusals := 0
var trade: Button
var nearby := -1

func setup(game: Node3D, root: Control):
	world = game
	rng.randomize()
	for i in range(Areas.BOG_HOMES.size()):
		var house: Vector3 = Areas.BOG_HOMES[i]
		var door := house+Vector3(0,0,2.28)
		var spot := house+Vector3(1.4 if i%2==0 else -1.4,0,7.7)
		var person := Node3D.new()
		world.add_child(person)
		world.build_cozy_person(person,[Color("#526a61"),Color("#6f6262"),Color("#717357"),Color("#566470")][i%4])
		person.position = door
		person.hide()
		var sign := Label3D.new()
		sign.text = NAMES[i]
		sign.font_size = 32
		sign.pixel_size = .01
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.position.y = 2.0
		person.add_child(sign)
		residents.append({"person":person,"door":door,"spot":spot,"state":Mood.HOME,"timer":2.0+i*3.0})

	trade = make_button(root,-257.0)
	trade.text = "Buy odd trinket • $1.25"
	trade.pressed.connect(buy)

func make_button(root: Control, bottom: float) -> Button:
	var button := Button.new()
	root.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position += Vector2(-299,bottom)
	button.size = Vector2(278,57)
	button.add_theme_font_size_override("font_size",18)
	button.hide()
	return button

func hide_actions():
	nearby = -1
	trade.hide()

func can_interact() -> bool:
	return not world.at_home_mode and not world.emergency_active and not world.jailed and not world.police_escort and world.active_business<0

func updates(delta: float):
	if world.alien.position.x<79.0 or world.alien.position.z> -55.0:
		hide_actions()
		return
	for resident in residents: update_resident(resident,delta)
	update_actions()

func update_resident(resident: Dictionary, delta: float):
	var person: Node3D = resident.person
	var open_hours: bool = world.day_time<world.CIVILIAN_EVENING
	var gap: float = person.position.distance_to(world.alien.position)
	match resident.state:
		Mood.HOME:
			if not open_hours: return
			resident.timer -= delta
			if resident.timer<=0.0 and gap>4.0:
				person.show()
				resident.state = Mood.OUTBOUND
		Mood.OUTBOUND, Mood.OUTSIDE:
			if not open_hours:
				resident.state = Mood.RETURNING
				return
			if gap<5.75 and can_interact():
				if refusals>=4 or rng.randf()<.24:
					refusals = 0
					resident.state = Mood.OPEN
					resident.timer = 19.0
					var look: Vector3 = world.alien.position-person.position
					person.rotation.y = atan2(look.x,look.z)
				else:
					refusals += 1
					resident.state = Mood.RETURNING
			elif resident.state==Mood.OUTBOUND:
				if world.walk_crate_customer(person,resident.spot,delta,1.85):
					resident.state = Mood.OUTSIDE
					resident.timer = rng.randf_range(9.0,19.0)
			else:
				resident.timer -= delta
				if resident.timer<=0.0: resident.state = Mood.RETURNING
		Mood.OPEN:
			resident.timer -= delta
			if not open_hours or resident.timer<=0.0 or gap>11.0: resident.state = Mood.RETURNING
		Mood.RETURNING:
			if world.walk_crate_customer(person,resident.door,delta,3.75):
				person.position = resident.door
				person.hide()
				resident.state = Mood.HOME
				resident.timer = rng.randf_range(10.0,24.0)

func update_actions():
	nearby = -1
	if not can_interact():
		hide_actions()
		return
	var closest := 3.15
	for i in range(residents.size()):
		var resident := residents[i]
		if resident.state!=Mood.OPEN: continue
		var distance: float = world.alien.position.distance_to(resident.person.position)
		if distance<closest:
			nearby = i
			closest = distance
	if nearby<0:
		hide_actions()
		return
	trade.visible = world.eastbank_trade_day!=world.day
	trade.disabled = world.recycling_cash<OFFER_PRICE

func buy():
	update_actions()
	if nearby<0 or not trade.visible or trade.disabled: return
	world.recycling_cash -= OFFER_PRICE
	world.eastbank_trade_day = world.day
	world.add_crate_stock(2,1,OFFER_PRICE)
	notice("Odd trinket added to your resale stock")
	update_actions()

func notice(words: String):
	world.recycle_notice = words
	world.recycle_notice_time = 7.0

func reset():
	refusals = 0
	for i in range(residents.size()):
		var resident := residents[i]
		resident.person.position = resident.door
		resident.person.hide()
		resident.state = Mood.HOME
		resident.timer = 2.0+i*3.0
	hide_actions()
