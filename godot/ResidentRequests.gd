extends RefCounted
## Small world objectives generated from what a resident was doing that day.

enum Kind { NOISE, CLEAR_PATH, CHECK_IN, LOST_ITEM, SUPPLIES, CLEANUP }
const ITEMS := ["garden gloves","tool pouch","pencil tin","letter pouch","coin purse","key pouch"]
const PICKUP_RANGE := 1.65
const MAX_SPOTS := 3
const OFFSETS := [Vector3(1.1,0,0),Vector3(-1.1,0,0),Vector3(0,0,1.15),
	Vector3(0,0,-1.15),Vector3(1.7,0,.4),Vector3(-1.7,0,-.4),Vector3(0,0,0)]

var world: Node3D
var props: Array[Node3D] = []

func setup(game: Node3D):
	world = game
	for index in range(MAX_SPOTS):
		var marker := Node3D.new()
		world.add_child(marker)
		var bundle := Node3D.new()
		bundle.name = "Bundle"
		marker.add_child(bundle)
		world.room_piece(bundle,Vector3(0,.17,0),Vector3(.40,.25,.32),Color("#ba8256"))
		world.room_piece(bundle,Vector3(0,.20,.006),Vector3(.095,.28,.35),Color("#edc989"))
		var paper: MeshInstance3D = world.room_piece(marker,Vector3(0,.045,0),Vector3(.45,.022,.33),Color("#fff2cc"))
		paper.name = "Paper"
		paper.rotation.y = float(index)*.36
		var icon := Label3D.new()
		marker.add_child(icon)
		icon.name = "ItemName"
		icon.position.y = .64
		icon.pixel_size = .009
		icon.font_size = 30
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.outline_size = 5
		marker.hide()
		props.append(marker)

func target_count(kind: int) -> int:
	return MAX_SPOTS if kind==Kind.CLEANUP else (1 if kind==Kind.LOST_ITEM else 0)

func place_items(anchor: Vector3, kind: int, variation: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var count := target_count(kind)
	if count==0: return points
	for i in range(OFFSETS.size()):
		var at: Vector3 = anchor+OFFSETS[(i+variation)%OFFSETS.size()]
		if not world.item_ground_is_clear(at) or not walkable_from(anchor,at): continue
		at.y = world.ground_height(at)
		points.append(at)
		if points.size()==count: return points
	return []

func walkable_from(from: Vector3, to: Vector3) -> bool:
	var previous := from
	for i in range(1,7):
		var next := from.lerp(to,float(i)/6.0)
		if not world.can_step_on_land(previous,next): return false
		previous = next
	return true

func marker_name(task: Dictionary) -> String:
	return "Loose paper" if task.kind==Kind.CLEANUP else str(ITEMS[task.item]).capitalize()

func sync(task: Dictionary, searching: bool, outdoors: bool):
	var spots: Array = task.get("spots",[])
	var found: int = task.get("found",0)
	for i in range(props.size()):
		var visible := outdoors and searching and i<spots.size() and not (found&(1<<i))
		var marker := props[i]
		marker.visible = visible
		if visible:
			marker.position = spots[i]
			marker.get_node("ItemName").text = marker_name(task)
			marker.get_node("Paper").visible = task.kind==Kind.CLEANUP
			marker.get_node("Bundle").visible = task.kind!=Kind.CLEANUP

func next_item(task: Dictionary) -> Vector3:
	var spots: Array = task.get("spots",[])
	var found: int = task.get("found",0)
	for i in range(spots.size()):
		if not (found&(1<<i)): return spots[i]
	return Vector3.INF

func nearby_item(task: Dictionary, player: Vector3) -> int:
	var spots: Array = task.get("spots",[])
	var found: int = task.get("found",0)
	for i in range(spots.size()):
		if not (found&(1<<i)) and player.distance_squared_to(spots[i])<PICKUP_RANGE*PICKUP_RANGE 			and world.police_has_sight(player,spots[i]):
			return i
	return -1

func places_valid(task: Dictionary) -> bool:
	var spots: Variant = task.get("spots",[])
	var found: Variant = task.get("found",0)
	var target := target_count(task.kind)
	if not spots is Array or spots.size()!=target or not found is int or found<0 or found>=(1<<target):
		return false
	if target==0: return true
	var item: Variant = task.get("item")
	if not item is int or item not in range(ITEMS.size()): return false
	for i in range(spots.size()):
		var at: Variant = spots[i]
		if not at is Vector3 or not at.is_finite() or absf(at.x)>255.0 or absf(at.z)>195.0 or absf(at.y)>45.0:
			return false
		for j in range(i):
			if spots[j].distance_squared_to(at)<.25: return false
	return true

func title(kind: int) -> String:
	match kind:
		Kind.LOST_ITEM: return "Something left behind"
		Kind.SUPPLIES: return "A parcel for the neighbor"
		Kind.CLEANUP: return "Clear the walkway"
	return "A word with a neighbor"

func reward(kind: int) -> int:
	match kind:
		Kind.LOST_ITEM: return 350
		Kind.SUPPLIES: return 400
		Kind.CLEANUP: return 500
	return 200
