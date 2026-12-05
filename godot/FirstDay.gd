extends RefCounted

const Shop := preload("res://ShopLife.gd")
const BOX_SPOTS := [Vector3(-2.7,0,-.95), Vector3(2.8,0,.45), Vector3(-1.65,0,2.85)]
const BOX_RANGE := 1.35
const UNAVAILABLE := -2
const AVAILABLE := -1
const ALL_BOXES := 0b111
const PAY_CENTS := 400
const DOORMAT := 30

var world: Node3D
var boxes: Array[Node3D] = []
var progress := AVAILABLE

func setup(game: Node3D, room: Node3D):
	world = game
	for at: Vector3 in BOX_SPOTS:
		var crate := Node3D.new()
		room.add_child(crate)
		crate.position = at
		world.room_piece(crate,Vector3(0,.21,0),Vector3(.61,.42,.51),Color("#bc8557"))
		world.room_piece(crate,Vector3(0,.43,0),Vector3(.13,.025,.52),Color("#f8d8a3"))
		boxes.append(crate)
	refresh_boxes()

func available() -> bool:
	return world.starter_home and progress==AVAILABLE

func active() -> bool:
	return progress>=0 and progress<ALL_BOXES

func suggest_doormat() -> bool:
	return progress==ALL_BOXES and not world.house_owned.has(DOORMAT)

func begin():
	if not available() or world.active_business!=Shop.Venue.HOUSE_CO or not world.home_computer_open \
		or not world.shop_life.near_counter(): return
	progress = 0
	world.close_shop_computer()
	refresh_boxes()
	world.technology.robot.remind("Stack the three boxes around House Co. I’ll pay you $4.", "Ellis")

func nearby_box() -> int:
	if not active() or world.active_business!=Shop.Venue.HOUSE_CO or world.home_computer_open: return -1
	var nearest := -1
	var distance := BOX_RANGE*BOX_RANGE
	for i in range(boxes.size()):
		if progress & (1<<i): continue
		var candidate: float = world.alien.position.distance_squared_to(boxes[i].global_position)
		if candidate < distance:
			nearest = i
			distance = candidate
	return nearest

func boxes_stacked() -> int:
	var count := 0
	for i in range(boxes.size()):
		if progress & (1<<i): count += 1
	return count

func stack_box():
	var index := nearby_box()
	if index<0: return
	progress |= 1<<index
	refresh_boxes()
	if progress!=ALL_BOXES:
		world.show_notice("Boxes stacked  %d/%d" % [boxes_stacked(),boxes.size()])
		return
	world.recycling_cash = (world.cash_cents()+PAY_CENTS)/100.0
	var life = world.resident_life
	var earned: bool = life.earn_in(life.Reputation.area_at(world.alien_home),2)
	var notice := "Job done • $4.00"
	if earned: notice += " • Word spreads by tomorrow"
	world.technology.robot.remind(notice+"\nThe striped doormat is $3 at my counter.", "Ellis")

func refresh_boxes():
	for i in range(boxes.size()):
		boxes[i].visible = active() and (progress & (1<<i))==0

func restore(saved: int):
	progress = saved
	refresh_boxes()
