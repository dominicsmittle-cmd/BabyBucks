extends RefCounted

const Plaza := preload("res://CommunityPlaza.gd")
const Market := preload("res://WeeklyMarket.gd")
const OPEN := 25.0
const CLOSE := 68.75
const TRAVEL := 2.4
const ENTRY := Vector3(-20.0,0,61.65)
const TURN := Vector3(-15.8,0,63.25)
var world: Node3D
var stand: Node3D

func setup(game: Node3D):
	world = game
	stand = Node3D.new()
	stand.name = "TravelingMerchant"
	world.add_child(stand)
	var cart := Node3D.new()
	stand.add_child(cart)
	cart.position = Vector3(.9,0,.65)
	var wood := Color("#987555")
	var purple := Color("#6f658d")
	world.room_piece(cart,Vector3(0,.62,0),Vector3(2.1,.75,1.18),wood)
	world.room_piece(cart,Vector3(0,1.01,0),Vector3(2.22,.15,1.28),Color("#d2ac78"))
	for x in [-.82,.82]:
		world.room_piece(cart,Vector3(x,1.29,.49),Vector3(.12,1.55,.12),wood)
		world.ball(Vector3(x,.29,-.61),Vector3(.68,.68,.17),Color("#45504e"),cart)
		world.ball(Vector3(x,.29,.61),Vector3(.68,.68,.17),Color("#45504e"),cart)
	for i in range(7):
		var stripe: Color = purple if i%2==0 else Color("#e5d6aa")
		world.room_piece(cart,Vector3(-.9+i*.30,2.07,.22),Vector3(.31,.12,1.28),stripe)
	for i in range(3):
		world.room_piece(cart,Vector3(-.65+i*.60,1.20,.16),Vector3(.42,.23,.40),[purple,Color("#50817a"),Color("#ac704a")][i])
	var person := Node3D.new()
	stand.add_child(person)
	person.position = Vector3(-.68,0,.27)
	world.build_cozy_person(person,Color("#79668f"),null,"market")
	person.rotation.y = PI
	var sign := Label3D.new()
	stand.add_child(sign)
	sign.position = Vector3(.38,2.50,0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = .009
	sign.font_size = 39
	sign.modulate = Color("#ffe4b9")
	sign.text = "ROWE"
	stand.hide()

static func visit_day(day: int) -> bool:
	return day>=2 and (posmod(day-2,3)==0 or Market.market_date(day))

func is_open() -> bool:
	return visit_day(world.day) and world.day_time>=OPEN and world.day_time<CLOSE

func update():
	if not is_instance_valid(stand): return
	var now: float = world.day_time
	stand.visible = visit_day(world.day) and now>=OPEN-TRAVEL and now<CLOSE+TRAVEL
	if not stand.visible: return
	var route := clampf((now-OPEN+TRAVEL)/TRAVEL,0.0,1.0)-clampf((now-CLOSE)/TRAVEL,0.0,1.0)
	stand.position = ENTRY.lerp(TURN,route*2.0) if route<.5 else TURN.lerp(Plaza.MERCHANT,(route-.5)*2.0)
