extends RefCounted

# The two blocks between the outer bridges and the loop roads, south of
# Main Street. Keep a narrow clearing for the tent, crater and path.
const SITES := [Vector3(126,0,22),Vector3(-126,0,22)]
const NAMES := ["East lot • Riverside bench","West lot • Cemetery side"]
const Pod := preload("res://EscapePod.gd")
const Catalog := preload("res://HouseCatalog.gd")

var world: Node3D
var home: Vector3
var footprint: Rect2
var tent_position: Vector3
var other: Node3D
var other_bounds := Rect2()
var other_state := {}
var other_lot := -1

func setup(game: Node3D):
	world = game
	home = world.alien_home
	footprint = world.tent_footprint
	tent_position = world.tent.position

static func reserves_tree(at: Vector3, radius: float) -> bool:
	for site in SITES:
		if absf(at.x-site.x)<radius+3.1 and at.z>site.z-radius-2.6 and at.z<site.z+radius+7.4:
			return true
	return false

func move_home(index: int):
	var shift: Vector3 = SITES[index]-Pod.HOLE if index in range(SITES.size()) else Vector3.ZERO
	world.alien_home = home+shift
	world.tent.position = tent_position+shift
	world.tent_footprint = Rect2(footprint.position+Vector2(shift.x,shift.z),footprint.size)
	world.lot.center = Vector3(footprint.get_center().x,0,footprint.get_center().y)+shift
	world.escape_pod.move_surface(shift)

func property(progress: Dictionary) -> Dictionary:
	return {"tent":progress.get("starter_home",false),"fixtures":progress.get("lot_fixtures",0),
		"installed":progress.get("house_installed",{}).duplicate(),"canvas":progress.get("canvas_index",0)}

func show_other(index: int, state: Dictionary):
	if other_lot == index and other_state == state: return
	hide_other()
	if state.is_empty(): return
	other_lot = index
	other_state = state.duplicate(true)
	var shift: Vector3 = SITES[index]-Pod.HOLE if index in range(SITES.size()) else Vector3.ZERO
	other = Node3D.new()
	world.add_child(other)
	other.position = Pod.HOLE+shift
	if not state.tent:
		world.escape_pod.make_crater(other,index>=0)
		other_bounds = Rect2(Vector2(other.position.x,other.position.z)-Pod.OPENING*.72,Pod.OPENING*1.44).grow(.23)
		name_lot(index,2.0)
		return
	var tent := world.tent.duplicate() as Node3D
	other.add_child(tent)
	tent.position = tent_position-Pod.HOLE
	tent.show()
	var meshes := tent.find_children("*","MeshInstance3D",true,false)
	var canvas_index: int = world.tent.find_children("*","MeshInstance3D",true,false).find(world.exterior_canvas)
	if canvas_index in range(meshes.size()):
		var fabric: StandardMaterial3D = world.exterior_canvas_base.duplicate()
		if state.canvas!=0: fabric.albedo_color = world.interior_palette[state.canvas]
		meshes[canvas_index].material_override = fabric
	other_bounds = Rect2(footprint.position+Vector2(shift.x,shift.z),footprint.size).grow(.23)
	var front := footprint.end.y-Pod.HOLE.z
	world.room_piece(other,Vector3(0,.041,front+2.7),Vector3(1.32,.08,5.4),Color("#c4b498"))
	if state.fixtures&1 and not state.installed.has(9):
		for i in range(7):
			world.room_piece(other,Vector3(0,.105,front+1.3+i*.65),Vector3(1.46,.13,.48),Color("#aa9d85"))
	if state.fixtures&2:
		var at := Vector3(-1.24,0,front+1.05)
		world.room_piece(other,at+Vector3(0,.76,0),Vector3(.13,1.52,.13),Color("#675346"))
		world.ball(at+Vector3(0,1.54,0),Vector3(.35,.41,.35),Color("#ffdb78"),other)
	for id in state.installed.values():
		if not Catalog.is_indoor(id):
			Catalog.make(world,other,id,front)
	name_lot(index,front)

func name_lot(index: int, front: float):
	var sign := Label3D.new()
	other.add_child(sign)
	sign.text = "Player 2" if index>=0 else "Player 1"
	sign.position = Vector3(2.15,1.2,front)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = .01

func hide_other():
	if is_instance_valid(other):
		other.hide()
		other.queue_free()
	other = null
	other_lot = -1
	other_state.clear()
	other_bounds = Rect2()
