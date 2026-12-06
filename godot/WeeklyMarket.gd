extends RefCounted

const Plaza := preload("res://CommunityPlaza.gd")
const FIRST_DAY := 4
const INTERVAL := 7
const OPEN := 18.75
const CLOSE := 75.0
const BOARD := Plaza.BOARD
const BOOTH := Plaza.BOOTH
const ORDER_STALL := Plaza.ORDER_STALL
const COUNTER_HALF_SIZE := Vector2(1.65,.54)
const SHOPPER_START := [Vector3(17,0,62.8),Vector3(18,0,64.6),Vector3(19.4,0,66.1)]

var world: Node3D
var stalls: Node3D
var pavilion: Node3D
var order_stall: Node3D
var board_status: Label3D
var shoppers: Array[Node3D] = []

func setup(game: Node3D):
	world = game
	board_status = Label3D.new()
	world.add_child(board_status)
	board_status.position = BOARD+Vector3(0,2.52,.86)
	board_status.font_size = 32
	board_status.pixel_size = .008
	board_status.text = "COMMUNITY NOTICE BOARD"
	stalls = Node3D.new()
	stalls.name = "PlazaAwning"
	world.add_child(stalls)
	pavilion = make_stall(BOOTH,Color("#347671"),"PLAZA PAVILION")
	order_stall = make_stall(ORDER_STALL,Color("#b46748"),"INFORMATION")
	for i in range(SHOPPER_START.size()):
		var person := Node3D.new()
		stalls.add_child(person)
		person.position = SHOPPER_START[i]
		world.build_cozy_person(person,[Color("#a9744d"),Color("#467a74"),Color("#ad705d")][i])
		shoppers.append(person)
	update()

func make_stall(at: Vector3, fabric: Color, words: String) -> Node3D:
	var booth := Node3D.new()
	stalls.add_child(booth)
	booth.position = at
	var wood := Color("#896c55")
	var cream := Color("#f1d8ae")
	world.room_piece(booth,Vector3(0,.45,.06),Vector3(2.73,.83,.73),wood)
	world.room_piece(booth,Vector3(0,.883,.06),Vector3(2.9,.12,.91),cream)
	world.room_piece(booth,Vector3(0,.47,-.31),Vector3(2.56,.49,.09),fabric.darkened(.2))
	for side in [-1.0,1.0]:
		world.room_piece(booth,Vector3(side*1.18,1.35,.42),Vector3(.14,2.53,.14),wood)
	for i in range(9):
		var stripe: MeshInstance3D = world.room_piece(booth,Vector3(-1.28+i*.32,2.37,0),Vector3(.33,.14,1.47),fabric if i%2==0 else cream)
		stripe.rotation.x = -.12
		world.room_piece(booth,Vector3(-1.28+i*.32,2.25,-.72),Vector3(.32,.19,.06),fabric if i%2==0 else cream)
	for x in [-.85,.79]:
		world.room_piece(booth,Vector3(x,1.05,.04),Vector3(.49,.25,.37),wood.lightened(.16))
	var label := Label3D.new()
	label.name = "StallSign"
	booth.add_child(label)
	label.position.y = 2.79
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 38
	label.pixel_size = .008
	label.modulate = cream
	label.text = words
	return booth

static func market_date(day: int) -> bool:
	return day>=FIRST_DAY and posmod(day-FIRST_DAY,INTERVAL)==0

static func first_market_on_or_after(day: int) -> int:
	return maxi(FIRST_DAY,day+posmod(FIRST_DAY-day,INTERVAL))

static func market_open_at(day: int, time: float) -> bool:
	return market_date(day) and time>=OPEN and time<CLOSE

func is_open() -> bool:
	return market_open_at(world.day,world.day_time)

func booth_open() -> bool:
	return world.day_time>=OPEN and world.day_time<CLOSE

func blocks_step(point: Vector2, previous: Vector2) -> bool:
	if world==null or point.y<65.05 or point.y>66.65: return false
	if not booth_open(): return false
	return enters_counter(BOOTH,point,previous) or (is_open() and enters_counter(ORDER_STALL,point,previous))

static func enters_counter(at: Vector3, point: Vector2, previous: Vector2) -> bool:
	var center := Vector2(at.x,at.z+.06)
	var counter := Rect2(center-COUNTER_HALF_SIZE,COUNTER_HALF_SIZE*2.0)
	return counter.has_point(point) and not counter.has_point(previous)

func update():
	stalls.visible = booth_open()
	order_stall.visible = is_open()
