extends RefCounted

const Areas := preload("res://OuterAreas.gd")
const NAMES := ["Inez","Reed","Nell","Silas","Orla","Hollis","Iona","Tansy"]
enum Mood { HOME, OUTBOUND, OUTSIDE, RETURNING }

var world: Node3D
var rng := RandomNumberGenerator.new()
var residents: Array[Dictionary] = []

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
	for resident in residents: update_resident(resident,delta)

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
