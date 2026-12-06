extends RefCounted

const Areas := preload("res://OuterAreas.gd")
const NAMES := ["Inez","Reed","Nell","Silas","Orla","Hollis","Iona","Tansy"]
const HOLLIS := Areas.HOLLIS_HOME
const PORCH := Areas.BOG_HOMES[HOLLIS]+Vector3(0,0,3.88)
const HOLLIS_ACCOUNT := "The night it started, I sat on this porch and counted the lamps go out. Two men in black coats unlocked the storm gate. One called it Graywater. White mist came out of the pipe before it reached the water.\n\nWe boarded up the houses when they started asking who’d seen lights fall from the sky. This morning I could see my bottom step again. I pulled the boards myself."
enum Mood { HOME, OUTBOUND, OUTSIDE, RETURNING }

var world: Node3D
var rng := RandomNumberGenerator.new()
var residents: Array[Dictionary] = []
var porch_day := 0
var hollis_heard := false

func setup(game: Node3D):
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

func updates(delta: float):
	if world.alien.position.x<79.0 or world.alien.position.z> -55.0:
		return
	for i in range(residents.size()):
		if i==HOLLIS: continue
		update_resident(residents[i],delta,i%4==0 or not world.adventure.chapters.fog_active())
	refresh_porch()

func update_resident(resident: Dictionary, delta: float, allowed_out: bool):
	var person: Node3D = resident.person
	var open_hours: bool = allowed_out and world.day_time<world.CIVILIAN_EVENING
	var gap: float = person.position.distance_to(world.alien.position)
	match resident.state:
		Mood.HOME:
			if not open_hours: return
			resident.timer -= delta
			if resident.timer<=0.0 and gap>4.0:
				person.show()
				resident.state = Mood.OUTBOUND
		Mood.OUTBOUND, Mood.OUTSIDE:
			if not open_hours or gap<5.75:
				resident.state = Mood.RETURNING
				return
			if resident.state==Mood.OUTBOUND:
				if world.walk_npc(person,resident.spot,delta,1.85):
					resident.state = Mood.OUTSIDE
					resident.timer = rng.randf_range(9.0,19.0)
			else:
				resident.timer -= delta
				if resident.timer<=0.0: resident.state = Mood.RETURNING
		Mood.RETURNING:
			if world.walk_npc(person,resident.door,delta,3.75):
				person.position = resident.door
				person.hide()
				resident.state = Mood.HOME
				resident.timer = rng.randf_range(10.0,24.0)

func reset():
	for i in range(residents.size()):
		var resident := residents[i]
		resident.person.position = resident.door
		resident.person.hide()
		resident.state = Mood.HOME
		resident.timer = 2.0+i*3.0

func record_pump_shutdown():
	if porch_day==0: porch_day = world.day+1

func porch_open() -> bool:
	return porch_day>0 and world.day>=porch_day

func refresh_porch():
	var opened := porch_open()
	for plank in world.outer_areas.hollis_boards: plank.visible = not opened
	var person: Node3D = residents[HOLLIS].person
	person.position = PORCH+Vector3(-.82,.13,-.57)
	person.rotation.y = .15
	person.visible = opened and world.day_time<world.CIVILIAN_EVENING

func porch_action() -> String:
	if not porch_open() or world.day_time>=world.CIVILIAN_EVENING or not world.technology.outdoor_safe(): return ""
	return "Talk to Hollis" if world.alien.position.distance_to(PORCH)<1.55 else ""

func talk_to_hollis():
	if porch_action().is_empty(): return
	hollis_heard = true
	world.adventure.casebook.clear_location(PORCH)
	show_hollis_account()

func show_hollis_account():
	if not hollis_heard: return
	var ui = world.technology
	ui.open_panel("Hollis’s account","Eastbank • Saved to the PDA",HOLLIS_ACCOUNT)
	ui.widen_note()
	ui.add_choice("Back to Operation Graywater",world.area51.read_fog_account)
	ui.add_choice("Close",ui.close_panel)

func map_porch():
	if porch_open(): world.adventure.casebook.pin_location(PORCH,"Hollis’s porch")

func witness_snapshot() -> Dictionary:
	return {"porch_day":porch_day,"heard":hollis_heard}

func valid_witness(data: Variant, day: int) -> bool:
	if not data is Dictionary: return false
	var opens: Variant = data.get("porch_day",0)
	var heard: Variant = data.get("heard",false)
	return opens is int and opens in range(day+2) and heard is bool and (not heard or (opens>0 and opens<=day))

func restore_witness(data: Dictionary, bypass_done: bool):
	porch_day = data.get("porch_day",world.day if bypass_done else 0) if bypass_done else 0
	hollis_heard = porch_day>0 and data.get("heard",false)
	refresh_porch()
