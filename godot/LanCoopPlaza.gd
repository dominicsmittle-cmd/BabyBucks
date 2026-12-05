extends RefCounted

const Plaza := preload("res://CommunityPlaza.gd")
const Market := preload("res://WeeklyMarket.gd")
const HEADER_SIZE := 9
const ACTOR_SIZE := 12
const SIZE := HEADER_SIZE+4*ACTOR_SIZE
const RAIN_FLAG := 128

var world: Node3D
var displays: Array[Node3D] = []
var actors: Array[Node3D] = []
var solo_displays: Array[bool] = []
var solo_actor_transforms: Array[Transform3D] = []
var hidden_solo_nodes: Array[Node3D] = []

func setup(game: Node3D):
	world = game
	var market: Market = world.weekly_market
	displays.assign([market.stalls,market.order_stall,market.board_status])
	actors.assign(market.shoppers+[world.plaza_merchant.stand])
	displays.append_array(actors)

func snapshot() -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(SIZE)
	data.encode_u32(0,world.day)
	data.encode_float(4,world.day_time)
	var flags := RAIN_FLAG if world.rain_today else 0
	for i in range(displays.size()):
		if displays[i].visible:
			flags |= 1<<i
	data[8] = flags
	for i in range(actors.size()):
		var actor := actors[i]
		var offset := HEADER_SIZE+i*ACTOR_SIZE
		data.encode_float(offset,actor.position.x)
		data.encode_float(offset+4,actor.position.z)
		data.encode_float(offset+8,wrapf(actor.rotation.y,-PI,PI))
	return data

static func valid_snapshot(data: PackedByteArray) -> bool:
	if data.size() != SIZE or data.decode_u32(0) == 0:
		return false
	var time := data.decode_float(4)
	if not is_finite(time) or time < 0.0 or time > 150.0:
		return false
	for offset in range(HEADER_SIZE,SIZE,ACTOR_SIZE):
		var at := Vector2(data.decode_float(offset),data.decode_float(offset+4))
		var angle := data.decode_float(offset+8)
		if not at.is_finite() or absf(at.x) > 35.0 or absf(at.y) > 85.0 or not is_finite(angle) or absf(angle) > TAU:
			return false
	return true

func enter(data: PackedByteArray):
	var market: Market = world.weekly_market
	for i in range(displays.size()):
		solo_displays.append(displays[i].visible)
		displays[i].visible = (data[8] & (1<<i)) != 0
	for i in range(actors.size()):
		var actor := actors[i]
		solo_actor_transforms.append(actor.transform)
		var offset := HEADER_SIZE+i*ACTOR_SIZE
		actor.position = Vector3(data.decode_float(offset),0.0,data.decode_float(offset+4))
		actor.rotation.y = data.decode_float(offset+8)
	market.coop_display = true
	world.rain_mesh.visible = (data[8] & RAIN_FLAG) != 0
	world.update_daylight(data.decode_float(4))
	var plaza_and_sidewalk := Plaza.AREA.grow(2.0)
	# Outings can put solo household members in the shared plaza when a room starts.
	for node: Node3D in world.litter+world.local_residents:
		var at := Vector2(node.position.x,node.position.z)
		if node.visible and plaza_and_sidewalk.has_point(at):
			hidden_solo_nodes.append(node)
			node.hide()

func leave():
	var market: Market = world.weekly_market
	market.coop_display = false
	for i in range(displays.size()):
		displays[i].visible = solo_displays[i]
	for i in range(actors.size()):
		actors[i].transform = solo_actor_transforms[i]
	for node in hidden_solo_nodes:
		if is_instance_valid(node): node.show()
	solo_displays.clear()
	solo_actor_transforms.clear()
	hidden_solo_nodes.clear()
